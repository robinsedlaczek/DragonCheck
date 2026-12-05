# DragonCheck – Implementation Plan Version 1.12

Basis: [Requirements Version 1.12](../requirements/requirements-v1.12.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 0 | Approval of the downloads (decision 1 of the requirements) | ⬜ | Nothing is downloaded before |
| 1 | Trial: photographed surfaces in Burg Drachenfels (PH-01, PH-06) | ⬜ | |
| 2 | Trial: finer trees and rocks in Burg Drachenfels (PH-02) | ⬜ | |
| 3 | Measuring and comparison pictures; decision to go on (PH-04, PH-06) | ⬜ | |
| 4 | The other seven worlds and the dragon meadow (PH-01, PH-02) | ⬜ | Only after stage 3 |
| 5 | Dragons: skin and smoother bodies (PH-03) | ⬜ | Can run beside stage 4 |
| 6 | Licenses, tests, documentation, EXE (PH-05) | ⬜ | Along with every stage |

## 0. Before anything is downloaded

- Approval by Robin. Then for every file: check the license on its page (CC0), note the name, the
  address and the date in `docs/licenses.md`.
- Downloads land in `external/textures/` (not in the repository, like the instrument samples); a script
  `tools/textures/prepare.py` cuts them to size and writes what the game uses to `game/textures/`.
  The downloaded files are treated as untrusted data (own folder, scripts elsewhere, Python with `-I`).

## 1. Trial: surfaces of Burg Drachenfels

- **Materials:** grass and meadow ground, rock (floating islands, mountains), masonry (castle), wood
  planks, roof shingles, plaster with timber frame, straw; each with color, relief (normal map),
  roughness and shading in the grooves (AO).
- **Shader:** `surface.gdshader` and `terrain.gdshader` get a photographed variant: the material is
  projected from three sides (triplanar), tinted with the colors the world sets today, and mixed with a
  second scale in the distance so that the repetition does not show from the air. The computed pattern
  stays as it is for the level "Standard".
- **`Mat.surface`** decides by `Gfx` which variant a surface gets, so that the worlds do not change.
- **Water** stays computed; with the reflections of "Ultra" it already takes on its surroundings.

## 2. Trial: finer shapes

- Trees: the builder gets more varied crowns and trunks (several kinds, bark and leaf surfaces);
  alternatively scanned trees from Poly Haven, if their triangle counts fit hundreds of trees. Decided
  by a count: the trial world is measured with both.
- Rocks: rougher outlines by displacing the code-built shapes with the relief of the rock material.
- Buildings near the track: edges with a small bevel, window and door recesses.
- Far things keep simple shapes (they are small on screen); the engine switches by distance.

## 3. Measuring and deciding

- `tools/run-benchmark.sh medieval` before and after, level "Hoch", in short runs next to comparison
  runs as in [Graphics steps](../tests/benchmarks/graphics-steps-2026-12-05.md); video memory and load
  time are part of the report.
- Comparison pictures from fixed camera positions (start, castle, waterfall, forest), before and after,
  in `docs/images/`.
- Expected cost: surfaces mainly cost video memory and load time, the three-sided projection a few
  percent of frame time; finer shapes cost by their number. The numbers decide, not this guess.
- Robin and Berenike decide on the pictures whether the look is right (decision 3).

## 4. The other worlds

One world per commit, each with its materials, pictures and a benchmark line:
Neonstadt (metal, glass, concrete), Berlin and Taubenstadt (plaster, brick, pavement, roof tiles),
Silvesternacht (snow, wood), Vulkaninsel (lava rock, sand, palm bark), Wolkenreich (marble, gold –
the clouds stay computed), Todesstern (metal plates), Drachenwiese (grass, earth, wood of the house).

## 5. Dragons

- Skin: scales as relief and roughness from a photographed reptile-skin material, tinted with the
  colors of each dragon; wing membrane with leather relief and light shining through.
- Bodies: more segments along neck, body and tail; smoother joints.
- The movements, the sizes and the riders' seats stay exactly as they are (the existing tests of the
  dragons must pass unchanged).

## 6. Licenses, tests, documentation

- `Licenses`, `THIRD-PARTY-LICENSES.txt`, `docs/licenses.md`: every source with name and license; the
  credit line of the game names the photographed surfaces.
- Tests: every material of a world loads and has all four maps; "Standard" uses no photographed
  surface; the license page lists every source that is in `game/textures/`; the performance target in
  the benchmark report.

## Risks

- **The look:** see assumption 3 of the requirements – this is why the trial comes first.
- **Size of the repository:** surfaces are large; if the trial shows more than expected, they move out
  of the repository like the instrument samples, and only the prepared files stay.
- **The heat of the graphics card** (version 1.11) makes full benchmark runs unreliable at the moment.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created; waiting for the approval of the downloads |
