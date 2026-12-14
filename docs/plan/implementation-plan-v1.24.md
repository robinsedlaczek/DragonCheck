# DragonCheck – Implementation Plan Version 1.24

Basis: [Requirements Version 1.24](../requirements/requirements-v1.24.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Free flight without rings (FR-01, FR-02) | ✅ | ring check, `RING_POINTS` and `Score.rings` removed; gates hidden; texts updated |
| 2 | Objects easier to see; points shown where they are won (FS-01, FS-02) | ✅ | objects 35 % larger (`Targets.BIGGER`), pulsing halo; `HuntFx.points()` and `sparks()` |
| 3 | Shot objects turn into themed remains (FS-03, FS-04) | ✅ | `Remains`: 5 bursts, 3 made from the object, 9 shapes of their own; `fire`/`ice` in the table of `Targets.KINDS` |
| 4 | The breath sets things on fire or ices them (FB-01, FB-02) | ⚠️ | `Blaze`; only what a world scatters with `scatter()` (1.5–25 m) and its obstacle boxes – scenery built as one large mesh does not react. `scatter()` keeps the transforms as metadata because a MultiMesh gives none back without a graphics card (tests). A stream starts at most 3 fires per frame |
| 5 | Tests, pictures, documentation, EXE | ✅ | `test_free_flight` 29 tests, new `test_blaze` 9 tests; helpers `--show-remains`, `--show-blaze`; motion and frame rate with many fires not checked (stills only) |

## 1. Without rings

- `Hunt`: the ring check and `RING_POINTS` go; `Score.rings` goes.
- `RaceScene`: in free flight the gates are hidden.
- Result banner, pause text, menu texts and README no longer name rings.

## 2. Easier to see

- `Targets`: objects a third larger; each carries a halo (a quad that faces the camera, drawn
  additively, pulsing), white or gold.
- `HuntFx` (`scripts/hunt/hunt_fx.gd`): what is seen when points are won – `points()` lets a
  `Label3D` rise and fade, `sparks()` throws a short burst of particles. Used for objects and
  treats.

## 3. Remains

- `Remains` (`scripts/hunt/remains.gd`): table object shape → what it becomes by fire and by
  ice, the meshes of the remains (roast chicken, frozen pack, ice-cream cone, snowman, egg,
  stone, snowflake, block of ice around the object, charred object ...), and the falling
  (velocity, gravity, spin, gone at the ground or after a few seconds), as in `PigeonWorld`.
  Some remains are bursts of particles only (confetti, fireworks, drops, sparks).
- `Targets.hits_of()` reports how an object was hit (breath or touch); `Hunt` asks `Remains`
  for the remains by the breath of the dragon.

## 4. Burning and icing

- `WorldBase.scatter()` remembers the MultiMeshes it creates (`scattered`); obstacles are
  already kept.
- `Blaze` (`scripts/hunt/blaze.gd`), a child of the hunt: a grid of everything that can burn –
  scattered instances between 1.5 m and 25 m, and the obstacle boxes. Every frame each
  breathing dragon is tested against the cells its stream crosses. A hit thing gets a fire
  (flames and smoke as particles, sized to the thing) or ice (a pale shell with spikes around
  it); `LIFETIME` 20 s, `LIMIT` 40 at a time, the other breath replaces the mark.

## 5. Tests, pictures, documentation

- `test_free_flight.gd` (rings gone, halo, effects, remains of every kind for fire and ice),
  new `test_blaze.gd`.
- Pictures; README, test coverage, EXE.
