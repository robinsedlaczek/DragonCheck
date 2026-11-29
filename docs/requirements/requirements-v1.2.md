# DragonCheck – Requirements Version 1.2

As of: 2026-11-29 · Status: implemented (for limitations see the implementation plan)

Basis: [Version 1](requirements.md) and [Version 1.1](requirements-v1.1.md).
Implementation: [Implementation plan Version 1.2](../plan/implementation-plan-v1.2.md).

## 1. Dragon meadow (Drachenwiese)

| ID | Requirement | Priority |
|----|-------------|----------|
| A-20 | On every visit to the dragon meadow the dragons behave differently: the order and duration of their activities are random, there is no fixed rhythm. | Must |
| A-21 | The dragons can land on the roof of the stable. | Must |
| A-22 | There is a ball. The dragons play with it, also together. | Must |
| A-23 | The dragons can swim in the pond. | Must |
| A-24 | There are fish in the pond, which the dragons occasionally hunt. | Should |
| A-25 | Birds fly past. If a dragon is in the air, it flies along with them for a while. | Should |

## 2. Settings

| ID | Requirement | Priority |
|----|-------------|----------|
| E-01 | There is a separate "Einstellungen" section in the menu. | Must |
| E-02 | "Stick nach oben" (climb or descend) can be set per player: separately for player 1 and player 2. | Must |
| E-03 | The settings show which controller is assigned to which player. | Should |
| E-04 | There are two difficulty levels: **Einfach** and **Normal**. They are chosen in the settings. | Must |
| E-05 | Settings remain saved after quitting. | Should |

## 3. Difficulty levels

| ID | Requirement | Priority |
|----|-------------|----------|
| G-01 | **Einfach:** Game logic, physics and rules stay as before. | Must |
| G-02 | **Normal:** If a dragon flies into the frame of a ring, it bounces off and loses speed. | Must |
| G-03 | **Normal:** Every ring must be flown through. Whoever skips a ring is moved back 100 m as a penalty. | Must |
| G-04 | The rules also apply to the AI opponent. | Should |

## 4. User interface

| ID | Requirement | Priority |
|----|-------------|----------|
| U-10 | Menus and displays look more modern and more consistent: one font throughout, clear size steps, few colors. | Must |
| U-11 | Text sits on semi-transparent panels and is easy to read on any background. | Must |
| U-12 | The main menu is streamlined and divided into sections so that further items can be added. | Must |
| U-13 | During a race, each player sees on their screen a schematic map of the track with their own position and that of the other dragon. | Must |
| U-14 | This applies in the single-player game and in the two-player game. | Must |

## 5. Game modes and track selection

| ID | Requirement | Priority |
|----|-------------|----------|
| M-10 | There is a **training mode**, for one player only. | Must |
| M-11 | In training, the player chooses the track and the dragon themselves. | Must |
| M-12 | In a race (1 or 2 players) the track is selected at random. | Must |
| M-13 | Before the race, a screen "Das Rennen geht gleich los" appears, showing all tracks as small schematic pictures. | Must |
| M-14 | The selection runs like a wheel of fortune: the tracks are highlighted one after another, then the marker stops on the track of the race. | Must |

## 6. New tracks

| ID | Requirement | Priority |
|----|-------------|----------|
| S-10 | Track **Berlin**: a race over Berlin with recognizable landmarks. | Must |
| S-11 | Track **Silvesternacht**: a dark, clear starry night over fields, lots of colorful fireworks in the air, below a pasture with various cows. | Must |
| S-12 | Two more, freely invented tracks. | Must |
| S-13 | The track layouts are more varied than a simple circle. | Must |
| S-14 | Longer tracks have fewer laps; a race still lasts about 1.5 minutes. | Should |

## 7. Documentation

| ID | Requirement | Priority |
|----|-------------|----------|
| D-10 | All requirements are recorded in requirements documents under `docs/requirements/`. | Must |
| D-11 | For the requirements there are implementation plans under `docs/plan/` with the status kept up to date. | Must |

## 8. Assumptions

These points were open and have been settled as follows:

1. "Normal" is the harder of the two levels (the request also called it "schwierig", i.e. "difficult").
2. The two freely invented tracks are **Vulkaninsel** and **Wolkenreich**. Together with Berlin and
   Silvesternacht this makes six tracks.
3. In training the player flies alone, without an AI opponent; time and best time are displayed.
4. Berlin is rebuilt scaled down and simplified: Brandenburg Gate, Victory Column, Reichstag, Spree,
   Berlin Cathedral and TV Tower are in the correct order, but closer together.
5. When bouncing off a ring, the dragon is moved back a little and towards the center of the ring and loses
   a good half of its speed.
6. Fish and birds are simple, schematic animals.
