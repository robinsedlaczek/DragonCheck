# DragonCheck – Requirements Version 1.1 (recorded retroactively)

As of: 2026-11-29 · Status: implemented

These requirements were added after the first version and were implemented right away. This document
records them after the fact. The basis remains the [requirements definition Version 1](requirements.md).
Implementation: [Implementation plan Version 1.1](../plan/implementation-plan-v1.1.md).

## 1. Windows build

| ID | Requirement | Priority |
|----|-------------|----------|
| B-01 | The game is available as a standalone Windows EXE that starts without the engine being installed. | Must |
| B-02 | The EXE starts in full screen; F11 toggles between full screen and windowed mode. | Should |

## 2. Controller bug fix

| ID | Requirement | Priority |
|----|-------------|----------|
| F-01 | The controller's A button confirms in all menus (start race, quit, pause, results). | Must |
| F-02 | This applies to all connected controllers, including the one of player 2. | Must |
| F-03 | Menu operation can be checked automatically (simulated button press). | Should |

## 3. Maker credits

| ID | Requirement | Priority |
|----|-------------|----------|
| C-01 | The start screen shows "Produziert von Berenike und Papi". | Must |
| C-02 | The same credit appears in the README. | Should |

## 4. Lively dragon meadow (Drachenwiese)

| ID | Requirement | Priority |
|----|-------------|----------|
| A-10 | The dragons move around the dragon meadow on their own. | Must |
| A-11 | They eat at the feeding trough and drink at the pond; while one of them eats, the other does something else. | Must |
| A-12 | They walk back and forth on the meadow. | Must |
| A-13 | They occasionally fly a short distance and land again. | Must |
| A-14 | They sleep under the tree. | Must |
| A-15 | They go into the stable. | Must |
| A-16 | The start screen camera keeps the dragons in view; when a dragon is selected in the menu, the camera follows it. | Should |

## 5. Assumptions

1. The dragons avoid the pond, trough, nest, stable and trees; they give way to each other.
2. Sleeping is shown by "z Z z" above the head.
3. The stable floor is at ground level so that the dragons can walk in.
