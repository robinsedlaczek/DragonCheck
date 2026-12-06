# DragonCheck – Requirements Version 1.20

As of: 2026-12-06 · Status: implemented; checked with tests, still pictures and a measurement – nobody has flown the new lap by hand or watched the life move yet

Basis: versions [1](requirements.md) to [1.19](requirements-v1.19.md).
Implementation: [Implementation plan Version 1.20](../plan/implementation-plan-v1.20.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Burg Drachenfels: the castle is the track

| ID | Requirement | Priority |
|----|-------------|-----------|
| BG-01 | The track of Burg Drachenfels leads close to the castle the whole lap: through the courtyard, past the towers and around the outside of the walls. | Must |
| BG-02 | The castle is large enough to fly through: a courtyard the dragons fit into, and a gate they can fly through. | Must |
| BG-03 | The track stays a fair race: same race duration as the other tracks, flyable for the computer dragons on every difficulty, no ring stuck in a wall. | Must |

## 2. Life on all tracks

| ID | Requirement | Priority |
|----|-------------|-----------|
| LF-01 | Every track has background objects that move and fit its theme. | Must |
| LF-02 | In the cities vehicles drive on the streets and people walk about. | Must |
| LF-03 | In Neonstadt flying cars travel on traffic lanes in the air. | Must |
| LF-04 | In airy heights there are birds, winged unicorns and the like. | Must |
| LF-05 | The life is scenery: it does not block, slow down or score anything in a race. | Must |
| LF-06 | The life costs hardly any frame rate. | Must |

## 3. Assumptions

Robin's wish left the details open ("Denk dir gerne entsprechend etwas aus"). They are settled as
follows:

1. **The castle grows.** The old castle had a courtyard 20 m wide; the dragons need a tube of 38 m.
   The new castle is 192 m square with a wide courtyard around the keep, towers at the corners and
   in the middle of three walls, and in the south wall the **Drachentor** – a gate between two
   tall towers, large enough for a dragon and a ring. The castle hill gets a larger flat top.
2. **The lap:** through the Drachentor into the courtyard, low around the keep (west, north), then
   climbing around it once more (east, south, west) up to the height of the big tower, out over the
   north wall, down around the north-west tower, along the outside of the west wall, around the
   south-west tower, in a wide turn over the roofs of the village and back to the gate. Three laps
   as before. The floating rocks move closer to the castle.
3. **What moves, per track** (all of it scenery):
   - Burg Drachenfels: guards on the wall walks, people, carts and riders in the courtyard and on
     the way to the village, villagers, sheep on the slope, ravens around the towers, swallows.
   - Neonstadt Orbit 7: flying cars and transports on traffic lanes in the air (several levels),
     drones around the towers.
   - Berlin: cars and yellow buses on the avenue and the cross streets, people on Pariser Platz and
     Unter den Linden, excursion boats on the Spree, birds over the Tiergarten.
   - Silvesternacht: villagers with lanterns, cars with headlights on the country road, a horse
     sleigh, owls and bats.
   - Vulkaninsel: pterosaurs around the crater, fire birds over the lava, gulls and boats at the coast.
   - Wolkenreich: winged unicorns, flocks of white birds, small airships.
   - Todesstern: fighter squadrons, shuttles on lanes, service droids on the surface.
   - Taubenstadt: cars, buses and people in the streets and on the market square (besides the pigeons).
4. **No effect on the race (LF-05):** nothing of it is an obstacle; a dragon flies through it. Only
   the pigeons of Taubenstadt keep what they already do.
5. **Cheap (LF-06):** all moving things of a world are drawn as few groups of copies whose movement
   is computed on the graphics card, as the pigeons are. They cast no shadows.
6. **No real brands:** vehicles carry no brand names or logos; the fighters of the Todesstern are
   generic shapes.
