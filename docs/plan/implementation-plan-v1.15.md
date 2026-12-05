# DragonCheck – Implementation Plan Version 1.15

Basis: [Requirements Version 1.15](../requirements/requirements-v1.15.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Write the new piece (MW-01 to MW-04) | ⚠️ | Written; nobody has listened to it yet |
| 2 | Render it and check it by numbers | ✅ | 76.8 s, 545 notes; see the numbers below |
| 3 | Tests, documentation, EXE | ✅ | `test_music.test_meadow_piece_is_calm_cheerful_and_has_few_strings` |

## 1. The piece

- `Scores.meadow()` (id "meadow", `Scores.MEADOW`), written in the notation of the pieces of the
  tracks, so it brings its own instruments. `Scores.ids()` lists it; `StringPieces.ids()` is empty
  from now on, so `--dump-music` writes the new piece as `meadow.json`.
- Three parts of eight bars: flute over harp – horn alone, with tuba – flute and horn together,
  with trombones, glockenspiel and tubular bells. The last bar rests on the dominant and leads back
  into the first.
- Voices: "melody" (flute, horn two octaves lower, where it sounds warm), "pad" (the chord: harp pattern, quiet cellos),
  "warm" (two notes of the chord: clarinet, later trombones an octave lower), "bass" (harp,
  bassoon, later tuba), "spark" (glockenspiel), "chime" (tubular bells), "shine" (percussion).
- `Music` plays the file `audio/music/meadow.ogg` as before; nothing changes there. The old piece
  of `StringPieces` stays as what the game computes without the file.

## 2. Rendering

- `tools/render-music.sh meadow`; the report of the script is read: pitch of the notes, level of
  the parts, quietest and loudest window, seam of the repeat.

Result of the rendering (2026-12-06):

- Share of the sound: harp pattern and flute -6.8 dB each, horn -5.5 dB, clarinet -9.7 dB, bassoon
  -12.4 dB, cellos -13.2 dB (the only bowed strings), tuba -15.7 dB, trombones -16.2 dB, bells,
  glockenspiel and percussion below -26 dB.
- Pitch: largest error 11 cents. Level: average -17.1 dB, quietest and loudest two seconds -19.0 and
  -15.6 dB, so nothing sticks out. Seam of the repeat: step 0.0075 (largest step elsewhere 0.11).
- The horn plays the tune two octaves below the flute: the recordings of the horn have a gap
  between C4 and D5, and the warm middle range suits the calm tune.

## 3. Tests and documentation

- `test_music.gd`: the meadow piece has no notation errors, runs longer than a minute, stays in G
  major, is slow with long notes, has at most one quiet part of bowed strings and names harp, flute
  and horn; the sound file is as long as the written piece and was rendered from the current notes.
- README, test coverage, licenses (no new material).

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Implemented. After the first rendering the cellos were turned down (from -13 to -17 dB) and the bells and trombones up |
