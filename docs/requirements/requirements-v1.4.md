# DragonCheck – Requirements Version 1.4

As of: 2026-12-01 · Status: implemented, not yet playtested by people

Basis: [Version 1](requirements.md), [Version 1.1](requirements-v1.1.md), [Version 1.2](requirements-v1.2.md)
and [Version 1.3](requirements-v1.3.md).
Implementation: [Implementation plan Version 1.4](../plan/implementation-plan-v1.4.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Dragon meadow (Drachenwiese)

| ID | Requirement | Priority |
|----|-------------|-----------|
| A-40 | Far in the distance behind the village, mountains rise up. | Must |
| A-41 | The mountains are very large – they tower over the village and the church. | Must |
| A-42 | The mountains have snow caps. | Must |
| A-43 | The mountains look a little frightening, but not too frightening. | Must |

## 2. Victory ceremony

| ID | Requirement | Priority |
|----|-------------|-----------|
| V-01 | When a race has been won, a cutscene follows: a small victory ceremony. | Must |
| V-02 | The race blends into the ceremony with a soft cross-fade. | Must |
| V-03 | The dragon that won stands on a winner's podium. | Must |
| V-04 | The winner is happy: it hops around and celebrates. | Must |
| V-05 | The winner is decorated – with a crown and further adornment. | Must |
| V-06 | There is a small firework display at the ceremony. | Must |
| V-07 | The dragon that lost stands next to the podium, looking crestfallen. | Must |
| V-08 | After the ceremony the result with times and the menu appears as before. | Must |
| V-09 | The ceremony can be skipped with the A button. | Should |

## 3. Assumptions

These points were open and are settled as follows:

1. **Where the mountains stand:** in a wide arc behind the church and the village, as seen from the menu
   camera. The side behind the camera stays open.
2. **How large:** the highest peak rises about 2200 m above the meadow at a distance of roughly 3.3 km, so it
   stands high in the sky above the church tower. The lower slopes disappear in haze, which makes the
   mountains look even larger. The menu camera is tilted up a little so that the peaks are in the picture.
3. **A little frightening:** dark, steep, jagged rock, one dominant peak shaped like a fang, and a band of
   dark clouds around it. Not too frightening: the snow caps are bright in the sun, the sky above the
   meadow stays friendly, and there are no monsters, lightning or skulls.
4. **Who is shown at the ceremony:** always the dragon that finished first – also when the AI opponent wins
   in single-player mode. The other dragon is the loser.
5. **When there is a ceremony:** after every race with two dragons (against the AI and with two players).
   In training only one dragon flies; there the result appears directly as before.
6. **Where the ceremony takes place:** on a small festive platform floating above the start ring of the
   track that was just flown, so the scenery of the track is the backdrop.
7. **Decoration:** a golden crown with gems on the head and a garland of flowers around the neck.
8. **Sequence:** cross-fade (about 1 second), then about 7 seconds of ceremony, then the result panel
   appears in front of the ceremony, which keeps running behind it; the camera pulls back so that the
   dragons stay visible around the panel. In split-screen mode the ceremony uses the whole screen.
9. **VR:** no ceremony in VR mode for now; the result appears as before.
