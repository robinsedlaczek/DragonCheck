# DragonCheck – Dragon Racing in the Sky

**Produced by Berenike and Papi.**

A 3D racing game: you fly dragons in a race through rings in the sky – alone against the
computer, with two players in split screen, or in training. The game is played with controllers.

- **Engine:** Godot 4.7 (GDScript), almost everything generated procedurally; from others only photographed surfaces, the instruments of the music and a few recorded sounds (pigeon, bear, penguins, wind; see [licenses](docs/licenses.md)).
- **Platforms:** Windows (tested), Meta Quest 3 as VR single-player (prepared, not yet tested on the device).

## Documents

| Version | Requirements | Implementation plan |
|---------|---------------|----------------------|
| 1.0 Base game | [requirements.md](docs/requirements/requirements.md) | [implementation-plan.md](docs/plan/implementation-plan.md) |
| 1.1 EXE, A button, lively meadow | [requirements-v1.1.md](docs/requirements/requirements-v1.1.md) | [implementation-plan-v1.1.md](docs/plan/implementation-plan-v1.1.md) |
| 1.2 Tracks, training, settings, new user interface | [requirements-v1.2.md](docs/requirements/requirements-v1.2.md) | [implementation-plan-v1.2.md](docs/plan/implementation-plan-v1.2.md) |
| 1.3 Village, lake monster, saddles, "Schwer", Todesstern, Taubenstadt, tests | [requirements-v1.3.md](docs/requirements/requirements-v1.3.md) | [implementation-plan-v1.3.md](docs/plan/implementation-plan-v1.3.md) |
| 1.4 Snow-capped mountains, victory ceremony | [requirements-v1.4.md](docs/requirements/requirements-v1.4.md) | [implementation-plan-v1.4.md](docs/plan/implementation-plan-v1.4.md) |
| 1.5 8-bit music, result banner | [requirements-v1.5.md](docs/requirements/requirements-v1.5.md) | [implementation-plan-v1.5.md](docs/plan/implementation-plan-v1.5.md) |
| 1.6 Riders and king, riders' house, start sequence, camera perspectives, breathing fire and ice | [requirements-v1.6.md](docs/requirements/requirements-v1.6.md) | [implementation-plan-v1.6.md](docs/plan/implementation-plan-v1.6.md) |
| 1.7 House next to the stable, stroking, chimney smoke, string music (the faster flight under throttle was withdrawn) | [requirements-v1.7.md](docs/requirements/requirements-v1.7.md) | [implementation-plan-v1.7.md](docs/plan/implementation-plan-v1.7.md) |
| 1.8 Music played by recorded string instruments, license notes | [requirements-v1.8.md](docs/requirements/requirements-v1.8.md) | [implementation-plan-v1.8.md](docs/plan/implementation-plan-v1.8.md) |
| 1.9 Composed music for every track and the victory ceremony (drafts) | [requirements-v1.9.md](docs/requirements/requirements-v1.9.md) | [implementation-plan-v1.9.md](docs/plan/implementation-plan-v1.9.md) |
| 1.12 Photographed surfaces and finer models (surfaces in all worlds; dragons open) | [requirements-v1.12.md](docs/requirements/requirements-v1.12.md) | [implementation-plan-v1.12.md](docs/plan/implementation-plan-v1.12.md) |
| 1.13 Loading screens | [requirements-v1.13.md](docs/requirements/requirements-v1.13.md) | [implementation-plan-v1.13.md](docs/plan/implementation-plan-v1.13.md) |
| 1.14 Pigeons that coo and dirty the dragons; one look for menus and HUD | [requirements-v1.14.md](docs/requirements/requirements-v1.14.md) | [implementation-plan-v1.14.md](docs/plan/implementation-plan-v1.14.md) |
| 1.15 New music for the dragon meadow: harp, flute and horn instead of strings | [requirements-v1.15.md](docs/requirements/requirements-v1.15.md) | [implementation-plan-v1.15.md](docs/plan/implementation-plan-v1.15.md) |
| 1.16 Victory ceremony after the training too; a thundercloud washes the dragons after Taubenstadt | [requirements-v1.16.md](docs/requirements/requirements-v1.16.md) | [implementation-plan-v1.16.md](docs/plan/implementation-plan-v1.16.md) |
| 1.17 Pigeons in a dragon's breath fall as roast chickens (fire) or frozen packs (ice) | [requirements-v1.17.md](docs/requirements/requirements-v1.17.md) | [implementation-plan-v1.17.md](docs/plan/implementation-plan-v1.17.md) |
| 1.18 Why the picture stuttered (measured; "Standard" as fast as before again); Wolkenreich clearer | [requirements-v1.18.md](docs/requirements/requirements-v1.18.md) | [implementation-plan-v1.18.md](docs/plan/implementation-plan-v1.18.md) |
| 1.19 The picture stays smooth: the size of the 3D picture follows the frame rate | [requirements-v1.19.md](docs/requirements/requirements-v1.19.md) | [implementation-plan-v1.19.md](docs/plan/implementation-plan-v1.19.md) |
| 1.20 Burg Drachenfels: the castle is the track; moving life on all tracks | [requirements-v1.20.md](docs/requirements/requirements-v1.20.md) | [implementation-plan-v1.20.md](docs/plan/implementation-plan-v1.20.md) |
| 1.21 A plain HUD (extended display as a setting); the track miniature in 3D that turns | [requirements-v1.21.md](docs/requirements/requirements-v1.21.md) | [implementation-plan-v1.21.md](docs/plan/implementation-plan-v1.21.md) |
| 1.22 Two new tracks: Gletscherland (ice, polar bears, penguins) and Saturnringe (asteroids that hit the dragons) | [requirements-v1.22.md](docs/requirements/requirements-v1.22.md) | [implementation-plan-v1.22.md](docs/plan/implementation-plan-v1.22.md) |
| 1.23 Free flight with a hunt for points (in the training), training for two players, a board of the best results that is kept | [requirements-v1.23.md](docs/requirements/requirements-v1.23.md) | [implementation-plan-v1.23.md](docs/plan/implementation-plan-v1.23.md) |
| 1.24 Free flight without rings; flying objects with a ring of light, points shown where they are won; shot objects turn into something that fits the world; the breath sets trees and buildings on fire or ices them | [requirements-v1.24.md](docs/requirements/requirements-v1.24.md) | [implementation-plan-v1.24.md](docs/plan/implementation-plan-v1.24.md) |
| 1.11 More photorealistic graphics, as far as performance allows | [requirements-v1.11.md](docs/requirements/requirements-v1.11.md) | [implementation-plan-v1.11.md](docs/plan/implementation-plan-v1.11.md) |
| 1.10 Animated splash screen | [requirements-v1.10.md](docs/requirements/requirements-v1.10.md) | [implementation-plan-v1.10.md](docs/plan/implementation-plan-v1.10.md) |

