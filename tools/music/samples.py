"""The recorded instruments: finding the sample files, measuring them, loading them.

The file names of the sample library do not agree on how octaves are counted (most instruments are
named one octave lower than they sound), so a name is only trusted for the letter of its note.
Pitch, beginning, steady part and loudness of every recording are measured here.
"""
import json
import math
import os
import re

import numpy as np
import soundfile as sf

RATE = 44100
CACHE_VERSION = 6

# Kinds of instruments:
#   sustain  held notes; the steady part of a recording can be repeated for long notes
#   short    plucked or short notes that ring out by themselves
#   mallet   bars and bells: like short, but their overtones are not harmonic
SUSTAIN, SHORT, MALLET = "sustain", "short", "mallet"


def _i(folder, kind, layers=("v1",), must=""):
    return {"folder": folder, "kind": kind, "layers": list(layers), "must": must}


# Instrument -> folder below the library, kind, preferred dynamic layers (first one that exists for
# a note) and a text the file name must contain (e.g. the microphone position).
INSTRUMENTS = {
    "violins": _i("Strings/Violin Section/susVib", SUSTAIN),
    "violas": _i("Strings/Viola Section/susvib", SUSTAIN),
    "cellos": _i("Strings/Cello Section/susvib", SUSTAIN),
    "contrabass": _i("Strings/Solo Contrabass/SusVib", SUSTAIN),
    "violins_trem": _i("Strings/Violin Section/Trem", SUSTAIN),
    "violas_trem": _i("Strings/Viola Section/trem", SUSTAIN),
    "cellos_trem": _i("Strings/Cello Section/trem", SUSTAIN),
    "violins_pizz": _i("Strings/Violin Section/Pizz", SHORT),
    "violas_pizz": _i("Strings/Viola Section/pizz", SHORT),
    "cellos_pizz": _i("Strings/Cello Section/pizzT", SHORT),
    "contrabass_pizz": _i("Strings/Solo Contrabass/Pizz", SHORT),
    "violins_spic": _i("Strings/Violin Section/Spic", SHORT, ("v2", "v1")),
    "violas_spic": _i("Strings/Viola Section/spic", SHORT, ("v2", "v1")),
    "cellos_spic": _i("Strings/Cello Section/spic", SHORT, ("v2", "v1")),
    "harp": _i("Strings/Harp", SHORT, ()),
    "flute": _i("Woodwinds/Flute/susvib", SUSTAIN),
    "flute_stac": _i("Woodwinds/Flute/stac", SHORT, ("v2", "v1")),
    "piccolo": _i("Woodwinds/Piccolo/Sus", SUSTAIN, ()),
    "oboe": _i("Woodwinds/Oboe/Vib", SUSTAIN, ("v2", "v1"), "Main"),
    "oboe_stac": _i("Woodwinds/Oboe/Stacc", SHORT, ("v1",), "Main"),
    "clarinet": _i("Woodwinds/Clarinet/susLong", SUSTAIN, ("v2", "v1")),
    "clarinet_stac": _i("Woodwinds/Clarinet/stac", SHORT, ("v2", "v1")),
    "bassoon": _i("Woodwinds/Bassoon/sus", SUSTAIN),
    "bassoon_stac": _i("Woodwinds/Bassoon/stac", SHORT, ("v2", "v1")),
    "horn": _i("Brass/F Horn/sus", SUSTAIN, ("v2", "v1")),
    "horn_stac": _i("Brass/F Horn/stac", SHORT, ("v2", "v1")),
    "trumpet": _i("Brass/Trumpet/sus", SUSTAIN, ("v2", "v1")),
    "trumpet_stac": _i("Brass/Trumpet/stac", SHORT, ("v2", "v1")),
    "trombone": _i("Brass/Tenor Trombone/sus", SUSTAIN, ("v2", "v1")),
    "trombone_stac": _i("Brass/Tenor Trombone/stac", SHORT, ("v2", "v1")),
    "tuba": _i("Brass/Tuba/sus", SUSTAIN, ("v2", "v1"), "Mid"),
    "tuba_stac": _i("Brass/Tuba/stac", SHORT, ("v2", "v1"), "Sum"),
    "glock": _i("Percussion/Glock", MALLET, ()),
    "xylo": _i("Percussion/Xylo", MALLET, ()),
    "marimba": _i("Percussion/Marimba", MALLET, ()),
    "bells": _i("Percussion", MALLET, ("v3", "v2", "v1"), "TB_hit"),
}

