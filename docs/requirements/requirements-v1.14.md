# DragonCheck – Requirements Version 1.14

As of: 2026-12-05 · Status: implemented; checked with tests and screenshots – nobody has heard the coo in the game or seen the droppings fall yet

Basis: versions [1](requirements.md) to [1.13](requirements-v1.13.md).
Implementation: [Implementation plan Version 1.14](../plan/implementation-plan-v1.14.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. The pigeons of Taubenstadt

| ID | Requirement | Priority |
|----|-------------|-----------|
| PG-01 | The pigeons coo ("Buhu") when a dragon flies through below them. The sound is pleasant and as close to real pigeons as possible. | Must |
| PG-02 | The pigeons drop their droppings on dragons flying below them. | Must |
| PG-03 | A dragon that is hit looks dirtier with every hit. | Must |

## 2. One look for menus, overlays and HUD

| ID | Requirement | Priority |
|----|-------------|-----------|
| UI-01 | Menus, overlays (pause, track draw, loading) and the HUD of the race share the look of the result banner at the end of a race: dark dragon leather with scales, gold lines. | Must |
| UI-02 | The look fits the game more and appears of higher quality than the plain grey panels of before. | Must |
| UI-03 | Everything stays as readable and as operable as before; nothing changes in what the menus do. | Must |

## 3. Assumptions

These points were open and are settled as follows:

1. **Below a flock** means: inside the circle a flock flies, and lower than the flock (up to 45 m).
   The pigeons sitting on the square neither coo nor drop anything.
2. **The coo** is a recording of a real pigeon (decided on 2026-12-05, after a first version with a
   computed sound): six calls cut from one CC0 recording from Freesound, three whole calls
   ("coo-COO, coo-cooo") and three short ones ("bu-huu"), one of them at random, each time a little
   different in pitch. It is heard only for the dragons of players, louder the closer the flock.
   The recording is credited under "Lizenzen". The computed sound stays as a fallback if the files
   are missing.
3. **Droppings** fall as small white blobs and always hit: a dragon below a flock is hit every one to
   two seconds. A hit makes a small splat sound, a short hint in the HUD of that player
   ("Platsch! Taubendreck!") and adds white splashes on the back and the wings of the dragon. After
   about eight hits the dragon is as dirty as it gets.
4. **Only looks:** the dirt does not slow a dragon down. Computer dragons get dirty too. The dirt
   stays for the victory ceremony (it really does since version 1.16, where a thundercloud washes
   it off) and is gone at the next race.
5. **The look of the panels:** the leather of the result banner (dark red at the top fading to night
   blue), its scales fading towards the text, a bold and a fine gold line along the border, corners
   cut at an angle like a shield. Headings get the gold line with the diamond of the banner. The
   selected row of a menu is a gold-framed plate with a diamond. Colors and fonts stay those of the game.
6. **Not changed:** the splash screen, the result banner itself, texts, order and behaviour of the menus.
