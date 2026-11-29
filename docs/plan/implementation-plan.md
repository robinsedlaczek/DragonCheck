# DragonCheck – Implementation plan (Version 1)

Based on: [Requirements definition](../requirements/requirements.md)

Later versions: [Plan 1.1](implementation-plan-v1.1.md) · [Plan 1.2](implementation-plan-v1.2.md)

## Progress

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

| Phase | Content | Status | Notes |
|-------|---------|--------|-------|
| 0 | Engine, repository, requirements, plan | ✅ | Godot 4.7.2 installed via winget |
| 1 | Project skeleton, input, game state | ✅ | Xbox controller is detected; keyboard as fallback |
| 2 | Procedural dragons (red, blue) | ✅ | Glut and Azur, checked by screenshot |
| 3 | Flight model and cameras | ✅ | Chase camera, field of view widens during boost |
| 4 | Track, gates, lap logic | ✅ | automatic test run over 3 laps passed |
| 5 | Treats and headwind | ✅ | Boost 2.4 s; wind pushes back at up to 62 m/s |
| 6 | World 1: Medieval | ✅ | 1645 m per lap, race approx. 1:25–1:35 |
| 7 | World 2: Science fiction | ✅ | 1712 m per lap, race approx. 1:30–1:40 |
| 8 | Dragon meadow (Drachenwiese) with stable (start screen) | ✅ | Stations food / water trough / resting place / stable; dragons move on their own |
| 9 | Menus, HUD, split screen, race flow | ✅ | Pause, results, best times |
| 10 | AI opponent | ✅ | avoids winds, fetches treats, rubber banding |
| 11 | Sound (procedural) | ⚠️ | generated and loaded without errors, but not yet tuned by ear |
| 12 | VR mode and export (Windows, Quest 3) | ⚠️ | Windows EXE built and launched (race, menu, split screen checked). VR code and Quest preset done, but not tested without a headset and Android SDK |
| 13 | Testing, polish, documentation | ⚠️ | automated tests and README done; playtest with controller by humans is still pending |

### Measured (Windows, RTX 4000 Ada, 1600×900, VSync off)

| Scene | fps |
|-------|-----|
| Dragon meadow | 104 |
| Medieval, 1 player | 113 |
| Science fiction, 1 player | 184 |
| Science fiction, 2 players (split screen) | 184 |

### Open items

- **Playtest:** tune the control feel (agility, speed, strength of the headwind) with real players.
- **VR:** test on the headset (seat position, readability of the display panel, frame rate). The Quest build needs the Android SDK, a JDK and the OpenXR Vendors plugin.
- **Collisions:** terrain, castle, rock islands and skyscrapers are obstacles; gates, trees and village houses are not yet.
- **Movement of the dragons:** wings and legs are rigid parts without knees and elbows; walking and lying down therefore look somewhat stiff. A skeleton with more joints would look more natural.

## 1. Architecture

### 1.1 Technical basis

- **Engine:** Godot 4.7.2, language GDScript.
- **Renderer:** Forward+ on Windows (shadows, SSAO, volumetric fog, glow, ACES tonemapping),
  Mobile renderer on Android/Quest 3 (effects reduced). Switching via platform overrides in
  `project.godot`.
- **Procedural:** All meshes are created at runtime in code (`SurfaceTool`/`ArrayMesh`), all
  surfaces via shaders with noise functions. There are no texture or model files.
- **Scenes:** There is only one start scene (`main.tscn`). Everything else is built by scripts.

### 1.2 Directory structure

```
docs/requirements/      requirements
docs/plan/              this plan
game/                   Godot project
  project.godot
  main.tscn             start scene (root node + script only)
  data/dragons/*.tres   dragon definitions (one dragon = one file)
  shaders/              sky, terrain, scales, wing membrane, water, grass, city, wind, ...
  scripts/
    core/               autoloads: Game (state), Players (input), Sfx (sound), Save
    util/               MeshKit (mesh building blocks), Mat (materials), SkyKit (sky/environment)
    dragons/            DragonDefinition, DragonCharacter, DragonBuilder, DragonVisual
    race/               TrackDefinition, TrackPath, Gate, Treat, WindZone, Racer, AIPilot, RaceScene
    worlds/             WorldBase, MedievalWorld, SciFiWorld, MeadowWorld
    ui/                 MainMenu, Hud, PauseMenu, Results
    vr/                 VrRig
tools/                  launch scripts (editor, game, VR, screenshots)
```