Tests: [Test coverage](docs/tests/test-coverage.md) · Draft: [Performance testing concept](docs/tests/performance-concept.md) · [Open performance optimizations](docs/tests/performance-backlog.md) ·
Licenses: [Components from others](docs/licenses.md)

## Getting started

| What | How |
|-----|-----|
| Start the game (finished EXE, full screen) | Double-click `build\windows\DragonCheck.exe` |
| Start the game from source (full screen) | Double-click `DragonCheck.bat` |
| Start VR (Quest 3 via Link / Air Link, SteamVR …) | Double-click `DragonCheck-VR.bat` |
| Open the project in the editor | Double-click `Editor.bat` |
| Run the automated tests | Double-click `run-tests.bat` |
| Measure the frame rate (about 25 minutes, rendered on screen) | Double-click `run-benchmark.bat` |

The scripts look for the engine installed with `winget install GodotEngine.GodotEngine`.

## Controls

| Action | Controller | Keyboard player 1 | Keyboard player 2 |
|--------|-----------|--------------------|--------------------|
| Steer, climb, descend | Left stick | W A S D | Arrow keys |
| Throttle (powerful wing beat) | RT or A | Space | Enter |
| Brake | B or X | Shift | Backspace |
| Breathe fire (Glut) or ice (Azur) | LT | F | End |
| Change the camera perspective | RB | C | Page Down |
| Pause | Start | Esc | Esc |
| Menu | Stick / D-pad, A = confirm, B = back | Arrow keys, Enter, Esc | |
| Full screen / window | | F11 | |

