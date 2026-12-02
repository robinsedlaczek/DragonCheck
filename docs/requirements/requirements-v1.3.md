# DragonCheck – Requirements Version 1.3

As of: 2026-11-29 · Status: implemented (for limitations see the implementation plan); addendum section 7 implemented, first full benchmark run on 2026-12-02

Basis: [Version 1](requirements.md), [Version 1.1](requirements-v1.1.md) and [Version 1.2](requirements-v1.2.md).
Implementation: [Implementation plan Version 1.3](../plan/implementation-plan-v1.3.md).
Tests: [Test coverage](../tests/test-coverage.md).

## 1. Dragon meadow (Drachenwiese)

| ID | Requirement | Priority |
|----|-------------|-----------|
| A-30 | The dragon meadow lies in a village. There is a church in the village. | Must |
| A-31 | The lake on the dragon meadow is considerably larger than before. | Must |
| A-32 | The fish stay; the dragons still hunt them. | Must |
| A-33 | A lake monster lives in the lake – not too big and not too small. | Must |
| A-34 | The lake monster sometimes snaps at the dragons but never hits them. | Must |
| A-35 | Sometimes a dragon and the lake monster fight each other a little. | Must |
| A-36 | The "Drachenstall" lettering is old-fashioned and a little rusty, fitting for dragons. | Must |

## 2. Dragons

| ID | Requirement | Priority |
|----|-------------|-----------|
| K-10 | Every dragon wears a saddle that matches its dragon kind. | Must |
| K-11 | The saddles are not colorful but made of leather (leather colors). | Must |
| K-12 | Every dragon wears a bridle: inconspicuous and also made of leather. | Must |

## 3. Race

| ID | Requirement | Priority |
|----|-------------|-----------|
| R-10 | Treats (power-ups) practically no longer disappear: a collected treat reappears after 42 milliseconds, so that the following dragon gets it too. | Must |
| R-11 | The next ring a player has to fly through is highlighted (lit up or outlined). | Must |
| R-12 | The highlight matches the scenery of the respective track. | Must |
| R-13 | In a two-player game each player sees their own next ring highlighted. | Should |

## 4. Difficulty levels

| ID | Requirement | Priority |
|----|-------------|-----------|
| G-10 | There is a third difficulty level **Schwer**. | Must |
| G-11 | "Schwer" includes all rules of the other levels (bouncing off the frame, mandatory rings with a 100 m penalty). | Must |
| G-12 | In addition, the rings are alternately smaller and larger. | Must |
| G-13 | The rules also apply to the AI opponent. | Should |

## 5. New tracks

| ID | Requirement | Priority |
|----|-------------|-----------|
| S-20 | Track **Todesstern** (Star Wars): you fly with the dragons over the Death Star. | Must |
| S-21 | You fly over the trench that runs around the Death Star. | Must |
| S-22 | The exhaust port is visible; you fly into it or over it. | Must |
| S-23 | The Death Star looks big and gloomy. | Must |
| S-24 | Track **Taubenstadt**: a big city in which a great many pigeons fly through the air. | Must |
| S-25 | In the middle of the city there are a large market and a large fountain; the track leads over them. | Must |

## 6. Tests and documentation

| ID | Requirement | Priority |
|----|-------------|-----------|
| T-01 | There are automated tests that check the game as comprehensively as possible. | Must |
| T-02 | The tests run without a human, headless, and without changing the user's save file. | Must |
| T-03 | Every new feature gets its own tests; bugs that are found are later added as tests. | Must |
| T-04 | An overview shows which requirement is checked by which test and what cannot be checked automatically. | Should |
| D-20 | Requirements, plans and README are up to date; commits are made frequently. | Must |
| D-21 | Everything in the repository is written in English: documents (especially the documentation), file names, code comments, tool output and commit messages. Texts the players see in the game stay German. | Must |

## 7. Addendum: benchmark run for the frame rate

Basis: [Concept for performance tests](../tests/performance-concept.md), section 8 ("slim benchmark").

| ID | Requirement | Priority |
|----|-------------|-----------|
| PF-01 | One command measures the frame rate with rendering: every track alone and with two players (split screen), and the dragon meadow with the menu. | Must |
| PF-02 | Measurements are taken in full screen at full resolution and additionally with the 3D image at half size (half the width and half the height). | Must |
| PF-03 | Per scene: warm-up, then a fixed measuring duration; the AI pilot flies, V-Sync is off. | Must |
| PF-04 | Measured values per scene: average, worst 1 % of frames, longest single frame, loading time. | Must |
| PF-05 | The run records: graphics chip, resolution, screen refresh rate in hertz, mains or battery power, engine version, commit. | Must |
| PF-06 | The result is a table with a traffic-light rating per scene (target: 60 fps, worst 1 % not below 45, or 40 with two players, no frame slower than 1/30 s), as a readable report and as a file with all numbers. | Must |
| PF-07 | A run in which the window was not in the foreground, or in which the frame rate sits conspicuously exactly on a limit, is marked as disturbed. | Must |
| PF-08 | A missed target only warns; nothing is blocked. | Must |
| PF-09 | The 3D image can be rendered smaller internally (basis for a later setting). | Should |

## 8. Assumptions

These points were open and have been decided as follows:

1. **Treat:** Half a second, a quarter of a second and 42 milliseconds were named one after another.
   The last value applies: 42 ms. So that the same dragon does not get a treat several times in a row
   while it is still flying through it, the treat only counts for that dragon again once it has left it.
2. **Schwer:** The rings alternately have 0.75 times and 1.25 times the normal size.
   The start ring is large.
3. **Highlight:** The next ring of every human player is highlighted. In split screen each player sees
   only their own highlight. The AI opponent gets none.
4. **Lake monster:** a sea serpent with a long neck, about 12 m long; the neck rises a good 5 m out of the
   water. It surfaces and dives on its own. When a dragon drinks or swims, it occasionally snaps at it –
   always missing. In about half of the cases the dragon fights back, and both threaten and snap
   for a few seconds without hitting each other.
5. **Village:** Half-timbered houses and the church stand outside the fence around the meadow; the church
   can be seen from the menu.
6. **Saddles:** Glut wears a narrow racing saddle of dark leather, Azur a wide trail saddle
   of light leather with a blanket roll. The bridle consists of narrow leather straps on the head with
   short reins.
7. **Todesstern:** freely adapted, one lap. The course crosses the large equatorial trench twice,
   leads through a narrow trench to the exhaust port and over it, and through the superlaser dish.
8. **Taubenstadt:** a freely invented city, two laps. The course is a skewed figure eight and crosses
   itself above the fountain on the market square at two heights.
9. **Tests:** Picture and sound are still checked by a human (appearance, flight feel). The tests check
   logic, rules, the construction of all worlds and complete races in fast-forward.
