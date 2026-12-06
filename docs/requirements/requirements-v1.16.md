# DragonCheck – Requirements Version 1.16

As of: 2026-12-06 · Status: implemented; checked with tests and a screenshot – nobody has watched the cloud drift or heard the thunder yet

Basis: versions [1](requirements.md) to [1.15](requirements-v1.15.md).
Implementation: [Implementation plan Version 1.16](../plan/implementation-plan-v1.16.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Victory ceremony for a player alone

| ID | Requirement | Priority |
|----|-------------|-----------|
| CE-10 | The victory ceremony also follows a race a player flies alone. | Must |

## 2. A thundercloud washes the dragons

| ID | Requirement | Priority |
|----|-------------|-----------|
| CE-11 | After a race in Taubenstadt a thundercloud appears above the dragons during the victory ceremony. | Must |
| CE-12 | It rains the dragons clean again: the dirt of the pigeons disappears while it rains. | Must |
| CE-13 | This happens in every game mode. | Must |

## 3. Assumptions

The wish was dictated; these points were open and are settled as follows:

1. **"After a race on the 100.000"** is read as "after a race in Taubenstadt" (speech recognition):
   it is the only track where dragons get dirty.
2. **"Single-player mode":** a race of one player against the computer's dragon already had a
   ceremony. What had none was the training, where a player flies alone. So the ceremony now
   follows the training as well: the dragon stands on the podium with its rider, the king salutes,
   there is no loser. With this every mode has a ceremony (one player, two players, training); VR
   still has none.
3. **The dirt comes along:** up to now the dragons of the ceremony were clean, although version 1.14
   said the dirt stays for the ceremony. Now they arrive as dirty as they finished the race.
4. **The cloud:** a dark cloud drifts in above podium and loser right at the beginning, it rains for
   about four seconds, lightning flashes a few times with thunder, then the cloud drifts on and the
   fireworks have the sky again. The dirt fades while it rains; the dragons are clean before the
   result appears. The cloud comes after every race in Taubenstadt, also when no dragon was hit.
5. **Nothing else changes:** the winner still cheers in the rain, the result appears after seven
   seconds as before, the ceremony can be skipped as before (the rain then goes on behind the
   result).
