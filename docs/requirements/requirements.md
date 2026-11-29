# DragonCheck – Requirements definition (Version 1)

As of: 2026-11-28 · Status: approved for implementation (per the brief, without a separate acceptance)

## 1. Vision

DragonCheck is a 3D dragon racing game. The players fly dragons in an air race on imaginative race
tracks in the air – like a car race, only in the sky. It is played with controllers, alone or locally
with two players. Between races the dragons stay on a dragon meadow (Drachenwiese) with a stable.

## 2. Target platforms and technology

| ID | Requirement | Priority |
|----|-------------|----------|
| P-01 | The game runs on Windows (10/11, 64-bit). | Must |
| P-02 | The game runs – if feasible – on the Meta Quest 3 as a VR experience in single-player mode. | Should |
| P-03 | The game is played with controllers (gamepads, e.g. Xbox/PlayStation controllers). | Must |
| P-04 | In addition, there is keyboard control as a fallback (development, missing controller). | Could |
| P-05 | The development platform (engine) is chosen so that Windows and Quest 3 are served from a single project. | Must |
| P-06 | The implementation is resource-friendly: worlds, dragons and textures are generated procedurally wherever possible. Classic assets are permitted if there is no other way. | Should |

**Order of precedence for conflicting goals** (set by the client): running on the target platforms,
the 2-player mode on Windows with 2 controllers and the look of the dragons are more important than
procedural generation.

### Platform decision

Chosen: **Godot Engine 4.7** (open source, MIT license).

| Criterion | Godot 4 | Unity 6 | Unreal Engine 5 |
|-----------|---------|---------|-----------------|
| Windows export | yes | yes | yes |
| Quest 3 (OpenXR, standalone) | yes (Mobile renderer + OpenXR Vendors plugin) | yes | yes, but heavyweight |
| Local multiplayer with 2 controllers | yes (device IDs, split screen via SubViewports) | yes | yes |
| Procedural meshes/shaders/sky | very good, entirely in code | good | good |
| Project entirely as text files (Git, automatable) | yes | partly | no |
| License/cost | free, no accounts | account + license terms | account + revenue share |
| Project size / installation effort | approx. 150 MB engine | several GB | > 50 GB |

Rationale: Godot covers both target platforms from a single project, needs no license and no
account, and the whole game (scenes, meshes, shaders) can be generated in code. This keeps the
repository small, and new dragons or tracks are created from data instead of from large asset files.

## 3. Game modes

| ID | Requirement | Priority |
|----|-------------|----------|
| M-01 | Single player: one player flies a race with one dragon. | Must |
| M-02 | Two players locally: two players fly at the same time on one Windows PC with two controllers (split screen). | Must |
| M-03 | In single player, the second dragon flies along as an AI opponent so that it is a real race. | Should |
| M-04 | VR mode (Quest 3): single player; the player rides on the dragon. | Should |
| M-05 | Online multiplayer is not part of Version 1. | – |

## 4. Dragons

All dragons are **wyverns**: two hind legs, the wings are the front legs. There are claws at the wing
joint. On the ground the dragon stands on its wing claws and hind legs.

| ID | Requirement | Priority |
|----|-------------|----------|
| D-01 | There are two playable dragons at the start. | Must |
| D-02 | **Dragon 1 (red):** red scales, one spike (barbed tip) at the end of the tail, larger wings (more wingspan), but somewhat slimmer wings in return – though not too thin. | Must |
| D-03 | **Dragon 2 (blue):** blue scales, brown horns like a stag's antlers, long wings, somewhat sturdier/broader – but not too thick. | Must |
| D-04 | Both dragons have claws on the wings and on the hind legs. | Must |
| D-05 | The dragons are animated: wing beat, tail movement, banking in turns, standing and eating poses on the meadow. | Must |
| D-06 | Each player chooses their dragon before the race. | Must |
| D-07 | Dragons are defined in a data-driven way (appearance, flight values, character data) so that new dragons can be added later without changing the program. | Must |
| D-08 | The data model already contains fields for later characters (temperament, favorite food, the needs hunger/thirst/tiredness). The game mechanics for this follow in a later version. | Should |

## 5. Race and flight

