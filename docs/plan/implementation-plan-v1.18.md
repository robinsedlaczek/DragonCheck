# DragonCheck – Implementation Plan Version 1.18

Basis: [Requirements Version 1.18](../requirements/requirements-v1.18.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Measure why the picture stutters | ✅ | Three reasons, see below |
| 2 | "Standard" as fast as before the levels (PF-10) | ✅ | Measured: equal to the version before 1.11 |
| 3 | Wolkenreich clearer and richer in contrast (CL-01, CL-02) | ✅ | `docs/images/clouds-clear-before.png`, `clouds-clear-after.png` |
| 4 | Whether "Hoch" stays the default; picture size that adapts by itself | ✅ | Decided by Robin on 2026-12-06: the size adapts by itself, see [version 1.19](implementation-plan-v1.19.md) |

## 1. What was measured (2026-12-06)

Short runs as in version 1.11 (2 s warm-up, 6 s per scene, window 3840 × 1080 in full screen, mains
power, development build). Average frames per second, single player:

| Scene | "Hoch" (the default) | "Standard" before the fix | First benchmark of 2026-12-02 |
|---|---:|---:|---:|
| Wolkenreich | 47 | 53 | 110 |
| Taubenstadt | 38 | 55 | 115 |
| Burg Drachenfels | 30 | 42 | 134 |
| Drachenwiese | 26 | 34 | 60 |

Three things add up:

1. **The machine was slow that day.** The version of 2026-12-04 (before the graphics levels),
   checked out again and measured between the other runs, reached 61 fps in Wolkenreich – the same
   program had reached 110 on 2026-12-02. The graphics card stood at 75 to 85 °C between the runs.
   This is the heat already noted for version 1.11; it is not a matter of the game's code. It is the
   largest of the three.
2. **A mistake of version 1.11:** the level "Standard" smoothed the edges of the sun's shadows one
   step finer than the game did before ("high" instead of "medium"). Measured in Wolkenreich,
   alternating: 51.7 fps against 60.7 of the old version – 15 % slower. Versions 1.12 to 1.17 did
   not add to this (1.11, 1.12 and 1.14 measured 51.7, 51.7 and 51.8).
3. **"Hoch" is the default and costs more on this screen than was measured for version 1.11.**
   Then the level was measured on the laptop screen (3840 × 2400), where it works out a smaller
   picture and enlarges it. On the wide screen (3840 × 1080, exactly the budget of pixels) every
   pixel is worked out, and finer shadows, bounced light and photographed surfaces cost 10 to 30 %
   against "Standard" that day.

## 2. The fix

- `Gfx.sun_shadow_filter()`: without the step `shadows` it returns the quality of the project
  settings (medium), the one from before version 1.11. After the fix: 60.7 and 60.6 fps against 60.6
  and 60.4 of the old version, measured alternately – the same.

## 3. Wolkenreich

- `CloudWorld`: fog density 0.00035 → 0.00008, no haze in the air (volumetric 0), the distance
  fades less into the sky (0.3 → 0.15), sun 1.9 → 2.3, light from all sides 1.3 → 0.85, glow
  0.5 → 0.3, sky deeper blue above a pale blue horizon instead of a pink-white one.
- `cloudsea.gdshader`: the valleys of the sea of clouds are shaded more clearly, the sea glows less
  by itself.

## 4. Open

- Should "Hoch" stay the default? In the settings ("Grafik") "Standard" can be chosen at any time.
- The game could lower the size of the picture it works out by itself as soon as the frame rate
  drops (and raise it again), so that it stays smooth also on a hot machine.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Measured, fixed "Standard", Wolkenreich made clearer |
