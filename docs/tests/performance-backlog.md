# DragonCheck – Open Performance Optimizations

As of: 2026-12-06 · Status: a list of ideas, nothing here is built or decided. Robin and Berenike
want to take care of it later.

Related: [Performance testing concept](performance-concept.md) (how performance is measured) ·
[Plan 1.11](../plan/implementation-plan-v1.11.md) (cost of the graphics steps) ·
[Plan 1.18](../plan/implementation-plan-v1.18.md) (why the picture stuttered) ·
[Plan 1.19](../plan/implementation-plan-v1.19.md) (the picture size that adapts).

## Where things stand

- Target: 60 frames per second on average, never below 30 (performance concept).
- On 2026-12-06, with a hot graphics card and the wide screen (3840 × 1080), the level "Hoch"
  reached 25 to 47 fps at a fixed picture size. Since version 1.19 the game works out a smaller
  3D picture when frames get slow and reaches 56 to 61 fps that way – at 53 to 72 % of the width,
  which is soft.
- So the picture is smooth, but paid for with sharpness. Every point below is a way to get the same
  frame rate at a larger picture.
- What is known about the cost: it follows the number of pixels (half the width and height gave 2
  to 3 times the frame rate in every scene). The photographed surfaces cost 0 to 9 % per world.
  The textures themselves are not the problem: 1024 pixels each, compressed, with mipmaps, so
  distant objects already read the small versions.

**"Measured?"** says whether there are numbers for the idea. Without numbers the gain is a guess.

## 1. Measure first

| No. | What | Why | Measured? |
|---|---|---|---|
| M-1 | Split the time of a frame into its parts: shadows, triangles, pixels (lighting, effects), game logic on the processor | Without it every point of section 2 is a guess. Godot can report the time of the render passes and the number of draw calls and triangles per frame; the benchmark could log them | no |
| M-2 | A full benchmark on a cool machine for all levels (open since version 1.12 as PH-04) | All numbers of 2026-12-05 and -06 come from a card at 75 to 89 °C and only compare runs made in the same minutes | no |
| M-3 | Measure the EXE instead of the development build | Everything so far was measured with the engine started from the project; the exported game may behave differently | no |
| M-4 | Why the graphics card gets so hot and slows itself down (to about half its speed, also with the old version of the game) | It is the largest single reason for the stutter and lies outside the game: cooling, power plan, other programs | no |
| M-5 | Compare with earlier runs automatically; load budgets in the test suite (stage A and the rest of stage B of the performance concept) | A slip like the one of version 1.11 ("Standard" 15 % slower, unnoticed for a day) would show at once | – |

## 2. Ideas for the game

| No. | Idea | What it could save | Risk / price | Measured? |
|---|---|---|---|---|
| O-1 | **Distant objects with fewer triangles** (levels of detail for the meshes built in code: houses, trees, islands, rings; Godot can also hide small objects beyond a distance) | work per frame for geometry and shadows, especially in the cities and on the meadow | objects may pop in or change shape visibly; the worlds are built in code, so the simpler versions have to be built there too | no |
| O-2 | **Distant objects without shadows; shorter shadow distance; shadow map of 4096 instead of 8192 for "Hoch"** | the step `shadows` cost 8 % alone (plan 1.11); shadows are drawn for every object in reach, up to four times | shadows end earlier or get coarser edges | partly (the step as a whole) |
| O-3 | **Let "Hoch" work out a smaller picture on the wide screen too** (lower the pixel budget, so that the sharper enlarging of the level – FSR 2 – starts at 3840 × 1080 and not only above) | "Hoch" was tuned on the laptop screen, where it already does this; on the wide screen it works out every pixel | slightly softer picture, some shimmer on fine things in motion | no |
| O-4 | **Bounced light (`ssil`) at lower quality or only in "Ultra"** | 8 % alone (plan 1.11) | flatter light in corners | partly |
| O-5 | **The dragon meadow** – the slowest scene since the first benchmark (60 fps when the races reached 110 to 134) | grass, water, many animated animals, the menu on top; what costs most is unknown | – | no |
| O-6 | **Fewer separate objects per frame**: merge the many small meshes of a world into few, use instancing where the same shape repeats | processor time of the renderer, relevant in split screen where everything is drawn twice | larger rebuild of the world builders | no |
| O-7 | **Split screen: cheaper effects per half** (the halves share the pixels, but shadows and effects are worked out twice) | split screen is 5 to 20 % slower than single player | the halves look a little plainer | no |
| O-8 | **Photographed surfaces only near the camera** (fade to the computed surface in the distance) | part of the 0 to 9 % the surfaces cost | hardly visible if done well | no |
| O-9 | **Processor work added lately**: the pigeons in a dragon's breath are checked pigeon by pigeon in script (version 1.17), the rain of the ceremony runs on the processor (1.16) | probably little; never measured | – | no |

## 3. The picture size that adapts (version 1.19) – loose ends

| No. | What | Measured? |
|---|---|---|
| A-1 | Nobody has judged by eye how soft the picture is at 55 to 70 % of the width, and whether the enlarging used (FSR 1) is the best choice | no |
| A-2 | The first seconds of a scene still stutter until the size has settled (the 1 % low stayed at 41 to 54 fps in the runs). The size found for a scene could be remembered and used at its next start | no |
| A-3 | Lowest size (half the width) and the thresholds (54 / 57 fps) are first values | no |

## 4. Not worth it (checked)

- **Smaller textures or coarser textures for distant objects:** the textures are small (1024
  pixels), compressed and have mipmaps; the graphics card already picks the small version for
  distant objects (checked on 2026-12-06 in the import settings and shaders).
- **Versions 1.12 to 1.17 as the cause of the stutter:** measured the same as version 1.11
  (51.7, 51.7, 51.8 fps in Wolkenreich, level "Standard").

## Suggested order

M-1 and M-4 first (they decide what is worth doing), then the cheap switches O-2, O-3 and O-4,
then O-5 and O-1.
