"""Cuts the recorded sounds of the game out of the recordings tools/sounds/fetch.py loaded.

    tools/music/.venv/Scripts/python -I tools/sounds/cut.py

Writes game/sounds/<files>_<n>.wav (mono, 22.05 kHz, 16 bit, faded in and out, all equally
loud) and game/sounds/sources.json, which names where every recording comes from; the game reads
the credits from it and plays the files under the name given as "sound". Needs numpy, scipy and
soundfile (the environment of tools/music has them).

The recordings are data: they are decoded and cut here, nothing else.
"""
import json
import os
import sys

import numpy as np
import soundfile as sf
from scipy import signal

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DOWNLOADS = os.path.join(ROOT, "external", "sounds", "freesound")
TARGET = os.path.join(ROOT, "game", "sounds")
RATE = 22050
FADE = 0.03
PEAK = 0.8
NOTE = "cut from the preview of the recording (Ogg) the site offers without an account"

# Name in sources.json -> what is cut from which recording.
#   sound     the name the game plays the files under
#   files     the files are called <files>_<n>.wav
#   id        the recording on Freesound (tools/sounds/fetch.py has loaded it)
#   cuts      from, to in seconds
#   fade      seconds of fading in and out (FADE if missing)
#   highpass  Hz; what lies below is taken away (rumble of the wind under a bird)
#   note      added to the note in sources.json
# The cuts of everything but the pigeon were chosen from the loudness over time, measured, not
# by ear.
SOUNDS = {
    # One pigeon calling "coo-COO, coo-cooo" every three seconds, no noise around it: three whole
    # calls and the two closing syllables ("bu-huu") of each.
    "pigeon_coo": {
        "sound": "coo", "files": "pigeon_coo", "id": 319512,
        "cuts": [
            (0.70, 2.95), (3.82, 5.95), (6.84, 9.02),
            (1.93, 2.95), (4.91, 5.95), (7.97, 9.02),
        ],
    },
    # Grizzly bears eating and growling (Yellowstone, National Park Service); the growls lie 30 dB
    # and more above what is heard between them. A short grunt, three growls, the end of a roar.
    "polar_bear": {
        "sound": "bear", "files": "bear", "id": 519599, "fade": (0.04, 0.15),
        "cuts": [(3.40, 4.48), (12.46, 14.30), (29.28, 31.26), (49.28, 50.50), (9.10, 11.14)],
        "note": "the recording is of grizzly bears and stands in for the polar bear; no recording of a polar bear free of conditions was found",
    },
    # A colony of penguins in the Antarctic, recorded with a directional microphone: the calls of
    # the nearest birds, the colony is heard behind them.
    "penguin": {
        "sound": "penguin", "files": "penguin", "id": 150873, "fade": (0.03, 0.08), "highpass": 300.0,
        "cuts": [(2.17, 2.78), (3.37, 4.27), (4.72, 5.97), (6.42, 6.90), (12.07, 12.67)],
        "note": "the calls of the nearest birds of a colony; below 300 Hz taken away",
    },
    # Wind howling through a window, recorded close in a quiet room: three stretches with a gust
    # each, with long fades so that they can be laid over one another.
    "wind_howl": {
        "sound": "howl", "files": "howl", "id": 202519, "fade": (1.0, 1.0),
        "cuts": [(1.5, 9.5), (21.5, 30.5), (38.0, 46.0)],
        "note": "faded in and out over a second, to be laid over one another",
    },
}


def cut(key, entry):
    folder = os.path.join(DOWNLOADS, str(entry["id"]))
    with open(os.path.join(folder, "info.json"), encoding="utf-8") as f:
        info = json.load(f)
    if info.get("license") != "CC0 1.0":
        sys.exit("%s: the recording %d is not marked CC0 - not used" % (key, entry["id"]))
    data, rate = sf.read(os.path.join(folder, "preview.ogg"), always_2d=True)
    mono = data.mean(axis=1)
    if "highpass" in entry:
        mono = signal.sosfiltfilt(signal.butter(4, entry["highpass"], "highpass", fs=rate, output="sos"), mono)
    fade_in, fade_out = entry.get("fade", (FADE, FADE))
    files = []
    for n, (start, end) in enumerate(entry["cuts"], 1):
        part = mono[int(start * rate):int(end * rate)]
        part = signal.resample_poly(part, RATE, rate)
        rise = int(fade_in * RATE)
        fall = int(fade_out * RATE)
        part[:rise] *= np.linspace(0.0, 1.0, rise)
        part[-fall:] *= np.linspace(0.0, 1.0, fall)[::-1]
        part *= PEAK / np.abs(part).max()
        name = "%s_%d.wav" % (entry["files"], n)
        sf.write(os.path.join(TARGET, name), part, RATE, subtype="PCM_16")
        files.append(name)
        print("%s  %.2f s" % (name, len(part) / RATE))
    note = NOTE
    if "note" in entry:
        note += "; " + entry["note"]
    return {
        "title": info["title"], "author": info["author"], "page": info["page"],
        "license": info["license"], "source": info["source"], "id": info["id"], "files": files, "sound": entry["sound"],
        "note": note,
    }


def main():
    os.makedirs(TARGET, exist_ok=True)
    sources = {}
    for key, entry in SOUNDS.items():
        sources[key] = cut(key, entry)
    with open(os.path.join(TARGET, "sources.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(sources, f, indent="\t", sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
