# DragonCheck – Implementation Plan Version 1.12

Basis: [Requirements Version 1.12](../requirements/requirements-v1.12.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 0 | Approval of the downloads (decision 1 of the requirements) | ✅ | Approved on 2026-12-05; terms of both sites checked (CC0) |
| 1 | Trial: photographed surfaces in Burg Drachenfels (PH-01, PH-06) | ✅ | Seven surfaces: grass, rock, masonry, planks, roof tiles, plaster, bark |
| 2 | Trial: finer trees and rocks in Burg Drachenfels (PH-02) | ⚠️ | Firs with six skirts of hanging branches. Rocks and buildings only got their surfaces, the shapes are unchanged |
| 3 | Measuring and comparison pictures; decision to go on (PH-04, PH-06) | ⚠️ | Pictures done. Frame rate only compared run against run (no measurable cost); the 60 fps could not be confirmed because the graphics card ran hot. The decision is open |
| 4 | The other seven worlds and the dragon meadow (PH-01, PH-02) | ⚠️ | Surfaces done in all worlds and the meadow (2026-12-05). No finer shapes. Costs 0 to 9 % of the frame rate per world; whether "Hoch" still holds 60 fps everywhere is not confirmed (hot graphics card) |
| 5 | Dragons: skin and smoother bodies (PH-03) | ⬜ | Can run beside stage 4 |
| 6 | Licenses, tests, documentation, EXE (PH-05) | 🔄 | Done for the worlds: credits in the game and in `THIRD-PARTY-LICENSES.txt`, `docs/licenses.md`, tests, EXE |

## 0. Before anything is downloaded

- Approval by Robin. Then for every file: check the license on its page (CC0), note the name, the
  address and the date in `docs/licenses.md`.
- Downloads land in `external/textures/` (not in the repository, like the instrument samples).
  `python -I tools/textures/fetch.py` holds the list of surfaces, downloads them at 1024 pixels and
  copies color, relief and the packed picture (shading, roughness) unchanged to `game/textures/`, with
  `sources.json` (author, page, license, size in metres). `tools/textures/prepare.sh` then sets the
  import settings (compressed for the graphics card, smaller copies for the distance) and lets
  `measure.gd` pack single pictures and measure the mean colors. No further tool was needed: the
  pictures are handled by Python's standard library and by the engine itself.
  The downloaded files are treated as untrusted data (own folder, scripts elsewhere, Python with `-I`;
  from the zip file of ambientCG only the four expected pictures are read by name).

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

## Result of the trial (2026-12-05)

- **What was built:** `surface_photo.gdshader` and `terrain_photo.gdshader` lay the pictures onto the
  shapes from three sides and tint them with the colors the world sets (the mean color of each picture
  is divided out), so the castle keeps its grey and the roofs their red. `Mat.surface(..., photo)` and
  `Mat.terrain(params, true)` choose them from the level "Hoch" on (step `photo` of `Gfx`); "Standard",
  VR and all other worlds keep the computed surfaces.
- **How it looks** (`docs/images/photo-*-before.png` and `-after.png`): the walls of the castle and
  the church read as real rough masonry, the plaster of the houses as old and stained, the firs as firs.
  Roofs and meadows change little from the air: tiles and blades of grass are too small to see from a
  flying dragon; the meadow only shows its grass close to the ground. The shapes are still boxes and
  cylinders – that shows most at the edges of towers and roofs.
- **What it costs:** no measurable frame rate (55.0 fps with, 55.1 and 51.7 without, in neighbouring
  runs; split 50.2 against 54.1 and 48.9); video memory 1274 → 1299 MB; triangles 1.29 → 1.67 million
  because of the firs; load time of the track about 3 s instead of 1 s on the first start. Repository
  +12 MB, EXE +20 MB (115 → 135 MB).
- **What could not be shown:** that "Hoch" still meets 60 fps in this world (PH-04). During these runs
  the graphics card was at 84 °C and slowed itself down further and further (the same graphics fell
  from 82 to 23 fps within the series), so only runs next to each other can be compared.
- **Not done in the trial:** the grass is a generated picture, not a photograph (Poly Haven has no
  lawn); the plaster picture is rather damaged for a storybook village and could be swapped; rocks and
  buildings have no finer shapes; nobody has seen it in motion.

## Result of stage 4 (2026-12-05)

- **Seven more surfaces** (all Poly Haven, CC0): stone blocks, brick, concrete, asphalt, gravel, metal
  plates, thatch. The plaster was swapped for a clean painted one (the first was too damaged for a
  storybook village). Fourteen surfaces, 27 MB in the repository.
- **Two ways onto a shape:** surfaces built with `Mat.surface` become photographed ones as in the
  trial; plain ones (concrete, asphalt, bark) through `Mat.std_photo`. Surfaces with a computed
  pattern of their own – house fronts with windows, the streets of the cities, the plates of the
  Todesstern, the fields of the Silvesternacht – keep the pattern and take only grain, relief and
  roughness of a photographed surface (`detail.gdshaderinc`, `Mat.detail`).
- **Per world:** Berlin and Taubenstadt: stone blocks, brick, concrete, plaster on the house fronts,
  asphalt on streets and squares, planks, roof tiles. Silvesternacht: plaster, roof tiles, masonry,
  thatch, planks, grass grain on the fields. Vulkaninsel: terrain with photographed grass and rock,
  rock, bark. Wolkenreich: stone blocks, grass and rock of the islands, planks (the clouds stay
  computed). Neonstadt: asphalt grain on the ground only (on the black towers nothing showed, and it
  cost 17 %). Todesstern: metal plates. Drachenwiese: terrain, planks, masonry, thatch, roof tiles,
  plaster, gravel, rock, bark, stone blocks of the church. Trees everywhere: bark. Podium: stone, planks.
- **Pictures:** `docs/images/photo-<world>-before.png` and `-after.png` for every world
  (`tools/textures/compare.sh`).
- **Frame rate**, level "Hoch" without and with photographed surfaces, runs of 6 s next to each
  other (without / with / without; single player, 3840×2400). The graphics card was hot and slowed
  down during all of them, so only the difference counts, not the height:

  | World | without | with | without | cost |
  |-------|---------|------|---------|------|
  | Drachenwiese | 31.9 | 30.2 | 30.0 | 0 to 5 % |
  | Burg Drachenfels | 32.4 | 30.1 | 32.3 | 7 % |
  | Neonstadt | 41.7 | 42.0 | 41.2 | 0 % |
  | Berlin | 41.8 | 40.0 | 41.9 | 4 % |
  | Silvesternacht | 42.3 | 40.8 | 42.0 | 3 % |
  | Vulkaninsel | 37.2 | 35.8 | 36.7 | 3 % |
  | Wolkenreich | 41.4 | 39.7 | 39.8 | 0 to 4 % |
  | Todesstern | 55.3 | 51.1 | 55.9 | 8 % |
  | Taubenstadt | 40.9 | 37.7 | 40.1 | 7 % |

  The trial had shown no measurable cost for Burg Drachenfels; with steadier runs it is about 7 %.
- **PH-04 is open:** in version 1.11 the closest scene held 61 fps with "Hoch". A cost of up to 9 %
  can push scenes below 60 fps at 3840×2400. This needs a full benchmark run on a cool machine; if
  it confirms, the pixel budget of the upscaling is lowered a little or the detail on house fronts
  is taken out.
- **Load time:** worlds build in 0.7 to 1.6 s; version 1.13 added loading screens.
- **Size:** the EXE grew from 135 to 154 MB.

## Risks

- **The look:** see assumption 3 of the requirements – this is why the trial comes first.
- **Size of the repository:** surfaces are large; if the trial shows more than expected, they move out
  of the repository like the instrument samples, and only the prepared files stay.
- **The heat of the graphics card** (version 1.11) makes full benchmark runs unreliable at the moment.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-05 | Plan created; waiting for the approval of the downloads |
| 2026-12-05 | Carried over to all worlds and the meadow (stage 4) after the decision of Robin. Plaster swapped. Neonstadt: detail only on the ground |
| 2026-12-05 | Downloads approved. Stages 0 to 3 for the trial world. Surfaces at 1024 instead of 2048 pixels; no extra picture tool needed; thatch dropped (the world has no straw roofs) |
