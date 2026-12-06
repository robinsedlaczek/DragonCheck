# DragonCheck – Implementation Plan Version 1.19

Basis: [Requirements Version 1.19](../requirements/requirements-v1.19.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | The rule that chooses the size (PF-11 to PF-13) | ✅ | |
| 2 | Apply it to the window and the split screen; setting (PF-14) | ⚠️ | Built and measured; nobody has judged by eye how soft the smaller picture looks |
| 3 | Tests, measurement, documentation, EXE | ✅ | `test_auto_scale` (8 tests) |

## 1. The rule

- `AutoScale` (`scripts/util/auto_scale.gd`), without any node, so it can be tested with invented
  frame times: `feed(delta)` takes the time of every frame and returns true when `scale` changed.
- Frames are counted in windows of half a second. Two slow windows in a row (below 54 fps) make the
  picture smaller: the pixels shrink by the share the frame rate is missing (`scale × √(fps / 60)`,
  per step between 3 % and 20 % of the width), not below 0.5.
- Smooth windows (57 fps and more) are added up; after the waiting time (4 s at first) the picture
  grows: by what the frame rate allows if it is clearly above the target (no V-Sync), else by a
  small trial step (4 % of the width). A slow window within three seconds after growing counts as a
  failed trial and doubles the waiting time (up to 40 s); a trial that held halves it again.
- Frames longer than a quarter of a second are left out (loading, hitches); `reset()` forgets the
  running window (called when a scene was loaded).

## 2. Applying it

- `Gfx.auto_scale` (1 = full size) is multiplied into the size of every 3D viewport in
  `Gfx.apply_viewport()`. When only this makes the picture smaller, it is enlarged with FSR 1
  (sharp, cheap, edge smoothing stays); with the step `upscale` active FSR 2 is used as before.
- `Game`: owns the `AutoScale`, feeds it in `_process` (not while loading, paused, in VR, headless,
  with `--bench` or `--shot`), applies a new size to the window and to the viewports of the split
  screen (group "view3d"). `Game.set_auto_scale(on)` and the setting "auto_scale".
- Settings: row "Flüssiges Bild". Test helpers `--auto-scale=on|off`, `--auto-scale-log`.

## 3. Tests and documentation

- `test_auto_scale.gd`: steady 60 changes nothing; 40 fps shrinks in a few steps until the invented
  machine reaches the target and then stays; never below 0.5; grows back when there is room, in
  trial steps under V-Sync; a failed trial doubles the wait; hitches and loading are ignored; the
  size reaches the viewports; switching off restores full size; the row in the settings.
- Measurement with the hot machine: frame rate with and without, in the plan.

## Measured (2026-12-06, level "Hoch", window 3840 × 1080, hot machine, V-Sync off)

Runs of 8 s after 8 s of settling (`--bench=<scene> --gfx=high --auto-scale=on|off`). Average
frames per second, and the share of the width the picture was worked out at in the end:

| Scene | fixed size | adapting | size in the end |
|---|---:|---:|---:|
| Burg Drachenfels, single | 33.7 | 60.5 | 62 % |
| Burg Drachenfels, split | 32.5 | 58.9 | 55 % |
| Taubenstadt, single | 41.5 | 60.7 | 72 % |
| Taubenstadt, split | 37.1 | 61.0 | 63 % |
| Drachenwiese | 24.9 | 56.0 | 53 % |

The picture reaches the target within about four seconds. The 1 % low stays below the target in
some runs (41 to 54 fps) because the settling falls into the measured time. On this hot machine
the picture is worked out at little more than half the width – that is soft; on a cool machine it
should stay at or near full size (not measured).

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Implemented and measured. Between 54 and 57 fps the rule does nothing on purpose, so a size that just holds stays |
