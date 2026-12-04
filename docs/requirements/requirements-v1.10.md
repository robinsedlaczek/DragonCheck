# DragonCheck – Requirements Version 1.10

As of: 2026-12-04 · Status: implemented; checked with tests and screenshots of single moments – the running animation and the sound were not watched by anyone yet

Basis: versions [1](requirements.md) to [1.9](requirements-v1.9.md).
Implementation: [Implementation plan Version 1.10](../plan/implementation-plan-v1.10.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Splash screen

| ID | Requirement | Priority |
|----|-------------|-----------|
| SP-01 | The game opens with a splash screen before the dragon meadow appears. | Must |
| SP-02 | The splash screen is animated. | Should |
| SP-03 | Its design is elegant and fits the game. | Must |
| SP-04 | The splash screen stays until it is confirmed with a key or button; only then the dragon meadow comes, with a cross-fade. (Added on request, 2026-12-04.) | Must |
| SP-05 | Both dragons come flying in the splash screen. (Added on request, 2026-12-04.) | Must |

## 2. Assumptions

These points were open and are settled as follows:

1. **Picture:** night blue, a slim golden ring (the rings are what the races are about), fine golden
   sparks in the air. The two dragons of the game come out of the distance one after the other, fly through the
   ring towards the viewer and sweep past, the first to the right and the second to the left; the ring
   flares up as each of them passes. Then the title "DragonCheck" appears in
   gold letter by letter, a fine line draws itself below it, and two quiet lines follow:
   "DRACHENRENNEN AM HIMMEL" and "Produziert von Berenike und Papi" (the two lines of the main menu).
2. **Made of the game itself:** the dragons are the 3D figures of the game (the dragons of player 1 and 2), the
   colors and the font are those of the menus. No pictures or fonts from elsewhere, so no license notes.
3. **Length and confirming:** the animation takes a good five seconds. Then the finished picture stays
   and asks for a key ("Drücke eine Taste", quietly breathing); it does not end by itself. Any key,
   controller button or mouse button confirms it. A key during the animation jumps to the finished
   picture, a second one confirms (keys do not count in the first half second, so that a key still
   held from starting the game does nothing by accident).
4. **Sound:** the music of the meadow begins under the splash screen and simply continues on the
   meadow; a soft rush of air accompanies the dragon passing the ring.
5. **Transition:** once confirmed, the splash screen fades softly into the meadow (cross-fade). The picture of the engine at the
   very start is switched off; the window opens in the dark color the splash screen begins with.
6. **When:** at every normal start of the game. Not in VR, and not in runs with test helpers
   (screenshots, a chosen menu page, a race from the command line ...). `--splash` shows it anyway
   (for screenshots: `--splash=<second>` shows the picture of that moment), `--no-splash` leaves it out.
