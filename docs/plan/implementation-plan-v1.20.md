# DragonCheck – Implementation Plan Version 1.20

Basis: [Requirements Version 1.20](../requirements/requirements-v1.20.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | The larger castle and the new lap (BG-01 to BG-03) | 🔄 | |
| 2 | Building blocks for moving life (LF-05, LF-06) | ⬜ | |
| 3 | Life in all eight worlds (LF-01 to LF-04) | ⬜ | |
| 4 | Tests, pictures, measurement, documentation, EXE | ⬜ | |

## 1. Castle and lap

- `medieval_world.gd`: castle 192 m square (`WALL` = 96 m from the middle), wall towers at the
  corners and in the middle of the west, north and east wall, the Drachentor in the south wall
  (opening 56 m wide, bridge above 50 m), keep in the middle as before, great hall and chapel in
  the southern corners, sheds along the north wall. The flat top of the hill reaches 150 m.
- Obstacles piece by piece (walls, towers, gate bridge, keep, big tower, hall, chapel) instead of
  one box over the whole castle, so that the courtyard can be flown.
- `tracks.gd`: the lap as free points (`points`), 1462 m: gate → courtyard low (80 m) → climbing
  around the keep → high pass (135 m) → out over the north wall → outside along the west wall →
  turn over the village → gate. Where the lap passes a place twice, the passes lie more than 44 m
  apart (the rule of `test_tracks`).

## 2. Building blocks

- `Life` (`scripts/worlds/life.gd`): collects moving things and builds one group of copies
  (MultiMesh) per kind and way of moving. Two ways of moving, both computed in the vertex shader:
  - `lane(kind, from, to, count, speed, options)`: travelling along a straight lane and beginning
    again at its start (`shaders/mover.gdshader`); the things shrink to nothing at both ends so
    that none pops in or out. Walkers bob.
  - `circle(kind, centre, radius, count, speed, options)`: circling a centre, leaning into the
    turn, wings beating if the kind has wings (`shaders/circler.gdshader`).
- `Life.position_of(index, time)` computes in script where a thing is, with the formula of the
  shader – for the tests.
- Shapes (`Life.mesh(kind)`): person, guard, cart, rider, sheep, car, bus, boat, hover car,
  transport, drone, bird, bat, pterosaur, unicorn, airship, fighter, shuttle, droid, sleigh.
  The copies are tinted per piece; parts marked as lamps glow.
- No shadows, no obstacles. Test helper `--no-life` leaves the life out (to measure its cost).

## 3. The worlds

A function `_life()` per world, called at the end of `build()`; what moves where is listed in the
requirements.

## 4. Tests and documentation

- `test_life.gd`: every track has life; the kinds fit the theme; things stay on their lanes and
  circles; nothing of it is an obstacle; `--no-life`.
- `test_new_tracks.gd` / `test_worlds.gd`: the castle lap passes the gate, the courtyard and the
  walls closely; the general track tests cover flyability.
- Pictures of the castle lap and of the life; frame rate with and without life.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
