# DragonCheck – Performance Testing Concept

As of: 2026-11-29 · Status: **key points agreed (section 8); the slim benchmark is built and has run completely once (2026-12-02); stage A and the comparison with earlier runs are not built yet**

## 1. Starting point

**Is performance safeguarded automatically today? No.**

- The requirements name targets: N-01 "60 fps on a Windows PC with a dedicated graphics card,
  also in split screen" and N-02 "72 fps on the Quest 3". No test checks them.
- The 140 automated tests run headless. They check logic, not speed.
- So far the frame rate has only been measured in passing: every screenshot (`--shot`) writes the
  current frame rate to the output. In version 1.2 that was 104 to 184 fps (1600 × 900, without
  V-Sync, on this machine).

**What was observed today**

| Observation | Assessment |
|-------------|------------|
| 3 to 4 fps in several runs | Occurred at the same time with the old version 1.2 as well (cross-check). So the cause lay outside the game – presumably a locked screen or a covered window. |
| Later exactly 30.0 fps, on every track and on the meadow | Such a round value points to a cap (V-Sync on a 30 Hz output, remote session, power-saving mode), not to the performance of the game. |

It follows: **A single number from a run made in passing says nothing.** Whether we will get a performance
problem can today be neither confirmed nor ruled out. Measurements need fixed conditions.

**Target machine (checked on 2026-11-29)**

| Part | Value |
|------|------|
| Processor | Intel Core i9-13980HX (24 cores) |
| RAM | 64 GB |
| Graphics | NVIDIA RTX 4000 Ada (laptop) **and** Intel UHD – two GPUs |
| Display | active on 2026-11-29: one wide display with 3840 × 1080 at 60 Hz (reported by the benchmark run) |

Three things stand out here:

- **The numbers so far do not apply to the real game.** The EXE starts in full screen, i.e. at the
  resolution of the display. The 104 to 184 fps from version 1.2 come from a window with
  1600 × 900 – that is considerably fewer pixels.
- **Correction:** At first this said "two displays with 3840 × 2160 and 3840 × 2400". Those were the
  figures from the graphics drivers, not the resolution actually set. The benchmark run reports
  3840 × 1080 – roughly half as many pixels as 4K. If the game is played on another display
  (e.g. a 4K TV), it must be measured again there.
- **Which GPU does the drawing was never recorded.** Every benchmark run must record the name of the GPU,
  the resolution and mains power or battery.

## 2. Where performance can tip over

| Risk | Where | Why |
|--------|-----|-------|
| A very large number of grass blades | Dragon meadow (Drachenwiese) | 110,000 blades with wind shader |
| Split screen | Two-player race | The whole world is drawn twice. |
| Shadows and fog | all worlds | four shadow cascades with 4096 pixels, volumetric fog in single-player |
| Glow effects on top of each other | Ring highlight, headwind, fireworks | translucent surfaces cost a lot when they cover a large part of the image |
| Many moving objects | Taubenstadt (over 1500 pigeons), Neonstadt (traffic) | run in the shader, but cost vertices |
| Large surfaces | Todesstern (grid with around 10,000 cells, 2600 superstructures) | many triangles on screen |
| Computation time of the game logic | Flight physics, AI opponent, meadow life | GDScript; small today, grows with every feature |
| Loading time | every race start | All worlds are generated in script at the start (today about 1 to 3 seconds per track). |
| Memory | Switching meadow ↔ race | objects that are not freed would pile up over an evening of play |
| Quest 3 | VR | strictest platform: 72 fps, two eyes, mobile GPU |

## 3. Targets

The frame rate targets are agreed (60 as the target, never below 30). Measurements are taken on the target
machine in full screen at the real display resolution, and additionally with the 3D image at half size for
comparison. If the full resolution does not meet the target, the 3D image may be rendered smaller internally
and upscaled.
The "further limits" below are still proposals.

| Situation | Average | 1% low | Never below |
|-----------|-------------:|-----------------------------:|----------:|
| Race, single-player, every track | 60 fps | 45 | 30 |
| Race, two-player (split screen) | 60 fps | 40 | 30 |
| Dragon meadow with menu | 60 fps | 45 | 30 |
| Quest 3 (later) | 72 fps | 72 | 60 |

