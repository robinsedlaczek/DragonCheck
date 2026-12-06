# DragonCheck – Requirements Version 1.22

As of: 2026-12-06 · Status: implemented

Basis: versions [1](requirements.md) to [1.21](requirements-v1.21.md).
Implementation: [Implementation plan Version 1.22](../plan/implementation-plan-v1.22.md).
Tests: [Test coverage](../tests/test-coverage.md).

Two new tracks: an ice track and a track in the rings of Saturn.

## 1. The ice track "Gletscherland"

| ID | Requirement | Priority |
|----|-------------|-----------|
| IC-01 | A new track in a barren land of ice: glaciers and large snowdrifts, no trees. | Must |
| IC-02 | Here and there pieces and edges of rock stick out of the ice (the rock lies buried under the snow). | Must |
| IC-03 | The track runs low over the ice. It passes glaciers and snowdrifts by a hair's breadth and leads through a hole in a snowdrift at least once. | Must |
| IC-04 | Polar bears and penguins walk around. | Must |
| IC-05 | Polar bears and penguins can be heard with realistic sounds when a dragon flies near them. | Must |
| IC-06 | The wind can be heard howling. | Must |
| IC-07 | The sun is setting: behind the sky is still blue, towards the sun it turns yellow, pink and lilac. A few clouds; it snows a very little. | Must |
| IC-08 | The track has its own music. | Must |

## 2. The track "Saturnringe"

| ID | Requirement | Priority |
|----|-------------|-----------|
| SA-01 | A new track in the orbit of Saturn, inside its ring: pieces of rock float everywhere around the track. | Must |
| SA-02 | The track leads around large asteroids; the dragons have to find their way between them. | Must |
| SA-03 | Saturn is always in the background, huge, half lit (the race takes place at the border of day and night), and the rings can be seen running into the depth as far as the planet. | Must |
| SA-04 | Small asteroids fly across the track. One that hits a dragon slows it down. They come in several sizes; a larger one slows more. They take the place of the headwind of the other tracks (no headwind here). | Must |
| SA-05 | Space has sounds here although it has none: the asteroids that fly past and hit, and sounds of the kind known from space films. | Must |
| SA-06 | The track has its own music. | Must |

## 3. Assumptions

The wish was dictated; open points are settled as follows:

1. **Names:** the ice track is called "Gletscherland" (id `ice`), the other "Saturnringe"
   (id `saturn`).
2. **"Die Strecke soll etwas tiefer sein":** read as "the track lies lower" – it is flown close
   to the ground, between the glaciers and drifts, instead of high above the land.
3. **Polar bears and penguins together:** in nature they live at opposite poles; the wish names
   both, so both live here.
4. **Realistic animal sounds and the howling wind:** recordings released under CC0 from
   Freesound, as approved by Robin on 2026-12-06 (like the cooing of the pigeons). Where no
   suitable recording exists the sound is computed by the game.
5. **"Star Wars Geräusche":** sounds of that kind, computed by the game itself (a humming whoosh
   of rocks flying past, a zap, a deep rumble on a hit). Original sounds of the films are not
   used: they are protected.
6. **"Vor dem Asteroidengürtel der Saturnringe":** the track lies inside the ring, slightly above
   its densest layer, so that the band of the ring and the planet are in view all the time.
7. **Hit by an asteroid:** the dragon loses speed at once (small: about a quarter, medium: about
   half, large: about three quarters) and gets a hint; the asteroid breaks up. Computer dragons
   are hit like players. The large asteroids the track winds around are obstacles like buildings:
   a dragon cannot fly through them.
9. **The bear that is heard:** no recording of a polar bear under CC0 was found; the growl is a
   recording of a grizzly bear (US National Park Service, public domain). The penguins are a
   colony recorded in Antarctica, the wind a recording of wind howling through a window.
8. **Saturn half lit:** the planet is lit from the side, one half bright and one dark, with the
   shadow of the planet falling on the rings.

## 4. Not checked by ear or in motion

- Nobody has listened to the result: neither to the recordings (they were cut by measured
  loudness), nor to the computed sounds of space, nor to the two pieces of music.
- The pictures (`docs/images/ice-*.png`, `saturn-*.png`) are stills. The falling snow, the walking
  animals and the flying rocks were checked by the tests, not watched in motion; nobody has flown
  the two laps by hand.
