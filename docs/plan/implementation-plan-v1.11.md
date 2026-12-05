# DragonCheck – Implementation Plan Version 1.11

Basis: [Requirements Version 1.11](../requirements/requirements-v1.11.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Graphics switches: every step can be turned on alone (GR-02) | 🔄 | |
| 2 | Measuring: the baseline, every step alone, then combined (GR-02) | ⬜ | |
| 3 | Levels of graphics, the limit as the default, choice in the settings (GR-01, GR-03) | ⬜ | |
| 4 | Tests, documentation, pictures, EXE | ⬜ | |

## 1. Graphics switches

- `Gfx` (script `util/gfx.gd`): the list of steps and of levels; applies them to the environment, the
  sun and the viewports. `SkyKit` and the split screen of `RaceScene` ask `Gfx`.
- Steps (each can be measured alone with `--gfx=<step>[,<step>...]`):
  bounced light (SDFGI), light in corners (SSIL), finer ambient shadows (SSAO quality), reflections
  (SSR), haze in the air in every mode (volumetric fog), finer shadows of the sun, smoother edges
  (MSAA 4×, TAA), photographic tone mapping, blur in the far distance.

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

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created |
