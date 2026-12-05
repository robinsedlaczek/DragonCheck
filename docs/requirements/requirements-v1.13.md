# DragonCheck – Requirements Version 1.13

As of: 2026-12-05 · Status: implemented; checked with tests and a screenshot – the fading in and out was not watched by anyone yet

Basis: versions [1](requirements.md) to [1.12](requirements-v1.12.md).
Implementation: [Implementation plan Version 1.13](../plan/implementation-plan-v1.13.md).
Tests: [Test coverage](../tests/test-coverage.md).

With the photographed surfaces of version 1.12 a track takes about three seconds to load instead of
one. Until now the last picture simply stood still during that time.

## 1. Loading screens

| ID | Requirement | Priority |
|----|-------------|-----------|
| LS-01 | Wherever loading can take longer, a loading screen is shown instead of a picture standing still. | Must |
| LS-02 | The loading screen says what is being loaded and fits the look of the game. | Should |
| LS-03 | Nothing can be triggered twice while loading (no second start by an impatient key). | Must |

## 2. Assumptions

These points were open and are settled as follows:

1. **Where:** before every race (from the meadow, "Nochmal" in the pause menu, the next race after a
   result) and when returning from a race to the dragon meadow. These are the two places where a
   world is built.
2. **At the start of the game** the splash screen is the wait. The meadow takes about one and a
   half seconds to build after the splash screen is confirmed; during that time its line
   "Drücke eine Taste" reads "Lädt …". Then it cross-fades into the meadow as before (SP-04).
3. **Picture:** the night blue of the splash screen, a slim ring in the color of the track, above it
   the kind of the track in small letters, its name in gold, below it "Lädt …". For the meadow:
   "Drachenwiese".
4. **It stands still:** a world is built in one go, the game cannot draw during that time. So the
   screen is a calm still picture without anything that would visibly freeze. It fades in quickly
   before loading starts and fades out when the new scene has drawn its first pictures (these are the
   ones that stutter).
5. **Not in VR** (a picture fixed in front of the eyes that stops following the head is unpleasant)
   and not in automatic runs (tests, benchmark), which must change scenes at once.
6. **Test helper:** `--loading[=<track id>]` shows the loading screen standing still for screenshots.
