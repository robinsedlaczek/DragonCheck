"""Plays a piece of music with recorded string instruments and writes it as an Ogg Vorbis file.

    python render.py --piece <notes.json> --out <file.ogg> --library <folder of VSCO-2 CE>

The notes come from the game (StringPieces, written by `--dump-music`). Every note takes the
recording nearest in pitch, is repitched to the exact note, faded in and out slowly and placed in a
large hall. What sounds after the end of the piece is added to its beginning, so that the file
repeats without a break.

The author of this script cannot listen to the result. It therefore checks by numbers what can be
checked (pitch of every note, level, the seam of the repeat) and prints a report.
"""
import argparse
import json
import math
import os
import sys
from fractions import Fraction

import numpy as np
import soundfile as sf
from scipy import signal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import samples as S  # noqa: E402  (the module next to this script)

RATE = S.RATE

# How each voice of the notation is played: instrument, which of its notes, level in dB,
# seconds of fading in and out, and where the section sits (0 = left, 1 = right).
#   "notes": all | lowest | lowest2 | highest2 | top   - which notes of the voice it plays
#   "shift": semitones added (an octave above or below)
PARTS = [
    {"voice": "bass", "instrument": "contrabass", "notes": "lowest", "shift": 0, "db": -2.0, "attack": 1.0, "release": 2.2, "pan": 0.60},
    {"voice": "bass", "instrument": "cellos", "notes": "all", "shift": 0, "db": -4.5, "attack": 1.1, "release": 2.2, "pan": 0.66},
    {"voice": "pad", "instrument": "violas", "notes": "all", "shift": 0, "db": -5.0, "attack": 1.5, "release": 2.6, "pan": 0.56},
    {"voice": "pad", "instrument": "cellos", "notes": "lowest2", "shift": 0, "db": -9.0, "attack": 1.6, "release": 2.6, "pan": 0.66},
    {"voice": "pad", "instrument": "violins", "notes": "highest2", "shift": 0, "db": -9.0, "attack": 1.6, "release": 2.6, "pan": 0.36},
    {"voice": "pad", "instrument": "violins", "notes": "top", "shift": 12, "db": -16.0, "attack": 2.2, "release": 2.8, "pan": 0.30},
    {"voice": "melody", "instrument": "violins", "notes": "all", "shift": 0, "db": 0.0, "attack": 0.32, "release": 1.1, "pan": 0.38},
    {"voice": "melody", "instrument": "violas", "notes": "all", "shift": -12, "db": -10.0, "attack": 0.4, "release": 1.1, "pan": 0.56},
]

# The hall: seconds until the reverb has faded by 60 dB for low, middle and high sounds, the level
# of the reverb compared with the direct sound, and the silence before it begins.
HALL_SECONDS = {"low": 3.0, "mid": 2.6, "high": 1.3}
HALL_LEVEL = 0.5
HALL_PREDELAY = 0.022
# Loudness of the finished file: average level and the highest peak allowed (1.0 = full scale).
TARGET_RMS = 0.14
PEAK_LIMIT = 0.84
# Every instrument may play this many semitones beyond its lowest and highest recording.
REACH = 2.0
# A recording is repitched by at most this many semitones.
MAX_REPITCH = 3.0
# Largest error of a rendered note that is accepted, in cents.
MAX_CENTS = 15.0


