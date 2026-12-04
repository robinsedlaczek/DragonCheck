# DragonCheck – Implementation Plan Version 1.8

Basis: [Requirements Version 1.8](../requirements/requirements-v1.8.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Tools and instrument collection on the development machine (MU-13) | ⬜ | |
| 2 | Notes of a piece as a file for the script (MU-12) | ⬜ | |
| 3 | Script that plays the notes with the recorded instruments and writes the Ogg file (MU-12, MU-14, MU-16) | ⬜ | |
| 4 | The game plays the file of a piece if there is one (MU-15) | ⬜ | |
| 5 | License notes in the repository (LI-01) | ⬜ | |
| 6 | Tests, documentation, EXE | ⬜ | |

## 1. Tools and instrument collection

- `tools/music/setup.sh`: creates the Python environment `tools/music/.venv` (NumPy, SciPy, soundfile)
  and downloads the string folders of the VSCO-2 Community Edition into `external/vsco2-ce`
  (sparse checkout of the public repository). Both folders are ignored by git.

## 2. Notes as a file

- The notes stay where they are (`StringPieces` in the game), so that there is one source only.
- `--dump-music=<folder>` lets the game write every piece as a JSON file and quit.

## 3. Rendering script

- `tools/music/render.py`: reads the JSON file of a piece and the samples.
  - Every sample is measured (pitch, steady part); the name of a file is not trusted.
  - A note takes the sample nearest in pitch, repitches it, and repeats its steady part with long
    cross-fades if the note is longer than the recording.
  - Voices: bass = contrabass and cellos, chords = violas, cellos and violins, melody = violins.
  - Slow fading in and out, a place in the stereo picture for every section, the hall of a large room.
  - The sound after the end of the piece is added to its beginning, so that it repeats without a break.
  - Checks by numbers (see requirements, assumption 7) and a short report.
- `tools/render-music.sh`: dumps the notes, runs the script, lets Godot import the result.
- The result lies in `game/audio/music/<id>.ogg`.

## 4. The game plays the file

- `Music.file_for(id)`: the path of the file of a piece, or "" if there is none.
- `Music` loads the file instead of rendering; everything else (fading, switching off) stays.

## 5. License notes

- `THIRD-PARTY-NOTICES.md` in the root of the repository: engine, instrument collection, tools; for
  each one source, license and what it demands.

## 6. Tests and documentation

- Tests: file is preferred, repeats, has the length of the piece, fallback without a file, notes file.
- README, test coverage and this plan are kept up to date.

## Open items

## Change log

| Date | Change |
|-------|----------|
| 2026-12-04 | Plan created |
