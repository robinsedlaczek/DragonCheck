# DragonCheck – Requirements Version 1.18

As of: 2026-12-06 · Status: implemented; measured and checked with tests and pictures – the adapting picture size followed in version 1.19; "Hoch" stays the default

Basis: versions [1](requirements.md) to [1.17](requirements-v1.17.md).
Implementation: [Implementation plan Version 1.18](../plan/implementation-plan-v1.18.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. The picture stutters

Robin asked whether there is a reason why the graphics now seem too jerky. This was measured
(see the plan); one of the reasons is a mistake of version 1.11 and is corrected here.

| ID | Requirement | Priority |
|----|-------------|-----------|
| PF-10 | The graphics level "Standard" costs exactly what the graphics cost before the levels existed (before version 1.11). | Must |

## 2. Wolkenreich

| ID | Requirement | Priority |
|----|-------------|-----------|
| CL-01 | Wolkenreich has more contrast than before. | Must |
| CL-02 | Wolkenreich is less hazy than before: islands, castle and rings in the distance stand out clearly. | Must |

## 3. Assumptions

1. **"Wolkenstadt"** is the track Wolkenreich.
2. **Still a world of clouds:** it stays bright, friendly and pastel – a clear day above the clouds
   instead of a milky one. The sea of clouds stays white; it gets clearer shadows in its valleys.
3. **How:** much less fog and no haze in the air, a deeper blue sky above a horizon that is less
   pink-white, a stronger sun with less light from all sides (so that shadows are darker), less glow
   around bright things.
4. **Not decided here:** whether the default level "Hoch" should stay the default, and whether the
   game should lower the size of its picture by itself when the frame rate drops. Robin asked to
   discuss performance work first.
