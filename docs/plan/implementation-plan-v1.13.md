# DragonCheck – Implementation Plan Version 1.13

Basis: [Requirements Version 1.13](../requirements/requirements-v1.13.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | `LoadingScreen` (picture) and the loading sequence in `Game` (LS-01, LS-02, LS-03) | ✅ | Measured: the meadow builds in 1.5 s, Burg Drachenfels in 1.4 s (plus the first pictures) |
| 2 | Tests, screenshot, documentation, EXE | ✅ | `test_loading` (5 tests), `test_splash`; the EXE is built together with version 1.12 |

## 1. Loading screen and sequence

- `game/scripts/ui/loading_screen.gd`: a `CanvasLayer` above everything (layer 95) that draws the
  picture (background, ring, kind, name, "Lädt …") and can fade in and out.
  `LoadingScreen.for_track(id)` and `LoadingScreen.for_meadow()` fill in the texts.
- `Game.start_race()` and `Game.show_meadow()` go through `Game._load(screen, enter)`:
  the screen fades in (0.25 s), one picture is drawn, the scene is swapped (this blocks), three
  pictures of the new scene are drawn, the screen fades out (0.4 s).
  Without loading screens (headless, VR, benchmark, `Game.loading_screens = false`) the scene is
  swapped at once as before, so the tests and the benchmark keep their timing.
- While loading, `Game` ignores further scene changes and swallows the input (LS-03). The pause is
  only lifted when the new scene is entered, so a paused race does not run on under the screen.
- `Game.last_load_seconds` holds how long the last swap took (for the measurements).
- From the splash screen to the meadow it stays a cross-fade (`show_meadow(false)`); the splash screen
  itself says "Lädt …" in the line that asked for a key (`SplashScreen.show_loading()`).
- A start with `--race=<track>` also goes through the loading screen (checked in a window: the screen
  first, then the race); with `--no-splash` the meadow is built at once.

## 2. Tests and documentation

- `test_loading.gd`: the texts for every track and the meadow; the sequence (screen first, scene
  after, screen gone at the end); a second start while loading is ignored; no loading screen in VR.
- Screenshot `docs/images/loading.png` with `--loading=medieval`.
- README (test helper), test coverage, EXE.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created |
| 2026-12-05 | Implemented. Added: the splash screen says "Lädt …" (the meadow needs 1.5 s) |