- Controller 1 belongs to player 1, controller 2 to player 2. If a controller is missing, that player uses the keyboard.
- The dragon flies forward on its own and levels out when you let go of the stick.

## Menu

- **"Rennen · 1 Spieler":** against a dragon controlled by the computer.
- **"Rennen · 2 Spieler":** two players in split screen.
- **"Training":** without a computer dragon, alone or for two players ("Spieler"), with a free choice
  of track and dragon. "Art" chooses between a race and the free flight ("Freiflug").
- **"Bestenliste":** the five best race times and the five best free-flight results of every track,
  each with the dragon and the day. They are kept in the save file.
- **"Einstellungen":** difficulty level and "Stick nach oben" (climb or descend), separately for player 1 and player 2.

In a race the track is drawn at random: before the start, a wheel of fortune shows all tracks as small
cards and stops on one of them.

### Free flight ("Freiflug")

Two minutes of flying freely through a world (up to about 300 m from the track) to collect points:

- **Flying objects:** every world has two kinds of its own, a common one (10 points) and a rare one
  (30 points) – paper kites and a golden weathercock over the castle, balloons and a golden doughnut
  over Berlin, snowballs and ice crystals in Gletscherland, comets and satellites in the Saturnringe
  and so on. Each one carries a pulsing ring of light (white, the rare one golden), so that it is
  seen from afar. The breath of the dragon (LT) shoots them down; flying into one counts as well. In
  Taubenstadt every pigeon of the flocks gives 5 points.
- **Shot down:** an object that is shot turns into something else that falls from the sky – by fire
  something else than by ice, fitting the world: the golden weathercock becomes a roast chicken or a
  frozen pack, a balloon bursts into confetti or becomes an ice-cream cone, a snowball melts into
  drops or becomes a snowman, a rocket goes off as fireworks or falls as a dud in a block of ice,
  a comet becomes a shooting star or a lump of ice. An object that is only touched bursts in sparks.
- **Points in the air:** where points are won, the number rises as glowing writing ("+30 ×2").
- **Series:** objects shot down within 4 seconds of each other count double, from the third on triple.
- **Treats:** 3 points and the turbo.
- **The rings play no role** in free flight and are not shown.
- **Fire and ice on the world:** trees, buildings and rocks in a stream of fire start to burn, in a
  stream of ice they are iced over (for about 20 seconds; fire melts ice, ice puts out fire). It
  gives no points – it is just for fun.

Points and the time left are always on the screen; the miniature shows the flying objects as dots.
For two players the flight runs on the split screen, and whoever has more points wins. Free flight is
part of the training for now; it becomes a mode of the real game after it has been tried out.

![Flying objects with their ring of light, and what a shot one turns into](docs/images/free-flight-objects.png)

![Balloon and golden doughnut turned into ice-cream cones by ice](docs/images/free-flight-remains.png)

![Trees on fire and iced over](docs/images/free-flight-blaze.png)

## Rules of the game

- **Treats:** flying through one gives a short **boost**. They are back at once – the dragon behind gets one too.
- The **next ring** glows, in a style that matches the track (torchlight, neon, rainbow …).
- **Headwind** (wind tubes): pushes the dragon back – dodge sideways!
- Anyone who strays too far from the track is reset after 4 seconds.
- Each player sees a **track map** at the bottom right with both dragons.
- Best times are saved per track.
- **Breath:** Glut breathes fire, Azur icy gas – anywhere, at any time, for as long as the button is held.
  A dragon inside the stream slows down for as long as it is hit. The AI opponent uses its breath
  against players too.
- **Camera:** four perspectives, switched per player: as the dragon itself, as the rider on its back,
  close behind the dragon, and further behind (as before). The choice is remembered.
- Before every race a short **start sequence** plays on the dragon meadow: the riders walk from their
  house to their dragons, mount and fly off. A skips it.
- In Taubenstadt the **breath** of a dragon hits the pigeons: fire lets them fall as roast
  chickens, ice as frozen packs.
- After a race in Taubenstadt a **thundercloud** drifts over the victory ceremony and rains the
  dirty dragons clean. The ceremony follows every race, also the training flown alone.
