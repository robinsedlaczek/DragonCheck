# Graphics steps: what each one costs, and where the limit is (2026-12-05)

Measured for [version 1.11](../../requirements/requirements-v1.11.md). Target as always: 60 fps on
average, 1 % low not below 45 (split screen 40).

| Environment | Value |
|---|---|
| GPU | NVIDIA RTX 4000 Ada Generation Laptop GPU |
| CPU | 13th Gen Intel(R) Core(TM) i9-13980HX |
| Window | 3840 × 2400, fullscreen (the screen of the laptop – 2.2 times the pixels of the earlier runs at 3840 × 1080) |
| V-Sync | off |
| Power | mains |
| Program | engine (development build), Godot 4.7.2-stable |

## How it was measured

Short runs (2 s warm-up, 6 s measuring per scene), each run with a step right between two runs with
the graphics of before ("standard"), so that every number has its comparison from the same minutes.
`tools/godot.sh -- --bench=<scene> --bench-seconds=6 --bench-warmup=2 --bench-scale=1 --gfx=<level or steps>`

**Why not one long run:** on this day the graphics card got hot (89 °C) in a full run of four minutes
and slowed itself down to about half its speed (clock 870 MHz, 53 of 115 W; the driver reports
"thermal slowdown"). A full run of the graphics of before then showed 19 to 36 fps – numbers that say
something about the heat, not about the game. With pauses between short runs the card stayed at about
80 °C and the numbers of "standard" repeated within a few percent. Six seconds per scene are short:
differences of less than about 5 % are within the noise.

## 1. Every step alone (Vulkaninsel Feuerschlund, the heaviest track)

fps on average; "standard" is the mean of the run before and the run after.

| Step | What it does | Single: standard → with step | Split: standard → with step | Cost (single) |
|---|---|---:|---:|---:|
| `tone` | photographic rendering of brightness and color (AgX) | 69.7 → 69.8 | 61.5 → 62.9 | none |
| `ao` | finer ambient shadows (high quality, half size) | 67.5 → 68.8 | 59.9 → 57.6 | none to 4 % |
| `haze` | haze in the air also in split screen | 64.3 → 66.1 | 55.9 → 55.8 | none |
| `dof` | slight blur in the far distance | 66.5 → 63.9 | 57.0 → 53.4 | 4 % |
| `ssr` | reflections of what is on screen | 66.1 → 62.7 | 57.5 → 53.3 | 5 % |
| `ssil` | light between surfaces near each other | 65.5 → 60.0 | 58.5 → 51.6 | 8 % |
| `shadows` | finer, softer shadows of the sun (8192 map) | 65.9 → 60.7 | 56.6 → 50.2 | 8 % |
| `msaa4` | edges with four samples instead of two | 65.5 → 60.0 | 56.8 → 50.7 | 8 % |
| `sdfgi` | light that bounces through the whole world | 67.5 → 59.2 | 58.7 → 46.6 | 12 % (split 21 %) |
| `taa` | smoothing over time | 65.8 → 57.8 | 56.5 → 51.8 | 12 % |
| `upscale` | work out 3840 × 1080 pixels' worth and build the full picture from several frames (FSR 2) | 67.4 → 82.3 | 56.9 → 69.4 | **gains 22 %** |

A first version of `ao` at full size cost 16 % and was dropped for the half-size version.

## 2. The steps together (Vulkaninsel Feuerschlund)

| Steps | Single | Split | Target |
|---|---:|---:|---|
| standard (the graphics of before) | 64 to 70 | 55 to 62 | single met, split just below |
| tone, ao, shadows, haze, ssil – without upscaling | 46.6 | 40.6 | missed |
| the same plus sdfgi, ssr, dof – without upscaling | 38.2 | 31.2 | missed |
| **tone, ao, shadows, haze, ssil, upscale = level "Hoch"** | **72.5** | **60.8** | **met** |
| the same plus ssr, dof | 66.1 | 54.5 | split missed |
| the same plus sdfgi, ssr, dof = level "Ultra" | 57.6 | 45.0 | missed |

**The limit on this machine and screen is the level "Hoch".** Every further step pushes the split
screen of the heaviest track below 60 fps. "Ultra" stays selectable: about 58 fps alone and 45 in split
screen on the heaviest track.

## 3. Level "Hoch" in every scene (the level the game now starts with)

fps on average / 1 % low. "Standard" is the mean of the run before and after.

| Scene | Mode | Standard | Hoch | Rating of "Hoch" |
|---|---|---:|---:|---|
| Burg Drachenfels | single | 62 / 55 | 70 / 65 | 🟢 |
| Burg Drachenfels | split | 59 / 48 | 61 / 52 | 🟢 |
| Neonstadt Orbit 7 | single | 76 / 61 | 73 / 62 | 🟢 |
| Neonstadt Orbit 7 | split | 75 / 65 | 67 / 53 | 🟢 |
| Berlin | single | 81 / 73 | 77 / 64 | 🟢 |
| Berlin | split | 72 / 58 | 66 / 55 | 🟢 |
| Silvesternacht | single | 77 / 58 | 78 / 64 | 🟢 |
| Silvesternacht | split | 68 / 57 | 68 / 55 | 🟢 |
| Vulkaninsel Feuerschlund | single | 68 / 58 | 73 / 57 | 🟢 |
| Vulkaninsel Feuerschlund | split | 57 / 46 | 61 / 48 | 🟢 |
| Wolkenreich | single | 73 / 59 | 72 / 61 | 🟢 |
| Wolkenreich | split | 65 / 52 | 62 / 54 | 🟢 |
| Todesstern | single | 100 / 88 | 88 / 70 | 🟢 |
| Todesstern | split | 88 / 80 | 74 / 53 | 🟢 |
| Taubenstadt | single | 80 / 69 | 79 / 71 | 🟢 |
| Taubenstadt | split | 71 / 59 | 69 / 62 | 🟢 |
| Drachenwiese | with menu | 52 / 46 | 61 / 59 | 🟢 |

All 17 scenes meet the target with "Hoch"; the closest are the split screens of Burg Drachenfels and
Vulkaninsel (61 fps) and the dragon meadow (61 fps). No frame was slower than 1/30 s. With the graphics
of before, three scenes were below 60 fps on this screen.

## What this does not say

- **Other screens:** up to 3840 × 1080 pixels nothing is upscaled, so "Hoch" there costs what the
  steps cost (about 29 % on the heaviest track, measured here without upscaling). From the full run of
  2026-12-02 at 3840 × 1080 (93 to 164 fps in the races) that leaves about 66 fps and more – worked out,
  not measured: that screen was not connected on this day.
- **The dragon meadow at 3840 × 1080** was at 60 fps in the run of 2026-12-02 already, with the
  graphics of before. Whether "Hoch" holds 60 there is open.
- **A full run of 30 seconds per scene** with the usual report is missing because of the heat (see
  above). It should be repeated once the machine runs cool.
- **Dust or the stand of the laptop:** why the card runs this hot was not looked into.