| ID | Requirement | Priority |
|----|-------------|----------|
| R-01 | The race takes place in the air. The race track is a visible course of gates/rings in the sky. | Must |
| R-02 | Sequence as in a car race: starting grid, countdown, laps, flying through the finish, award ceremony with times. | Must |
| R-03 | A race track takes about 1.5 minutes of flight time (entire race). | Must |
| R-04 | Controls: steering and climbing/descending with the left stick, accelerating and braking with the triggers. | Must |
| R-05 | The controls are beginner-friendly (automatic forward flight, no crashing, assistance when leaving the track). | Must |
| R-06 | Whoever leaves the track or misses a gate gets a hint and, if necessary, is reset to the last gate. | Should |
| R-07 | In-race display (HUD): lap, position, time, speed, boost gauge. | Must |
| R-08 | Best times per track are saved. | Should |
| R-09 | Pause menu (continue, restart, back to the meadow). | Should |

### 5.1 Treats (power-up)

| ID | Requirement | Priority |
|----|-------------|----------|
| L-01 | Treats for the dragons float in the air along the track. | Must |
| L-02 | If a dragon flies through a treat, it flies faster for a short time (boost). | Must |
| L-03 | Collected treats reappear after a short time. | Should |

### 5.2 Headwind (obstacle)

| ID | Requirement | Priority |
|----|-------------|----------|
| W-01 | There are headwind zones on the track as an obstacle. | Must |
| W-02 | If a dragon gets into a headwind, it is pushed back. | Must |
| W-03 | Headwinds are visible and can be avoided. | Must |

## 6. Race tracks and worlds

| ID | Requirement | Priority |
|----|-------------|----------|
| S-01 | **Track 1 – Medieval:** imaginative medieval world (castle, towers, village, mountains, floating rocks, banners, torches). | Must |
| S-02 | **Track 2 – Science fiction:** futuristic world (skyscrapers with glowing windows, neon rings, planets in the sky, energy lanes). | Must |
| S-03 | The same dragons are flown on both tracks. | Must |
| S-04 | The graphics are 3D and as photorealistic as possible (physically based materials, shadows, fog, sky, glow effects). | Should |
| S-05 | Worlds, sky and surfaces are generated procedurally (noise functions, shaders) to save storage space. | Should |
| S-06 | Tracks are data-driven (track points, gates, treats, winds) so that further tracks can be added. | Should |

## 7. The dragons' home (dragon meadow)

| ID | Requirement | Priority |
|----|-------------|----------|
| A-01 | There is a home for the dragons: a meadow with a stable. It is the background of the start screen and the place between races. | Should |
| A-02 | There is a feeding place, a watering place (pond/trough) and a resting place there. | Should |
| A-03 | The dragons stand there on wing claws and hind legs, move slightly and occasionally eat/drink. | Should |
| A-04 | The place is built (stations as separate objects) in such a way that feeding, watering and resting can be added as game mechanics in later versions. | Should |

## 8. Operation and menus

| ID | Requirement | Priority |
|----|-------------|----------|
| U-01 | All menus can be operated entirely with the controller. | Must |
| U-02 | Main menu: game mode (1 player / 2 players), dragon selection per player, track selection, start. | Must |
| U-03 | The game language is German. | Must |
| U-04 | Controllers are detected automatically and assigned to the players (controller 1 = player 1, controller 2 = player 2). | Must |

## 9. Non-functional requirements

| ID | Requirement | Priority |
|----|-------------|----------|
| N-01 | Smooth rendering: target 60 fps on a Windows PC with a dedicated graphics card, also in split screen. | Should |
| N-02 | VR: reduced effects (Mobile renderer), target 72 fps on the Quest 3. | Should |
| N-03 | Extensibility: new dragons, tracks and home areas can be added as data/modules. | Must |
| N-04 | The source code is kept in a local Git repository with small, fine-grained commits. | Must |
| N-05 | The implementation progress is kept up to date phase by phase in the implementation plan. | Must |

## 10. Outlook (not part of Version 1)

- Characters of the dragons (temperament, preferences, development) and further dragons.
- Further areas: the stable from the inside, the meadow as a walkable place, feeding, watering, resting.
- Further tracks and worlds.
- Online multiplayer, VR multiplayer.

## 11. Assumptions

These points were open in the brief and were settled as follows for Version 1:

1. "1.5 minutes of flight length" applies to the entire race (3 laps of about 30 seconds each).
2. "Thinner/thicker wings" is implemented as wing chord and bone thickness: the red dragon has
   slim, widely spread wings, the blue one broader and sturdier ones.
3. In 2-player mode the screen is split vertically (player 1 on the left, player 2 on the right).
4. Stick up = dragon climbs. The inversion can be set in the menu.
5. Treats are designed to suit each world (medieval: roast drumstick, science fiction: energy fruit).
6. In VR the player sits on the dragon's back (rider's perspective).
