# DragonCheck – Requirements Version 1.8

As of: 2026-12-04 · Status: implemented; checked with tests and by numbers, **the music has not been listened to by anyone yet**

Basis: versions [1](requirements.md) to [1.7](requirements-v1.7.md).
Implementation: [Implementation plan Version 1.8](../plan/implementation-plan-v1.8.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Music played by recorded instruments

| ID | Requirement | Priority |
|----|-------------|-----------|
| MU-12 | The music is still written as notes, but it is played by recorded instruments from a free instrument collection instead of by computed tones. | Must |
| MU-13 | The instrument collection is the VSCO-2 Community Edition. | Must |
| MU-14 | The finished pieces are Ogg Vorbis files in the project. They are produced by a script in the repository, so that a piece can be changed and produced again at any time. | Must |
| MU-15 | The game plays the file of a piece if there is one; without a file it plays the computed piece as before. | Must |
| MU-16 | A piece repeats without an audible break. | Must |

## 2. Licenses

| ID | Requirement | Priority |
|----|-------------|-----------|
| LI-01 | The repository records for every component from others that the game uses or contains (engine, instrument collection, tools) where it comes from, under which license it stands and what that license demands. | Must |
| LI-02 | The game itself shows the licenses of the components from others: a menu entry "Lizenzen" opens a page with the credit for the recorded instruments, the license of the engine and the licenses of everything built into it. (Added on 2026-12-04.) | Must |

## 3. Assumptions

These points were open and are settled as follows:

1. **Which pieces:** first the piece for strings on the dragon meadow. The 8-bit pieces of the races and
   of the victory ceremony stay as they are; the mechanism (MU-15) works for every piece, so they can
   follow later one by one.
2. **Which instruments:** the string sections of the collection (violins, violas, cellos) and the
   contrabass, all played sustained with vibrato. Low strings play the bass notes, middle strings the
   chords, violins the melody.
3. **Where the collection lives:** it is downloaded once into the folder `external/` of the working copy
   and is not part of the repository (it is large, and only the finished music is needed to play).
   Only the folders with the string instruments are downloaded.
4. **Tools:** Python with the packages NumPy, SciPy and soundfile in an environment of its own inside
   the working copy (`tools/music/.venv`, not part of the repository). Nothing is installed system-wide.
5. **Sound:** 44.1 kHz stereo, with the hall of a large room added by the script. The samples are
   repitched by at most a few semitones.
6. **Size:** about 1 to 1.5 MB per minute of music; repository and EXE grow by that much.
7. **Checking:** the author of the script cannot listen. The script therefore checks by numbers that
   every sample has the pitch its use assumes, that the rendered notes are the written ones, that
   nothing is clipped and that the end runs into the beginning. Whether the piece is beautiful can only
   be judged by ear.
8. **Version 1.7:** the computed string sound (`StringSynth`) stays in the game as the fallback of MU-15.
9. **License notice in the game (LI-02):** the entry "Lizenzen" is in the settings, so that the main
   menu stays short. The page shows the same text as the file `THIRD-PARTY-LICENSES.txt`, with German
   headings; the license texts themselves stay in their original English. The text is long (about
   2300 lines) and is scrolled with the stick or the arrow keys; holding the direction scrolls faster.
   The file still goes with the EXE.
