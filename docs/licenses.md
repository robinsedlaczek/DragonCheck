# DragonCheck – Components from Others and Their Licenses

As of: 2026-12-04

This page records what the game uses that was not made for it, under which license each part stands,
what that license demands and how the project meets it. It is a careful summary, not legal advice.

## In short

- **Playing at home:** nothing has to be done.
- **Passing the game on** (giving the EXE to someone, putting it online): the file
  [`THIRD-PARTY-LICENSES.txt`](../THIRD-PARTY-LICENSES.txt) has to go with every copy.
  `tools/build-windows.sh` puts it next to the EXE.
- Nothing has to be paid, and nothing forbids selling the game.

## What is inside the game

| Component | License | What the license demands | How it is met |
|-----------|---------|--------------------------|---------------|
| **Godot Engine 4.7.2** – the EXE is the engine with the game packed into it | MIT (called "Expat" in the engine's own list) | The copyright notice and the license text go with every copy. | Complete text in `THIRD-PARTY-LICENSES.txt` |
| **Components built into the engine** – about 100, e.g. FreeType and HarfBuzz (text), Mbed TLS, zlib, Jolt Physics, the decoders for Ogg music, the fonts of the engine | permissive licenses: mostly MIT, BSD, Apache-2.0, Zlib; also FTL, OFL-1.1, MPL-2.0, BSL-1.0, CC-BY-4.0 and a few others | Their notices and license texts go with every copy. None of them demands that the game's own code be published. | Same file: the list of components and all license texts are asked from the engine itself, so they fit the engine version exactly |
| **Recorded string instruments** – VSCO 2: Community Edition, Versilian Studios LLC / Sam Gossner. The game contains only the finished music (`game/audio/music/*.ogg`), not the recordings themselves | CC0 1.0 (public domain dedication) | Nothing. The makers ask for a credit and a link. | Credit and link at the top of `THIRD-PARTY-LICENSES.txt` |
| **Fonts** | – | – | The game ships no fonts of its own. Texts use fonts of the player's computer or the fonts inside the engine (covered above). |

Everything else – program code, dragons, tracks, worlds, sound effects, the 8-bit music and the notes of
the string music – was made for this project.

## What is only used to make the game

These tools are not part of the game and are not passed on with it. Their licenses do not extend to
the files produced with them.

| Tool | Used for | License |
|------|----------|---------|
| Godot editor | building and exporting | MIT |
| Python, NumPy, SciPy | rendering the music (`tools/music`) | PSF license, BSD-3-clause |
| soundfile with libsndfile, libvorbis | reading the recordings, writing Ogg files | BSD-3-clause, LGPL-2.1, BSD-3-clause |
| Git | version control, downloading the recordings | GPL-2.0 |

The recordings of the VSCO-2 Community Edition are downloaded into `external/` (ignored by git) and
are not part of the repository.

## Rules for the future

1. **New engine version or new component:** run `tools/write-licenses.sh`. A test
   (`test_licenses`) fails if the file does not fit the engine version in use.
2. **Before adding anything from others** (music, sounds, fonts, pictures, add-ons): check that its
   license allows use in a game and passing it on, and add a row to this page.
   - CC0 / public domain: free, a credit is polite.
   - CC-BY, MIT, BSD, Apache, OFL: allowed; the author has to be named – add the notice to
     `tools/dump_licenses.gd`, which writes the license file.
   - CC-BY-NC (no commercial use), CC-BY-ND, "free for personal use", music from AI services or
     stock libraries with their own terms: read the terms first; often not suitable.
   - CC-BY-SA, GPL: demand that derived works are shared under the same license – avoid.
3. **Passing the EXE on:** always together with `THIRD-PARTY-LICENSES.txt`.

## Open

- The license texts are not shown inside the game. An entry "Lizenzen" in the menu would make sure
  that the notice cannot get separated from the EXE; the engine documentation names both ways (a file
  that goes with the game, or a screen in the game) as sufficient.
