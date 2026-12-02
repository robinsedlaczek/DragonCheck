# DragonCheck – Implementation plan Version 1.3

Basis: [Requirements Version 1.3](../requirements/requirements-v1.3.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-----------|
| 1 | Test framework and tests for the existing game (T-01 to T-04) | ✅ | 140 tests in 16 files, about 2600 checks, roughly 40 s; [Test coverage](../tests/test-coverage.md) |
| 2 | Treats reappear after 42 ms (R-10) | ✅ | the following dragon gets the same treat; the same dragon only once per pass |
| 3 | Highlight the next ring (R-11 to R-13) | ✅ | eight styles, one per world; in split screen each player sees only their own |
| 4 | Difficulty level "Schwer" (G-10 to G-13) | ✅ | rings × 1.25 and × 0.75 alternating; AI races on all eight tracks without penalties |
| 5 | Saddles and bridle (K-10 to K-12) | ✅ | racing saddle (Glut), trail saddle (Azur), leather straps on the head; screenshots checked |
| 6 | Meadow: "Drachenstall" lettering (A-36) | ✅ | 3D letters in Fraktur type made of rusty iron on a wooden sign |
| 7 | Meadow: larger lake, fish (A-31, A-32) | ✅ | radius 21 m instead of 13 m, nine fish, reeds |
| 8 | Meadow: village with church (A-30) | ✅ | about 30 half-timbered houses, church with tower, churchyard, well, path |
| 9 | Meadow: lake monster, snapping, fight (A-33 to A-35) | ✅ | closest distance in the test 3 m; it snaps at most about every two minutes |
| 10 | Track Todesstern (S-20 to S-23) | ⚠️ | 4026 m, 1 lap; the AI needs 1:08 – shorter than the targeted 1.5 minutes |
| 11 | Track Taubenstadt (S-24, S-25) | ✅ | 2724 m, 2 laps, AI 1:31; more than 1500 pigeons, more than 40 market stalls |
| 12 | Documentation, EXE (D-20) | ✅ | README, test coverage, EXE rebuilt and checked with a simulated A button |
| 13 | Addendum: slim benchmark for the frame rate (PF-01 to PF-09) | ✅ | built, 18 tests; first full run on 2026-12-02: all 16 race scenes meet the target, the dragon meadow is just below it (59.8 fps) – see the [performance concept](../tests/performance-concept.md) |
| 14 | Addendum: repository language English (D-21) | ✅ | documents, file names, launcher scripts, code comments, console output and test descriptions are in English; in-game texts stay German |

### Bugs found and fixed

The new tests uncovered bugs in the previous state (details in the
[test coverage](../tests/test-coverage.md)):

- In "Normal" the AI opponent got stuck in the headwind forever on two tracks.
- The AI opponent behaved differently depending on the frame rate.
- A dragon walked from the watering trough straight through the pond.
- Vulkaninsel had a spot that was too steep and a hairpin that was too tight.

### Open items

- **Playtest:** Everything has been checked with AI pilots, simulated inputs and screenshots, not
  by humans at the controller. This applies especially to "Schwer" (small rings) and to the flight path
  in the narrow trench of the Death Star.
- **Frame rate:** No automated test safeguards the frame rate. The key points of the
  [concept for performance tests](../tests/performance-concept.md) have been agreed (target machine,
  60 fps, warn only, slim benchmark first). The benchmark run is built (`run-benchmark.bat`);
  the first full run (2026-12-02) shows no problem in the races and the dragon meadow just below the
  target. Stage A (headless load budgets) and the comparison with earlier states are still missing.
- **Todesstern:** At a good minute, the race is the shortest. A second loop would lengthen it.
- **Pigeons:** They fly fixed circular paths and do not avoid the dragons.
- **Lake monster:** On the meadow a sound of its own is still missing (it uses existing sounds).
- **VR:** still untested.

## 1. Test framework

- Started via `tools/run-tests.sh` (or `run-tests.bat`): Godot headless with `-- --test`.
- `Game` then loads `res://tests/test_runner.gd`. The runner executes all `tests/test_*.gd`, counts
  passed and failed checks and exits Godot with code 0 or 1.
- Every test file inherits from `TestSuite` (check helpers `ok`, `eq`, `near`, …); every method `test_…` is a test.
- During a test run `Save` uses the file `user://dragoncheck_test.json` – the real save file stays untouched.
- In the tests, scenes (race, meadow) are advanced by hand in fixed time steps. This way a
  complete race runs in seconds and always in the same way.
- The tests are not part of the finished EXE (export filter).
- **Acceptance:** `tools/run-tests.sh` runs green; a deliberately wrong test makes the run fail.

## 2. Treats

- `Treat.RESPAWN = 0.042`. `Treat.try_collect(racer)` remembers which dragon is currently inside the treat;
  that dragon only gets it again after it has left it.
- **Acceptance (test):** a second dragon 0.1 s later gets the boost; the same dragon gets it only once
  per pass.

## 3. Highlight the next ring

- `RaceScene` keeps one glow ring per human player, which always sits at that player's next ring.
- Appearance per world via `WorldBase.highlight` (two colors, style): torch gold (Burg), neon white (Neonstadt),
  gold (Berlin), sparkle (Silvester), lava (Vulkan), rainbow (Wolken), laser green (Todesstern),
  sky blue (Taubenstadt). Shader `gate_glow`.
- Split screen: the players' rings are on separate render layers; each camera shows only its own.
- **Acceptance (test):** the highlighted ring is always the next one ahead of the dragon and moves on;
  screenshots per world.

## 4. Difficulty level "Schwer"

- `Game.difficulty` 0 to 2; `Game.ring_rules()` (from "Normal" upwards), `Game.varied_rings()` ("Schwer" only).
- `RaceScene` gives every ring its own radius (× 1.25 and × 0.75 alternating) and scales the gate.
- `Racer` checks each ring with that ring's radius; the AI opponent goes by the next ring.
- "Einstellungen" menu: difficulty cycles through three values. Test option `--difficulty=0|1|2`.
- **Acceptance (test):** radii alternate; a pass at 16 m offset succeeds in the large ring and fails in
  the small one; complete AI races finish on all tracks.

## 5. Saddles and bridle

- `DragonDefinition`: `saddle_style` (racing saddle, trail saddle, none) and `leather_color`.
- `DragonBuilder` fits leather parts to the body shape (seat, saddle flaps, girth, stirrups or
  blanket roll) and leaves out the back spikes there. Bridle: browband, cheek straps, noseband
  (on top on the head, below on the jaw, so that the mouth can open), brass rings, short reins.
- **Acceptance:** test (parts present), screenshots in the showcase.

## 6. "Drachenstall" lettering

- Real 3D letters (`TextMesh`) in Fraktur type (system font "Old English Text MT", falling back to
  other old typefaces) made of iron with rust spots (shader `rust`), on a wooden sign with iron bands.

## 7. Larger lake

- Radius 21 m instead of 13 m, deeper in the middle. Shore stones, grass, pathfinding, watering trough and
  swimming boundary follow `POND_RADIUS`. Nine instead of six fish on larger circles.
- **Acceptance (test):** dragons still catch fish; nobody walks through the lake.

## 8. Village with church

- Around the fence: half-timbered houses, church with tower, graveyard wall, well, paths. The forest leaves the village clear.

## 9. Lake monster

- `MeadowMonster`: body with humps, neck made of joints, head with jaw. States: submerged, lurking,
  surfacing, snapping, fighting, diving.
- Snapping: the lake monster positions itself so that its outstretched head ends in front of the dragon.
  The dragon is startled and jumps back (`Act.STARTLE`).
- Fight (`Act.FIGHT`): both snap alternately, back away and never hit. Afterwards the lake monster
  dives.
- Test option `--monster=snap|fight` forces the sequence.
- **Acceptance (test):** snapping and fighting occur; the lake monster's head never gets closer to the dragon
  than 1 m.

## 10. Track Todesstern

- World: spherical cap (radius 3000 m) with panel pattern and points of light (shader `deathstar`), equatorial trench,
  narrow trench with exhaust shaft, superlaser dish, towers and superstructures as MultiMesh,
  black starry sky with a planet.
- Course (one lap): start south of the equatorial trench, across it, down into the narrow trench,
  over the exhaust shaft, out and through the superlaser dish, back across the equatorial trench.

## 11. Track Taubenstadt

- World: big city in the afternoon, market square with stalls and a large fountain in the middle, town hall tower,
  cathedral, city blocks. Pigeons as MultiMesh with shader motion: flocks circle above the square and the roofs
  and along the track; more sit on the square.
- Course (two laps): skewed figure eight, crossing above the fountain at two heights.

## 12. Documentation and EXE

- Update README, requirements, plan and test coverage; rebuild the EXE.

## 13. Slim benchmark for the frame rate (addendum)

- Started via `tools/run-benchmark.sh` (or `run-benchmark.bat`): Godot with rendering and `-- --bench`.
- `Benchmark` (script `core/benchmark.gd`) plays the scene list one after another: load the scene,
  measure the loading time, wait for the race start, warm up, record the duration of every frame.
- `BenchStats` (script `util/bench_stats.gd`) computes the average, the worst 1 %, the longest frame and
  the traffic-light rating from the frame times and writes the report. The automated tests check this calculation.
- Two players without humans: test option `--split` shows both AI pilots in split screen.
- Half resolution: `Game.render_scale` shrinks only the 3D image; HUD and menus stay sharp.
- Reports end up in `docs/tests/benchmarks/` (readable report and JSON).
- **Acceptance:** tests for the evaluation; a short trial run with rendering produces a report.

## 14. Repository language English (addendum)

- All documents under `docs/` and the README are translated; the files have English names
  (`requirements-*.md`, `implementation-plan-*.md`, `test-coverage.md`, `performance-concept.md`,
  `benchmarks/`).
- Launcher scripts (`*.bat`, `tools/*.sh`) and the benchmark tool (`Benchmark`, `BenchStats`, report
  text, scene ids `single` / `split` / `meadow`) are in English.
- Texts the players see in the game (menus, track and dragon names) stay German.
- Comments, console output (`print`, test runner) and test descriptions in all GDScript files and shaders
  are translated. A script compared every file with its previous version to make sure that nothing but
  comments and developer-facing strings changed; the 140 tests pass unchanged.
- Project description and EXE file description are in English.

## Change log

| Date | Change |
|-------|----------|
| 2026-11-29 | Plan created |
| 2026-11-29 | All items implemented; 122 automated tests passed |
| 2026-11-29 | Deviation: the AI opponent was reworked (time-based steering, sideways escape from the headwind, holding the line precisely) because the tests showed bugs |
| 2026-11-29 | Deviation: Vulkaninsel track smoothed at the crater and at the hairpin |
| 2026-11-29 | New: concept for performance tests as a draft (not yet implemented) |
| 2026-11-29 | Performance concept discussed: target machine, target frame rate, strictness and order decided |
| 2026-11-29 | Addendum item 13: slim benchmark built (`--bench`, `--split`, `--render-scale`) |
| 2026-11-29 | Correction: the active screen has 3840 × 1080, not 4K |
| 2026-11-29 | Addendum item 14: documentation, file names, launcher scripts and benchmark tool switched to English |
| 2026-11-29 | Addendum item 14: code comments, console output and test descriptions translated (97 files) |
| 2026-12-02 | First full benchmark run; result recorded in the performance concept |
