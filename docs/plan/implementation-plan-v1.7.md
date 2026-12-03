# DragonCheck – Implementation Plan Version 1.7

Basis: [Requirements Version 1.7](../requirements/requirements-v1.7.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Requirement | Status | Notes |
|-----|-------------|--------|-------|
| 1 | Throttle accelerates to the former treat speed; treat adds on top (R-20 to R-23) | ⬜ | |
| 2 | House next to the dragon stable (A-60) | ⬜ | |
| 3 | Chimney with moving smoke (A-62, A-63) | ⬜ | |
| 4 | Riders walk to their dragons, stroke them and walk back (A-61) | ⬜ | |
| 5 | Start sequence adapted to the new place of the house | ⬜ | |
| 6 | Soft string music on the dragon meadow (MU-10, MU-11) | ⬜ | |
| 7 | Tests, documentation, EXE | ⬜ | |

## 1. Flight speed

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

## Change log

| Date | Change |
|-------|----------|
| 2026-12-03 | Plan created |
