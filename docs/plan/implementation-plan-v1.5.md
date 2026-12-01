# DragonCheck – Implementation Plan Version 1.5

Basis: [Requirements Version 1.5](../requirements/requirements-v1.5.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | 8-bit sound generator (MU-01) | ✅ | renders a piece in under a second; 8-bit, 22 kHz, mono |
| 2 | Title music and one piece per track (MU-02 to MU-05) | ⚠️ | ten pieces written and checked for correct notation and key; **nobody has listened to them yet** – whether they are catchy and fit the tracks is open |
| 3 | Music in the game: when which piece plays, fading, setting (MU-04, MU-06) | ✅ | title music on the meadow, piece of the track from the start signal, victory tune at the end; "Musik" in the settings |
| 4 | Result banner at the right edge (U-10 to U-15) | ✅ | screenshots after an AI race, a two-player race in "Schwer" and training |
| 5 | Tests, documentation, EXE | ✅ | 18 new tests (176 in total); README and test coverage updated; EXE rebuilt |

## 1. Sound generator

- `ChipSynth` (script `audio/chip_synth.gd`): renders a piece into 8-bit sound (22 kHz, mono).
  Voices: two square waves with selectable pulse width and volume envelope, a triangle wave in coarse
  steps, noise for drums.
- A piece is described as data (`ChipSong`): tempo, key, chord per bar, melody per bar in a short
  notation (`E5:2 G5:2 A5:4` = note and length in sixteenths), and a style (bass rhythm, arpeggio
  pattern, drum pattern, pulse widths). Bass, arpeggios and drums are derived from chords and style;
  the melodies are written by hand.
- Rendering takes a moment, so it runs in a background thread; the result is kept in memory.

## 2. The pieces

- `ChipSongs` (script `audio/chip_songs.gd`): title music, eight race pieces, victory tune.
- Tests check the notation of every piece: every bar is complete, all notes are playable, and the melody
  fits the key and the chords.

## 3. Music in the game

- Autoload `Music`: `play(id)` fades from the running piece to the new one; pieces that are not rendered
  yet start as soon as they are ready. `Music.wanted` says which piece should be playing (also in test
  runs without sound).
- `Game.show_meadow()` → title music; start signal of a race → piece of the track; victory ceremony and
  result → victory tune.
- Settings menu: "Musik" on/off, saved in the save file.

## 4. Result banner

- `ResultBanner` (script `ui/result_banner.gd`) replaces the centred card for the result: anchored to
  the right edge over the full height, no darkening of the picture.
- Background drawn by the shader `banner` (canvas item): dark leather with scales, jagged left edge,
  gold line.
- Rows built from data (place, name, time, color of the dragon, best lap, bounces and missed rings).
- The victory ceremony keeps the podium in the free part of the picture.

## 5. Tests and documentation

- New test files `test_music.gd` and `test_result_banner.gd`; README and test coverage updated.

## Open items

- **Listening:** the music was written as notes and checked by the tests, but it has not been heard by
  anyone. Volume, tempo and the character of the pieces may need adjusting after the first listen.
- **Pause:** the music keeps playing in the pause menu.
- **Benchmark:** the benchmark run is silent, so the music is not part of the measurement.
- **VR:** the result banner is untested in VR.

## Mistake during the work

A trial run with the test option `--ceremony` in training wrote an invented time (1:20.00) into the real
save file as the best time for Burg Drachenfels. The entry was removed again. If there was a real best
time for this track before, it is lost (on 2026-11-28 there was none). To prevent this from happening
again, the times of `--ceremony` are never saved, and screenshot and benchmark runs no longer write to
the save file at all.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-01 | Plan created |
| 2026-12-01 | Sound generator, pieces and music in the game built |
| 2026-12-01 | Result banner built; the ceremony camera keeps the podium in the free part of the picture |
| 2026-12-01 | Save file protected in trial runs (see "Mistake during the work") |
