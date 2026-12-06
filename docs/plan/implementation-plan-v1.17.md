# DragonCheck – Implementation Plan Version 1.17

Basis: [Requirements Version 1.17](../requirements/requirements-v1.17.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | The game knows where every pigeon flies (PG-10) | ✅ | |
| 2 | Roast chickens and frozen packs fall (PG-11, PG-12) | ⚠️ | Built and tested; the shapes were looked at as a still picture, the falling was not watched |
| 3 | Tests, screenshot, documentation, EXE | ✅ | `docs/images/pigeons-roast-and-frozen.png` (test helper `--pigeon-things`) |

## 1. Where the pigeons are

- The pigeons fly in a shader. Up to now it used the clock of the renderer; now the world gives it
  its own clock (uniform `clock`, `PigeonWorld.flight_time`, advanced in `_process`), so the game
  can compute the same position: `PigeonWorld.pigeon_position(index)`.
- `PigeonWorld` keeps centre, size, path radius, speed and start of every flying pigeon and which
  flock it belongs to.

## 2. What falls

- `PigeonWorld.tick`: for every dragon that breathes, the flocks near the stream are searched;
  every pigeon inside the stream (`Breath.hits`) is taken out of the MultiMesh (size 0) and a
  falling thing is added: `roast_mesh()` for fire, `frozen_pack()` (box with a `Label3D`) for ice.
- The things fall with gravity, tumble and are removed at the ground (`height_at`) or after eight
  seconds. Counters `roasted` and `frozen`; hint through `Racer.message`.

## 3. Tests and documentation

- `test_pigeons.gd`: the computed position of a pigeon follows the clock on its circle; fire turns
  the pigeons in the stream into roast chickens, ice into frozen packs; pigeons outside stay; the
  things fall and disappear at the ground; a hit pigeon is hit only once; nothing without breath.
- Screenshot `docs/images/pigeons-roast-and-frozen.png`.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Implemented. The roast chicken was made darker after the first picture. That a hit pigeon disappears from the picture cannot be tested without a graphics card; the test checks that the game no longer counts it as flying |