### 1.3 Central building blocks

| Building block | Responsibility |
|----------------|----------------|
| `Game` (autoload) | Game state: mode, player slots (dragon, input device), selected track, scene change meadow ↔ race, settings |
| `Players` (autoload) | Input per player directly from the assigned device (controller ID or keyboard mapping); controller detection |
| `Save` (autoload) | Best times and settings in `user://dragoncheck.json`; prepared for dragon states |
| `DragonDefinition` (Resource) | Data of a dragon: colors, wing dimensions, horn type, tail type, flight values, `DragonCharacter` |
| `DragonCharacter` (Resource) | Placeholder for later: temperament, favorite food, needs |
| `DragonBuilder` | creates the dragon model from a definition (body, head, horns/antlers, wings with claws, legs, tail tip) |
| `DragonVisual` | Nodes of the model + animation (flight, standing, eating) |
| `TrackDefinition` | Data of a track: control points, laps, gates, treats, wind zones, world |
| `TrackPath` | closed spline; queries: position/direction at a track meter, nearest track meter |
| `Racer` | a dragon in the race: flight physics, boost, wind, progress, laps |
| `RaceScene` | builds world + track, countdown, ranking, finish, results |
| `WorldBase` | common world interface: terrain height, sky, environment, gate/treat style |

### 1.4 Extensibility (for Version 2)

- **New dragon:** new `.tres` file in `data/dragons/`. The registry reads the directory.
  The appearance results from parameters; new body parts go into the `DragonBuilder` as a variant
  (e.g. a further horn type).
- **Characters:** `DragonCharacter` is already attached to every definition; `Save` has a section per
  dragon for states (hunger, thirst, tiredness, affection).
- **Home areas:** The meadow consists of `Station` nodes (food, water, rest) with a type and a
  standing point. Dragons choose stations via the same interface that the player will use later.
- **New track:** new `TrackDefinition` + world script, entry in the track list.

## 2. Phases in detail

### Phase 1 – Project skeleton, input, game state
- `project.godot`: name, start scene, autoloads, renderer + platform overrides, window 1920×1080.
- `Players`: device detection (`Input.joy_connection_changed`), assignment, axes with dead zone,
  keyboard fallback (player 1: WASD + Space/Shift, player 2: arrow keys + Ctrl/Shift on the right).
- `Game`: modes, slots, scene change, command-line options for automatic tests
  (`--race=medieval`, `--shot`, `--players=2`).
- `Save`: load/save JSON.
- **Acceptance:** The project starts without errors, controllers are detected and reported in the log.

### Phase 2 – Procedural dragons
- `MeshKit`: tube along a curve with elliptical cross-sections (loft), cone/claw, sphere,
  wing membrane surface, box, all with normals and UVs.
- Body: loft from the tail tip over the torso and neck; head with snout, jaw, eyes, nostrils.
- Back spikes along the spine.
- Wings as a chain of joints: shoulder → upper arm → wrist with **claws** → fingers with wing membrane.
  Two joints per wing (shoulder, wrist) for wing beat and standing pose.
- Hind legs with clawed feet, which can be tucked up in flight.
- Variants: tail tip `SPIKE` (red dragon), horns `ANTLERS` (blue dragon, brown),
  horns `CURVED`.
- Shader `dragon_skin`: procedural scales (cellular noise), light belly, sheen;
  shader `wing_membrane`: veins, translucency against the light.
- Definitions: `ember.tres` (red: large wingspan, slim wings), `azur.tres` (blue: wings long
  and sturdy, antlers brown).
- **Acceptance:** Screenshots of both dragons in flight and standing; features according to D-02 to D-04
  recognizable.

### Phase 3 – Flight model and cameras
- Arcade flight: permanent forward flight, yaw/pitch via the stick, automatic roll in turns,
  throttle/brake, speed limits per dragon, soft limit downward (terrain) and upward.
- Chase camera with spring damping, field of view widens during boost.
- **Acceptance:** The dragon can be flown freely with controller and keyboard.

### Phase 4 – Track, gates, lap logic
- `TrackPath` from control points (closed Catmull-Rom spline, sampled in advance).
- Gates along the track, the style comes from the world. The next gate is highlighted.
- Progress per dragon via track meters; a gate counts if it is flown through within the corridor.
- Leaving the track: hint, after 4 s reset to the last gate.
- Laps, finish detection, ranking.
- **Acceptance:** A race over 3 laps is counted and finished correctly.

