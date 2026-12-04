# DragonCheck – Requirements Version 1.9

As of: 2026-12-04 · Status: implemented as drafts – **nobody has listened to the pieces yet**; they are to be judged by ear and refined

Basis: versions [1](requirements.md) to [1.8](requirements-v1.8.md).
Implementation: [Implementation plan Version 1.9](../plan/implementation-plan-v1.9.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. All music composed for the game and played by recorded instruments

| ID | Requirement | Priority |
|----|-------------|-----------|
| MU-20 | All music of the game is replaced by music composed for it, made in the same way as the music of the dragon meadow: written as notes, played by recorded instruments, stored as sound files. | Must |
| MU-21 | Every track gets a piece of its own that fits its theme. | Must |
| MU-22 | The pieces are expressive and spherical. | Must |
| MU-23 | A piece is recognizable for the world one flies in. | Must |
| MU-24 | This version delivers a draft of every piece, to be judged by ear and refined afterwards. | Must |

## 2. Licenses

| ID | Requirement | Priority |
|----|-------------|-----------|
| LI-03 | If further libraries are downloaded, the license notes (overview, license text in the game and in the file) are updated. | Must |

## 3. Assumptions

These points were open and are settled as follows:

1. **Which pieces:** one for each of the eight tracks and one for the victory ceremony. The piece of
   the meadow from version 1.8 stays. The 8-bit pieces stay in the game only as the fallback for a
   piece without a sound file (and as the spare piece for a future track without a piece).
2. **Instruments:** no further library is needed. The pieces use more instruments of the VSCO-2
   Community Edition (CC0), which is already credited: woodwinds, brass, harp, mallets and percussion
   besides the strings; sustained, short and plucked notes.
3. **What makes a world recognizable:**

   | Track | Idea |
   |-------|------|
   | Burg Drachenfels | a dance in an old church mode: flute and oboe over harp, drone and hand drums |
   | Neonstadt Orbit 7 | a pulsing pattern of marimba and plucked strings, shimmering high strings, flute and glockenspiel (the collection has no synthesizers; the future is told by the pattern and the bright bars) |
   | Berlin | a cheerful brass band: tuba, horns, clarinet and trumpet, snare drum |
   | Silvesternacht | a festive waltz with bells, glockenspiel and harp |
   | Vulkaninsel Feuerschlund | dark and heavy: low brass (horns and trombones carry the tune), hammering low strings, big drum, gong and anvil |
   | Wolkenreich | floating: harp waves, flute, high strings, hardly any drums |
   | Todesstern | a threatening march in a minor key: snare drum, low brass, trumpets – a tune of its own that quotes no film music |
   | Taubenstadt | playful: plucked strings, xylophone, clarinet and bassoon |
   | Victory ceremony | a fanfare of trumpets and horns with drums and cymbals |

4. **Spherical:** every piece lies in a large hall and has a soft layer of sustained strings, also the
   lively ones.
5. **Length:** a draft is 16 to 36 seconds long and repeats; a race hears it two to four times.
   Longer forms can follow once the direction is approved.
6. **Notation:** the notes of all pieces are in the game (`scripts/audio`), in a notation extended
   for several instruments, rhythm patterns and percussion.
7. **Checking:** as in version 1.8 the pieces are checked by numbers only (pitch, level, repeat).
   Nobody has listened to them before delivery; whether they are beautiful and fitting is judged by ear.