- After a race there is a **victory ceremony**: the picture fades over to a festive platform above the
  start ring. The winner stands on the podium with a crown and a garland of flowers, hops and cheers,
  fireworks go off – and the loser stands next to it, crestfallen. After about 7 seconds (or with A)
  the result appears.
- The **result** is a tall banner of dragon leather at the right edge of the screen: place, name and time
  of each dragon, best time, and the menu. The middle of the picture stays free.
- **Graphics:** three levels in the settings ("Grafik"): Standard, Hoch (the start setting: finer
  shadows, haze, softer light in corners, photographic colors; large screens are upscaled;
  photographed surfaces in all worlds) and Ultra
  (bounced light, reflections, blur in the distance – for strong graphics cards).
- **Splash screen:** the game opens with a short animation – a golden ring in the night, the two
  dragons fly through it towards the viewer one after the other, then the title appears. The finished picture waits for a key or button
  ("Drücke eine Taste") and then fades over to the dragon meadow.
- **Music:** all music was composed for the game, written as notes and played by recorded instruments
  (sound files). On the dragon meadow a calm, bright hymn plays: harp, flute and horn, with only a
  quiet bed of cellos. In a race every
  track has a piece of its own from the start signal on – a dance with flute and harp at the castle, a
  brass band in Berlin, a waltz with bells on New Year's Eve and so on – and a fanfare follows at the
  victory ceremony. The pieces of the tracks and the fanfare are drafts of version 1.9.
  Music can be switched off under "Einstellungen" → "Musik".
- **Licenses:** "Einstellungen" → "Lizenzen" shows which components from others are in the game (the
  engine and the recorded instruments) with their license texts; the stick scrolls the text.

| Difficulty level | Rules |
|---------------|--------|
| **"Einfach"** | The rings only show the way. |
| **"Normal"** | Anyone who flies into the frame of a ring bounces off and slows down. Every ring must be flown through – otherwise you go back 100 m. |
| **"Schwer"** | Like "Normal", and the rings are alternately larger and smaller. |

## Tracks

Every track has moving life that fits it (scenery, it does not touch the race): guards, people, carts
and ravens at the castle, flying cars on air lanes in Neonstadt, cars, buses and boats in Berlin,
villagers with lanterns and a horse sleigh in the Silvesternacht, pterosaurs and fire birds at the
volcano, winged unicorns and airships in the Wolkenreich, fighter squadrons at the Todesstern, traffic
and market-goers in Taubenstadt.

| Track | World | Course | Laps | Treat |
|---------|------|---------|--------|----------|
| Burg Drachenfels | Middle Ages: a large castle, village, floating rocks | through the Drachentor into the courtyard, twice around the keep, along the outside of the walls, over the village | 3 | Roast drumstick |
| Neonstadt Orbit 7 | Science fiction: city at night | Circuit through street canyons | 3 | Energy fruit |
| Berlin | Brandenburg Gate, cathedral, TV tower, Spree, Reichstag, Victory Column | long course from west to east and back | 1 | Berlin doughnut |
| Silvesternacht | Starry night, fields, fireworks, village, cow pasture | figure eight lying on its side | 2 | Cinnamon star |
| Vulkaninsel Feuerschlund | Island with volcano, lava lake and lava flows | around the mountain and straight through the crater | 2 | Fire fruit |
| Wolkenreich | Sea of clouds, castle island, rainbows, balloons | Cloverleaf with three crossings | 2 | Cotton candy |
| Todesstern | Star Wars: gloomy space station, equatorial trench, exhaust port, superlaser | over the trenches, through the narrow trench and the dish | 1 | Star cookie |
| Taubenstadt | Big city full of pigeons, market square with fountain, town hall, cathedral | skewed figure eight above the fountain | 2 | Pretzel |
| Gletscherland | Land of ice at sunset: glaciers, snowdrifts, rock edges, polar bears and penguins, light snowfall | low loop through gorges of ice and through a hole in a snowdrift | 2 | Frozen fish |
| Saturnringe | Inside the ring of Saturn, the half-lit planet in the background; flying rocks slow down a dragon they hit (no headwind) | winding lap around large asteroids | 2 | Ice crystal |

A race takes the AI opponent between about 1:00 and 1:40 minutes.

## Dragons

