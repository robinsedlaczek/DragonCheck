# DragonCheck – Implementation Plan Version 1.7

Basis: [Requirements Version 1.7](../requirements/requirements-v1.7.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations · ↩️ withdrawn

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Throttle accelerates to the former treat speed; treat adds on top (R-20 to R-23) | ↩️ | built on 2026-12-03, **taken back on 2026-12-04** on request (commit 642b547 reverted). Flight speed, AI pilot and their tests are as in version 1.6 again |
| 2 | House next to the dragon stable (A-60) | ✅ | at (-30, -36), 4.5 m left of the stable, door towards the meadow; the gate in the fence is gone |
| 3 | Chimney with moving smoke (A-62, A-63) | ✅ | gray stone with a cap; 46 soft puffs that rise, drift and dissolve |
| 4 | Riders walk to their dragons, stroke them and walk back (A-61) | ✅ | first visit after 12 to 40 seconds, then every 45 to 100 seconds if the dragon can be visited |
| 5 | Start sequence adapted to the new place of the house | ✅ | now about 8 seconds; seen at full speed running through into the race |
| 6 | Soft string music on the dragon meadow (MU-10, MU-11) | ⚠️ | 72 seconds, twelve bars in D major, at least ten string voices at any time, stereo with hall; **nobody has listened to it yet** |
| 7 | Tests, documentation, EXE | ✅ | 7 new tests (218 in total, after the three speed tests were removed again); README and test coverage updated; EXE rebuilt |

## 1. Flight speed (withdrawn)

Taken back on 2026-12-04; the description below is kept for the record and no longer matches the code.

- `DragonDefinition.top_speed()` = `max_speed × boost_factor`: the speed at full throttle.
- `Racer`: target speed = cruising speed + throttle × (top speed − cruising speed). With a treat:
  top speed × (`BOOST_ALONE` + throttle × (`BOOST_WITH_THROTTLE` − `BOOST_ALONE`)).
  Acceleration under throttle = `acceleration × THROTTLE_ACCEL`.
- `AiPilot.throttle()`: looks at the curve ahead and limits the throttle so that the turning circle at
  that speed still fits the curve.
- **Acceptance:** tests for the four speeds and the time to top speed; automatic races on all tracks in
  all difficulty levels still finish without missed rings.

## 2. House next to the stable

- `MeadowWorld.RIDERS_HOUSE` moves inside the fence, left of the stable, door towards the meadow.
- The fence is closed again; the house becomes an obstacle for the walking dragons.

## 3. Chimney and smoke

- Chimney of gray stone with a cap on the roof ridge; `ChimneySmoke`: soft puffs (particles) that rise,
  grow, drift sideways and fade.

## 4. Stroking

- `MeadowRider` (script `worlds/meadow_rider.gd`): one per rider. States: at home (talking), walking to
  the dragon, stroking, walking back. She only sets off when her dragon stands or lies on the ground
  nearby; the dragon is asked to wait (`MeadowDragon.wait_for_visit()`).
- Walking uses the path finding of the meadow, so she walks around the lake and the stable.

## 5. Start sequence

- The dragons wait in front of the house; the riders walk the few steps to them. The camera stands in
  the meadow and looks at the house.

## 6. String music

- `StringSynth` (script `audio/string_synth.gd`): string ensemble – each note played by several slightly
  detuned saw-like voices with slow attack and release, a low-pass filter, and a large stereo reverb.
- `StringPieces`: the piece for the meadow as chords and a melody.
- `Music`: the meadow plays this piece; rendering takes several seconds, so the finished sound is kept in
  a file and only rendered again when the piece changes.

## 7. Tests and documentation

- Tests for speeds, house, chimney, stroking, start sequence and string music; README, test coverage and
  this plan are kept up to date.

## Measured: duration of a race with the withdrawn speed

For the record. Since the change was taken back, the column "Version 1.6" applies again.
AI opponents, difficulty "Einfach", from the automated tests:

| Track | Version 1.6 (valid again) | With the withdrawn speed |
|-------|----------:|----:|
| Burg Drachenfels | 1:19 | 1:02 |
| Neonstadt Orbit 7 | 1:36 | 1:14 |
| Berlin | 1:14 | 0:58 |
| Silvesternacht | 1:30 | 1:10 |
| Vulkaninsel Feuerschlund | 1:25 | 1:08 |
| Wolkenreich | 1:24 | 1:05 |
| Todesstern | 1:08 | 0:53 |
| Taubenstadt | 1:31 | 1:11 |

**Decided on 2026-12-03:** the races stay as short as they are; the tracks are not lengthened.
**2026-12-04:** no longer relevant, the speed change was withdrawn.

## Open items

- **Playtest:** the stroking and the start sequence at the new place have not been played.
- **Listening:** the string music was written as notes and checked by the tests (key, slow tempo, soft
  attack, stereo, seamless repeat), but it has not been heard by anyone. Loudness and character may need
  adjusting.
- **First start:** the string music is rendered once (about 3 seconds in the background) and then kept
  in a file; the meadow is silent for those seconds on the very first start.
- **Stroking:** the rider stands at the dragon's shoulder and moves her hand; hand and dragon do not
  touch exactly.

## Change log

| Date | Change |
|-------|----------|
| 2026-12-03 | Plan created |
| 2026-12-03 | Speed model, house, chimney, stroking, start sequence and string music built |
| 2026-12-03 | Deviation: the deliberately offset test flight (`--ai-offset`) flies without throttle, so that the ring tests stay exact |
| 2026-12-03 | Deviation: string music at 16 kHz instead of 22 kHz – its overtones end at 4 kHz anyway, and rendering is faster |
| 2026-12-03 | Decision: the shorter races are accepted, the tracks are not lengthened |
| 2026-12-04 | Flight speed withdrawn on request: commit 642b547 reverted (speed model, AI easing off before curves, three tests, duration limits of the race tests). House, chimney, stroking, start sequence and string music stay |
