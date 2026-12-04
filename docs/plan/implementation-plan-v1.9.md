# DragonCheck – Implementation Plan Version 1.9

Basis: [Requirements Version 1.9](../requirements/requirements-v1.9.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | More instruments of the collection: download, measure (MU-20) | ⬜ | |
| 2 | Notation for several instruments, patterns and percussion (MU-20) | ⬜ | |
| 3 | Rendering script plays any instrumentation (MU-20, MU-22) | ⬜ | |
| 4 | Drafts for the eight tracks and the victory ceremony (MU-21 to MU-24) | ⬜ | |
| 5 | The game plays the new files (MU-20) | ⬜ | |
| 6 | Licenses (LI-03) | ⬜ | |
| 7 | Tests, documentation, EXE | ⬜ | |

## 1. Instruments

- `tools/music/setup.sh` downloads strings, woodwinds, percussion, horn, trombone, trumpet and tuba.
- `tools/music/samples.py`: a table of instruments (sustained, short, mallets, percussion). Pitch and
  loudness of every recording are measured; the octave in a file name is never trusted.

## 2. Notation

- `Scores` (script `audio/scores.gd`): the pieces of the tracks and of the victory ceremony.
  A piece names its instruments ("parts") and has bars with voices. A voice is a row of notes
  (`F#5/0/2` = note / first beat / beats; a bare note sounds for the whole bar), a pattern over the
  notes of another voice (`@pad:0 1 2 1`), or percussion hits (`snare/2`).
- `StringPieces` keeps the meadow piece and hands out all pieces (`ids()`, `by_id()`, `as_numbers()`).

## 3. Rendering script

- `tools/music/render.py` takes the parts from the piece: instrument, voice, level, fading, place.
  Short and plucked notes ring out naturally, percussion is placed by name, sustained notes as before.
- Hall and loudness can be set per piece.

## 4. Drafts

- See the table of ideas in the requirements. Every piece gets a report by numbers.

## 5. Game

- Nothing new: `Music` plays `game/audio/music/<track id>.ogg` and `victory.ogg` as soon as they exist.

## 6. Licenses

- No new library; `docs/licenses.md` names the instrument groups used.

## 7. Tests and documentation

- Tests: every track and the victory ceremony have a sound file that fits the notes; notation.

## Open items

## Change log

| Date | Change |
|-------|----------|
| 2026-12-04 | Plan created |
