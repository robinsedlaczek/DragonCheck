# DragonCheck – Requirements Version 1.11

As of: 2026-12-05 · Status: in progress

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
   and at the resolution of the benchmark runs (3840 × 1080). The highest level of graphics that still
   meets it in every scene is the limit, and becomes the setting the game starts with.
3. **Levels:** the steps are bundled into levels of graphics that can be chosen in the settings, so that
   a weaker machine can go back to the look and speed of before. The level above the limit stays
   selectable (for screenshots and faster machines).
4. **Not in VR:** VR and the simple renderer of the headset keep the graphics of before.
