# DragonCheck – Implementation Plan Version 1.23

Basis: [Requirements Version 1.23](../requirements/requirements-v1.23.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Training for two players (TT-01) | ✅ | Menu rows "Art" and "Spieler" on the training page |
| 2 | Free flight: time, points, territory, result (FF-01, FF-02, FF-05 to FF-07) | ⚠️ | Built and tested by the automated tests; nobody has flown it by hand yet. The points per object and the length of the flight are first guesses. |
| 3 | Flying objects of all ten worlds (FF-03, FF-04) | ✅ | 26 to 48 common and 4 to 8 rare objects per world; looked at in stills only |
| 4 | Board of the best, kept in the save file (HS-01 to HS-04) | ✅ | Five results per track and kind |
| 5 | Tests, pictures, documentation, EXE | ✅ | 343 tests in 34 files; the two new sounds (pop, chime) have not been listened to |
| – | Free flight as a mode of the real game (FF-08) | ⬜ | Later version, after the trial in the training |

## 1. Training for two players

- `Game.training_players` (1 or 2) and `Game.free_flight` (bool) describe the training;
  `Game.player_count()` returns 2 for a training of two.
- `RaceScene._spawn_racers()`: in the training there are as many dragons as players, all flown
  by humans (two on the split screen).
- Menu page "Training": new rows "Art" (Rennen / Freiflug) and "Spieler" (1 / 2); the row of
  the second dragon appears with two players.
- Test helpers: `--training --players=2`, `--free-flight`.

## 2. Free flight

- `Hunt` (`scripts/hunt/hunt.gd`), a child of the race scene, only in free flight: the clock
  (`SECONDS` = 120), one `Score` per dragon (points, objects, rings, treats, best series),
  `award()`, the ring check (crossing the plane of a ring inside its radius, each ring rests
  15 s per dragon), the series, and the end of the flight.
- `Racer.free`: no laps, no ring rules, no "wrong way"; the nearest point of the track is
  searched along the whole track; the corridor grows to `Hunt.TERRITORY` (300 m).
- `RaceScene`: builds the hunt, lets it tick, gives treats to it, ends in the result banner
  with points instead of times (no ceremony), submits the points to the board.
- `Hud`: a card with points and time left that is always shown in free flight; place and lap
  are left out; the miniature shows the flying objects as dots and turns with the dragon's nose.

## 3. Flying objects

- `Targets` (`scripts/hunt/targets.gd`): a table per track id with the common and the rare
  kind (name, points, shape, colors, speed), the meshes (built with `MeshKit`), and the
  objects themselves: each circles a point near the track, above the ground and below the
  ceiling; `hit_by()` tests breath (`Breath.hits` with the size of the object) and touch; a
  burst object comes back elsewhere after `RESPAWN` seconds.
- `PigeonWorld`: pigeons of the flocks shot down in free flight give 5 points each
  (`WorldBase.hunt`).
- Sound: a short computed "pop" for the common and a chime for the rare object.

## 4. Board of the best

- `Save`: `data["board"] = {track: {"race": [...], "hunt": [...]}}`, entries
  `{"value", "dragon", "date"}`, five per list, race times ascending, points descending.
  `submit_time()` and the new `submit_points()` add entries; `board(track, kind)` reads them;
  old best times (`data["best"]`) are taken over when the file is loaded.
- Menu: page "Bestenliste" with the row "Strecke" and a panel that shows both lists.
- Result banner: line "Rekord" with the best points in free flight.

## 5. Tests, pictures, documentation

- `game/tests/test_free_flight.gd`, `test_board.gd`, additions to `test_ui.gd` and `test_game.gd`.
- Pictures of free flight (one and two players), of the board and of the training page.
- README, test coverage, EXE.
