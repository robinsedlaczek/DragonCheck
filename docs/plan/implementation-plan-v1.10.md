# DragonCheck – Implementation Plan Version 1.10

Basis: [Requirements Version 1.10](../requirements/requirements-v1.10.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Splash screen: scene, animation, title (SP-01 to SP-03) | ✅ | about 5 seconds, then it waits; checked with screenshots of five moments |
| 2 | Start of the game: splash first, skipping, transition, test helpers (SP-01) | ✅ | |
| 3 | Tests, documentation, EXE | ✅ | 6 new tests in `test_splash` (235 in total); README, test coverage; EXE rebuilt |
| 4 | Confirming with a key instead of ending by itself (SP-04) | ✅ | Request "Drücke eine Taste"; a key during the animation jumps to the finished picture; tests adjusted; checked with a screenshot of the finished picture |
| 5 | Both dragons come flying (SP-05) | ✅ | The dragon of player 2 follows 0.42 s later on the mirrored path; title 0.35 s later; checked with screenshots of four moments |

## 1. Splash screen

- `SplashScreen` (script `ui/splash_screen.gd`): a small 3D scene (ring, dragon, sparks, lights) with
  the title drawn over it. Everything follows one clock (`time`), so that any moment can be shown and
  tested: `set_time(seconds)`.
- Ring: a slim torus of `MeshKit` with a glowing golden material; a second ring spreads and fades when
  the dragon passes.
- Dragons: `DragonVisual` of the dragons of player 1 and 2, moved along fixed paths at the flight speed
  of the game (`dragon_position(seconds, which)`); the second follows `FOLLOW` seconds later, mirrored.
- Title: labels of `UiKit` on a `CanvasLayer`.

## 2. Start of the game

- `Game.boot` shows the splash screen at a normal start (`Game.wants_splash()`), then the meadow.
- `--splash[=<second>]`, `--no-splash`.
- The screen does not end by itself: `SplashScreen.confirm()` (any key or button) jumps to the finished
  picture (`READY`) during the animation and ends the screen there; `Game` then cross-fades to the meadow.
- Project settings: no picture of the engine at the start.

## 3. Tests and documentation

- Tests: the timeline (ring, dragon before and behind the ring, title, request for a key), waiting and
  confirming, when it is shown.
- README, test coverage.

## Open items

- **Watching it:** single moments were checked as screenshots, the whole run only by a live start that
  ended on the meadow without errors. How the movement and the rush of air feel is to be judged by eye
  and ear.
- **Dragons:** the splash screen shows the dragons of player 1 and 2 as set at the start (the red and the
  blue one). Showing the dragons chosen last would need the choice to be saved.
- **Approach:** in the distance the second dragon is partly hidden behind the first, they fly nearly in
  one line.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-04 | Plan created |
| 2026-12-04 | Items 1 to 3 done. The two small lines use the wording of the main menu |
| 2026-12-04 | On request: the splash screen has to be confirmed with a key (SP-04, item 4) |
| 2026-12-04 | On request: both dragons come flying (SP-05, item 5) |