*Glut* (red, tail spikes, large slender wings) and *Azur* (blue, brown stag antlers, long
powerful wings). Both are wyverns with claws on their wings and stand on the ground on wing claws
and hind legs. Both wear a saddle and bridle made of leather: Glut a narrow racing saddle, Azur
a wide trail saddle with a blanket roll.

## Riders and king

Each dragon has a rider, modeled after a picture: the rider of Glut wears a purple robe and glasses and
carries a staff with a glowing orb; the rider of Azur has long blond hair, pointed ears, a golden circlet,
and a bow with a quiver. They sit on their dragons in the race and stand next to them at the victory
ceremony – the winner jumps for joy, the loser comforts her dragon. The king, in blue armor with a
crown and a large sword, is the game master: he salutes at the ceremony, sees the riders off before a
race and visits the dragon meadow now and then.

## Dragon meadow

The start screen is the dragon meadow (Drachenwiese) with stable, feeding trough, lake and hay nest under
the tree. It lies in the middle of a village with half-timbered houses and a church. To the left of the dragon stable stands the white house of the
riders with its blue roof and a smoking chimney; the two stand talking in front of the door, and every
now and then one of them walks over to her dragon, strokes it and walks back. Far behind the
village huge snow-capped mountains rise up, with dark clouds around the highest peak. A lake monster lives
in the lake: it surfaces and dives, sometimes snaps at a dragon that is drinking or swimming – always
missing – and sometimes the dragon fights back.
The dragons keep themselves busy there, in a different, random order on every visit:
eating, drinking, walking around, flying a lap, landing on the stable roof, flying along with the
flock of birds, swimming in the lake and snapping at fish, playing with the ball (also as a pair), sleeping
under the tree and going into the stable. If you select a dragon in the menu, the camera follows it.

## Project structure

```
docs/                  requirements and implementation plans per version
external/              downloaded recordings of instruments (not in the Git repository, see "Music")
game/                  Godot project
  audio/music/         finished pieces of music as Ogg files (rendered by tools/render-music.sh)
  data/dragons/        one dragon = one .tres file
  shaders/             procedural surfaces (scales, sky, terrain, city, lava, fireworks …)
  scripts/audio/       sound generators (8-bit, string ensemble) and the pieces of music
  scripts/core/        game state, input, sound, save file
  scripts/dragons/     definition, model generator, animation
  scripts/race/        tracks, flight physics, treats, headwind, AI opponent, race scene
  scripts/riders/      figures: the two riders and the king
  scripts/worlds/      the ten race worlds and the dragon meadow (dragons, ball, birds, fish, lake monster)
  scripts/ui/          design (UiKit), menus, displays, track map, wheel of fortune
  scripts/vr/          VR mode
  tests/               automated tests (not in the EXE)
tools/                 helper scripts
  music/               renders the music with recorded instruments (Python)
THIRD-PARTY-LICENSES.txt   license texts that go with every copy of the game
```

## Extending

**New dragon:** copy `game/data/dragons/ember.tres`, change `id`, names, colors and build.
The dragon appears automatically in the menu and on the meadow.

**New track:** add a definition in `scripts/race/tracks.gd` (course via `ring`, `points`,
`figure_eight` or `trefoil`, plus treats and winds) and derive a world script from `WorldBase`.
The track appears automatically in training and in the wheel of fortune, and the tests `test_tracks` and
`test_worlds` check it automatically as well (course clear, complete race at all difficulty levels).

**New activity on the meadow:** add an entry to `PLANS` in `scripts/worlds/meadow_dragon.gd`
and the sequence of steps in `_plan()`.

## Windows build (EXE)

After the build, the finished EXE is at `build/windows/DragonCheck.exe` – a single file
(approx. 111 MB) that runs without an installed engine. The `build/` folder is not in the Git repository.

```sh
tools/build-windows.sh
```

The script also puts `THIRD-PARTY-LICENSES.txt` next to the EXE; pass it on together with the EXE. It
holds the license texts of the engine and the credit for the recorded instruments. The game shows the
same text under "Einstellungen" → "Lizenzen" (see [Components from others](docs/licenses.md)).

