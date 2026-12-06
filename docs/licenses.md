# DragonCheck – Components from Others and Their Licenses

As of: 2026-12-05

This page records what the game uses that was not made for it, under which license each part stands,
what that license demands and how the project meets it. It is a careful summary, not legal advice.

## In short

- **Playing at home:** nothing has to be done.
- **Passing the game on** (giving the EXE to someone, putting it online): the license texts have to
  go with every copy. The game carries them itself ("Einstellungen" → "Lizenzen"), and
  `tools/build-windows.sh` also puts the file
  [`THIRD-PARTY-LICENSES.txt`](../THIRD-PARTY-LICENSES.txt) next to the EXE – pass it on as well.
- Nothing has to be paid, and nothing forbids selling the game.

## What is inside the game

| Component | License | What the license demands | How it is met |
|-----------|---------|--------------------------|---------------|
| **Godot Engine 4.7.2** – the EXE is the engine with the game packed into it | MIT (called "Expat" in the engine's own list) | The copyright notice and the license text go with every copy. | Complete text in the game ("Lizenzen") and in `THIRD-PARTY-LICENSES.txt` |
| **Components built into the engine** – about 100, e.g. FreeType and HarfBuzz (text), Mbed TLS, zlib, Jolt Physics, the decoders for Ogg music, the fonts of the engine | permissive licenses: mostly MIT, BSD, Apache-2.0, Zlib; also FTL, OFL-1.1, MPL-2.0, BSL-1.0, CC-BY-4.0 and a few others | Their notices and license texts go with every copy. None of them demands that the game's own code be published. | Same places: the list of components and all license texts are asked from the engine itself, so they fit the engine version exactly |
| **Recorded instruments** (strings, harp, woodwinds, brass, mallets, percussion) – VSCO 2: Community Edition, Versilian Studios LLC / Sam Gossner. The game contains only the finished music (`game/audio/music/*.ogg`), not the recordings themselves | CC0 1.0 (public domain dedication) | Nothing. The makers ask for a credit and a link. | Credit and link at the top of the same text |
| **Surfaces** (grass, rock, masonry, stone blocks, brick, concrete, asphalt, gravel, metal plates, planks, roof tiles, thatch, plaster, bark) – pictures from Poly Haven (polyhaven.com) and ambientCG (ambientcg.com), in `game/textures/`; each one with its author and page in [`game/textures/sources.json`](../game/textures/sources.json). The grass is a generated picture, the others are photographed | CC0 1.0 (public domain dedication); terms checked on 2026-12-05 at polyhaven.com/license and docs.ambientcg.com/license | Nothing. A credit is asked for, not demanded. | Every surface with author and link in the same text ("Lizenzen" and `THIRD-PARTY-LICENSES.txt`), built from `sources.json` |
| **Recorded sounds** – four recordings from Freesound (freesound.org): the cooing of the pigeons ("pigeon.wav" by squashy555, six calls), the growling of the bear ("Grizzly Bear growl eating" by Nivatius, five growls; grizzly bears stand in for the polar bear), the calls of the penguins ("Pinguin Colony at Gourdin Island in the Antarctica Peninsula" by al.barbosa, five calls) and the howling wind ("AMBLM wind interior howling stronger.wav" by LudwigMueller, three stretches). The cut pieces are in `game/sounds/`; source and files in [`game/sounds/sources.json`](../game/sounds/sources.json). The cuts were made from the previews (Ogg) the site plays in the browser, because the original files need an account | CC0 1.0 (public domain dedication), named on the page of each sound; checked by `tools/sounds/fetch.py` on 2026-12-05 (pigeon) and 2026-12-06 (bear, penguins, wind) | Nothing. | Author and link in the same text ("Lizenzen" and `THIRD-PARTY-LICENSES.txt`), built from `sources.json` |
| **Fonts** | – | – | The game ships no fonts of its own. Texts use fonts of the player's computer or the fonts inside the engine (covered above). |

Everything else – program code, dragons, the shapes of the tracks and worlds, all other sound effects (computed), the 8-bit music and the notes of
all pieces of music – was made for this project. The music was composed for the game; no piece quotes
music by others.

## What is only used to make the game

These tools are not part of the game and are not passed on with it. Their licenses do not extend to
the files produced with them.

| Tool | Used for | License |
|------|----------|---------|
| Godot editor | building and exporting | MIT |
| Python, NumPy, SciPy | rendering the music (`tools/music`) | PSF license, BSD-3-clause |
| soundfile with libsndfile, libvorbis | reading the recordings, writing Ogg files | BSD-3-clause, LGPL-2.1, BSD-3-clause |
| Git | version control, downloading the recordings | GPL-2.0 |
| Python (standard library only) | downloading the surfaces (`tools/textures/fetch.py`) and the recorded sounds (`tools/sounds/fetch.py`) | PSF license |

The recordings of the VSCO-2 Community Edition are downloaded into `external/` (ignored by git) and
are not part of the repository. Since version 1.9 more instruments of the same collection are used
(woodwinds, brass, harp, mallets, percussion); no further library was added, so the license notes
stay as they are.

The surfaces are downloaded into `external/textures/` (ignored by git); the pictures the game uses
(1024 pixels, about 27 MB for the fourteen surfaces of all worlds) are copied unchanged into
`game/textures/` and are part of the repository. `tools/textures/fetch.py` holds the list.

The recorded sounds are downloaded into `external/sounds/` (ignored by git);
`tools/sounds/cut.py` cuts the pieces into `game/sounds/` (about 2 MB), which are part of the
repository.

## Rules for the future

1. **New engine version or new component:** run `tools/write-licenses.sh`. A test
   (`test_licenses`) fails if the file does not fit the engine version in use.
2. **Before adding anything from others** (music, sounds, fonts, pictures, add-ons): check that its
   license allows use in a game and passing it on, and add a row to this page.
   - CC0 / public domain: free, a credit is polite.
   - CC-BY, MIT, BSD, Apache, OFL: allowed; the author has to be named – add the notice to
     `game/scripts/core/licenses.gd`, which builds the text for the game and for the file.
   - CC-BY-NC (no commercial use), CC-BY-ND, "free for personal use", music from AI services or
     stock libraries with their own terms: read the terms first; often not suitable.
   - CC-BY-SA, GPL: demand that derived works are shared under the same license – avoid.
3. **Passing the EXE on:** together with `THIRD-PARTY-LICENSES.txt`. The EXE also shows the text
   itself, so a copy that loses the file still carries the notices.
