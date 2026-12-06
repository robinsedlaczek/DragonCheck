# DragonCheck – Implementation Plan Version 1.21

Basis: [Requirements Version 1.21](../requirements/requirements-v1.21.md)

Legend: ⬜ open · 🔄 in progress · ✅ done · ⚠️ done with limitations

## Progress

| No. | Stage | Status | Notes |
|-----|-------|--------|-------|
| 1 | Setting "Erweiterte Anzeige", plain HUD (HU-01 to HU-03) | ✅ | |
| 2 | Track miniature in 3D that turns (MM-01 to MM-03) | ⚠️ | When the dragon is at one end of a long track, the far end leaves the frame. The turning was tested, not watched in motion. |
| 3 | Tests, pictures, documentation, EXE | ✅ | 295 tests in 31 files |
| 4 | The name of the dragon lies at the lower edge (HU-04); rivals stay visible (MM-03) | ✅ | Wish added while building |

## 1. Plain HUD

- `Game.hud_details` (off by default), setting "hud_details" in the save file,
  `Game.set_hud_details(on)`. Test helper `--hud=full|plain`.
- `Hud`: the cards for place and lap, time, and speed and boost are the "details"; they are
  built as before and hidden unless `Game.hud_details` is on (`Hud.set_details(on)`).
  Name tag, miniature, hints and the large announcements are always shown.
- Settings: row "Erweiterte Anzeige".

## 2. Miniature

- `TrackView3D` (`scripts/ui/track_view_3d.gd`), a Control that draws by itself (no second 3D
  picture, so it costs next to nothing):
  - `set_track(points)` takes the course in world coordinates;
  - `set_view(position, heading)` fixes this place at the anchor (middle, in the lower third)
    and turns the heading upwards;
  - `project(point)` turns a world position into a place in the miniature: turned around the
    player, seen slanted from above (the camera looks down at 42°), heights exaggerated;
  - drawn from back to front: shadow of the track on the ground, posts, the track itself (brighter
    with height), start line, the other dragons with their posts, the own dragon as an arrow.
- `Hud` feeds it with the position of its dragon and the direction of the track there
  (`racer.path.tan_at(racer.offset)`), turned smoothly.

## 3. Tests and documentation

- `test_hud.gd`: plain by default, details with the setting, the setting is remembered, the row
  in the settings; the projection (fixed anchor, ahead is up, right is right, higher is higher,
  turning), markers, drawing without errors.
- Pictures of both HUD modes.

## 4. Name at the lower edge, rivals

- `Hud.name_tag`: a label without a card at the lower left edge, in the color of the dragon,
  `NAME_ALPHA` see-through, with the shader `ground_text.gdshader` (squashed, narrower towards
  the top).
- `TrackView3D.marker_order()`: the own arrow first, the dots of the rivals on top; the arrow is
  larger (radius 9) than the dots (4.5).

## Change log

| Date | Change |
|-------|----------|
| 2026-12-06 | Plan created |
| 2026-12-06 | Stages 1 to 3 done. The miniature looks down at 42° and reaches 0.6 of the diagonal of the track to each side. |
| 2026-12-06 | Stage 4 added and done: the name is no longer a card of the HUD; rivals are drawn on top of the own arrow. |
