"""Cuts the calls of the pigeons for the game out of the recording tools/sounds/fetch.py loaded.

    tools/music/.venv/Scripts/python -I tools/sounds/cut.py

Writes game/sounds/pigeon_coo_<n>.wav (mono, 22.05 kHz, 16 bit, faded in and out, all equally
loud) and game/sounds/sources.json, which names where the recording comes from; the game reads the
credit from it. Needs numpy, scipy and soundfile (the environment of tools/music has them).

The recording is data: it is decoded and cut here, nothing else.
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

# Recording 319512: one pigeon calling "coo-COO, coo-cooo" every three seconds, no noise around
# it. From, to in seconds: three whole calls and the two closing syllables ("bu-huu") of each.
SOUND_ID = 319512
CUTS = [
    (0.70, 2.95), (3.82, 5.95), (6.84, 9.02),
    (1.93, 2.95), (4.91, 5.95), (7.97, 9.02),
]


def main():
    folder = os.path.join(DOWNLOADS, str(SOUND_ID))
    with open(os.path.join(folder, "info.json"), encoding="utf-8") as f:
        info = json.load(f)
    if info.get("license") != "CC0 1.0":
        sys.exit("the recording is not marked CC0 - not used")
    data, rate = sf.read(os.path.join(folder, "preview.ogg"), always_2d=True)
    mono = data.mean(axis=1)
    os.makedirs(TARGET, exist_ok=True)
    files = []
    for n, (start, end) in enumerate(CUTS, 1):
        part = mono[int(start * rate):int(end * rate)]
        part = signal.resample_poly(part, RATE, rate)
        fade = int(FADE * RATE)
        ramp = np.linspace(0.0, 1.0, fade)
        part[:fade] *= ramp
        part[-fade:] *= ramp[::-1]
        part *= PEAK / np.abs(part).max()
        name = "pigeon_coo_%d.wav" % n
        sf.write(os.path.join(TARGET, name), part, RATE, subtype="PCM_16")
        files.append(name)
        print("%s  %.2f s" % (name, len(part) / RATE))
    sources = {
        "pigeon_coo": {
            "title": info["title"], "author": info["author"], "page": info["page"],
            "license": info["license"], "source": info["source"], "id": info["id"], "files": files, "sound": "coo",
            "note": "cut from the preview of the recording (Ogg) the site offers without an account",
        },
    }
    with open(os.path.join(TARGET, "sources.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(sources, f, indent="\t", sort_keys=True)
        f.write("\n")


if __name__ == "__main__":
    main()
