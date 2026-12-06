# DragonCheck – Requirements Version 1.19

As of: 2026-12-06 · Status: implemented; checked with tests and measured – how soft the smaller picture looks was not judged by eye yet

Basis: versions [1](requirements.md) to [1.18](requirements-v1.18.md); the open point of
[version 1.18](requirements-v1.18.md) ("the game lowers the size of its picture by itself"), which
Robin decided on 2026-12-06: "Ja, einbauen".
Implementation: [Implementation plan Version 1.19](../plan/implementation-plan-v1.19.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. The picture stays smooth

| ID | Requirement | Priority |
|----|-------------|-----------|
| PF-11 | When the frame rate drops below about 55 frames per second, the game works out a smaller 3D picture and enlarges it for the screen, until the picture is smooth again. | Must |
| PF-12 | When there is room again, the picture grows back, up to full size. | Must |
| PF-13 | The size changes calmly: no flickering to and fro, and a short hitch (loading, a single long frame) changes nothing. | Must |
| PF-14 | It can be switched off in the settings. | Should |

## 2. Assumptions

1. **Target:** 60 frames per second, as in the performance concept. Smaller is chosen below 54,
   larger is tried from 57 on.
2. **Limits:** the picture is never worked out smaller than half the width and height of what the
   graphics level would work out. Menus, HUD and texts are always drawn in full size – only the 3D
   picture gets softer.
3. **With V-Sync** the game cannot see how much room there is above 60. So it tries a slightly
   larger picture after a few smooth seconds; if that was too much, it goes back and waits longer
   before trying again (up to 40 seconds).
4. **Where it does not apply:** in VR, in benchmark and screenshot runs (they must measure and show
   a fixed picture) and in test runs without a screen.
5. **Setting:** a row "Flüssiges Bild" (an / aus) in the settings, on by default, kept in the save
   file. "Hoch" stays the default graphics level.
6. **Split screen:** both halves share one size.