### Phase 5 – Treats and headwind
- `Treat`: floating, rotating, glowing; collecting → boost 3 s; reappears after 6 s.
- `WindZone`: visible wind tube (shader with moving stripes + particles); inside it the dragon is
  pushed against its direction of flight; placed with a sideways offset so that it can be avoided.
- **Acceptance:** Boost and being pushed back can be felt and are visible in the HUD.

### Phase 6 – World 1: Medieval
- Terrain from noise (hills, mountains, valley with lake), shader with grass/rock/snow by height and slope.
- Castle on the hill (towers, walls, battlements, flags), village, windmill, forest (MultiMesh),
  floating rock islands, water shader, cloudy sky at golden hour.
- Gates: stone rings with banners and torches. Treat: roast drumstick.
- Track: approx. 1.35 km circuit around the castle, through the valley and between the rock islands; 3 laps.

### Phase 7 – World 2: Science fiction
- Night city: skyscrapers with glowing-window shader (MultiMesh), glowing ground with line grid,
  hover platforms, energy lanes, planets/stars/nebulae in the sky shader.
- Gates: neon rings. Treat: energy fruit.
- Track: approx. 1.4 km circuit through street canyons and around the central tower; 3 laps.

### Phase 8 – Dragon meadow with stable
- Meadow with grass (MultiMesh + wind shader), flowers, trees, fence, stable (wood, gable roof, hay),
  pond, feeding trough, resting place – each as a `Station`.
- Dragons stand on wing claws and hind legs, breathe, look around, eat/drink.
- Serves as the background for the main menu and the results.

### Phase 9 – Menus, HUD, split screen, race flow
- Main menu (operable with the controller): mode, dragon selection per player, track, options, start.
- Split screen: one `SubViewport` per player with its own camera on the same 3D world.
- HUD per player: lap, position, time, speed, boost bar, hints, countdown.
- Pause menu, results screen with best time.

### Phase 10 – AI opponent
- Follows the spline with look-ahead, avoids wind zones, heads for treats, slight rubber banding.

### Phase 11 – Sound
- Procedurally generated sounds (no audio files): rushing air, wing beat, treat, boost,
  countdown, finish fanfare.

### Phase 12 – VR and export
- `VrRig`: OpenXR start, `XROrigin3D` on the dragon's back, 3D HUD.
- Launch on Windows with `--xr-mode on` (Quest 3 via Link/Air Link) – launch script in `tools/`.
- `export_presets.cfg` for Windows and Android/Quest 3; instructions for the Quest build.

### Phase 13 – Testing, polish, documentation
- Automatic test runs with screenshots (meadow, both tracks, split screen).
- Performance check, bug fixing, README with instructions for launching and playing.

## 3. Risks

| Risk | Countermeasure |
|------|----------------|
| Quest 3 build needs Android SDK, JDK and export templates | Project and preset are prepared; the build itself is documented. VR is made runnable via OpenXR on Windows (Link). |
| Procedural dragons look too angular | High resolution of the lofts, smooth normals, scale shader; if necessary, later replacement by modeled assets without changing the game logic (`DragonVisual` encapsulates the model). |
| Performance in split screen | Effects graded per mode (fog/SSAO reduced in split screen). |
| Photorealism limited without textures | Focus on light, sky, fog, materials; textures can be added later. |

## 4. Change log

| Date | Change |
|------|--------|
| 2026-11-28 | Plan created, phase 0 completed |
| 2026-11-28 | Phases 1–10 implemented and tested automatically; phases 11–13 with limitations (see Progress) |
| 2026-11-28 | Windows EXE exported (`build/windows/DragonCheck.exe`), starts in full screen, F11 toggles |
| 2026-11-28 | Bug fixed: the controller's A button did not confirm in menus (Godot binds `ui_accept` to the keyboard only). A is now bound for all controllers; test via `--press-a` |
| 2026-11-29 | Dragon meadow brought to life: dragons eat, drink, walk, fly, sleep under the tree and go into the stable (`MeadowDragon`). Animation extended with walking, sleeping, taking off and landing. Endurance run over 10 game minutes without errors |
| 2026-11-28 | Deviation from the plan: track length increased to approx. 1.65 km and treats reduced so that a race lasts about 1.5 minutes |
