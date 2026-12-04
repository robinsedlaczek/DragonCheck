# DragonCheck – Implementation Plan Version 1.8

Basis: [Requirements Version 1.8](../requirements/requirements-v1.8.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Tools and instrument collection on the development machine (MU-13) | ✅ | `tools/music/setup.sh`; Python 3.12 with NumPy 2.5.5, SciPy 1.18.1, soundfile 0.14.0; string folders of the collection (333 MB) at commit 4403009 |
| 2 | Notes of a piece as a file for the script (MU-12) | ✅ | `--dump-music=<folder>`, `StringPieces.as_numbers()` |
| 3 | Script that plays the notes with the recorded instruments and writes the Ogg file (MU-12, MU-14, MU-16) | ⚠️ | `tools/render-music.sh`, about 20 seconds; `meadow.ogg` 72.0 s, 1.2 MB; all checks by numbers pass; **nobody has listened to it yet** |
| 4 | The game plays the file of a piece if there is one (MU-15) | ✅ | seen in the running game: the meadow plays the sound file; no silence at the first start any more |
| 5 | License notes in the repository (LI-01) | ✅ | `docs/licenses.md`, `THIRD-PARTY-LICENSES.txt` (written by `tools/write-licenses.sh`), `tools/build-windows.sh` puts it next to the EXE |
| 7 | Menu entry "Lizenzen" with the license texts in the game (LI-02) | ✅ | "Einstellungen" → "Lizenzen"; checked with tests and a screenshot; the scrolling was not tried with a controller in hand |
| 6 | Tests, documentation, EXE | ✅ | 8 new tests (226 in total); README, test coverage; EXE rebuilt |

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

- `docs/licenses.md`: engine, instrument collection, tools; for each one source, license, what it
  demands and how it is met; rules for adding components.
- `THIRD-PARTY-LICENSES.txt` in the root of the repository: the texts that have to go with every copy
  of the game. `tools/write-licenses.sh` asks the engine for its own license, the components built
  into it and their license texts (`tools/dump_licenses.gd`) and adds the credit for the recordings.
- `tools/build-windows.sh` builds the EXE and puts the file next to it.

## 7. Licenses in the game

- `Licenses` (script `core/licenses.gd`): builds the text from the engine's own list of components and
  license texts and the credit for the recordings; with English headings for the file, with German
  headings for the game. `--dump-licenses=<file>` writes the file (used by `tools/write-licenses.sh`;
  replaces `tools/dump_licenses.gd`).
- `MainMenu`: entry "Lizenzen" in the settings; page "licenses" with a large panel that shows the text
  and scrolls with up/down. Back leads to the settings.

## 6. Tests and documentation

- Tests: file is preferred, repeats, has the length of the piece, fallback without a file, notes file.
- README, test coverage and this plan are kept up to date.

## Result of the first rendering

Report of `tools/render-music.sh` for the meadow piece:

| | |
|---|---|
| Notes | 195 notes of 47 different pitches in 72.0 s |
| Who plays | bass: contrabass (root) and cellos · chords: violas, with cellos on the two lowest and violins on the two highest notes, the top note once more an octave higher · melody: violins, violas an octave below |
| Pitch | every rendered note measured: largest error 10 cents (all others at most 4); no recording repitched by more than 2 semitones |
| Level | average -17 dB, peak -2 dB; the quietest and the loudest two seconds are 3 dB apart |
| Low to high | most of the sound between 160 and 1300 Hz; little above 5 kHz (soft bowing) |
| Repeat | the step at the seam is smaller than steps elsewhere; no clicks found |
| Width | left and right differ clearly (likeness 0.28) |

Two things the measuring found: the file names of the collection count octaves differently from the
game (the string sections are named one octave lower than they sound), and the recordings differ in
loudness by about 20 dB. The script therefore measures pitch and loudness of every recording and does
not trust the names.

## Open items

- **Listening:** the piece has to be judged by ear. What can be set at the top of
  `tools/music/render.py` without touching the notes: level of every section, fading in and out,
  length and level of the hall. The notes themselves are in `StringPieces`.
- **Balance is a guess:** the levels of the sections were set by numbers (share of the sound energy),
  not by ear. Bass too strong or melody too weak are the most likely complaints.
- **Only the soft recordings are used** (the softest of the two or three dynamic layers), and only
  sustained notes with vibrato. The collection also has plucked, short and tremolo notes, a solo
  violin and a harp (already downloaded) for later pieces.
- **Other pieces:** the 8-bit pieces are unchanged. For a piece with other instruments (woodwinds,
  brass, percussion) the script needs the folders of those instruments and a way to write such
  pieces as notes.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-04 | Plan created |
| 2026-12-04 | Tools, script, sound file, game and license notes built |
| 2026-12-04 | Deviation: the license notes are `docs/licenses.md` and a generated `THIRD-PARTY-LICENSES.txt` instead of one `THIRD-PARTY-NOTICES.md`, because the engine can list its own components and texts exactly |
| 2026-12-04 | Addition: `tools/build-windows.sh`, so that the license file always lies next to the EXE |
| 2026-12-04 | LI-02 added and built: the game shows the licenses under "Einstellungen" → "Lizenzen". The text is built by `Licenses` in the game; `tools/dump_licenses.gd` is gone, the file is written with `--dump-licenses` |
| 2026-12-04 | In passing: the explanation of the setting "Musik" no longer speaks of 8-bit music on the meadow |
