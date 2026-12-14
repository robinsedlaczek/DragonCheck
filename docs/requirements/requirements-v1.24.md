# DragonCheck – Requirements Version 1.24

As of: 2026-12-14 · Status: implemented (looks in motion and the cost of many fires still to be judged in a playtest)

Basis: versions [1](requirements.md) to [1.23](requirements-v1.23.md).
Implementation: [Implementation plan Version 1.24](../plan/implementation-plan-v1.24.md).
Tests: [Test coverage](../tests/test-coverage.md).

Free flight after the first trial: without rings, with objects and hits that are easier to see,
and with a breath that leaves its mark on the world.

## 1. Free flight without rings

| ID | Requirement | Priority |
|----|-------------|-----------|
| FR-01 | In free flight the rings play no role: flying through one gives no points. | Must |
| FR-02 | The rings are not shown in free flight. | Should |

## 2. Easier to see

| ID | Requirement | Priority |
|----|-------------|-----------|
| FS-01 | The objects that give points are easy to recognise as such from a distance. | Must |
| FS-02 | Collecting points is easy to see: at the place where points are won, the player sees that and how many. | Must |
| FS-03 | Shooting an object down is easy to see: the object turns into something else that falls, as the pigeons of Taubenstadt turn into a roast chicken (fire) or a frozen pack (ice). | Must |
| FS-04 | What an object turns into fits the theme of its world, in every world. | Must |

## 3. The breath leaves its mark

| ID | Requirement | Priority |
|----|-------------|-----------|
| FB-01 | In free flight, things of the world such as trees and houses that get into a stream of fire start to burn. | Must |
| FB-02 | Things that get into a stream of ice are iced over. | Must |

## 4. Assumptions

The wish was dictated; open points are settled as follows:

1. **"Verweist":** read as "vereist" (iced over).
2. **Rings:** they are hidden and count for nothing. Treats stay (3 points and the turbo), so
   do the series of hits. The glowing dots along the track stay too: they show where the track
   – and with it the middle of the territory – lies.
3. **Recognising the objects (FS-01):** every flying object carries a pulsing ring of light that
   always faces the player – white for the common kind, gold for the rare one – and the objects
   are about a third larger than before.
4. **Seeing the points (FS-02):** where points are won, the number rises into the air as glowing
   writing ("+10", "+30 ×2") and sparks fly; this also happens at a treat.
5. **What the objects turn into (FS-03, FS-04)** – fire / ice:

   | Object | Fire | Ice |
   |--------|------|-----|
   | Papierdrache | burning scraps of paper | a kite frozen stiff in a block of ice |
   | Goldener Wetterhahn | Brathähnchen (roast chicken) | Tiefkühlhähnchen (frozen pack) |
   | Lieferdrohne, Spähsonde, Kommandosonde, Satellit | burning scrap that trails smoke | the machine in a block of ice |
   | Leuchtkugel | a shower of sparks | a ball of ice |
   | Luftballon, Regenbogenballon | bursts into confetti | Eis in der Waffel (an ice-cream cone) |
   | Goldener Berliner | a charred doughnut | Eis in der Waffel (an ice-cream cone) |
   | Rakete, Goldrakete | goes off as fireworks | a dud in a block of ice |
   | Lavabrocken | bursts into glowing sparks | a cold black stone |
   | Feuervogel | a golden egg (the phoenix starts anew) | a bird of ice |
   | Brieftaube, Goldtaube | Brathähnchen | Tiefkühlhähnchen |
   | Schneeball | melts into drops of water | Schneemann (a snowman) |
   | Eiskristall | melts into drops of water | a large snowflake |
   | Komet | Sternschnuppe (a shooting star) | a lump of ice |

   An object a dragon merely flies into bursts in sparks without turning into anything.
6. **Burning and icing (FB-01, FB-02):** it applies to the trees and other scattered things of
   a world and to its buildings and rocks (everything a dragon cannot fly through). A tree
   burns or is iced as a whole; on a building the place the stream hits burns or ices. It only
   shows and sounds – it gives no points and harms nobody. After about 20 seconds the fire goes
   out and the ice melts, so that the world does not fill up; fire on something iced melts it
   and ice on something burning puts it out. Only in free flight, as asked; in races the breath
   stays what it was.
7. **Limit:** at most 40 fires and patches of ice at a time (the oldest go first), so the
   frame rate holds.