class Player:
    """Plays single notes of the instruments from their recordings."""

    def __init__(self, library, table, seed=7):
        self.library = library
        self.table = table
        self.cache = {}
        self.notes_checked = {}
        self.rng = np.random.default_rng(seed)

    def range_of(self, instrument):
        samples = self.table[instrument]
        return samples[0]["midi"] - REACH, samples[-1]["midi"] + REACH

    def into_range(self, instrument, midi):
        """Moves a note by octaves until the instrument can play it."""
        low, high = self.range_of(instrument)
        while midi < low:
            midi += 12
        while midi > high:
            midi -= 12
        if midi < low:
            raise ValueError("%s cannot play note %d" % (instrument, midi))
        return midi

    def source(self, instrument, midi):
        """The recording nearest to a note, repitched to it: (sound, sample info).

        The sound begins where the recording begins to sound; "steady" tells which part of it sounds
        evenly (frames in the repitched sound)."""
        key = (instrument, midi)
        if key in self.cache:
            return self.cache[key]
        sample = min(self.table[instrument], key=lambda s: abs(s["midi"] - midi))
        shift = midi - sample["midi"]
        if abs(shift) > MAX_REPITCH:
            raise ValueError("%s: no recording near note %d" % (instrument, midi))
        data = S.load(os.path.join(self.library, sample["path"]))
        start = max(0, sample["onset"] - int(0.03 * RATE))
        data = data[start:].astype(np.float64) / sample["rms"]
        ratio = Fraction(2.0 ** (shift / 12.0)).limit_denominator(600)
        if ratio != 1:
            data = signal.resample_poly(data, ratio.denominator, ratio.numerator, axis=0)
        scale = float(ratio.denominator) / float(ratio.numerator)
        steady = (int((sample["steady_from"] - start) * scale), int((sample["steady_to"] - start) * scale))
        # Check by numbers: the repitched recording really sounds the note that is written.
        measured = S.measure_pitch(data[steady[0]:steady[1]].mean(axis=1), midi % 12)
        cents = (measured - midi) * 100.0
        self.notes_checked[key] = {"sample": sample["file"], "shift": shift, "cents": cents}
        if abs(cents) > MAX_CENTS:
            raise ValueError("%s note %d from %s is %.0f cents off" % (instrument, midi, sample["file"], cents))
        self.cache[key] = (data, steady)
        return self.cache[key]

    def note(self, instrument, midi, seconds, attack, release):
        """One note: faded in over `attack`, held for `seconds` in all, then faded out over `release`."""
        data, steady = self.source(instrument, midi)
        need = int((seconds + release) * RATE)
        body = data[:steady[1]]
        if len(body) < need:
            # The note is longer than the recording: its steady part is repeated with long cross-fades.
            loop = data[steady[0]:steady[1]]
            cross = min(int(1.0 * RATE), len(loop) // 3)
            fade_in = np.sin(np.linspace(0.0, math.pi / 2, cross))[:, None]
            fade_out = np.cos(np.linspace(0.0, math.pi / 2, cross))[:, None]
            while len(body) < need:
                joined = body[-cross:] * fade_out + loop[:cross] * fade_in
                body = np.concatenate([body[:-cross], joined, loop[cross:]])
        out = body[:need].copy()
        a = max(1, min(int(attack * RATE), int(seconds * RATE)))
        r = need - int(seconds * RATE)
        out[:a] *= (np.sin(np.linspace(0.0, math.pi / 2, a)) ** 2)[:, None]
        out[need - r:] *= (np.cos(np.linspace(0.0, math.pi / 2, r)) ** 2)[:, None]
        return out


def choose(notes, which):
    """The notes of a voice that a part plays."""
    ordered = sorted(notes)
    if which == "all":
        return ordered
    if which == "lowest":
        return ordered[:1]
    if which == "lowest2":
        return ordered[:2]
    if which == "highest2":
        return ordered[-2:]
    if which == "top":
        return ordered[-1:]
    raise ValueError("unknown choice of notes '%s'" % which)


def events(piece):
    """All notes of the piece as a list of {part, midi, start, seconds} (times in seconds)."""
    bar = float(piece["bar_seconds"])
    beat = bar / int(piece["beats"])
    out = []
    for index, notes in enumerate(piece["bars"]):
        for part in PARTS:
            if part["voice"] == "melody":
                for midi, first, beats in notes["melody"]:
                    out.append({"part": part, "midi": midi + part["shift"], "start": index * bar + first * beat, "seconds": beats * beat, "bar": index})
            else:
                for midi in choose(notes[part["voice"]], part["notes"]):
                    out.append({"part": part, "midi": midi + part["shift"], "start": index * bar, "seconds": bar, "bar": index})
    return out


def place(mix, sound, start, gain, pan):
    """Adds a note to the mix; whatever reaches beyond the end comes back at the beginning."""
    left = gain * math.cos(pan * math.pi / 2) * math.sqrt(2.0)
    right = gain * math.sin(pan * math.pi / 2) * math.sqrt(2.0)
    sound = sound * np.array([left, right])[None, :]
    length = len(mix)
    start %= length
    while len(sound) > 0:
        room = min(length - start, len(sound))
        mix[start:start + room] += sound[:room]
        sound = sound[room:]
        start = 0


def hall_response(seed=11):
    """The sound of the hall after a single clap: decaying noise, the high sounds fading first."""
    rng = np.random.default_rng(seed)
    length = int((max(HALL_SECONDS.values()) + 0.6) * RATE)
    t = np.arange(length) / RATE
    bands = {
        "low": signal.butter(2, 350.0, "lowpass", fs=RATE, output="sos"),
        "mid": signal.butter(2, [350.0, 3500.0], "bandpass", fs=RATE, output="sos"),
        "high": signal.butter(2, 3500.0, "highpass", fs=RATE, output="sos"),
    }
    out = np.zeros((length, 2))
    for name, sos in bands.items():
        decay = np.exp(-6.908 * t / HALL_SECONDS[name])
        for channel in range(2):
            out[:, channel] += signal.sosfilt(sos, rng.standard_normal(length)) * decay
    # The reverb swells in over a few hundredths of a second and starts after a short silence.
    swell = int(0.04 * RATE)
    out[:swell] *= np.linspace(0.0, 1.0, swell)[:, None] ** 2
    # No rumble in the hall.
    out = signal.sosfilt(signal.butter(2, 140.0, "highpass", fs=RATE, output="sos"), out, axis=0)
    out /= math.sqrt(float(np.sum(out ** 2)) / 2.0)
    delay = np.zeros((int(HALL_PREDELAY * RATE), 2))
    return np.concatenate([delay, out])


def add_hall(dry):
    """The dry mix in the hall. The mix repeats, so the reverb of its end sounds at its beginning."""
    length = len(dry)
    response = hall_response()
    folded = np.zeros((length, 2))
    for start in range(0, len(response), length):
        part = response[start:start + length]
        folded[:len(part)] += part
    wet = np.empty_like(dry)
    for channel in range(2):
        wet[:, channel] = np.fft.irfft(np.fft.rfft(dry[:, channel]) * np.fft.rfft(folded[:, channel]), n=length)
    return dry + HALL_LEVEL * wet


def render(piece, library, report):
    table = S.scan(library, os.path.join(library, "dragoncheck-measurements.json"))
    player = Player(library, table)
    length = int(round(len(piece["bars"]) * float(piece["bar_seconds"]) * RATE))
    dry = np.zeros((length, 2))
    count = 0
    per_part = {}
    energy = {}
    for event in events(piece):
        part = event["part"]
        midi = player.into_range(part["instrument"], event["midi"])
        sound = player.note(part["instrument"], midi, event["seconds"], part["attack"], part["release"])
        # People never begin exactly together.
        late = int(player.rng.uniform(0.0, 0.03) * RATE)
        gain = 10.0 ** (part["db"] / 20.0)
        place(dry, sound, int(event["start"] * RATE) + late, gain, part["pan"])
        count += 1
        name = "%s/%s" % (part["voice"], part["instrument"])
        per_part[name] = per_part.get(name, 0) + 1
        energy[name] = energy.get(name, 0.0) + float(np.sum((sound * gain) ** 2))
    # No rumble below the lowest note.
    dry = signal.sosfiltfilt(signal.butter(2, 28.0, "highpass", fs=RATE, output="sos"), dry, axis=0)
    mix = add_hall(dry)
    rms = math.sqrt(float(np.mean(mix ** 2)))
    peak = float(np.max(np.abs(mix)))
    gain = min(TARGET_RMS / rms, PEAK_LIMIT / peak)
    mix *= gain

    report["notes"] = count
    # How much of the sound each part contributes (before the hall), in dB below all parts together.
    total = sum(energy.values())
    report["share_db"] = {name: 10.0 * math.log10(value / total) for name, value in energy.items()}
    # How the sound is spread over low and high tones: level of each range, in dB below the whole.
    spec = S.spectrum(mix.mean(axis=1), 16384) ** 2
    freqs = np.arange(len(spec)) * RATE / 16384.0
    edges = [20, 80, 160, 320, 640, 1280, 2560, 5120, 10240, 22050]
    whole = float(np.sum(spec[freqs >= 20]))
    report["ranges_db"] = [(edges[i], edges[i + 1], 10.0 * math.log10(float(np.sum(spec[(freqs >= edges[i]) & (freqs < edges[i + 1])])) / whole + 1e-12)) for i in range(len(edges) - 1)]
    report["worst_notes"] = sorted(([abs(n["cents"]), k[0], k[1], n["sample"], n["shift"]] for k, n in player.notes_checked.items()), reverse=True)[:5]
    report["parts"] = per_part
    report["seconds"] = length / RATE
    report["rms"] = math.sqrt(float(np.mean(mix ** 2)))
    report["peak"] = float(np.max(np.abs(mix)))
    worst = max(player.notes_checked.values(), key=lambda n: abs(n["cents"]))
    report["distinct_notes"] = len(player.notes_checked)
    report["worst_cents"] = worst["cents"]
    report["largest_repitch"] = max(abs(n["shift"]) for n in player.notes_checked.values())
    # The seam of the repeat: the step from the last moment to the first is no larger than the
    # steps between neighbouring moments elsewhere.
    steps = np.abs(np.diff(mix, axis=0))
    report["largest_step"] = float(np.max(steps))
    report["seam_step"] = float(np.max(np.abs(mix[0] - mix[-1])))
    # Loudness over the piece in windows of two seconds: nothing falls silent, nothing sticks out.
    window = 2 * RATE
    levels = [math.sqrt(float(np.mean(mix[i:i + window] ** 2))) for i in range(0, length - window + 1, window)]
    report["quietest_window"] = min(levels)
    report["loudest_window"] = max(levels)
    # Width: how alike the two ears are (1 = the same, 0 = unrelated).
    report["left_right_likeness"] = float(np.corrcoef(mix[:, 0], mix[:, 1])[0, 1])
    report["bars"] = check_bars(dry, piece)
    return mix


def check_bars(dry, piece):
    """For every bar: how strongly the written bass note sounds compared with the eleven other notes
    of the octave (measured in the low range, where the bass plays alone)."""
    bar = float(piece["bar_seconds"])
    out = []
    for index, notes in enumerate(piece["bars"]):
        start = int((index * bar + 2.4) * RATE)
        end = int(((index + 1) * bar - 0.1) * RATE)
        mono = dry[start:end].mean(axis=1)
        size = 65536
        spec = S.spectrum(mono, size)
        root = min(notes["bass"]) % 12
        strength = []
        for pc in range(12):
            total = 0.0
            for midi in range(28, 52):  # E1 to D#3
                if midi % 12 == pc:
                    total += S._comb(spec, size, S.frequency(midi), [1, 2])
            strength.append(total)
        order = sorted(range(12), key=lambda pc: -strength[pc])
        out.append({"bar": index + 1, "root": root, "rank": order.index(root) + 1})
    return out


def write_ogg(path, mix):
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with sf.SoundFile(path, "w", samplerate=RATE, channels=2, format="OGG", subtype="VORBIS") as f:
        block = RATE * 4
        for start in range(0, len(mix), block):
            f.write(mix[start:start + block].astype(np.float32))
    back, rate = sf.read(path, dtype="float32", always_2d=True)
    return len(back), rate, os.path.getsize(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--piece", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--library", required=True)
    args = parser.parse_args()
    with open(args.piece, encoding="utf-8") as f:
        piece = json.load(f)
    report = {}
    mix = render(piece, args.library, report)
    frames, rate, size = write_ogg(args.out, mix)

    problems = []
    print("Piece '%s': %d notes of %d different pitches, %.1f s" % (piece["id"], report["notes"], report["distinct_notes"], report["seconds"]))
    for name in sorted(report["parts"]):
        print("  %-22s %3d notes, %5.1f dB of the whole" % (name, report["parts"][name], report["share_db"][name]))
    print("Low to high: " + ", ".join("%d-%d Hz %.0f dB" % r for r in report["ranges_db"]))
    for cents, instrument, midi, sample, shift in report["worst_notes"]:
        print("  least exact: %s note %d from %s (%+.1f semitones): %.1f cents" % (instrument, midi, sample, shift, cents))
    print("Pitch: largest error %.1f cents, largest repitching %.1f semitones" % (abs(report["worst_cents"]), report["largest_repitch"]))
    print("Level: average %.1f dB, peak %.1f dB, quietest/loudest two seconds %.1f / %.1f dB" % (
        20 * math.log10(report["rms"]), 20 * math.log10(report["peak"]),
        20 * math.log10(report["quietest_window"]), 20 * math.log10(report["loudest_window"])))
    print("Repeat: step at the seam %.4f, largest step elsewhere %.4f" % (report["seam_step"], report["largest_step"]))
    print("Width: likeness of left and right %.2f" % report["left_right_likeness"])
    wrong = [b["bar"] for b in report["bars"] if b["rank"] > 2]
    print("Bass note of each bar among the two strongest low notes: %d of %d bars" % (len(report["bars"]) - len(wrong), len(report["bars"])))
    print("File: %s, %d frames at %d Hz, %.2f MB" % (args.out, frames, rate, size / 1e6))
    if report["peak"] > 0.99:
        problems.append("the sound is clipped")
    if report["seam_step"] > report["largest_step"]:
        problems.append("the repeat has a step at the seam")
    if report["quietest_window"] < report["rms"] * 0.25:
        problems.append("a stretch of the piece is nearly silent")
    if wrong:
        problems.append("the bass note is not heard in bars %s" % wrong)
    if abs(frames - len(mix)) > 0 or rate != RATE:
        problems.append("the file does not have the length of the piece (%d instead of %d frames)" % (frames, len(mix)))
    for problem in problems:
        print("PROBLEM: " + problem)
    print("RENDERING FAILED" if problems else "RENDERING OK")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