| Further limits | Proposal |
|-----------------|-----------|
| Start of the EXE until the menu | at most 6 seconds |
| Race start (building the world) | at most 5 seconds per track |
| Longest single hitch in a race | at most 50 milliseconds |
| RAM | at most 1.5 GB |
| Memory growth after 20 scene changes | practically zero |

## 4. The three stages

### Stage A – headless load budgets (in the normal test suite)

Runs with every `tools/run-tests.sh`, on every machine, even without a graphics card. It does not measure
the frame rate, but the causes that push it down later.

| Check | Example of a limit |
|---------|--------------------------|
| Triangles per world | Every world stays under a budget; grass that was accidentally multiplied by ten is noticed at once. |
| Number of individual draw objects per world | at most a few hundred; mass objects must be built as MultiMesh |
| Number of lights with shadows | at most a handful per world |
| Computation time per simulation step | Flight physics and AI opponent per dragon, meadow life per step – with a generous limit |
| Build time of each world | below the loading time target |
| Memory leaks | ten times meadow → race → meadow; the number of objects stays the same |

Computation times vary from machine to machine. That is why the limits are generous (a factor of 3 to 5
above today's value) and only catch gross outliers.

### Stage B – rendered benchmark runs (separate command `tools/run-benchmark.sh`)

The actual frame rate measurement. Runs on the target machine, with the window in the foreground.

**Fixed conditions**

- Full screen at the resolution of the display and, for comparison, with the 3D image at half size; V-Sync off, frame rate cap off,
  window in the foreground, mains power.
- Every run records: name of the GPU, resolution, mains power or battery, Godot version, commit.
- Every scene is flown by the AI pilot with a fixed random seed – always the same flight.
- 5 seconds of warm-up, then 30 seconds of measuring; every scene three times, the middle run is the one that counts.
- A run is discarded if the window was covered or the frame rate sits conspicuously exactly at 30 or
  60 (a sign of a cap from outside – exactly today's case).

**Scenes**

| Scene | Variants |
|-------|-----------|
| all eight tracks | single-player · two-player in split screen |
| Dragon meadow | with menu · lake monster fights · both dragons flying |
| Wheel of fortune and result | once each |
| worst case | two-player, both in boost, ring highlight and headwind on screen |

**Measured values per scene**

- Time of every single frame; from that average, median, 1% low and 5% low, longest hitch,
  number of frames over 33 milliseconds
- Draw calls, triangles on screen, GPU memory, RAM, computation time of the scripts
- Loading time of the scene

**Evaluation**

- Result as a file (JSON) and as a readable report with a traffic-light rating per scene: target met · close · missed.
- Comparison with the last saved state **of the same machine**: if a scene becomes more than 10 %
  slower, the run reports a regression – even if the target is still met.
- The report is kept in the repository so that the progression across the versions can be seen.

### Stage C – endurance and stress runs (before a new EXE)

| Run | Purpose |
|------|-------|
| 30 minutes of dragon meadow, then 20 races in a row | Memory and frame rate stay stable over an evening of play |
| Resolution series 720p · 1080p · 1440p · 4K | shows whether the graphics card or the processor sets the limit |
| weaker machine (e.g. laptop without a dedicated graphics card) | shows whether quality levels are needed |

## 5. If a target is missed

Possible consequences – each would be a requirement of its own:

- **Quality levels** in the settings (Low · Medium · High): amount of grass, shadow resolution, fog,
  anti-aliasing, view distance.
- Automatic choice of the level after a short benchmark run at the first start.
- Targeted rework of the most expensive scene; the report from stage B shows which one that is.
- A frame rate display in the game that can be toggled on (e.g. F3 key) for the playtest.

## 6. Integration into the workflow

| Stage | When | Duration | Fails the run? |
|-------|------|-------|---------------------|
| A | with every test run | a few seconds extra | yes, like any other test |
| B | after major graphics changes and before every EXE build | about 25 minutes (slim benchmark) | no, only warn (decided) |
| C | before a new version | about an hour, unattended | no, report |

## 7. Effort

| Part | Effort |
|------|---------|
| Stage A | small – uses the existing test framework |
| Stage B | medium – measurement framework in the game, scene list, report, comparison with the last state |
| Stage C | small, once B is in place |
| Quality levels | medium, only if needed |

## 8. Decisions and open items

Agreed on 2026-11-29:

| Question | Decision |
|-------|--------------|
| Target machine | This laptop on its display (for data see section 1; the question asked about "4K" – what is actually active is 3840 × 1080). No second, weaker machine. |
| Target frame rate | 60 fps as the target, 1% low not below 45 (two-player 40), never below 30. If the full resolution is not enough for that, the 3D image may be rendered smaller internally. |
| Strictness | A missed target in the rendered benchmark run only warns; the EXE is built anyway. |
| Order | First a slim rendered benchmark (see below), then stage A, then the rest of B and C. |

Not yet explicitly decided – my proposal, as long as nobody objects:

- **Quest 3:** only include it in the measurements once the VR build is in place.
- **Quality levels:** do not build them in as a precaution, but only when a measurement shows a problem.
- **Further limits** (loading time, hitches, memory) from section 3: remain proposals until the first
  measured values are available.

### Result of the first full run (2026-12-02)

Report: [benchmark-2026-12-02-0855.md](benchmarks/benchmark-2026-12-02-0855.md). Conditions: this laptop on
mains power, NVIDIA RTX 4000 Ada, full screen at 3840 × 1080, V-Sync off, engine in the development
build, commit 7ce633a. No measurement was disturbed, none looks capped.

| What | Full resolution | 3D image at half size |
|------|----------------:|----------------------:|
| Races single-player (8 tracks) | 104 to 164 fps | 208 to 444 fps |
| Races in split screen (8 tracks) | 93 to 147 fps | 186 to 340 fps |
| Slowest race | Vulkaninsel Feuerschlund in split screen: 93 fps, 1% low 63 | 186 fps |
| Dragon meadow with menu | **59.8 fps, 1% low 47** | 191 fps |
| Longest single frame in a race | 16 ms | 80 ms (once, Taubenstadt in split screen) |
| Loading a scene | 0.2 to 1.3 s | 0.2 to 1.2 s |

What this means:

- **The races have no frame-rate problem on this machine and this screen.** Every race scene is at least
  50 % above the target, also in split screen.
- **The dragon meadow is the only scene at the limit.** It narrowly misses the target of 60 fps
  (59.8 on average); its 1% low of 47 is above the floor of 45. The rating is "close" (yellow).
- **The graphics card sets the limit, not the scripts.** With a quarter of the pixels the meadow runs more
  than three times as fast (191 fps). What costs the time there has not been examined yet; candidates
  are the 110,000 blades of grass and the mountains added in version 1.4, whose shader computes several
  layers of noise for every pixel of a large part of the picture.
- **A 4K screen has twice as many pixels** as the screen measured here. The meadow would then clearly miss
  the target, and the slowest races would come close to it. This has not been measured.
- The one long frame of 80 ms appeared once in 34 measurements and only in the pass with the reduced
  image; whether it comes from the game or from the machine is open.

### First step: slim benchmark

It is meant to answer only one question: is there a problem at all in the real game (full screen)?

- Scenes: each of the eight tracks single-player and two-player, plus the dragon meadow with menu.
- Resolutions: full display resolution and 3D image at half size, V-Sync off.
- Per scene 5 seconds of warm-up, 30 seconds of measuring, AI pilot with a fixed random seed.
- Measured values: average, 1% low, longest hitch, loading time; plus GPU, resolution,
  mains power or battery.
- Result: a table with a traffic-light rating per scene. No comparison with earlier states yet, no
  endurance runs.
- A run only counts if the window was in the foreground and the screen was not locked.

**Status: built (2026-11-29).** Start with `run-benchmark.bat` or `tools/run-benchmark.sh`; the reports
land in [`docs/tests/benchmarks/`](benchmarks/). A trial run on one track (6 seconds per scene)
ran through: Burg Drachenfels single-player 149, two-player 120 fps at 3840 × 1080. The first full run
over all scenes followed on 2026-12-02 (see "Result of the first full run" above).

Built in addition to the plan:

- Esc aborts and writes the report with the scenes measured up to that point.
- `--bench-quick` measures 10 instead of 30 seconds per scene (about 10 instead of 25 minutes).
- The benchmark run also works with the finished EXE: `DragonCheck.exe -- --bench` (reports then in the
  folder `benchmarks` next to the EXE).
