# DragonCheck – Requirements Version 1.11

As of: 2026-12-05 · Status: implemented; the limit was measured in short runs (the graphics card ran hot on that day), a full benchmark run is still to be repeated; nobody has judged the new look in a running game yet

Basis: versions [1](requirements.md) to [1.10](requirements-v1.10.md).
Implementation: [Implementation plan Version 1.11](../plan/implementation-plan-v1.11.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. More photorealistic graphics

| ID | Requirement | Priority |
|----|-------------|-----------|
| GR-01 | The graphics look more photorealistic in general. | Must |
| GR-02 | It is found out how far the realism can go with regard to performance: every step is measured, and the limit is stated. | Must |
| GR-03 | The game goes as high as the performance allows. | Must |

## 2. Assumptions

These points were open and are settled as follows:

1. **What "more realistic" means here:** the light and the picture – light that bounces between
   surfaces, reflections, finer shadows, shadows in corners, haze in the air, smoother edges, a
   photographic rendering of brightness and color, a slight blur in the far distance. The worlds and
   dragons stay built by code; no photo textures or scanned models are downloaded (that would be a
   wish of its own, and a question of content rather than of performance).
2. **The limit:** the performance target of the game stays as it is ([performance concept](../tests/performance-concept.md)):
   60 pictures per second on average, the slowest 1 % not below 45 (split screen 40), on the machine
   of the benchmark runs. The highest level of graphics that still meets it in every scene is the limit,
   and becomes the setting the game starts with. Measured on the screen connected on the day of
   measuring: the laptop's own with 3840 × 2400 pixels (the earlier runs had 3840 × 1080).
   Result: [Graphics steps](../tests/benchmarks/graphics-steps-2026-12-05.md) – the limit is the level "Hoch".
3. **Levels:** the steps are bundled into levels of graphics that can be chosen in the settings, so that
   a weaker machine can go back to the look and speed of before. The level above the limit stays
   selectable (for screenshots and faster machines).
4. **Large screens:** on screens with more pixels than 3840 × 1080 the higher levels work out fewer
   pixels and build the full picture from several frames (FSR 2, part of the engine). Without this,
   no step at all would fit on the 3840 × 2400 screen.
5. **Not in VR:** VR and the simple renderer of the headset keep the graphics of before.
