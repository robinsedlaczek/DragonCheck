# DragonCheck – Requirements Version 1.12

As of: 2026-12-05 · Status: planned – waiting for the approval of the downloads (see section 3)

Basis: versions [1](requirements.md) to [1.11](requirements-v1.11.md).
Implementation: [Implementation plan Version 1.12](../plan/implementation-plan-v1.12.md).

Version 1.11 raised the light and the picture as far as the graphics card allows and found that the
next clear step towards photo realism is a question of content: the worlds and dragons are built by
code from simple shapes with computed surfaces. This version is about that content.

## 1. Photographed surfaces and finer models

| ID | Requirement | Priority |
|----|-------------|-----------|
| PH-01 | The surfaces of the worlds (ground, rock, walls, wood, roofs ...) use photographed materials instead of computed patterns. | Must |
| PH-02 | The shapes are finer where simple shapes show: trees, rocks, buildings near the track. | Should |
| PH-03 | The dragons get finer skin (scales, leather of the wings) and smoother bodies; they stay the dragons of the game and keep their movements. | Should |
| PH-04 | The performance target holds: the level "Hoch" still meets 60 fps in every scene. What the new content costs is measured. | Must |
| PH-05 | Everything downloaded is free to use in the game; the licenses are listed in the game and in the repository as for the music. | Must |
| PH-06 | It starts with one world as a trial. Only when that looks right is it carried over to the others. | Must |

## 2. Assumptions

These points are settled as follows unless decided otherwise:

1. **Sources:** only material under CC0 (public domain, no conditions), from Poly Haven
   (polyhaven.com: surfaces, models, skies) and ambientCG (ambientcg.com: surfaces). Both are named in
   the credits anyway, as the instruments of the music are.
2. **The trial world** is Burg Drachenfels: it has the most kinds of surface (grass, rock, masonry,
   wood, shingles, plaster, straw, water) and was the first track.
3. **Why a trial first:** photographed surfaces on simple shapes can look wrong – a real stone wall on
   a box is still a box – and the game could lose its storybook look without gaining a photographic
   one. The trial shows this in pictures before all eight worlds are changed.
4. **The worlds stay built by code.** The surfaces are laid onto the shapes without unwrapping them
   (projected from three sides), so that no model has to be reworked by hand.
5. **The dragons stay built by code** (`DragonBuilder`), because their movements depend on it.
   "Finer" means more segments and photographed or computed detail in the skin, not models from elsewhere.
6. **Size:** surfaces at 2048 pixels, stored compressed. Expected: 10 to 15 surfaces for the trial
   world, about 100 to 200 MB for all worlds in the repository, less in the EXE. The limit is set after the trial.
7. **Levels of graphics:** "Standard" keeps the computed surfaces, so that weak machines lose nothing;
   the photographed ones belong to "Hoch" and "Ultra".
8. **Not part of this version:** people and animals from elsewhere, animations from elsewhere, new tracks.

## 3. Open decisions

| No. | Decision | Proposal |
|-----|----------|----------|
| 1 | May surfaces, models and skies be downloaded from Poly Haven and ambientCG (CC0)? | Yes, for the trial world first |
| 2 | Which world is the trial? | Burg Drachenfels |
| 3 | After the trial: carry over to all worlds, or stop? | Decided on the comparison pictures and the measured numbers |
