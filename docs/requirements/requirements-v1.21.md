# DragonCheck – Requirements Version 1.21

As of: 2026-12-06 · Status: implemented

Basis: versions [1](requirements.md) to [1.20](requirements-v1.20.md).
Implementation: [Implementation plan Version 1.21](../plan/implementation-plan-v1.21.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. A plain HUD

| ID | Requirement | Priority |
|----|-------------|-----------|
| HU-01 | In a race the HUD shows by default only the track miniature; besides it only the name of the dragon is on screen (to tell the players apart, see HU-04). | Must |
| HU-02 | The settings have a switch for extended information in the HUD. Switched on, the HUD shows everything it showed before: place, lap, time and best lap, speed and boost. | Must |
| HU-03 | The switch is off by default and is remembered. | Must |
| HU-04 | The name of the dragon is not a widget of the HUD: it is shown discreetly at the lower edge of the window, as if it were part of the 3D world. (Added on 2026-12-06 while the version was built.) | Must |

## 2. The track miniature in 3D

| ID | Requirement | Priority |
|----|-------------|-----------|
| MM-01 | The track miniature in a race shows the track in three dimensions: besides the curves, climbs and descents can be seen. | Must |
| MM-02 | The player's own position stays fixed in the miniature; the track turns around it so that the direction of flight always points the same way (up). | Should |
| MM-03 | The other dragons (the rivals) are shown at their places on the track, also when they fly right next to the own dragon. | Must |

## 3. Assumptions

Open points of the wish, settled as follows:

1. **What counts as a widget:** the permanent displays – place, lap, time, best lap, speed, boost
   bar. They are hidden by default. Announcements that appear only for a moment and are needed to
   play stay in both modes: the countdown and the finish text in the middle of the screen, and the
   short hints ("Gegenwind!", "Zurück zur Strecke!", "Platsch! Taubendreck!" …).
2. **Name of the switch:** "Erweiterte Anzeige" (an / aus) in the settings. It applies from the
   next race on.
3. **The miniature:** drawn as a slanted view from behind and above. The track floats above a
   dark shadow of itself on the ground; thin posts join the two, so that the height of every part
   can be read; high parts are brighter than low ones. Heights are exaggerated where a track is
   flat compared with its size.
4. **What "up" is:** the direction of the track at the player's place (not the nose of the dragon),
   so the miniature turns calmly and does not shake with every steering movement.
5. **How much is shown:** the miniature is scaled so that most of the track fits around the fixed
   position; far parts behind the player may leave the frame for a while.
6. **Menu and wheel of fortune** keep the flat view from above (the wish was about the race).
7. **The name at the lower edge:** written without a card at the lower left edge, in the color of
   the dragon, slightly see-through, squashed and narrower towards the top, as if the writing lay
   on the ground. It is drawn over the picture (not hidden by things of the world), so that it
   can always be read.
8. **Rivals in the miniature:** the own dragon is the large arrow, every rival a small dot in its
   color on a post. The dots are drawn on top of the arrow, so a rival flying wing to wing can
   still be seen.

## 4. Not checked by eye

The pictures (`docs/images/hud-plain.png`, `hud-extended.png`, `hud-split.png`) are stills. How
the miniature turns in motion was checked by the tests only, not watched.
