# DragonCheck – Implementation Plan Version 1.20

Basis: [Requirements Version 1.20](../requirements/requirements-v1.20.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | The larger castle and the new lap (BG-01 to BG-03) | ⚠️ | Flown by the computer dragons on every difficulty without a missed ring; not yet flown by hand. `docs/images/castle-lap-overview.png`, `castle-drachentor.png` |
| 2 | Building blocks for moving life (LF-05, LF-06) | ✅ | `Life`, `mover.gdshader`, `circler.gdshader`; cost measured, see below |
| 3 | Life in all eight worlds (LF-01 to LF-04) | ⚠️ | Seen in still pictures (`docs/images/life-*.png`); the movement itself was only computed and tested, not watched |
| 4 | Tests, pictures, measurement, documentation, EXE | ✅ | `test_life` (13 tests) |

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
- Also in `test_life.gd`: the castle lap passes the gate, the courtyard and the walls closely and
  the castle can be flown through; `test_tracks` and `test_worlds` cover flyability as for every track.
- Pictures of the castle lap and of the life; frame rate with and without life.

## How much lives where

| Track | Things | Groups (draw calls) | Kinds |
|---|---:|---:|---|
| Burg Drachenfels | 281 | 6 | guard, person, cart, rider, sheep, bird |
| Neonstadt Orbit 7 | 664 | 3 | hovercar, transport, drone |
| Berlin | 519 | 5 | car, bus, person, boat, bird |
| Silvesternacht | 157 | 5 | lantern, sleigh, car, bird, bat |
| Vulkaninsel | 147 | 4 | pterosaur, phoenix, bird, sailboat |
| Wolkenreich | 158 | 3 | unicorn, bird, airship |
| Todesstern | 468 | 4 | fighter, shuttle, droid |
| Taubenstadt | 940 | 3 | car, person, bus (besides the pigeons) |

## Measured (2026-12-06, level "Hoch", 3840 × 1080, fixed picture size, hot machine)

Runs of 7 s after 5 s of settling, with and without life in turns (`--bench=<scene> --gfx=high
--auto-scale=off`, the second run with `--no-life`). Average frames per second of two rounds:

| Scene | with life | without (`--no-life`) |
|---|---:|---:|
| Burg Drachenfels, single | 31.6 / 30.7 | 32.6 / 30.4 |
| Neonstadt, single | 41.5 / 39.5 | 40.6 / 40.3 |
| Taubenstadt, single | 49.0 / 41.6 | 48.5 / 42.3 |

The difference lies within what two runs of the same kind differ by (the machine was hot again, the
rounds differ more than the pairs). The life costs no frame rate that can be measured here. The
larger castle is as fast as the old one (33.7 fps in the same kind of run for version 1.19).

## What had to change besides

- Older flight tests (`test_race`, `test_rings`) let a dragon fly straight ahead from the start of
  Burg Drachenfels for seconds. There the castle stands now, so they use Silvesternacht or Berlin.
- The tests found mistakes of the first draft, fixed before the commit: flying cars and transports
  that drove through towers (lanes too far from the middle of the street), cars of Taubenstadt on
  the wrong grid lines (through the blocks), riders and sheep beyond the flat hilltop (floating),
  droids beside their lane on the curved surface of the Todesstern (floating up to 1.6 m).

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Implemented, tested, measured |
