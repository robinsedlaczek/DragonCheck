"""The recorded instruments: finding the sample files, measuring them, loading them.

The file names of the sample library do not agree on how octaves are counted (the string sections
are named one octave lower than they sound), so a name is only trusted for the letter of its note.
Pitch, beginning and steady part of every recording are measured here.
"""
import json
import math
import os
import re

import numpy as np
import soundfile as sf

RATE = 44100

# Instrument -> folder below the library, and which dynamic layer of the recordings is used
# (the softest one: the music is calm).
INSTRUMENTS = {
    "violins": {"folder": "Strings/Violin Section/susVib", "layer": "v1"},
    "violas": {"folder": "Strings/Viola Section/susvib", "layer": "v1"},
    "cellos": {"folder": "Strings/Cello Section/susvib", "layer": "v1"},
    "contrabass": {"folder": "Strings/Solo Contrabass/SusVib", "layer": "v1"},
}

NOTE_NAME = re.compile(r"_([A-G]#?)(\d)_")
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
    """Where the recording begins to sound, and the stretch in which it sounds evenly.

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


def spectrum(mono, size=65536):
    """Averaged magnitude spectrum of a signal (Hann windows of the given size)."""
    if len(mono) < size:
        mono = np.concatenate([mono, np.zeros(size - len(mono), dtype=mono.dtype)])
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
    """The pitch of a sustained note whose pitch class is known, as a MIDI number with fraction.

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


def measure_file(path):
    data = load(path)
    mono = data.mean(axis=1)
    onset, steady_from, steady_to = steady_part(mono)
    pc, name_octave = named_pitch_class(os.path.basename(path))
    midi = measure_pitch(mono[steady_from:steady_to], pc)
    steady = data[steady_from:steady_to]
    return {
        "file": os.path.basename(path),
        "name_midi": 12 * (name_octave + 1) + pc,
        "midi": round(midi, 3),
        "onset": onset, "steady_from": steady_from, "steady_to": steady_to,
        "frames": len(mono),
        "rms": round(float(np.sqrt(np.mean(steady.astype(np.float64) ** 2))), 6),
    }


def scan(library, cache_path=None):
    """Measures all samples of the instruments used. Returns {instrument: [sample info, ...]}.

    The measurements are kept in a file next to the library, because they take a while."""
    if cache_path and os.path.exists(cache_path):
        with open(cache_path, encoding="utf-8") as f:
            cached = json.load(f)
        if cached.get("version") == 2:
            return cached["instruments"]
    result = {}
    for name, info in INSTRUMENTS.items():
        folder = os.path.join(library, info["folder"])
        if not os.path.isdir(folder):
            raise FileNotFoundError("sample folder missing: %s (run tools/music/setup.sh)" % folder)
        samples = []
        for filename in sorted(os.listdir(folder)):
            if not filename.lower().endswith(".wav") or ("_%s" % info["layer"]) not in filename:
                continue
            if re.search(r"_v\d_2\.wav$", filename):
                continue  # second take of the same note
            sample = measure_file(os.path.join(folder, filename))
            sample["path"] = os.path.join(info["folder"], filename).replace("\\", "/")
            samples.append(sample)
        samples.sort(key=lambda s: s["midi"])
        result[name] = samples
    if cache_path:
        with open(cache_path, "w", encoding="utf-8") as f:
            json.dump({"version": 2, "instruments": result}, f, indent=1)
    return result


if __name__ == "__main__":
    import sys
    lib = sys.argv[1]
    table = scan(lib, os.path.join(lib, "dragoncheck-measurements.json"))
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    for inst, samples in table.items():
        print(inst)
        for s in samples:
            nearest = int(round(s["midi"]))
            print("  %-34s sounds %-3s%d %+5.0f cents (name says octave %d)  %4.1f s, steady %4.1f s, rms %.4f" % (
                s["file"], names[nearest % 12], nearest // 12 - 1, (s["midi"] - nearest) * 100,
                s["name_midi"] // 12 - 1, s["frames"] / RATE,
                (s["steady_to"] - s["steady_from"]) / RATE, s["rms"]))