# Percussion without a pitch of its own: name in the notation -> beginning of the file name, and
# whether the loudest moment (instead of the beginning) is put on the beat (swells).
PERCUSSION_FOLDERS = ["Percussion", "Percussion/temp"]
PERCUSSION = {
    "bd": {"prefix": "BDrumNewhit"},
    "snare": {"prefix": "Snare2-HitSN"},
    "tap": {"prefix": "Snare2-taps"},
    "roll": {"prefix": "Snare2-rollSN"},
    "tamb": {"prefix": "Tamb1-Hit"},
    "shake": {"prefix": "Tamb1-Shake"},
    "tri": {"prefix": "Triangle3-Hit_"},
    "sleigh": {"prefix": "Sleighbells_Hit"},
    "crash": {"prefix": "cymbal-crash1_mf"},
    "cymbal": {"prefix": "susCymb1-hit_mp"},
    "swell": {"prefix": "susCymb1-cresc-Median", "peak": True},
    "gong": {"prefix": "gongHit_mf"},
    "anvil": {"prefix": "Anvil_Hit1"},
    "claves": {"prefix": "Claves1_Hit"},
    "log": {"prefix": "LogDrumLo_MedM"},
    "loghi": {"prefix": "LogDrumHi_MedM"},
    "conga": {"prefix": "Conga-HitN"},
    "tumba": {"prefix": "Tumba-HitN"},
    "belltree": {"prefix": "BellTree_Stroke1"},
    "zap": {"prefix": "zap2"},
}

NOTE_NAME = re.compile(r"_([A-G]#?)(\d)(?:_|\.)")
LAYER = re.compile(r"_(v\d)(?:_|\.)")
PITCH_CLASS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def frequency(midi):
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def midi_of(freq):
    return 69.0 + 12.0 * math.log2(freq / 440.0)


def named_pitch_class(filename):
    """The pitch class (0 = C ... 11 = B) a file name claims, and the octave number in the name."""
    m = NOTE_NAME.search(filename)
    if m is None:
        raise ValueError("no note name in '%s'" % filename)
    letter = m.group(1)
    pc = PITCH_CLASS[letter[0]] + (1 if letter.endswith("#") else 0)
    return pc % 12, int(m.group(2))


def load(path):
    """A sample file as float array [frames, 2] at RATE."""
    data, rate = sf.read(path, dtype="float32", always_2d=True)
    if rate != RATE:
        raise ValueError("%s: unexpected sample rate %d" % (path, rate))
    if data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    return data[:, :2]


