# DragonCheck – Implementation Plan Version 1.5

Basis: [Requirements Version 1.5](../requirements/requirements-v1.5.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | 8-bit sound generator (MU-01) | ⬜ | |
| 2 | Title music and one piece per track (MU-02 to MU-05) | ⬜ | |
| 3 | Music in the game: when which piece plays, fading, setting (MU-04, MU-06) | ⬜ | |
| 4 | Result banner at the right edge (U-10 to U-15) | ⬜ | |
| 5 | Tests, documentation, EXE | ⬜ | |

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

## Change log

| Date | Change |
|-------|----------|
| 2026-12-01 | Plan created |
