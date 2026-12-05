# DragonCheck – Implementation Plan Version 1.14

Basis: [Requirements Version 1.14](../requirements/requirements-v1.14.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Pigeons coo when a dragon flies below them (PG-01) | ⚠️ | Built and tested; the sound is a recording of a real pigeon (CC0), chosen by its spectrogram – nobody has listened to it in the game yet |
| 2 | Droppings and dirt on the dragon (PG-02, PG-03) | ✅ | `docs/images/pigeons-dirty-dragon.png` (test helper `--soil=0.5`) |
| 3 | One look for menus, overlays and HUD (UI-01 to UI-03) | ✅ | `docs/images/ui-main-menu.png`, `ui-hud.png`. The pause overlay and the track draw use the same panels but were not photographed |
| 4 | Tests, screenshots, documentation, EXE | ✅ | `test_pigeons` (5 tests), `test_ui.test_ui_kit` |

## 1. Cooing

- `WorldBase.tick(racers, delta)`: a hook the race calls every frame while racing (empty by default).
- `PigeonWorld.tick`: for every racer `flock_above(position)` looks for a flock whose circle the
  dragon is in and which is above it. For dragons of players a coo is played every 1.2 to 2.6 s,
  louder the closer the flock, at a slightly different pitch each time.
- `Sfx`: the sound "coo" is one of six recorded calls (`game/sounds/pigeon_coo_<n>.wav`, listed in
  `game/sounds/sources.json`, loaded through `Licenses.sounds()`), picked at random. The computed
  call (`Sfx._coo()`) is only the fallback. Also "splat" (a short dull noise, computed).
- `tools/sounds/fetch.py` downloads the recording (Freesound 319512, refuses anything not marked
  CC0); `tools/sounds/cut.py` cuts the calls: mono, 22.05 kHz, faded, equally loud.
- Two other recordings were looked at and not used: one with strong background noise, one quiet and
  of a dove with a higher voice.

## 2. Droppings and dirt

- `PigeonWorld`: below a flock a dropping starts every 1.0 to 2.0 s per racer, 14 m above it; it
  follows the racer and arrives after 0.45 s (`PigeonWorld.Dropping`, small white stretched sphere).
- On arrival: `Racer.add_soil(0.125)`, "splat" and the hint for players.
- `Racer.soil` (0..1) → `DragonVisual.set_soil()` → uniform `soil` of `dragon_skin.gdshader` and
  `wing_membrane.gdshader`: white splashes with runs on surfaces that face up, more and larger the
  higher the value.

## 3. The look

- `shaders/panel.gdshader` (canvas): the leather of the banner for any rectangle – gradient, scales
  fading from the border inwards, bold and fine gold line, corners cut at an angle.
- `UiKit.card()` builds its panel from it (`UiKit.leather()`), so the main menu, the overlays, the
  track draw and all panels of the HUD change at once. `UiKit.divider()` is the gold line with the
  diamond (taken from the result banner).
- `MenuList`: the selected row gold-framed with a diamond in front; `Overlay` and the main menu get
  the divider under their headings; the boost bar of the HUD gets a gold frame; the loading screen
  keeps its ring.

## 4. Tests and documentation

- `test_pigeons.gd`: where "below a flock" is, coo only for players, droppings arrive and add dirt,
  the dirt reaches the materials and is capped, other worlds do nothing.
- `test_ui.gd`: panels are leather, the divider exists, menus work as before (existing tests).
- Screenshots of the main menu, the pause overlay, the HUD and a dirty dragon in `docs/images/`.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created |
| 2026-12-05 | The coo is now a recording of a real pigeon instead of a computed sound; credit under "Lizenzen", tests for source and files |
| 2026-12-05 | Implemented. Small panels (HUD) show the scales only faintly so that the numbers stay easy to read; the marker of the selected menu row is a diamond |