This requires the export templates for Godot 4.7.2 in `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
On another machine: start `Editor.bat`, *Editor → Manage Export Templates → Download*.

## Music

A piece is written as notes in the game: the meadow, the pieces of the tracks and the fanfare of the
victory ceremony in `scripts/audio/scores.gd` (the notation is
explained at the top of that file: instruments, chords, melody, patterns such as harp waves, and
percussion). The game plays the sound file `game/audio/music/<id>.ogg` if there is one; a piece
without a file is computed by the game (8-bit pieces, or for the meadow the former piece for strings in `scripts/audio/string_pieces.gd`).

The sound files are rendered from the notes with recorded instruments of the VSCO-2 Community Edition
(CC0): strings, harp, woodwinds, brass, mallets and percussion.

```sh
tools/music/setup.sh              # once: Python environment and the recordings (about 2.8 GB, into external/)
tools/render-music.sh             # renders all pieces and prints a report with checks by numbers
tools/render-music.sh berlin      # only one piece (or several ids)
```

After changing the notes, render again – the test `test_music` fails as long as a sound file does not
fit the notes. Instruments, levels and the place of each part are written in the piece itself (`parts`).
`tools/music/samples.py` lists the instruments and percussion that can be named.

To use music from elsewhere, put an Ogg file named after the piece into `game/audio/music/`
(`meadow.ogg`, or the id of a track such as `medieval.ogg`, or `victory.ogg`) and note its source and
license in [docs/licenses.md](docs/licenses.md).

## Meta Quest 3 (standalone app)

The project is prepared (the mobile renderer and OpenXR are enabled for Android, an export preset
"Meta Quest 3" is included). The build still needs tools that are not in the repository:

1. Install Android Studio (SDK, NDK) and a JDK 17; enter the paths in the Godot editor settings.
2. Download the export templates in the editor (so far only the Windows templates are installed) and run *Project → Install Android Build Template*.
3. In the AssetLib, install and enable the **Godot OpenXR Vendors** plugin.
4. *Project → Export → Meta Quest 3* → build the APK and load it onto the Quest via USB.

## Automated tests

```sh
tools/run-tests.sh           # all 235 tests, about one minute
tools/run-tests.sh meadow    # only test files whose name contains "meadow"
```

The tests run headless in the engine and simulate races and the meadow in fixed time steps.
They use their own save file; best times and settings remain untouched.
What is checked and what is not is described in the [test coverage](docs/tests/test-coverage.md).
Every new feature gets its own tests in `game/tests/`.

### Measuring the frame rate

```sh
tools/run-benchmark.sh                     # all scenes, about 25 minutes
tools/run-benchmark.sh "" --bench-quick    # quick run: 10 instead of 30 seconds per scene, about 10 minutes
tools/run-benchmark.sh "" --gfx=ultra      # with another level of graphics, or single steps: --gfx=sdfgi,ssr
tools/run-benchmark.sh pigeons             # only scenes whose id contains "pigeons" (also: meadow, split, single)
```

The benchmark run plays every track single-player and two-player, plus the dragon meadow – in full screen,
once at full resolution and once with the 3D image at half size. The AI pilot flies, V-Sync is off.
The report with a traffic-light rating per scene lands in `docs/tests/benchmarks/` (readable as `.md`, all numbers as `.json`).

For the numbers to be right: plug in the power supply, keep the game window in the foreground, do not
lock the screen, do not use the mouse or keyboard. Esc aborts. Targets and background are described in the
[performance testing concept](docs/tests/performance-concept.md).

### Recorded sounds

The cooing in Taubenstadt, the growling bear, the penguins and the howling wind of the ice track
are CC0 recordings from Freesound; the cut pieces are part of the repository (`game/sounds/`,
listed in `game/sounds/sources.json`). To make them again:

```sh
python -I tools/sounds/fetch.py                           # downloads the recordings into external/sounds/
tools/music/.venv/Scripts/python -I tools/sounds/cut.py   # cuts the pieces into game/sounds/
```

### Photographed surfaces

The surfaces of the worlds (from the graphics level "Hoch" on) are CC0 pictures from Poly Haven and
ambientCG. They are part of the repository (`game/textures/`); these tools fetch and prepare them again:

```bash
python -I tools/textures/fetch.py    # downloads what is missing into external/textures/, copies into game/textures/
tools/textures/prepare.sh            # import settings, mean colors
tools/textures/compare.sh berlin     # comparison pictures "Standard" / "Hoch" of a world (without a name: all)
```

Further options: `--bench-seconds=<s>`, `--bench-warmup=<s>`, `--bench-scale=1,0.5` (size of the 3D image
per pass), `--windowed`, `--screen=<number>`, `--bench-out=<folder>`.

### Helpers for trial runs and screenshots

```sh
# Watch a complete race with AI pilots; --difficulty=0|1|2 ("Einfach", "Normal", "Schwer")
tools/godot.sh -- --race=deathstar --autopilot --difficulty=2
# Menu: preselect page and row, simulate the A button after 2 seconds
tools/godot.sh -- --page=race1 --menu=2 --press-a=2 --roulette-track=pigeons
# Dragon meadow without menu; the lake monster attacks as soon as the first dragon drinks (snap = snap only)
tools/godot.sh -- --no-menu --meadow-plan=drink --monster=fight --meadow-log
# Dragon meadow where the riders set off to stroke their dragons almost at once
tools/godot.sh -- --no-menu --rider-visit --cam=14,16,34,-12,1,-8
# The page with the licenses
tools/godot.sh -- --page=licenses
# The splash screen: one moment as a still picture (second 6), or the start without it
tools/godot.sh -- --splash=6
tools/godot.sh -- --no-splash
# The loading screen of a track (or of the meadow: --loading), standing still
tools/godot.sh -- --loading=medieval
# A race with dragons that start dirty (pigeon droppings, 0..1)
tools/godot.sh -- --race=pigeons --autopilot --soil=0.5
# Start sequence on the meadow at once (with --training: one rider); --no-intro leaves it out
tools/godot.sh -- --depart --king=1
# Race in camera perspective 1..4, with all AI dragons breathing all the time
tools/godot.sh -- --race=clouds --autopilot --view=2 --breath
# The three figures in the showcase: --riders[=talk|walk|ride|cheer|comfort|salute]
tools/godot.sh -- --showcase --riders=cheer --cam=0.3,1.5,-14.2,0,0.95,-9
# A roast chicken and a frozen pack hanging in Taubenstadt, to look at them
tools/godot.sh -- --race=pigeons --autopilot --pigeon-things=0,120,0 --cam=0,121,7,0,120,0
# Watch the size of the picture follow the frame rate (on also in benchmark runs; off: fixed size)
tools/godot.sh -- --race=pigeons --autopilot --auto-scale=on --auto-scale-log
# Without the moving background life of the worlds (to measure what it costs)
tools/godot.sh -- --race=scifi --autopilot --no-life
# Training for two players; free flight (--hunt-seconds=<s>: another length); --show-targets puts one
# flying object of each kind in front of a camera, --show-remains=fire|ice hangs below each what it
# turns into, --show-blaze=fire|ice|both sets what stands ahead of the dragon on fire or ices it
tools/godot.sh -- --race=clouds --training --players=2
tools/godot.sh -- --race=ice --free-flight --autopilot --split --breath
tools/godot.sh -- --race=berlin --free-flight --autopilot --show-targets --show-remains=ice --shot-delay=10
tools/godot.sh -- --race=berlin --free-flight --show-blaze=both
# A page of the main menu: --page=training|board|settings|race1|race2|licenses
tools/godot.sh -- --no-splash --page=board
# The HUD with (full) or without (plain) the extended display, whatever the setting says
tools/godot.sh -- --race=medieval --autopilot --hud=full
# Jump straight to the victory ceremony (--ceremony=2: the second dragon wins); --no-ceremony switches it off
tools/godot.sh -- --race=clouds --autopilot --ceremony=2
# Screenshots (land in game/_shots/); --cam=x,y,z,targetx,targety,targetz sets a fixed camera
tools/godot.sh -- --race=pigeons --autopilot --cam=60,34,90,0,14,0 --shot=_shots/markt.png
# Both AI pilots in split screen; render the 3D image at half size
tools/godot.sh -- --race=medieval --players=2 --autopilot --split --render-scale=0.5
# Dragons in the showcase, close up
tools/godot.sh -- --showcase --cam=12.5,3.4,1.8,7.5,2.0,0.3 --shot=_shots/sattel.png
```
