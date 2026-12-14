# DragonCheck – Requirements Version 1.23

As of: 2026-12-14 · Status: implemented (FF-08 is a later version)

Basis: versions [1](requirements.md) to [1.22](requirements-v1.22.md).
Implementation: [Implementation plan Version 1.23](../plan/implementation-plan-v1.23.md).
Tests: [Test coverage](../tests/test-coverage.md).

A new way to play: free flight with a hunt for points. A training for two players. A board of
the best results that is kept.

## 1. Free flight ("Freiflug")

| ID | Requirement | Priority |
|----|-------------|-----------|
| FF-01 | A new way to play in which the dragons fly around freely in a world: no laps, no finish, no rival that has to be beaten to the line. | Must |
| FF-02 | Free flight is about collecting points within a fixed time. When the time is up, the points are the result. | Must |
| FF-03 | Points are won by shooting down flying objects with the breath of the dragon (as with the pigeons of Taubenstadt). | Must |
| FF-04 | Every world has flying objects of its own that fit the world. | Must |
| FF-05 | There are further ways to win points (left to the developer). | Should |
| FF-06 | Free flight is first offered in the training. | Must |
| FF-07 | During the flight the player always sees the points and the time that is left. | Must |
| FF-08 | Later stage, after Robin and Berenike have tried free flight in the training: free flight becomes a mode of the real game, for one player and for two players. | Later |

## 2. Training for two players

| ID | Requirement | Priority |
|----|-------------|-----------|
| TT-01 | The training of the normal dragon race can be flown by two players on the split screen: both choose their dragon, the track is chosen freely, no computer dragon flies along. | Must |

## 3. Board of the best ("Bestenliste")

| ID | Requirement | Priority |
|----|-------------|-----------|
| HS-01 | The points won in free flight appear on a board of the best. | Must |
| HS-02 | The board also shows the best race times of each track. | Must |
| HS-03 | The board is kept: it holds several results per track, with the dragon and the day, and survives the end of the game. | Must |
| HS-04 | The board can be looked at from the main menu. | Must |

## 4. Assumptions

The wish was dictated; open points are settled as follows:

1. **Name:** the new way to play is called "Freiflug" in the game.
2. **"Vielleicht beginnen wir mit dem Trainings-Modus" / "nach dem Trainingsmodus und dessen
   Erprobung":** this version builds free flight into the training only. The mode of the real
   game (FF-08) is a later version, after the two have tried it – then with a computer dragon
   that hunts for points too. It is not built now.
3. **Two players in free flight:** because the training now knows two players (TT-01), free
   flight can be flown by two in the training as well: both hunt in the same world on the split
   screen, whoever has more points when the time is up has won.
4. **Time:** a free flight lasts 2 minutes.
5. **"Abschießen":** the breath of the dragon (LT) is the shot. A flying object inside the
   stream of fire or ice bursts and gives points. Flying into an object counts as well, so that
   small players score too. A burst object comes back at another place after a few seconds.
6. **Flying objects of the worlds** (two per world: a common one for 10 points and a rare
   golden or glowing one for 30 points):

   | World | Common | Rare |
   |-------|--------|------|
   | Burg Drachenfels | Papierdrachen (paper kites) | Goldener Wetterhahn (golden weathercock) |
   | Neonstadt Orbit 7 | Lieferdrohnen (delivery drones) | Leuchtkugel (glowing orb) |
   | Berlin | Luftballons (balloons) | Goldener Berliner (golden doughnut) |
   | Silvesternacht | Raketen (fireworks rockets) | Goldrakete (golden rocket) |
   | Vulkaninsel Feuerschlund | Lavabrocken (lumps of lava) | Feuervogel (firebird) |
   | Wolkenreich | Luftballons (balloons) | Regenbogenballon (rainbow balloon) |
   | Todesstern | Spähsonden (probes) | Kommandosonde (command probe) |
   | Taubenstadt | the pigeons of the flocks (5 points each) and Brieftauben (carrier pigeons) | Goldtaube (golden pigeon) |
   | Gletscherland | Schneebälle (snowballs) | Eiskristall (ice crystal) |
   | Saturnringe | Kometen (comets) | Satellit (satellite) |

7. **Further ways to win points (FF-05):**
   - *Rings:* the rings of the track stay in the world. Flying through a ring gives 5 points;
     the same ring counts again after 15 seconds. The direction does not matter.
   - *Treats:* a treat gives 3 points (and the turbo as always).
   - *Series:* objects shot down in quick succession (within 4 seconds of each other) count
     double from the second and triple from the third on.
8. **Where the dragons may fly:** anywhere within about 300 m of the track. Whoever leaves this
   territory is asked to turn back and, after a few seconds, is put back onto the track. The
   rules of the rings ("Normal", "Schwer") do not apply in free flight; headwinds and the
   flying rocks of the Saturnringe stay.
9. **"Etwas persistenter":** until now the game kept one best time per track. Now the save file
   holds the five best race times and the five best free-flight results of every track, each
   with the dragon and the day. The best times kept so far are taken over into the board.
10. **Whose results count:** results of human players (also from the training, as before);
    computer dragons do not appear on the board. No names are typed in – the game is played
    with controllers; the board shows the dragon instead.
11. **Victory ceremony:** free flight ends with the result banner, without the ceremony on the
    podium (that belongs to the race).
