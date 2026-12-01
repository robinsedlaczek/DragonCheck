# DragonCheck – Implementation Plan Version 1.4

Basis: [Requirements Version 1.4](../requirements/requirements-v1.4.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Snow-capped mountains behind the village (A-40 to A-43) | ✅ | eight peaks in an arc of 250°, the fang 2260 m high at 3.3 km; three tests; screenshots checked |
| 2 | Dragon poses "cheering" and "crestfallen", crown and garland (V-04, V-05, V-07) | ✅ | checked in screenshots with both dragons as winner |
| 3 | Ceremony scene: platform, podium, fireworks, camera (V-03, V-06) | ✅ | screenshots in bright and dark worlds (Burg Drachenfels, Wolkenreich, Todesstern, Silvesternacht, Taubenstadt) |
| 4 | Race flow: cross-fade, ceremony, result, skipping (V-01, V-02, V-08, V-09) | ⚠️ | works after AI races and with the test option; not yet played through by people with controllers; no ceremony in VR |
| 5 | Tests, documentation, EXE | ✅ | 18 new tests (158 in total); README and test coverage updated; EXE rebuilt and checked with `--ceremony=2 --quit-after` |

## 1. Snow-capped mountains

- `MeadowMountains` (script `worlds/meadow_mountains.gd`): one mesh built on a polar grid – a wide arc
  behind the church. The height comes from a ridge envelope, a handful of defined peaks (one dominant
  fang-shaped peak) and jagged ridge noise. `height_at(x, z)` is available to the tests.
- Shader `mountain`: dark, cold rock with strata, snow above a snow line that depends on height and
  slope, haze on the lower slopes. The material ignores the scene fog and applies its own haze, so the
  peaks stay clear at this distance.
- A band of dark clouds drifts around the highest peak.
- No shadows, no collision; the meadow terrain stays as it is.
- **Acceptance:** tests (position behind the village, height, snow line, inside the camera range);
  screenshots from the menu camera.

## 2. Dragon poses and decoration

- `DragonVisual`: new blend values `cheer` (wings thrown up and fluttering, head high, mouth open),
  `jump` (legs tucked while in the air) and `sad` (neck and head hanging, quiet tail); `glance` turns the
  hanging head sideways.
- `DragonDecor` (script `dragons/dragon_decor.gd`): golden crown with gems on the head, garland of
  flowers around the neck. Both are fitted to the head and neck shapes of the model.
- **Acceptance:** tests (head higher when cheering than when crestfallen, crown and garland present);
  screenshots.

## 3. Ceremony scene

- `Ceremony` (script `race/ceremony.gd`): floating stone platform with red carpet, winner's podium with
  a golden "1", bunting, own warm lights (so it also works in dark worlds), fireworks (the existing
  `fireworks` shader with a smaller burst radius), own camera that slowly moves in.
- The winner hops on the podium in a repeating pattern; the loser stands next to it and now and then
  glances over.
- Sounds: fanfare at the start, soft firework bangs.

## 4. Race flow

- `RaceScene`: new state `CEREMONY` between `FINISHED` and `RESULTS`. At the start of the ceremony the
  HUDs, ring highlights and racing dragons are hidden and the split screen is taken down.
- `Game.cross_fade()`: the last frame of the race is shown on top of the new picture and fades out.
- The platform is placed above the start ring; the spot is checked against the obstacles of the world
  and raised until it is free.
- After about 7 seconds, or when A is pressed, the result panel appears; the ceremony keeps running.
- No ceremony in training, in VR and with the test option `--no-ceremony`.
- Test option `--ceremony[=<winner index>]` jumps straight to the ceremony (for screenshots).

## 5. Tests and documentation

- New test file `test_ceremony.gd`; mountains are tested in `test_meadow.gd`.
- README, test coverage and this plan are kept up to date.

## Open items

- **Playtest:** the ceremony has only been seen in screenshots and after AI races, not after a race flown
  by people. Whether 7 seconds feel right and whether the hopping looks happy enough is a matter of taste.
- **Result panel:** it covers the middle of the picture, and with it part of the podium (less so on a
  wide screen).
- **Sound:** the fanfare and the firework bangs are new and have not been listened to.
- **Daylight:** in bright worlds the fireworks are paler than in night worlds.
- **VR:** no ceremony.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-01 | Plan created |
| 2026-12-01 | Ceremony built: `Ceremony`, `DragonDecor`, new dragon poses, state `CEREMONY`, `Game.cross_fade()`, test options `--ceremony` and `--no-ceremony` |
| 2026-12-01 | Addition: when the result panel appears, the camera pulls back |
| 2026-12-01 | EXE rebuilt (now also contains the benchmark run) |
| 2026-12-01 | Mountains built. Deviation: farther away and higher than first planned (3.3 km, 2260 m) so that whole peaks fit into the menu picture; the menu camera is tilted up by 9.5° |
