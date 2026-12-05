# DragonCheck – Implementation Plan Version 1.11

Basis: [Requirements Version 1.11](../requirements/requirements-v1.11.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Graphics switches: every step can be turned on alone (GR-02) | ✅ | 11 steps in `Gfx`, `--gfx=<level or steps>` |
| 2 | Measuring: the baseline, every step alone, then combined (GR-02) | ⚠️ | Short runs next to comparison runs, see [Graphics steps](../tests/benchmarks/graphics-steps-2026-12-05.md); the full 30-second run is missing because the graphics card ran hot |
| 3 | Levels of graphics, the limit as the default, choice in the settings (GR-01, GR-03) | ✅ | Standard, Hoch (the limit, default), Ultra; setting "Grafik" |
| 4 | Tests, documentation, pictures, EXE | ✅ | 9 tests in `test_gfx`; README, test coverage; EXE rebuilt |

## 1. Graphics switches

- `Gfx` (script `util/gfx.gd`): the list of steps and of levels; applies them to the environment, the
  sun and the viewports. `SkyKit` and the split screen of `RaceScene` ask `Gfx`.
- Steps (each can be measured alone with `--gfx=<step>[,<step>...]`):
  bounced light (SDFGI), light in corners (SSIL), finer ambient shadows (SSAO quality), reflections
  (SSR), haze in the air in every mode (volumetric fog), finer shadows of the sun, smoother edges
  (MSAA 4×, TAA), photographic tone mapping, blur in the far distance, and upscaling on screens with
  very many pixels (FSR 2; `Gfx.PIXEL_BUDGET`, try it in a small window with `--gfx-pixels=<number>`).
- Dragons and riders are marked as moving (`Gfx.mark_moving`), so that they receive the bounced light
  without taking part in working it out.

## 2. Measuring

- `tools/run-benchmark.sh` with `--gfx=...`; the report names the level. Short runs per step in a
  choice of scenes, a full run for the level that becomes the default.
- Pictures before and after from the same camera positions.

## 3. Levels

- Levels from "as before" upwards; the highest that meets the target in every scene becomes the default.
- Setting "Grafik" in the settings menu, saved in the save file.

## 4. Tests and documentation

- Tests: the levels and their steps, the default, the setting, VR keeps the graphics of before.
- README, test coverage, benchmark reports.

## Result

- **The limit is the level "Hoch"** (photographic tone mapping, finer ambient shadows, finer shadows
  of the sun, haze in every mode, light between near surfaces, upscaling on large screens): all 17
  scenes at 60 fps and more on the 3840 × 2400 screen; three of them were below with the graphics of
  before. It is the level the game starts with.
- **"Ultra"** adds bounced light (SDFGI), reflections and the blur in the distance: about 58 fps alone
  and 45 in split screen on the heaviest track – above the limit, selectable.
- **How much it shows:** in the comparison pictures (`docs/images/graphics-standard.png`, `-high.png`,
  `-ultra.png`, the market of Taubenstadt from one camera position) "Hoch" differs from the graphics of
  before only slightly; the clearly visible change – deeper shadows, light thrown back by the ground and
  the walls – comes with "Ultra", which is above the limit.
- Not used in any level, because they cost much and show little here: MSAA 4× and TAA (the upscaling
  smooths the edges on large screens anyway).

## Open items

- **Full benchmark run** (30 s per scene) with "Hoch" once the graphics card runs cool; and one on
  the 3840 × 1080 screen, where nothing is upscaled and the dragon meadow was at 60 fps already.
- **The heat:** the graphics card reached 89 °C and slowed itself down in longer runs. Not looked into.
- **Judging the look:** the levels were compared in screenshots of single moments; how the upscaled
  picture and the bounced light look in motion (flicker, light that lags) is to be judged by eye.
- **Real photo realism** is limited by the content, not by the graphics card: the worlds and dragons are
  built by code from simple shapes and computed surfaces. Scanned or photographed surfaces and finer
  models would be the next step, and a wish of its own (downloads, licenses).
- **A change of level in the settings** shows from the next scene on, not at once on the meadow.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created |
| 2026-12-05 | Items 1 to 4 done. Step `upscale` added after measuring: without it no step fits on the 3840 × 2400 screen. `ao` changed to half size (16 % cost at full size) |
