# DragonCheck – Implementation Plan Version 1.2

Basis: [Requirements Version 1.2](../requirements/requirements-v1.2.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Settings per player, saving the difficulty (E-01 to E-05) | ⚠️ | page and saving implemented; saving was not tested automatically so as not to change the save file |
| 2 | Difficulty "Normal": bouncing off and mandatory rings (G-01 to G-04) | ✅ | test pilot offset by 21 m bounces off, offset by 32 m gets the 100 m penalty, "Einfach" stays without consequences |
| 3 | Training mode (M-10, M-11) | ✅ | starts directly with the chosen track, one dragon |
| 4 | New interface: font, panels, structured menu (U-10 to U-12) | ✅ | font Bahnschrift, pages "Start" / "Rennen" / "Training" / "Einstellungen" |
| 5 | Track map during the race (U-13, U-14) | ✅ | per player at the bottom right, also in split screen |
| 6 | Random track selection with wheel of fortune (M-12 to M-14) | ✅ | three runs produced three different tracks |
| 7 | Track Berlin (S-10) | ✅ | 4222 m, 1 lap, AI 1:13–1:21 |
| 8 | Track Silvesternacht (S-11) | ✅ | 2698 m, 2 laps, AI 1:32–1:43; 80 rockets, 16 cows of 5 breeds |
| 9 | Tracks Vulkaninsel and Wolkenreich (S-12) | ✅ | Vulkaninsel 2530 m × 2 (1:28–1:36), Wolkenreich 2548 m × 2 (1:24–1:50) |
| 10 | Varied layouts, lap count by length (S-13, S-14) | ✅ | long circuit, figure-eight, flight through the crater, cloverleaf |
| 11 | Meadow: random sequence (A-20) | ✅ | three starts produced three different sequences |
| 12 | Meadow: landing on the stable roof (A-21) | ✅ | roof ridge corrected (crosswise), screenshot |
| 13 | Meadow: ball, playing together (A-22) | ⚠️ | nudging checked in the endurance run and in the picture; passing the ball between the two was not observed in the picture |
| 14 | Meadow: swimming and hunting fish (A-23, A-24) | ✅ | 15 fish snapped up in 10 minutes of game time |
| 15 | Meadow: birds, flying along (A-25) | ✅ | both dragons behind the flock in the picture |
| 16 | Documentation (D-10, D-11) | ✅ | requirements and plans for 1.0, 1.1 and 1.2; README links to all of them |

### Measured

Automatic races of the AI pilots, all six tracks, both difficulty levels: all twelve runs finish
normally. In "Normal" an AI pilot bounced off once (Vulkaninsel); there were no penalties.

### Open items

- **Playtest:** Everything has been checked with AI pilots, simulated button presses and screenshots,
  not by people at the controller. This applies especially to the feel of bouncing off a ring.
- **Berlin:** The blocks of houses are schematic; further landmarks (Potsdamer Platz is only hinted at)
  can be added.
- **Ball for two:** If their paths cross, one dragon can briefly walk through the other.
- **VR:** In VR mode the new interface and the wheel of fortune are on the menu board; untested.

## 1. Settings per player, saving the difficulty

- `Players.invert` becomes an array with one entry per player (previously one shared value); saved as `invert_p1`, `invert_p2`.
  The old value `invert_y` is carried over for player 1.
- `Game.difficulty` (0 = "Einfach", 1 = "Normal"), saved as `difficulty`.
- Menu page "Einstellungen": difficulty, stick per player, display of the controller assignment.
- **Acceptance:** values persist after a restart; player 2 can be set independently of player 1.

## 2. Difficulty "Normal"

- `RaceScene` passes each `Racer` the track meters of all rings.
- `Racer._check_gates()` checks the distance to the ring center every time a ring plane is crossed:
  - inside the ring: flown through;
  - at the frame: bounce off (move back and towards the center, speed × 0.45, boost ends, notice and vibration);
  - outside: missed, 100 m back onto the center of the track.
- The AI opponent stays inside the ring (lateral offset limited).
- **Acceptance:** an automatic run in "Normal" mode finishes normally; bouncing off and the penalty are checked
  with a test pilot that deliberately flies off target.

## 3. Training mode

- `Game.Mode.TRAINING`: one player, no AI opponent, track and dragon from the menu.
- `RaceScene` then starts only one dragon; the display shows "Training" instead of the placement.
- **Acceptance:** training starts with the chosen track and the chosen dragon and ends with time and best time.

## 4. New interface

- `UiKit`: shared font (system font "Bahnschrift", fallback to Segoe UI or the default font),
  colors, rounded semi-transparent panels, labels with shadows.
- `MenuList`: rows as panels, selected row highlighted, values on the right with ◀ ▶; B button = back.
- `MainMenu` with pages: "Start" · "Rennen 1 Spieler" · "Rennen 2 Spieler" · "Training" · "Einstellungen".
- `Overlay` (pause, results) and `Hud` in the same style.
- **Acceptance:** screenshots of all pages and of the race, also in split screen.

## 5. Track map

- `TrackDefinition.outline()` returns the layout seen from above.
- `TrackMap` (Control) draws the layout, start line and markers; the HUD feeds it per player with the
  positions of all dragons (own dragon with a white ring).
- **Acceptance:** map visible in the single-player game and on both halves of the split screen.

## 6. Wheel of fortune

- `TrackRoulette`: screen with one card per track (layout, name, laps). The marker jumps on at a
  slowing pace and stops on the track that was drawn beforehand.
- After that the race starts. In training the screen is skipped.
- **Acceptance:** several runs produce different tracks; screenshot.

## 7. Track Berlin

- One long circuit (one lap): start above the Brandenburg Gate, along Unter den Linden to Berlin Cathedral,
  a loop around the sphere of the TV Tower, back along the Spree, over the dome of the Reichstag, through the
  Tiergarten, around the Victory Column and back along Straße des 17. Juni.
- World: landmarks as procedural buildings, blocks of houses as MultiMesh, Tiergarten with trees, Spree.
- Treat: Berlin doughnut (Berliner Pfannkuchen).

## 8. Track Silvesternacht

- Layout as a figure-eight lying on its side with a height difference at the crossing, two laps.
- World: fields in the moonlight, village with lit windows, farm, pasture with fence and various
  cows (black-and-white, brown, white, Highland cattle), clear starry sky.
- Fireworks as shader particles: rising rockets that burst into colorful spheres.
- Treat: cinnamon star (Zimtstern).

## 9. Tracks Vulkaninsel and Wolkenreich

- **Vulkaninsel:** around the volcano and once straight through the crater above the lava lake; island in the
  sea, lava flows, palm trees, column of smoke; two laps.
- **Wolkenreich:** layout as a cloverleaf knot with three crossings at different heights; sea of clouds,
  floating islands, rainbows, crystal castle; two laps.

## 10. Layouts and lap count

- `TrackDefinition` gets free control points (`points`) and shape helpers (figure-eight, cloverleaf) in addition to the ring.
- Lap count per track chosen so that the AI opponent needs about 1:20 to 1:40 (measured in time-lapse).

## 11. Meadow: random sequence

- Random number generator restarted on every visit; starting spot and first activity of each dragon are random.

## 12. Meadow: stable roof

- Roof with its ridge crosswise to the viewing direction; activity "roof": fly there, land on the ridge,
  look around, fly off again.

## 13. Meadow: ball

- `MeadowBall` with simple physics (rolling, hopping, bouncing off pond, stable, trees).
- Activity "ball": walk to the ball and nudge it. If the other dragon is free, it joins in; then
  they take turns nudging the ball to each other.

## 14. Meadow: swimming and fish

- Fish swim in circles in the pond and occasionally jump.
- Activity "swimming": walk into the pond, paddle, chase a fish and snap at it.

## 15. Meadow: birds

- A flock of birds flies a wide path over the meadow. Activity "flying along": take off, get behind the
  flock, fly along for a while, land.

## 16. Documentation

- Requirements and plans for version 1.1 (recorded retroactively) and 1.2; README links to all documents.

## Change log

| Date | Change |
|------|--------|
| 2026-11-29 | Plan created |
| 2026-11-29 | All items implemented and tested automatically; for limitations see Progress |
| 2026-11-29 | Deviation: Silvesternacht figure-eight and Wolkenreich cloverleaf adjusted in size so that the race time fits |