def envelope(mono, window=2048):
    """Loudness (RMS) of a signal in steps of half a window."""
    hop = window // 2
    count = max(1, (len(mono) - window) // hop + 1)
    out = np.empty(count, dtype=np.float64)
    for i in range(count):
        part = mono[i * hop:i * hop + window]
        out[i] = math.sqrt(float(np.mean(part.astype(np.float64) ** 2)) + 1e-20)
    return out, hop


def steady_part(mono):
    """Where a held note begins to sound, and the stretch in which it sounds evenly.

    Returns (onset, steady_from, steady_to) in frames."""
    env, hop = envelope(mono)
    top = float(np.percentile(env, 90))
    loud = np.nonzero(env > top * 0.12)[0]
    onset = int(loud[0]) * hop
    # Steady: within 6 dB of the usual loudness, without the fading at both ends.
    even = np.nonzero(env > top * 0.5)[0]
    steady_from = int(even[0]) * hop + int(0.25 * RATE)
    steady_to = int(even[-1]) * hop - int(0.25 * RATE)
    if steady_to - steady_from < RATE:
        steady_from = onset + int(0.3 * RATE)
        steady_to = max(steady_from + RATE // 2, len(mono) - int(0.8 * RATE))
    return onset, steady_from, min(steady_to, len(mono))


def struck_part(mono):
    """Where a short or struck note begins, and the stretch in which its pitch can be measured.

    Returns (onset, from, to) in frames."""
    env, hop = envelope(mono, 512)
    top = float(np.max(env))
    loud = np.nonzero(env > top * 0.1)[0]
    onset = max(0, int(loud[0]) * hop - 64)
    peak = int(np.argmax(env)) * hop
    quiet = np.nonzero(env[peak // hop:] < top * 0.06)[0]
    end = peak + (int(quiet[0]) * hop if len(quiet) else len(mono) - peak)
    start = min(peak + int(0.02 * RATE), len(mono) - 1)
    end = min(max(end, start + int(0.15 * RATE)), start + int(0.8 * RATE), len(mono))
    return onset, start, end


def spectrum(mono, size=65536):
    """Averaged magnitude spectrum of a signal (Hann windows of the given size)."""
    if len(mono) < size:
        window = np.hanning(len(mono))
        padded = np.zeros(size)
        padded[:len(mono)] = mono * window
        return np.abs(np.fft.rfft(padded))
    window = np.hanning(size)
    total = np.zeros(size // 2 + 1)
    count = 0
    for start in range(0, len(mono) - size + 1, size // 2):
        total += np.abs(np.fft.rfft(mono[start:start + size] * window))
        count += 1
    return total / max(count, 1)


def _comb(spec, size, f0, multiples):
    """Sum of the spectrum at the given multiples of f0 (strongest bin within about 15 cents)."""
    total = 0.0
    for k in multiples:
        f = f0 * k
        if f > RATE * 0.45:
            break
        center = f * size / RATE
        half = max(1.0, center * 0.009)
        lo = int(math.floor(center - half))
        hi = int(math.ceil(center + half)) + 1
        total += float(np.max(spec[max(lo, 1):hi]))
    return total


def _comb_exact(spec, size, f0, multiples):
    """Sum of the spectrum exactly at the given multiples of f0 (for fine tuning)."""
    positions = np.array([f0 * k * size / RATE for k in multiples if f0 * k < RATE * 0.45])
    return float(np.sum(np.interp(positions, np.arange(len(spec)), spec)))


def measure_pitch(mono, pitch_class, size=65536):
    """The pitch of a note whose pitch class is known, as a MIDI number with fraction.

    For every octave the tuning is refined first; then the octave is chosen: it is the highest one
    in which nothing sounds 'in between' (a note one octave too high would leave the odd harmonics
    of the real note between its own)."""
    spec = spectrum(mono, size)
    best = None
    for octave in range(0, 8):
        nominal = 12 * (octave + 1) + pitch_class
        if frequency(nominal) < 27.0 or frequency(nominal) > 4200.0:
            continue
        # Fine tuning: the harmonics fit best at this many cents from the nominal pitch.
        tuned, strength = float(nominal), -1.0
        for cents in range(-60, 61):
            midi = nominal + cents / 100.0
            s = _comb_exact(spec, size, frequency(midi), range(1, 13))
            if s > strength:
                tuned, strength = midi, s
        f0 = frequency(tuned)
        harmonics = _comb(spec, size, f0, range(1, 13))
        between = _comb(spec, size, f0, [k + 0.5 for k in range(0, 12)])
        odd = _comb(spec, size, f0, range(1, 13, 2))
        # A real fundamental: nothing between the harmonics, and the odd harmonics are there.
        if between < 0.1 * harmonics and odd > 0.05 * harmonics:
            if best is None or tuned > best:
                best = tuned
    if best is None:
        raise ValueError("pitch cannot be measured")
    return best


def lowest_partial(mono, pitch_class, size=65536):
    """For bars and bells: the octave in which the lowest strong partial lies (MIDI number)."""
    spec = spectrum(mono, size)
    freqs = np.arange(len(spec)) * RATE / size
    wanted = (freqs > 60.0) & (freqs < 6000.0)
    top = float(np.max(spec[wanted]))
    strong = np.nonzero(wanted & (spec > 0.3 * top))[0]
    low = float(freqs[strong[0]])
    best = min(range(0, 9), key=lambda octave: abs(midi_of(low) - (12 * (octave + 1) + pitch_class)))
    return float(12 * (best + 1) + pitch_class)


def measure_file(path, kind):
    data = load(path)
    mono = data.mean(axis=1)
    pc, name_octave = named_pitch_class(os.path.basename(path))
    info = {"file": os.path.basename(path), "name_midi": 12 * (name_octave + 1) + pc, "frames": len(mono), "measured": True}
    if kind == SUSTAIN:
        onset, a, b = steady_part(mono)
    else:
        onset, a, b = struck_part(mono)
    try:
        if kind == MALLET:
            info["midi"] = lowest_partial(mono[a:b], pc)
        else:
            info["midi"] = round(measure_pitch(mono[a:b], pc), 3)
    except ValueError:
        info["midi"] = float(info["name_midi"])
        info["measured"] = False
    info["onset"], info["steady_from"], info["steady_to"] = onset, a, b
    if kind == SUSTAIN:
        part = data[a:b]
    else:
        part = data[onset:onset + int(0.25 * RATE)]
    info["rms"] = round(float(np.sqrt(np.mean(part.astype(np.float64) ** 2))), 6)
    return info


def choose_files(folder, layers, must):
    """One recording per note: the preferred dynamic layer, the first take."""
    by_note = {}
    for filename in sorted(os.listdir(folder)):
        if not filename.lower().endswith(".wav") or must not in filename:
            continue
        note = NOTE_NAME.search(filename)
        if note is None:
            continue
        layer = LAYER.search(filename)
        by_note.setdefault(note.group(1) + note.group(2), []).append((layer.group(1) if layer else "", filename))
    chosen = []
    for note, files in sorted(by_note.items()):
        pick = None
        for wanted in layers:
            pick = next((f for layer, f in files if layer == wanted), None)
            if pick:
                break
        chosen.append(pick or files[0][1])
    return chosen


def scan_instrument(library, name):
    info = INSTRUMENTS[name]
    folder = os.path.join(library, info["folder"])
    if not os.path.isdir(folder):
        raise FileNotFoundError("sample folder missing: %s (run tools/music/setup.sh)" % folder)
    samples = []
    for filename in choose_files(folder, info["layers"], info["must"]):
        sample = measure_file(os.path.join(folder, filename), info["kind"])
        sample["path"] = os.path.join(info["folder"], filename).replace("\\", "/")
        samples.append(sample)
    # All recordings of one instrument count octaves the same way. A recording whose measured
    # octave differs from that of most others (or that could not be measured) follows the others.
    offsets = [int(round((s["midi"] - s["name_midi"]) / 12.0)) for s in samples if s["measured"]]
    usual = max(set(offsets), key=offsets.count) if offsets else 0
    for s in samples:
        offset = int(round((s["midi"] - s["name_midi"]) / 12.0))
        # The pitch of a short note is hard to measure: a result far from the named note is a
        # mistake of the measurement, not of the player.
        far = info["kind"] != SUSTAIN and abs(s["midi"] - round(s["midi"])) > 0.2
        if not s["measured"] or offset != usual or far:
            s["midi"] = float(s["name_midi"] + 12 * usual)
            s["measured"] = False
    samples.sort(key=lambda s: s["midi"])
    return samples


def scan_percussion(library):
    result = {}
    for name, info in PERCUSSION.items():
        files = []
        for folder in PERCUSSION_FOLDERS:
            path = os.path.join(library, folder)
            if os.path.isdir(path):
                files += [os.path.join(folder, f).replace("\\", "/") for f in sorted(os.listdir(path)) if f.startswith(info["prefix"]) and f.lower().endswith(".wav")]
        if not files:
            raise FileNotFoundError("no percussion sample '%s*' (run tools/music/setup.sh)" % info["prefix"])
        chosen = files[len(files) // 2]
        mono = load(os.path.join(library, chosen)).mean(axis=1)
        env, hop = envelope(mono, 512)
        top = float(np.max(env))
        onset = max(0, int(np.nonzero(env > top * 0.05)[0][0]) * hop - 64)
        result[name] = {"path": chosen, "file": os.path.basename(chosen), "onset": onset,
                        "peak_frame": int(np.argmax(env)) * hop, "peak": round(float(np.max(np.abs(mono))), 6),
                        "frames": len(mono), "on_peak": bool(info.get("peak", False))}
    return result


def scan(library, cache_path=None, wanted=None):
    """Measures the samples of the instruments (all, or the wanted ones) and the percussion.

    Returns {"instruments": {name: [sample info, ...]}, "percussion": {name: info}}.
    The measurements are kept in a file next to the library, because they take a while."""
    table = {"version": CACHE_VERSION, "instruments": {}, "percussion": {}}
    if cache_path and os.path.exists(cache_path):
        with open(cache_path, encoding="utf-8") as f:
            cached = json.load(f)
        if cached.get("version") == CACHE_VERSION:
            table = cached
    changed = False
    for name in (wanted if wanted is not None else INSTRUMENTS):
        if name not in INSTRUMENTS:
            raise KeyError("unknown instrument '%s'" % name)
        if name not in table["instruments"]:
            table["instruments"][name] = scan_instrument(library, name)
            changed = True
    if not table["percussion"]:
        table["percussion"] = scan_percussion(library)
        changed = True
    if changed and cache_path:
        with open(cache_path, "w", encoding="utf-8") as f:
            json.dump(table, f, indent=1)
    return table


NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]


def note_name(midi):
    nearest = int(round(midi))
    return "%s%d" % (NAMES[nearest % 12], nearest // 12 - 1)


if __name__ == "__main__":
    import sys
    lib = sys.argv[1]
    table = scan(lib, os.path.join(lib, "dragoncheck-measurements.json"))
    for inst, samples in table["instruments"].items():
        offsets = sorted(set(int(round((s["midi"] - s["name_midi"]) / 12.0)) for s in samples))
        unmeasured = [s["file"] for s in samples if not s["measured"]]
        cents = [abs(s["midi"] - round(s["midi"])) * 100 for s in samples if s["measured"]]
        levels = [20 * math.log10(s["rms"]) for s in samples]
        print("%-16s %2d notes %-4s to %-4s  octaves above the names: %s  tuning within %2.0f cents  level %3.0f to %3.0f dB  not measured: %d" % (
            inst, len(samples), note_name(samples[0]["midi"]), note_name(samples[-1]["midi"]), offsets,
            max(cents) if cents else 0, min(levels), max(levels), len(unmeasured)))
    print("percussion: " + ", ".join("%s=%s" % (k, v["file"]) for k, v in table["percussion"].items()))
