# DragonCheck – Implementation Plan Version 1.16

Basis: [Requirements Version 1.16](../requirements/requirements-v1.16.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Ceremony after the training (CE-10) | ✅ | |
| 2 | Thundercloud, rain, washing (CE-11 to CE-13) | ⚠️ | Built and tested; seen only as a still picture, the sounds were not heard by anyone |
| 3 | Tests, screenshots, documentation, EXE | ✅ | `docs/images/ceremony-thundercloud.png` (`--race=pigeons --autopilot --ceremony --soil=0.8 --shot-delay=6.6`) |

## 1. Ceremony for a dragon alone

- `RaceScene.wants_ceremony()` no longer asks for two dragons; `_begin_ceremony()` passes no loser
  when there is none. `Ceremony.setup()` already builds the scene without a loser.

## 2. The thundercloud

- `WorldBase.washes_at_ceremony()` (false); `PigeonWorld` answers true.
- `Ceremony.setup(winner, loser, winner_soil, loser_soil, storm)`: the dragons get the dirt of their
  racers. With `storm` a `Thundercloud` node is added.
- `Thundercloud` (`scripts/race/thundercloud.gd`): dark puffs of cloud, rain as particles, a light
  that flashes, sounds "rain" and "thunder" (computed in `Sfx`). Timeline in seconds of the
  ceremony: drifts in 0.3 to 1.8, rains 1.6 to 6.0, flashes at 2.2, 3.9 and 5.2, drifts away from
  6.4. `Thundercloud.wetness_at(t)` says how far the washing is (0..1).
- `Ceremony._process`: soil of each dragon = its soil at the start × (1 − wetness).

## 3. Tests and documentation

- `test_ceremony.gd`: a ceremony follows the training (one dragon, no loser, rider and king there);
  after Taubenstadt the cloud is there, it rains, the dirty dragons are clean before the result;
  the same with two players and in training; no cloud on other tracks; the dirt comes along.
- Screenshot `docs/images/ceremony-thundercloud.png`.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Implemented. The cloud hangs a little lower than first planned (8.8 m) so that it is in the picture; the result still appears after seven seconds |
