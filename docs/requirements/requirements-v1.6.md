# DragonCheck – Requirements Version 1.6

As of: 2026-12-02 · Status: implemented; checked with tests and screenshots, not yet playtested

Basis: versions [1](requirements.md), [1.1](requirements-v1.1.md), [1.2](requirements-v1.2.md),
[1.3](requirements-v1.3.md), [1.4](requirements-v1.4.md) and [1.5](requirements-v1.5.md).
Implementation: [Implementation plan Version 1.6](../plan/implementation-plan-v1.6.md).
Tests: [Test coverage](../tests/test-coverage.md).

The figures are modeled after a picture supplied with the request: three figures in fantasy costumes,
each in front of a banner.

## 1. Riders and king

| ID | Requirement | Priority |
|----|-------------|-----------|
| RI-01 | Each dragon has a rider. The figure on the right of the picture is the rider of Glut, the figure on the left is the rider of Azur. | Must |
| RI-02 | The two riders are modeled after the picture in the 3D style of the game. | Must |
| RI-03 | The figure in the middle of the picture is the king and game master. He can be seen every now and then. | Must |
| RI-04 | In a race each rider sits on her dragon. | Must |
| RI-05 | The riders are also shown with their dragons on all other screens, such as the victory ceremony. | Must |

## 2. House of the riders on the dragon meadow

| ID | Requirement | Priority |
|----|-------------|-----------|
| A-50 | The riders have a house next to the dragon meadow, on its left side. | Must |
| A-51 | The house is somewhat larger than the other houses of the village, but not much larger. | Must |
| A-52 | It has a blue roof and is otherwise white, with a brown wooden door and two windows, one to the right and one to the left of the door. | Must |
| A-53 | Above the door, in sweeping, slightly rusty lettering, it says "Berenike und Antonia". | Must |
| A-54 | The riders do not walk around. They stand in front of their house next to the door and act as if they were talking busily – without speech bubbles. | Must |

## 3. Start sequence

| ID | Requirement | Priority |
|----|-------------|-----------|
| ST-01 | When a race is started, a short sequence is shown first. | Must |
| ST-02 | The riders walk from their house to their dragons. | Must |
| ST-03 | They mount their dragons and fly off to the race. | Must |
| ST-04 | The sequence can be skipped with the A button. | Should |

## 4. Victory ceremony

| ID | Requirement | Priority |
|----|-------------|-----------|
| V-10 | At the victory ceremony each rider stands next to her dragon: the winning rider with her dragon on the podium, the others below. | Must |
| V-11 | The winning rider is as happy as her dragon and jumps into the air. | Must |
| V-12 | The losing rider comforts her dragon. | Must |

## 5. Camera perspectives in a race

| ID | Requirement | Priority |
|----|-------------|-----------|
| CA-01 | In a race the camera perspective relative to the dragon can be changed – in all kinds of race. | Must |
| CA-02 | The RB button switches through the perspectives in this order: 1, 2, 3, 4 and back to 1. | Must |
| CA-03 | Perspective 1: you are the dragon yourself. | Must |
| CA-04 | Perspective 2: you sit on the dragon – on its head, neck or back – and see only a little of it. | Must |
| CA-05 | Perspective 3: directly behind the dragon, fairly close, but the whole dragon is visible. | Must |
| CA-06 | Perspective 4: the previous view, a little further behind the dragon. | Must |

## 6. Breathing fire and ice

| ID | Requirement | Priority |
|----|-------------|-----------|
| BR-01 | The red dragon breathes fire, the blue dragon breathes icy gas. | Must |
| BR-02 | In a race the LT button triggers the breath of the player's dragon. | Must |
| BR-03 | This works everywhere on the track and at any time. | Must |
| BR-04 | The aim is to hit the opponent. | Must |
| BR-05 | A dragon that is hit slows down for as long as the stream hits it. | Must |

## 7. Tests and documentation

| ID | Requirement | Priority |
|----|-------------|-----------|
| D-30 | Requirements, implementation plan with status, README and test coverage are kept up to date; commits are made often. | Must |
| T-10 | The automated tests are extended for all new functions. | Must |

## 8. Assumptions

These points were open and are settled as follows:

1. **"Reiterin von Claude":** the request named "Claude" as the dragon of the right-hand figure. There is no
   dragon of that name; it is taken to be a mishearing of **Glut**, the only other dragon.
2. **Names:** the request does not say which rider is Berenike and which is Antonia. The game therefore
   only calls them "rider of Glut" and "rider of Azur"; the names appear on the house sign.
3. **What the figures look like** (taken from the picture, in the simplified style of the game):
   - **Rider of Glut** (right): long wavy brown hair, glasses, purple robe with golden trim and wide
     sleeves, purple cloak, a pendant with a purple gem, brown boots, and a staff with a twisted shaft
     and a glowing purple orb.
   - **Rider of Azur** (left): long straight blond hair, pointed elf ears, a golden circlet on the
     forehead, a cream and golden dress with a long cape, brown trousers, golden boots, and a bow with
     a quiver of arrows on her back.
   - **King** (middle): gray curly hair, beard, glasses, blue and golden plate armor with a lion on the
     chest, a fur collar, a blue cloak and a large sword with blue glowing runes. The picture shows no
     crown; the game gives him a small golden crown so that he is recognizable as the king.
4. **Where the king can be seen:** at the victory ceremony he stands next to the podium and applauds; in
   the start sequence he sees the riders off; on the dragon meadow he stands near the riders' house on
   some visits and not on others.
5. **The house** stands outside the fence on the left side of the meadow (as seen from the menu camera),
   with its front turned towards the meadow and the camera. The fence gets a gate there.
6. **Start sequence:** it plays on the dragon meadow after the track has been drawn (in training: after
   "Training starten") and takes about 10 seconds. The dragons wait near the gate. Every dragon that takes
   part in the race is mounted by its rider; in training that is one. Skipping with A starts the race at
   once.
7. **Riders in VR:** the rider of the player's own dragon is hidden in VR, because the player's eyes are
   where her head would be.
8. **Camera:** every player chooses the perspective for themselves (in split screen each half has its own).
   A race starts in the perspective used last (the first time: perspective 4, as before). In perspective 1
   the camera sits at the tip of the dragon's snout; in perspective 2 at the rider's eyes, and the rider
   herself is not drawn for this view. Keyboard: C (player 1), Page Down (player 2).
9. **Braking:** LT was the brake until now. LT now triggers the breath; braking stays on B and X.
   Keyboard: breath on F (player 1) and End (player 2); the brake keys stay.
10. **Breath:** a stream about 45 m long that widens towards the end, straight ahead from the dragon's
    mouth. There is no limit and no cool-down ("at any time"). A dragon inside the stream loses speed
    quickly – down to a little more than half its cruising speed – and recovers as soon as it leaves the
    stream. A boost from a treat does not protect against it.
11. **AI opponent:** it also breathes when a player's dragon is in front of it within reach (AI opponents
    leave each other alone). In "Einfach"
    only in short bursts with long pauses, so that younger players are not held back all the time.
12. **Breath and rings:** the breath changes nothing about the ring rules; the dragon that is hit can still
    steer.
