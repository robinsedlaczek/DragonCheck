# DragonCheck – Requirements Version 1.17

As of: 2026-12-06 · Status: implemented; checked with tests and a still picture – nobody has seen the pigeons fall in a race yet

Basis: versions [1](requirements.md) to [1.16](requirements-v1.16.md).
Implementation: [Implementation plan Version 1.17](../plan/implementation-plan-v1.17.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Pigeons in the breath of a dragon

| ID | Requirement | Priority |
|----|-------------|-----------|
| PG-10 | In Taubenstadt the breath of a dragon hits the pigeons that fly in it. | Must |
| PG-11 | A pigeon hit by fire falls to the ground as a roast chicken. | Must |
| PG-12 | A pigeon hit by ice falls to the ground as a frozen pack of poultry from the freezer shelf. | Must |

## 2. Assumptions

The wish was dictated; these points were open and are settled as follows:

1. **"In der Hauptstadt"** is read as "in Taubenstadt", **"die Drachen zur Verfügung fallen"** as
   "als Brathähnchen zu Boden fallen" and **"Iglo-Baumfleischpackung"** as a frozen pack of poultry
   as sold under that brand (speech recognition).
2. **No brand:** the pack shows no real brand name or logo. It is a pale blue frosted box with the
   words "TAUBE tiefgekühlt".
3. **Which pigeons:** the flying ones of the flocks, inside the stream of the breath (the same cone
   that slows down another dragon). The pigeons sitting on the square are out of reach and stay.
4. **What happens:** the pigeon disappears from its flock; in its place a roast chicken (golden
   brown, two drumsticks) or the frozen box tumbles down, a good deal larger than a pigeon so that
   it can be seen from a dragon, and disappears when it reaches the ground. A short hint appears
   for the player whose dragon breathed ("Brathähnchen!" / "Tiefkühltaube!").
5. **Every dragon:** the computer's dragon roasts or freezes pigeons too. The pigeons are back at
   the next race.
6. **Only fun:** it changes nothing about the race – no points, no slowing down. A flock that lost
   pigeons still coos and still drops its droppings.
