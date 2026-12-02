# DragonCheck – Implementation Plan Version 1.6

Basis: [Requirements Version 1.6](../requirements/requirements-v1.6.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Camera perspectives with RB (CA-01 to CA-06) | ✅ | four views per player, remembered; 8 tests; screenshots of all four |
| 2 | Breathing fire and ice with LT (BR-01 to BR-05) | ⚠️ | works and is tested (10 tests); how wide the stream should be and how strongly it should slow down needs a playtest |
| 3 | Figures: two riders and the king (RI-01 to RI-03) | ⚠️ | simple jointed figures in the style of the game; recognizable by colors, hair and what they carry, but no likeness of the faces |
| 4 | Riders on the dragons in the race (RI-04, RI-05) | ✅ | each rider on her own render layer; hidden for the VR player |
| 5 | Victory ceremony with riders and king (V-10 to V-12) | ✅ | winning rider jumps on the podium, losing rider at her dragon's head, king salutes |
| 6 | House of the riders with lettering; riders in front of it (A-50 to A-54) | ✅ | house at (-98, 16), gate in the fence; the king visits on about 45 % of the visits |
| 7 | Start sequence (ST-01 to ST-04) | ⚠️ | about 11 seconds; tested step by step; seen only in slow screenshot runs, not yet at full speed |
| 8 | Tests, documentation, EXE (D-30, T-10) | ✅ | 35 new tests (211 in total); README and test coverage updated; EXE rebuilt |

## 1. Camera perspectives

- `ChaseCamera.view`: `DRAGON` (tip of the snout), `RIDER` (eyes of the rider), `CLOSE` (close behind,
  whole dragon visible), `FAR` (as before). Each view is a camera position and a look-at point in the
  coordinates of the dragon; switching blends smoothly.
- `Players.view_pressed(player)`: RB on the controller of the player, C or Page Down on the keyboard.
- `RaceScene` switches the view of the player's camera, shows the name of the view briefly in the HUD
  and saves the choice per player (`view_p1`, `view_p2`).
- In the rider view the player's own rider is not drawn: every rider lies on a render layer of its own,
  and the camera leaves out the layer of its own rider.

## 2. Breath

- `Pilot.breath()`; `HumanPilot` reads LT (keyboard F / End), the brake no longer reads LT.
- `Racer.breathing` and `Racer.chilled` (inside a stream). `RaceScene` checks every frame which dragon
  lies in whose stream: within `Breath.RANGE` and inside a cone around the direction of flight.
- A dragon that is hit: its target speed drops to `Breath.SLOW_FACTOR` × cruising speed and it brakes
  hard; a short message and a rumble tell the player.
- `Breath` (script `race/breath.gd`): the visible stream at the dragon's mouth – particles in fire colors
  for Glut, pale blue icy mist for Azur; the kind comes from `DragonDefinition.breath`.
- The jaw opens while breathing.
- `AiPilot` breathes when a dragon is ahead in its stream; in "Einfach" in short bursts.

## 3. Figures

- `RiderDefinition` (look) and `RiderVisual` (script `riders/rider_visual.gd`): a jointed figure built
  from simple shapes – torso, head, hair, arms and legs with two joints each, cloak – plus the things
  each figure carries. Poses are blended as with the dragons: standing and talking, walking, riding,
  cheering with jumps, comforting, applauding.
- `Riders` (script `riders/riders.gd`): the three figures and which rider belongs to which dragon.

## 4. Riders in the race

- `Racer` seats the rider on the dragon's back at the saddle; she leans into curves with the dragon.
- Not drawn for the VR player's own dragon.

## 5. Victory ceremony

- Winner's rider next to her dragon on the podium, jumping in time with it; loser's rider next to her
  dragon on the floor, one hand on its neck. The king stands beside the podium and applauds.

## 6. House

- `MeadowWorld._riders_house()`: white house with a blue roof left of the meadow, a little larger than
  the village houses, brown door, one window on each side of the door; lettering as real 3D letters in
  a flowing script font with the rust shader. A gate in the fence in front of it.
- The two riders stand to the left and right of the door in the talking pose.
- The king stands near the house on some visits.

## 7. Start sequence

- `Departure` (script `worlds/departure.gd`), started by `MeadowScene` when a race or training begins:
  the menu disappears, the dragons taking part wait at the gate, the riders walk to them, mount, the
  dragons take off and fly away; then the picture fades to the race.
- `MeadowDragon` gets a scripted mode for this (stand at a spot, take off in a direction).
- A skips; the test option `--no-intro` leaves the sequence out.

## 8. Tests and documentation

- New test files for camera, breath, riders, house and start sequence; README, test coverage and this
  plan are kept up to date.

## Open items

- **Playtest:** nothing of this version has been played by people yet. Open questions for the playtest:
  is the breath too easy or too hard to land, does being slowed down feel fair, are the two views on the
  dragon pleasant in curves, is the start sequence too long?
- **Braking:** LT no longer brakes (it breathes); braking is on B and X. Players who are used to LT have
  to relearn this.
- **Figures:** the faces are plain (eyes, nose, glasses); hair, clothes and equipment carry the likeness.
  Which rider is Berenike and which is Antonia is not fixed anywhere in the game.
- **Breath seen from behind:** the player looks along their own stream, so it appears as a glowing cloud
  ahead of the dragon rather than as a long jet. From the side it is a jet.
- **Start sequence:** the dragons are placed at the gate with a cross-fade, whatever they were doing
  before. In VR there is no sequence.
- **King on the meadow:** when he visits he simply stands near the house.
- **AI dragons in autopilot runs** tend to fly on top of each other; this was so before and is unchanged.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-02 | Plan created |
| 2026-12-02 | Camera perspectives and breath built |
| 2026-12-02 | Deviation: the breath stream is fixed to the dragon's head (it does not trail behind in the air), because a free stream was left behind at racing speed |
| 2026-12-02 | Deviation: the AI opponent breathes only at players, not at other AI opponents – otherwise the automatic races used by the tests and the benchmark would change |
| 2026-12-02 | Figures, riders in the race and at the ceremony, house, start sequence built |
