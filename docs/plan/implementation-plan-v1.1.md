# DragonCheck – Implementation Plan Version 1.1 (recorded retroactively)

Basis: [Requirements Version 1.1](../requirements/requirements-v1.1.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Windows build (B-01, B-02) | ✅ | `build/windows/DragonCheck.exe`, 109 MB |
| 2 | A button in menus (F-01 to F-03) | ✅ | checked with a simulated button press, also in the EXE |
| 3 | Maker credits (C-01, C-02) | ✅ | start screen and README |
| 4 | Lively dragon meadow (Drachenwiese) (A-10 to A-16) | ✅ | endurance run over 10 minutes of game time without errors |

## 1. Windows build

- Install the export templates for Godot 4.7.2 (Windows x86_64), verify the checksum.
- Export via the "Windows Desktop" preset: `tools/godot.sh --headless --export-release "Windows Desktop"`.
- In `Game._ready`: the finished game starts in full screen, F11 toggles, `--windowed` starts in a window.
- **Acceptance:** the EXE starts, an automatic race runs to the end, start screen and split screen checked by screenshot.

## 2. A button in menus

- **Cause:** Godot binds the `ui_accept` action only to Enter and Space, not to a controller button.
- `Players._map_menu_buttons()` adds the A button for all controllers (`device = -1`).
- Test aid `--press-a=<seconds>` simulates the button press; `--menu=<row>` preselects the menu row.
- **Acceptance:** A starts the race, quits the game and selects "Nochmal fliegen" in the results.

## 3. Maker credits

- Line "Produziert von Berenike und Papi" below the title in the main menu, in the README and in the project description.
- **Acceptance:** screenshot of the start screen.

## 4. Lively dragon meadow

- `DragonVisual`: the pose is blended from standing/walking, sleeping and flying (`Frame`), which gives smooth
  transitions when lying down, taking off and landing. New controls: `air`, `walk`, `walk_phase`, `sleep`.
- `MeadowDragon`: activities as sequences of steps (walk, turn, eat, sleep, fly). When a sequence has been
  worked through, a new one is chosen. Stations are occupied exclusively.
- `MeadowWorld`: station "stable", stable floor at ground level, hay nest under the tree, pathfinding with
  avoidance points (`route`), free spots (`random_spot`), standing height (`ground_at`).
- `MeadowScene`: overview camera keeps all dragons in view, follow camera for the selected dragon.
- Test aids: `--meadow-log` (log), `--meadow-plan=<activity>` (force), `--timescale`.
- **Acceptance:** screenshots of sleeping, stable, flight and overview; time-lapse endurance run without errors.

## Change log

| Date | Change |
|------|--------|
| 2026-11-28 | Windows build, A button, maker credits implemented |
| 2026-11-29 | Lively dragon meadow implemented; plan documented retroactively |
