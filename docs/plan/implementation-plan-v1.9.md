# DragonCheck – Implementation Plan Version 1.9

Basis: [Requirements Version 1.9](../requirements/requirements-v1.9.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | More instruments of the collection: download, measure (MU-20) | ✅ | 36 instruments (held, short, plucked, bars and bells) and 20 kinds of percussion |
| 2 | Notation for several instruments, patterns and percussion (MU-20) | ✅ | `Scores` |
| 3 | Rendering script plays any instrumentation (MU-20, MU-22) | ✅ | |
| 4 | Drafts for the eight tracks and the victory ceremony (MU-21 to MU-24) | ⚠️ | nine drafts rendered and checked by numbers; **not listened to** – balance and beauty are to be judged by ear |
| 5 | The game plays the new files (MU-20) | ✅ | no change to `Music` needed |
| 6 | Licenses (LI-03) | ✅ | no new library; the credit now speaks of "instruments" instead of "string instruments" |
| 7 | Tests, documentation, EXE | ✅ | 3 new tests (229 in total); README, test coverage; EXE rebuilt |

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

| Piece | Key, metre | Length | Instruments |
|-------|-----------|--------|-------------|
| `medieval` Burg Drachenfels | D dorian, 6/8 | 27.2 s | flute, oboe (second half), harp, plucked bass, cellos and violas, hand drums, tambourine |
| `scifi` Neonstadt Orbit 7 | C# minor, 4/4 | 32.0 s | flute, glockenspiel, marimba, plucked violins and cellos, tremolo violins, violas, horn, contrabass, swelling cymbal |
| `berlin` Berlin | C major, 4/4 | 30.4 s | clarinet, trumpet (second half), tuba, horns and trombones (oom-pah), strings, big drum and snare drum |
| `silvester` Silvesternacht | A major, 3/4 | 28.8 s | violins, glockenspiel, flute (second half), harp, plucked strings, tubular bells, sleigh bells, triangle, cymbals |
| `volcano` Vulkaninsel Feuerschlund | D phrygian, 4/4 | 28.8 s | horns, trombones, trumpet (last third), tuba, short low strings, tremolo violins, big drum, gong, anvil |
| `clouds` Wolkenreich | F lydian, 4/4 | 36.0 s | flute, harp waves, glockenspiel, high violins, violas, cellos, triangle, swelling cymbal |
| `deathstar` Todesstern | C minor, 4/4 | 26.4 s | trumpet, horn, tuba, trombone, short low strings, tremolo violins, snare drum, big drum, gong, cymbal |
| `pigeons` Taubenstadt | G major, 4/4 | 28.8 s | xylophone, clarinet, plucked strings, bassoon, soft strings, triangle, tambourine |
| `victory` Siegerehrung | D major, 4/4 | 16.0 s | trumpet, violins, horns, trombones, tuba, contrabass, glockenspiel, snare drum, big drum, cymbals |

What the reports say for all nine: every held note within 20 cents of the written pitch, average level
-17 dB (as the meadow), loud moments rounded off for less than 0.1 % of the time, no step at the repeat.

## 5. Game

- Nothing new: `Music` plays `game/audio/music/<track id>.ogg` and `victory.ogg` as soon as they exist.

## 6. Licenses

- No new library; `docs/licenses.md` names the instrument groups used.

## 7. Tests and documentation

- Tests: every track and the victory ceremony have a sound file that fits the notes; notation.

## Open items

- **Listening:** nobody has heard the drafts. The balance between the instruments is set by numbers
  (share of each part in the sound) and by experience, not by ear. Expect that single parts are too
  loud or too soft and that single melodies want changing.
- **Gaps in the collection:** the horn has no recordings between C4 and D5, so horn tunes lie below
  that; two recordings (a low tuba note, one trombone note) could not be measured and are not used;
  the tuba plays F1 and G1 an octave higher.
- **Pitch of short notes:** plucked and struck notes cannot be measured as exactly as held ones. They
  are placed by the named note of the recording; the report counts those it could not confirm.
- **Neonstadt:** the collection has orchestral instruments only. If the piece should sound electronic,
  it needs a synthesizer (computed in the script, or another free collection – then with a license note).
- **Longer forms:** the drafts are 16 to 36 seconds long. Once the direction is approved they can get
  second parts, so that a race does not hear the same bars three times.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-04 | Plan created |
| 2026-12-04 | Items 1 to 7 done. The meadow piece keeps its notation and its file; `tools/render-music.sh` now takes several ids and keeps the "rendered from" notes only of the pieces it rendered |
