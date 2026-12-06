"""Fetches the recordings the game uses from Freesound (freesound.org), all of them CC0.

    python -I tools/sounds/fetch.py                  fetch what is missing
    python -I tools/sounds/fetch.py <id> <author>    fetch one more recording, to try it

For every recording the page of the sound is read once (name of the author, license) and its
preview (the Ogg file the site plays in the browser) is downloaded to external/sounds/freesound/
(not in the repository). The script refuses a sound whose page does not name the license
"Creative Commons 0". tools/sounds/cut.py then cuts the single sounds for the game.

Only the standard library is used. The downloaded files are data: this script stores them and reads
two things from the page with regular expressions, nothing else.
"""
import html
import json
import os
import re
import sys
import time
import urllib.request

# what is heard -> (id of the sound on Freesound, name of its author)
RECORDINGS = {
    "pigeon": (319512, "squashy555"),
    "bear": (519599, "Nivatius"),
    "penguin": (150873, "al.barbosa"),
    "howl": (202519, "LudwigMueller"),
}
AGENT = "sound-fetch/1.0"
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DOWNLOADS = os.path.join(ROOT, "external", "sounds", "freesound")


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": AGENT})
    with urllib.request.urlopen(request, timeout=120) as answer:
        return answer.read()


def fetch(name, sound_id, author):
    folder = os.path.join(DOWNLOADS, str(sound_id))
    os.makedirs(folder, exist_ok=True)
    info_path = os.path.join(folder, "info.json")
    if os.path.exists(info_path):
        with open(info_path, encoding="utf-8") as f:
            return json.load(f)
    page_url = "https://freesound.org/people/%s/sounds/%d/" % (author, sound_id)
    page_path = os.path.join(folder, "page.html")
    if not os.path.exists(page_path):
        with open(page_path, "wb") as f:
            f.write(get(page_url))
        time.sleep(3.0)
    with open(page_path, encoding="utf-8", errors="replace") as f:
        page = f.read()
    if "creativecommons.org/publicdomain/zero/1.0" not in page:
        sys.exit("%s (%d): the page does not name the license CC0 - not used" % (name, sound_id))
    title = re.search(r"<title>(.*?)</title>", page, re.S)
    preview = re.search(r"https://cdn\.freesound\.org/previews/(\d+)/%d_(\d+)-[lh]q\.(?:ogg|mp3)" % sound_id, page)
    if preview is None:
        sys.exit("%s (%d): no preview found on the page" % (name, sound_id))
    # The better one of the two previews, as Ogg.
    data = get("https://cdn.freesound.org/previews/%s/%d_%s-hq.ogg" % (preview.group(1), sound_id, preview.group(2)))
    if data[:4] != b"OggS":
        sys.exit("%s (%d): the preview is not an Ogg file" % (name, sound_id))
    with open(os.path.join(folder, "preview.ogg"), "wb") as f:
        f.write(data)
    info = {
        "id": sound_id, "author": author, "page": page_url, "license": "CC0 1.0", "source": "Freesound",
        "title": html.unescape(title.group(1)).replace("Freesound - ", "").rsplit(" by ", 1)[0].strip() if title else name,
    }
    with open(info_path, "w", encoding="utf-8") as f:
        json.dump(info, f, indent=1)
    time.sleep(3.0)
    return info


def main():
    recordings = RECORDINGS
    if len(sys.argv) == 3:
        recordings = {"trial": (int(sys.argv[1]), sys.argv[2])}
    for name, (sound_id, author) in recordings.items():
        info = fetch(name, sound_id, author)
        line = "%-10s %-9d %s  by %s" % (name, info["id"], info["title"], info["author"])
        # A title may hold letters the console cannot show.
        print(line.encode("ascii", "replace").decode("ascii"))


if __name__ == "__main__":
    main()
