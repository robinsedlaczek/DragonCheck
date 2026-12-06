# DragonCheck – Implementation Plan Version 1.22

Basis: [Requirements Version 1.22](../requirements/requirements-v1.22.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Ice track: world, course, life (IC-01 to IC-04, IC-07) | ✅ | 2048 m x 2 laps |
| 2 | Saturn track: world, course, planet and rings (SA-01 to SA-03) | ✅ | 2216 m x 2 laps; planet and rings are painted by the sky shader |
| 3 | Flying asteroids that hit the dragons (SA-04) | ✅ | 72 rocks; about 4 hits in a race of two computer dragons |
| 4 | Sounds: recordings and computed sounds (IC-05, IC-06, SA-05) | ⚠️ | Nobody has listened to them. The bear is a grizzly (no polar bear under CC0). |
| 5 | Music of both tracks (IC-08, SA-06) | ⚠️ | Written and rendered; nobody has listened to it. |
| 6 | Tests, pictures, documentation, EXE | ✅ | 308 tests in 32 files |

## 1. Ice track

- `Tracks._ice()`: id `ice`, "Gletscherland", a low course through the land.
- `IceWorld` (`scripts/worlds/ice_world.gd`): terrain of snow from `height_at()` (rolling drifts,
  no trees), glaciers as table mountains of ice and snowdrifts as hills, both part of the terrain.
  The track cuts a gorge through them: a grid (`gorge_limit`) stores how high the land may be
  near the track (floor 24 m below it, walls from 27 m to the side). One drift has a hole the
  track leads through (a vault of snow above the gorge; `tick()` keeps the dragons below it), rock edges scattered over the land, a frozen sea. Sky: sun low, blue behind,
  yellow, pink and lilac towards the sun; light snowfall as particles around the camera.
- Life: new kinds `polar_bear` and `penguin` in `Life` (walkers on ground lanes).

## 2. Saturn track

- `Tracks._saturn()`: id `saturn`, "Saturnringe", no headwinds.
- `SaturnWorld` (`scripts/worlds/saturn_world.gd`): no ground (floor far below). Saturn and its
  rings are painted by the sky (`shaders/saturn_sky.gdshader`): the line of sight is followed to
  the sphere of the planet and to the plane of the rings (bands, the gap, the shadow of the
  planet on the rings and of the rings on the planet), so they are always behind everything; rocks of
  the ring as MultiMesh around the track; large asteroids as obstacles the track winds around.

## 3. Flying asteroids

- `SaturnWorld` keeps a list of rocks that fly on straight lanes across the track (position
  computed from the time, so it is the same in every run). `tick()` moves them and checks the
  dragons: a hit calls `Racer.hit_by_rock(size)` (speed times a factor, hint, rumble), the rock
  breaks up and comes back later.

## 4. Sounds

- Recordings (CC0, Freesound) through `tools/sounds/fetch.py` and `cut.py`: `bear`, `penguin`,
  `howl`; credited in the license notes.
- `Sfx`: computed fallbacks of these three, and the sounds of space: `rock_pass`, `rock_hit`,
  `zap`, `space_hum`. `Sfx.set_ambience(name, loudness)` for the looping wind and the hum.
- The worlds play them in `tick()`: animals near a player's dragon, the wind all the time.

## 5. Music

- `Scores.ice()`, `Scores.saturn()`, the 8-bit pieces in `ChipSongs`, rendered sound files.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | All stages done. The height of the ice land was made about six times faster to compute (drifts and glaciers are skipped when far away). The flying rocks got shorter ways (170 m) and became more (72), so that they matter in a race. |
