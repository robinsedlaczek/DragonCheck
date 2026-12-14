# DragonCheck – Test coverage

As of: 2026-12-14 · 357 tests in 35 files, about 29200 individual checks, run time roughly two minutes.

## Running

| What | How |
|-----|-----|
| All tests | `tools/run-tests.sh` or double-click `run-tests.bat` |
| Only one area | `tools/run-tests.sh meadow` (name of the test file or a part of it) |

The run ends with `ALL TESTS PASSED` (exit code 0) or `TESTS FAILED` (exit code 1).
Script errors in the output also count as a failure.

## How the tests work

- The tests run inside the engine itself, headless (`--headless -- --test`). `Game` then loads the runner
  `game/tests/test_runner.gd`, which executes all files `game/tests/test_*.gd`.
- Every test file inherits from `TestSuite`; every method `test_…` is a test. Check helpers: `ok`, `eq`, `near`,
  `between`, `finite`.
- Races and the meadow are **advanced by hand in fixed time steps**. A complete race thus
  takes less than a second and runs the same way on every pass.
- During a test run the game uses the file `user://dragoncheck_test.json`. The real save file
  (best times, settings) is never touched; `test_save` checks this first.
- The tests are not part of the finished EXE.
- Rule: every new feature gets its own tests. Every bug found is first reproduced as a test
  and then fixed.

## Test files

| File | Tests | What is checked |
|-------|------:|------------------|
| `test_track_path` | 6 | track curve: length, distance along the track, nearest point, coordinate system |
| `test_mesh_kit` | 7 | construction kit for models, all shaders load, materials |
| `test_auto_scale` | 8 | "Flüssiges Bild": the rule that chooses the size of the 3D picture from frame times (shrinks, grows, trials under V-Sync, hitches), the size in the viewports, the setting |
| `test_ice_saturn` | 13 | Version 1.22: Gletscherland (glaciers, drifts, rock, no trees, the low track close to the walls, the hole in the snowdrift, polar bears and penguins and their sounds, sunset, snowfall) and Saturnringe (planet and rings in the sky, large asteroids beside the track, flying rocks: ways, sizes, hits, sounds, a whole race) |
| `test_hud` | 7 | Version 1.21: the plain HUD (only miniature and name), the setting "Erweiterte Anzeige" and that it is remembered, the name at the lower edge; the miniature in 3D: fixed own place, turning, heights, rivals, drawing order |
| `test_life` | 13 | Version 1.20: the lap of Burg Drachenfels leads through and around the castle, the castle can be flown through; moving life: lanes and circles (the computation of the shaders), options, groups of copies, shapes, life of every track, no obstacles, `--no-life`, things on the ground, vehicles in the streets, air lanes of Neonstadt |
| `test_gfx` | 14 | graphics: levels build on each other, choosing levels and single steps (`--gfx`), what a level switches on in the environment, haze in split screen, sun and viewport, upscaling of large screens, VR keeps the graphics of before, the setting is saved and shown, dragons stay out of the bounced light |
| `test_pigeons` | 8 | Taubenstadt: where "below a flock" is, pigeons coo at players only and in intervals, droppings fall, follow and hit, every hit dirties the dragon up to a limit and reaches skin and wings, no slowing down, computer dragons too, nothing in other worlds |
| `test_loading` | 5 | loading screens: the texts for every track and the meadow, covering and fading, a race and the way home load behind the screen, a second change while loading is ignored, the pause is lifted on entering, not in VR |
| `test_splash` | 7 | splash screen: says "Lädt …" while the meadow is built; shown first and followed by the meadow, the music of the meadow begins under it; timeline (dark beginning, ring, dragon through the middle of the ring towards the viewer at flight speed, flaring ring, title letter by letter, line and small lines); skipping with a button or key (not in the first moment, not by a stick or F11, only once); when it is shown (normal start, not with test helpers, not in VR, `--splash`, `--no-splash`); no picture of the engine before it |
| `test_save` | 6 | separate test file, best times, settings persist after a restart |
| `test_players` | 5 | A/B button in the menu, device assignment, stick per player |
| `test_dragons` | 8 | dragon data, model, poses, standing on wing claws, saddles and bridle |
| `test_tracks` | 8 | all tracks: data, length, gradient, curves, clearance at crossings, treats, winds |
| `test_race` | 16 | countdown, flight physics, boost, headwind, reset, ring rules, placing, result, training, split screen, pause, HUD |
| `test_treat` | 6 | treat back after 42 ms, the following dragon gets it, the same dragon only once per pass |
| `test_rings` | 13 | three difficulty levels, alternating ring sizes, bouncing off and penalty in "Schwer", highlight of the next ring per player |
| `test_ai` | 2 | AI opponent behaves the same at 20 to 144 fps and never gets stuck in the headwind |
| `test_worlds` | 2 | **every** track: build the world, course clear of ground and obstacles, complete race in "Einfach", "Normal" and "Schwer" |
| `test_new_tracks` | 9 | Todesstern (trenches, exhaust port, dish, gloomy) and Taubenstadt (pigeons, market, fountain) |
| `test_meadow` | 20 | layout, pathfinding, 15 to 60 game minutes of meadow life, ball, fish, birds, lake monster, village, lake, stable sign |
| `test_ui` | 16 | menu list, all menu pages, wheel of fortune, overlays, track map, design; page with the licenses (text, scrolling, way back) |
| `test_game` | 4 | game modes, scene change meadow ↔ race, menu starts race and training |
| `test_ceremony` | 18 | victory ceremony: race flow with cross-fade and result panel, skipping, podium, hopping and cheering winner with crown and garland, crestfallen loser, fireworks, split screen taken down, platform free of obstacles on every track, cases without a ceremony (training, VR) |
| `test_camera` | 8 | four camera perspectives in the right order, where each one sits, following the dragon, own rider hidden on the dragon, RB / keys per player, split screen, remembered choice, training |
| `test_breath` | 10 | shape of the stream, fire for Glut and ice for Azur, visible stream, slowing down while hit and recovering, who is hit and who is not, boost does not protect, LT instead of brake, AI opponent breathes at players only and in bursts |
| `test_riders` | 8 | the three figures and their look after the picture, the things they carry, poses, riders on the dragons in the race, riders and king at the victory ceremony |
| `test_departure` | 12 | riders' house (place next to the stable, size, colors, door, lettering), chimney and moving smoke, riders talking at the door, riders walking to their dragons, stroking them and walking back (and when they do not), king visiting, start sequence (walking, mounting, flying off), training with one rider, skipping, start from the menu |
| `test_licenses` | 3 | license text: written for the engine version in use, names every component built into the engine, contains every license text, credits the recorded instruments, the surfaces and the recorded sounds (each CC0, with author and page, no file without a source); the file is exactly the text the game builds; German headings in the game; no recordings in the game |
| `test_music` | 22 | composed pieces of the tracks and the ceremony: a sound file each (Ogg, repeats, as long as the written piece, rendered from the current notes), notation (instruments, chords, patterns, percussion, errors are reported). sound file of the meadow music (Ogg, repeats, as long as the written piece, rendered from the current notes), fallback without a file, notes as numbers for the rendering script. 8-bit music: note names and chords, notation of every piece (complete bars, playable notes, melody fits key and chords), one piece of its own per track, spare piece, rendering to 8-bit sound (length, loudness, pitch, loop). String music of the meadow: notation, key, slow and full writing, soft and wide sound, seamless repeat, mellow tone, cache file. Which piece plays when, switching the music off |
| `test_result_banner` | 8 | result banner: right edge over the full height, no darkening, order and tidiness of the contents, emphasis of the winner, new best time, dragon look, real result after a race, training |
| `test_benchmark` | 18 | benchmark run for the frame rate: metrics from frame times, traffic-light rating, detecting a cap, scene list, report, split screen with AI pilots, reduced 3D image, headless mini benchmark run |

| `test_free_flight` | 29 | free flight: the training as a race or a free flight for one or two players, the dragons set free (territory, no laps, no ring rules), the clock, two kinds of flying objects in every world and where they fly, shooting down by breath and by touch, the rare object, coming back, the series, pigeons of Taubenstadt, rings hidden and without points, treats, the ring of light of every object, points rising where they are won, sparks on touch, what every kind turns into by fire and by ice and that it falls, the end and the result banner, the board, two players against each other, the card with points and time, the dots in the miniature |
| `test_blaze` | 9 | free flight: what can burn in the worlds (scattered things, obstacle boxes), a tree set on fire by fire breath and iced by ice breath, a building burning where the stream hits it, fire melts ice and ice puts out fire, both end after a while, the limit of fires, nothing of it in a race |
| `test_board` | 9 | board of the best: race times ascending and points descending, five results per list, dragon and day, survives a restart, old best times taken over, read-only runs write nothing, the lines and the page of the menu |

`test_tracks` and `test_worlds` automatically apply to every track that is added in `tracks.gd`.
`test_free_flight` applies to every track too: one without flying objects of its own fails the test.

## Requirements and tests

### Version 1.10

| Requirement | Tests |
|-------------|-------|
| PG-01 pigeons coo below the flocks | `test_pigeons.test_where_below_a_flock_is`, `test_pigeons_coo_at_players_only` (also: the coo is a recording in several variants); the source of the recording: `test_licenses.test_license_file_is_the_text_the_game_builds`; how it sounds: by ear, not done yet |
| PG-02 droppings, PG-03 dirtier with every hit | `test_pigeons.test_droppings_hit_and_dirty_the_dragon`, `test_computer_dragons_get_dirty_too_and_finished_ones_do_not`, `test_other_worlds_have_no_droppings`; the look: `docs/images/pigeons-dirty-dragon.png` |
| UI-01 one look as the result banner, UI-02 | `test_ui.test_ui_kit` (cards are leather panels, insets, divider); the look: by eye, `docs/images/ui-main-menu.png`, `ui-hud.png` |
| UI-03 readable and operable as before | the existing tests of `test_ui` (menus, pages, HUD) pass unchanged |
| LS-01 loading screens where loading takes longer, LS-03 nothing triggered twice | `test_loading.test_race_loads_behind_the_screen`, `test_way_home_loads_behind_the_screen`, `test_no_screen_in_vr`; `test_splash.test_splash_says_that_the_meadow_is_loading` |
| LS-02 says what is loaded, fits the game | `test_loading.test_screen_names_what_is_loaded`, `test_screen_covers_and_fades`; the look: by eye, `docs/images/loading.png` |
| PH-01 photographed surfaces, PH-06 trial world first | `test_gfx.test_photographed_surfaces_from_the_level_hoch_on` (only surfaces that name a picture, only from "Hoch" on, tinted and sized by the world), `test_computed_surfaces_take_photographed_detail`, `test_every_world_has_photographed_surfaces_from_hoch_on` (all eight worlds and the meadow; none with "Standard"); how it looks: by eye, `docs/images/photo-*.png` |
| PH-04 performance target holds | not covered by a test; compared in benchmark runs, see the plan of version 1.12 (not confirmed: hot graphics card) |
| PH-05 licenses listed | `test_licenses.test_license_file_is_the_text_the_game_builds` (every surface CC0, credited with name and page, no picture without a source) |
| GR-01 more photorealistic | `test_gfx.test_steps_in_the_environment`, `test_sun_and_viewport`, `test_haze_also_in_split_screen`; how it looks: by eye |
| GR-02 every step measured, limit stated | `test_gfx.test_choosing_levels_and_steps` (steps can be switched on alone); the measuring itself: [Graphics steps](benchmarks/graphics-steps-2026-12-05.md) |
| GR-03 as high as performance allows | `test_gfx.test_levels_build_on_each_other`, `test_large_screens_are_upscaled`, `test_setting_is_saved_and_shown`, `test_vr_and_simple_renderer_keep_the_graphics_of_before` |
| SP-01 splash screen before the meadow | `test_splash.test_game_shows_the_splash_screen_and_then_the_meadow`, `test_when_the_splash_screen_is_shown`, `test_a_button_confirms_the_splash_screen`, `test_a_key_confirms_it_too` |
| SP-02 animated | `test_splash.test_timeline_ring_dragon_title`, `test_a_still_picture_for_screenshots` |
| SP-04 stays until confirmed with a key, then the meadow | `test_splash.test_game_shows_the_splash_screen_and_then_the_meadow`, `test_a_button_confirms_the_splash_screen`, `test_a_key_confirms_it_too`, `test_timeline_ring_dragon_title` (the request for a key); the cross-fade itself: by eye |
| SP-05 both dragons come flying | `test_splash.test_timeline_ring_dragon_title` (two dragons, the second follows through the ring and leaves on the other side, they never come close) |
| SP-03 elegant, fits the game | `test_splash.test_timeline_ring_dragon_title` (the gold of the menus, the dragon and the flight speed of the game); how it looks: by eye |

### Version 1.9

| Requirement | Tests |
|-------------|-------|
| MU-20 all music composed, played by recorded instruments, stored as sound files | `test_music.test_every_track_and_the_ceremony_have_composed_music` (a sound file for every track and the ceremony), `test_sound_file_was_rendered_from_the_current_notes`, `test_notation_of_the_composed_pieces`, `test_voices_of_the_notation` |
| MU-21 a piece of its own for every track | `test_music.test_every_track_and_the_ceremony_have_composed_music` (one piece per track, different keys) |
| MU-22 expressive and spherical | `test_music.test_notation_of_the_composed_pieces` (a layer of sustained strings in every piece); how it sounds: by ear |
| MU-23 recognizable for the world | by ear |
| MU-24 a draft of every piece | `test_music.test_every_track_and_the_ceremony_have_composed_music` (length of a draft, repeats) |
| LI-03 license notes when a library is added | no library was added; `test_licenses` still checks the credit for the collection |

### Version 1.8

| Requirement | Tests |
|-------------|-------|
| MU-12 notes played by recorded instruments | `test_music.test_notes_are_written_as_numbers_for_the_rendering_script`, `test_sound_file_was_rendered_from_the_current_notes`; the rendering script checks pitch, level and repeat by numbers on every run (not part of the test run, it needs the recordings) |
| MU-13 VSCO-2 Community Edition | `test_licenses.test_recorded_instruments_are_credited`; the script reads this collection only |
| MU-14 Ogg files in the project | `test_music.test_meadow_music_comes_from_a_sound_file` |
| MU-15 file if there is one, else computed | `test_music.test_meadow_music_comes_from_a_sound_file`, `test_piece_without_a_sound_file_is_computed` |
| MU-16 repeats without a break | `test_music.test_meadow_music_comes_from_a_sound_file` (repeats from the beginning, exact length); that the seam cannot be heard is checked by the script by numbers and otherwise by ear |
| LI-01 licenses recorded | `test_licenses.test_license_file_fits_the_engine_in_use`, `test_recorded_instruments_are_credited` |
| LI-02 licenses shown in the game | `test_ui.test_licenses_page` (entry in the settings, page, complete text, scrolling slow and fast, way back), `test_ui.test_settings_page`, `test_licenses.test_license_file_is_the_text_the_game_builds` |

### Version 1.7

| Requirement | Tests |
|-------------|-------|
| R-20 to R-23 flight speed | withdrawn on 2026-12-04; their three tests were removed together with the change. The speeds of versions 1 to 1.6 are covered by `test_race.test_dragon_flies_forward_and_levels_out`, `test_treat_gives_boost` and `test_dragons` |
| A-60 house next to the stable | `test_departure.test_house_stands_left_of_the_stable`, `test_house_colors_door_windows_and_lettering` |
| A-61 riders stroke their dragons | `test_departure.test_rider_walks_to_her_dragon_strokes_it_and_walks_back`, `test_rider_only_visits_when_the_dragon_can_be_visited`, `test_riders_visit_now_and_then_in_a_long_stay` |
| A-62, A-63 chimney with moving smoke | `test_departure.test_chimney_with_moving_smoke` |
| BG-01 the lap leads through and around the castle | `test_life.test_the_castle_lap_leads_through_and_around_the_castle` (gate, share inside the walls, low and high pass, turns around the keep, west wall) |
| BG-02 courtyard and gate large enough | `test_life.test_the_castle_can_be_flown_through` (free places, obstacles piece by piece, flat hilltop); `test_worlds` (corridor free of obstacles, no ring in the ground) |
| BG-03 a fair race | `test_tracks` (length, slope, curve radius, distance at crossings), `test_worlds` (race of the computer dragons on all difficulties, no missed ring) |
| LF-01 every track has fitting life | `test_life.test_every_track_has_life_that_fits`, `test_castle_life`; how it looks: `docs/images/life-*.png` |
| LF-02 vehicles and people in the cities | `test_life.test_every_track_has_life_that_fits` (Berlin, Taubenstadt), `test_vehicles_keep_to_the_streets` |
| LF-03 flying cars on air lanes in Neonstadt | `test_life.test_neonstadt_has_traffic_lanes_in_the_air`, `test_vehicles_keep_to_the_streets` |
| LF-04 birds, unicorns and the like in the air | `test_life.test_every_track_has_life_that_fits`, `test_things_circle_around_their_centre`, `test_shapes` |
| LF-05 scenery only | `test_life.test_life_is_scenery_and_can_be_left_out` (no obstacle added) |
| HU-01 plain HUD by default | `test_hud.test_the_hud_is_plain_by_default`; how it looks: `docs/images/hud-plain.png`, `hud-split.png` |
| HU-02 switch for the extended display | `test_hud.test_the_extended_display_shows_everything`, `test_ui` (rows of the settings); `docs/images/hud-extended.png` |
| HU-03 off by default, remembered | `test_hud.test_the_setting_is_remembered_and_sits_in_the_settings` |
| HU-04 the name lies at the lower edge | `test_hud.test_the_hud_is_plain_by_default` (no card, see-through, slanted, lower left); the look: by eye in the pictures |
| MM-01 the miniature shows heights | `test_hud.test_heights_can_be_seen`, `test_the_miniature_fits_and_draws` |
| MM-02 own place fixed, the track turns | `test_hud.test_the_own_place_is_fixed_and_the_track_turns`, `test_the_hud_turns_the_miniature_with_the_track`; in motion: not watched |
| MM-03 rivals are shown | `test_hud.test_the_miniature_fits_and_draws` (rival drawn on top of the own arrow), `test_the_hud_turns_the_miniature_with_the_track` (both dragons marked, rival inside the frame) |
| IC-01 land of ice without trees, IC-02 rock edges | `test_ice_saturn.test_a_barren_land_of_glaciers_drifts_and_rock`; how it looks: `docs/images/ice-sunset.png` |
| IC-03 low, a hair's breadth from the walls, through a hole | `test_ice_saturn.test_the_ice_track_runs_low_and_close_to_the_walls`, `test_the_track_leads_through_a_hole_in_a_snowdrift`; `docs/images/ice-snowdrift-hole.png` |
| IC-04 polar bears and penguins, IC-05 their sounds, IC-06 howling wind | `test_ice_saturn.test_polar_bears_and_penguins_live_here_and_are_heard` (also: the sounds are CC0 recordings), `test_life`; `docs/images/ice-penguins.png`; how it sounds: nobody has listened |
| IC-07 sunset, a few clouds, a little snow | `test_ice_saturn.test_sunset_with_a_blue_sky_behind_and_a_little_snow`; `docs/images/ice-sunset.png` |
| IC-08, SA-06 own music | `test_ice_saturn.test_the_ice_track_is_listed`, `test_the_saturn_track_is_listed`, `test_music` (every track has its piece, notation, sound file rendered from the current notes) |
| SA-01 inside the ring, SA-02 around large asteroids | `test_ice_saturn.test_the_track_winds_around_large_asteroids`; `docs/images/saturn-race.png` |
| SA-03 Saturn huge and half lit, the rings into the depth | `test_ice_saturn.test_saturn_and_its_rings_fill_the_sky`; the look: by eye, `docs/images/saturn-planet.png` |
| SA-04 flying rocks slow a dragon down, by size | `test_ice_saturn.test_flying_rocks_cross_the_track`, `test_a_rock_that_hits_slows_the_dragon_down`, `test_a_whole_race_among_the_rocks`, `test_tracks.test_definitions` (rocks instead of headwinds) |
| SA-05 sounds of space | `test_ice_saturn.test_space_has_sounds`; how it sounds: nobody has listened |
| LF-06 cheap | `test_life.test_the_copies_are_drawn_in_groups` (few groups, no shadows, movement in the shader); the cost: measured, see the plan of version 1.20 |
| PF-11 smaller picture when frames are slow | `test_auto_scale.test_slow_frames_make_the_picture_smaller`, `test_a_slow_machine_becomes_smooth_and_stays_calm`, `test_the_size_reaches_the_pictures`; the gain in the real game: measured, see the plan of version 1.19 |
| PF-12 grows back | `test_auto_scale.test_the_picture_grows_back_when_there_is_room` |
| PF-13 calm, hitches ignored | `test_auto_scale.test_a_smooth_picture_is_left_alone`, `test_a_failed_trial_goes_back_and_waits_longer`, `test_hitches_and_loading_are_ignored` |
| PF-14 can be switched off | `test_auto_scale.test_switching_it_off_and_where_it_does_not_run`, `test_ui.test_settings_page` (row in the settings) |
| PF-10 "Standard" costs what the graphics cost before the levels | `test_gfx.test_standard_costs_what_the_graphics_cost_before_the_levels` (shadow smoothing of the project settings, every pixel); the frame rate itself: measured, see the plan of version 1.18 |
| CL-01 more contrast, CL-02 less haze in Wolkenreich | `test_gfx.test_wolkenreich_is_clear_and_rich_in_contrast` (fog, haze, sun against shade, glow); how it looks: by eye, `docs/images/clouds-clear-*.png` |
| PG-10 the breath hits the pigeons | `test_pigeons.test_the_game_knows_where_the_pigeons_fly` (every flying pigeon, on the circle of its flock, same clock as the picture), `test_fire_roasts_and_ice_freezes_the_pigeons_in_the_breath` (only pigeons inside the stream, only once, nothing without breath) |
| PG-11 roast chicken by fire, PG-12 frozen pack by ice | `test_pigeons.test_fire_roasts_and_ice_freezes_the_pigeons_in_the_breath` (shape, label without a brand name, hint for the player, falls and disappears at the ground), `test_the_computers_dragon_hits_pigeons_too_but_says_nothing`; how the falling looks: by eye, not done yet |
| CE-10 ceremony for a player alone | `test_ceremony.test_ceremony_for_a_dragon_alone` (training: podium, rider, king, no loser, result after it), `test_result_banner.test_training_and_ring_statistics` |
| CE-11 thundercloud after Taubenstadt, CE-12 rains the dragons clean | `test_ceremony.test_thundercloud_washes_the_dragons_after_taubenstadt` (the dirt comes along, the cloud arrives above both dragons, rain, thunder, clean before the result, cloud leaves), `test_thundercloud_only_after_taubenstadt_and_its_timeline`; how it looks in motion and sounds: by eye and ear, not done yet |
| CE-13 in every game mode | `test_ceremony.test_thundercloud_in_every_game_mode` (two players, training), the test above (one player) |
| MW-01 to MW-04 new piece for the meadow: different, fewer strings, cheerful, calm, epic | `test_music.test_meadow_piece_is_calm_cheerful_and_has_few_strings` (G major only, 75 quarter notes per minute, long notes, hardly any drums, one quiet part of bowed strings, harp, flute, horn, tuba and bells named, sound file as long as the piece), `test_sound_file_was_rendered_from_the_current_notes`; whether it sounds cheerful and epic: by ear, not done yet |
| MU-10 calm music on the meadow (the piece of that time is the computed fallback since version 1.15) | `test_music.test_title_music_on_the_meadow`, `test_fallback_piece_of_the_meadow_is_calm_and_written_for_many_strings`, `test_string_sound_is_soft_wide_and_repeats_without_a_break`; how it sounds: by ear |
| MU-11 many strings (replaced by MW-02 in version 1.15) | `test_music.test_fallback_piece_of_the_meadow_is_calm_and_written_for_many_strings`, `test_string_tone_is_mellow` |

### Version 1.6

| Requirement | Tests |
|-------------|-------|
| RI-01 each dragon has its rider | `test_riders.test_each_dragon_has_its_rider` |
| RI-02 riders after the picture | `test_riders.test_riders_look_like_the_picture`, `test_figures_are_built_with_their_things`, `test_poses` |
| RI-03 king and game master | `test_riders.test_king_poses`, `test_king_is_at_the_ceremony`, `test_departure.test_king_visits_now_and_then` |
| RI-04 riders on the dragons in the race | `test_riders.test_riders_sit_on_their_dragons_in_the_race` |
| RI-05, V-10 riders at the victory ceremony | `test_riders.test_riders_stand_next_to_their_dragons_at_the_ceremony` |
| V-11 winning rider jumps, V-12 losing rider comforts | `test_riders.test_riders_stand_next_to_their_dragons_at_the_ceremony`, `test_poses` |
| A-50, A-51 house left of the meadow, a little larger | `test_departure.test_house_stands_left_of_the_meadow` |
| A-52, A-53 colors, door, windows, lettering | `test_departure.test_house_colors_door_windows_and_lettering` |
| A-54 riders stand talking at the door | `test_departure.test_riders_stand_talking_next_to_the_door` |
| ST-01 to ST-03 start sequence | `test_departure.test_riders_walk_to_their_dragons_mount_and_fly_off`, `test_training_takes_only_one_rider`, `test_race_from_the_menu_plays_the_sequence_first`, `test_fence_has_a_gate_in_front_of_the_house` |
| ST-04 skipping | `test_departure.test_sequence_can_be_skipped` |
| CA-01, CA-02 switching with RB in every kind of race | `test_camera.test_four_perspectives_in_order`, `test_rb_switches_the_view_in_the_race`, `test_which_button_belongs_to_which_player`, `test_each_player_has_their_own_view_in_split_screen`, `test_view_is_remembered_and_works_in_training` |
| CA-03 to CA-06 the four perspectives | `test_camera.test_where_the_camera_sits`, `test_camera_follows_in_every_view`, `test_own_rider_is_hidden_on_the_dragon` |
| BR-01 fire and ice | `test_breath.test_red_dragon_breathes_fire_and_blue_dragon_ice` |
| BR-02 LT triggers the breath | `test_breath.test_lt_breathes_and_no_longer_brakes` |
| BR-03 everywhere, at any time | `test_breath.test_breathing_shows_the_stream` |
| BR-04 hitting the opponent | `test_breath.test_shape_of_the_stream`, `test_only_dragons_inside_the_stream_are_hit`, `test_ai_breathes_at_players_only`, `test_ai_breathes_in_bursts` |
| BR-05 slowed down while hit | `test_breath.test_a_hit_dragon_slows_down_while_it_is_hit`, `test_boost_does_not_protect_and_player_is_told`, `test_finished_dragon_does_not_breathe` |

### Version 1.5

| Requirement | Tests |
|-------------|-------|
| MU-01 8-bit music | `test_music.test_rendering_gives_8_bit_sound`, `test_rendering_is_the_same_every_time_and_follows_the_notes`, `test_note_names_and_chords` |
| MU-02 title music on the dragon meadow | `test_music.test_title_music_on_the_meadow` |
| MU-03 title music sophisticated | `test_music.test_spare_piece_has_several_parts` (the former title piece is the spare piece since version 1.7); how it sounds: by ear |
| MU-04 other pieces during a race | `test_music.test_race_music_follows_the_track`, `test_countdown_is_quiet_and_victory_tune_at_the_end` |
| MU-05 a piece of its own per track | `test_music.test_every_track_has_its_own_piece`, `test_every_piece_is_written_correctly` |
| MU-06 music can be switched off | `test_music.test_music_can_be_switched_off`, `test_ui.test_settings_page` |
| U-10, U-13 new, tidy result display | `test_result_banner.test_contents_are_tidy_and_in_order`, `test_new_best_time`, `test_race_shows_the_banner_with_the_real_result`, `test_training_and_ring_statistics` |
| U-11, U-12 dragon look | `test_result_banner.test_dragon_look`, `test_winner_is_emphasised`; the look itself: screenshots |
| U-14 right edge, full height | `test_result_banner.test_banner_sits_at_the_right_edge_over_the_full_height`, `test_banner_glides_in` |
| U-15 middle stays free | `test_result_banner.test_banner_sits_at_the_right_edge_over_the_full_height` (no darkening), `test_ceremony.test_result_panel_appears_after_the_ceremony` (podium moves into the free part) |

### Version 1.4

| Requirement | Tests |
|-------------|-------|
| A-40 mountains far behind the village | `test_meadow.test_mountains_stand_far_behind_the_village` |
| A-41 very large | `test_meadow.test_mountains_are_very_large` |
| A-42 snow caps | `test_meadow.test_mountains_have_snow_caps_and_stay_in_view` |
| A-43 a little frightening | `test_meadow.test_mountains_are_very_large` (steep fang), `test_mountains_have_snow_caps_and_stay_in_view` (cloud band); the look itself: screenshots |
| V-01 ceremony after a won race | `test_ceremony.test_ceremony_follows_a_won_race`, `test_ceremony_after_a_real_finish`, `test_the_winner_is_whoever_finished_first` |
| V-02 cross-fade | `test_ceremony.test_cross_fade_without_a_picture` (only the case without a picture); otherwise screenshot |
| V-03 winner on the podium | `test_ceremony.test_winner_stands_on_the_podium_and_hops` |
| V-04 winner hops and cheers | `test_ceremony.test_winner_stands_on_the_podium_and_hops`, `test_winner_cheers_and_loser_is_crestfallen`, `test_dragon_poses` |
| V-05 crown and decoration | `test_ceremony.test_winner_is_decorated` |
| V-06 fireworks | `test_ceremony.test_fireworks_and_festive_set` |
| V-07 loser stands next to it, crestfallen | `test_ceremony.test_winner_cheers_and_loser_is_crestfallen`, `test_dragon_poses` |
| V-08 result afterwards | `test_ceremony.test_result_panel_appears_after_the_ceremony`, `test_race.test_full_race_and_results` |
| V-09 skipping with A | `test_ceremony.test_ceremony_can_be_skipped` |
| Assumptions: no ceremony in training and VR; split screen; free spot | `test_ceremony.test_no_ceremony_in_training`, `test_no_ceremony_in_vr_or_when_switched_off`, `test_split_screen_is_taken_down_for_the_ceremony`, `test_platform_is_free_on_every_track` |

### Version 1.3

| Requirement | Test |
|-------------|------|
| A-30 village with church | `test_meadow.test_village_with_church` |
| A-31 larger lake | `test_meadow.test_lake_is_much_bigger`, `test_route_avoids_obstacles` |
| A-32 fish stay, are hunted | `test_meadow.test_fish`, `test_dragons_live_on_their_own` |
| A-33 lake monster, medium size | `test_meadow.test_monster_size_and_shape`, `test_monster_surfaces_and_dives_on_its_own` |
| A-34 snaps, never hits | `test_meadow.test_monster_snaps_at_drinking_dragon_and_misses`, endurance run |
| A-35 fight | `test_meadow.test_monster_and_dragon_fight_without_hitting` |
| A-36 stable sign old-fashioned, rusty | `test_meadow.test_stable_sign_is_old_and_rusty` |
| K-10 to K-12 saddles, leather, bridle | `test_dragons.test_every_dragon_has_saddle_and_bridle`, `test_saddle_matches_the_dragon_kind` |
| R-10 treat after 42 ms | `test_treat` (all six tests) |
| R-11 to R-13 next ring highlighted | `test_rings.test_highlight_…` (six tests) |
| G-10 to G-13 "Schwer" | `test_rings.test_three_difficulty_levels`, `test_hard_…`, `test_worlds.test_every_track_with_ring_rules` |
| S-20 to S-23 Todesstern | `test_new_tracks.test_deathstar_…` (five tests), `test_worlds` |
| S-24, S-25 Taubenstadt | `test_new_tracks.test_pigeon_city_…` (four tests), `test_worlds` |
| T-01 to T-04 tests | this document, `tools/run-tests.sh` |
| PF-01 scenes of the benchmark run | `test_benchmark.test_scenarios_cover_every_track_alone_and_split`, `test_split_screen_with_computer_pilots` |
| PF-02, PF-09 reduced 3D image | `test_benchmark.test_render_scale`, `test_mini_run_writes_report` |
| PF-03 procedure, options | `test_benchmark.test_options`, `test_mini_run_writes_report` |
| PF-04 metrics | `test_benchmark.test_summary_…` (five tests) |
| PF-05 recording the environment | `test_benchmark.test_mini_run_writes_report`, `test_power_text` |
| PF-06, PF-08 traffic-light rating and report | `test_benchmark.test_rating`, `test_rating_is_milder_for_two_players`, `test_report_text`, `test_tally_and_labels` |
| PF-07 disturbed runs | `test_benchmark.test_cap_detection`, `test_report_notes` |

### Version 1.2

| Requirement | Test |
|-------------|------|
| A-20 different every time | `test_meadow.test_every_visit_is_different` |
| A-21 stable roof | `test_meadow.test_forced_plan`, endurance run |
| A-22 ball, also together | `test_meadow.test_playing_ball_together`, `test_ball_physics` |
| A-23, A-24 swimming, fish | `test_meadow.test_fish`, endurance run |
| A-25 birds | `test_meadow.test_birds_fly_past`, endurance run |
| E-01 to E-05 settings | `test_ui.test_settings_page`, `test_save.test_difficulty_and_stick_are_saved`, `test_players.test_invert_per_player` |
| G-01 to G-04 "Einfach" / "Normal" | `test_race.test_rings_…` (three tests), `test_worlds` |
| U-10 to U-12 user interface | `test_ui.test_ui_kit`, `test_home_page` |
| U-13, U-14 track map | `test_ui.test_track_map`, `test_race.test_two_players_split_screen` |
| M-10, M-11 training | `test_race.test_training_has_one_dragon`, `test_ui.test_training_page` |
| M-12 to M-14 wheel of fortune | `test_ui.test_roulette_…`, `test_game.test_meadow_menu_starts_training_and_race` |
| S-10 to S-14 tracks | `test_tracks`, `test_worlds` |

### Version 1.0 and 1.1

| Requirement | Test |
|-------------|------|
| M-01 to M-03 game modes, AI opponent | `test_game.test_modes`, `test_race.test_ai_adapts_to_the_player`, `test_two_players_split_screen` |
| D-01 to D-08 dragons | `test_dragons` |
| R-01 to R-03 course, sequence, race duration | `test_race.test_countdown`, `test_full_race_and_results`, `test_worlds` |
| R-04, R-05 controls, automatic flight | `test_race.test_dragon_flies_forward_and_levels_out`, `test_ground_and_ceiling` |
| R-06 leaving the track | `test_race.test_respawn_after_leaving_the_track` |
| R-07 HUD | `test_race.test_hud_shows_race_state` |
| R-08 best times | `test_save.test_best_times` |
| R-09 pause | `test_race.test_pause_menu` |
| L-01 to L-03 treats | `test_race.test_treat_gives_boost`, `test_treat` |
| W-01 to W-03 headwind | `test_race.test_headwind_pushes_back`, `test_tracks.test_treats_and_winds`, `test_ai` |
| S-01 to S-03, S-06 tracks | `test_tracks`, `test_worlds` |
| A-01 to A-04 meadow, stations | `test_meadow.test_world_layout` |
| A-10 to A-15 lively meadow | `test_meadow.test_dragons_live_on_their_own` |
| U-01, U-02, U-04 menus, controller | `test_ui`, `test_players` |
| F-01 to F-03 A button | `test_players.test_menu_buttons_on_controller`, `test_ui` |
| C-01 credits | `test_ui.test_credits_are_shown` |

### Version 1.23

| Requirement | Tests |
|-------------|-------|
| FF-01 flying freely | `test_free_flight.test_free_flight_sets_the_dragons_free`, `test_the_dragon_may_leave_the_track_but_not_the_territory`, `test_no_laps_and_no_finish_in_free_flight` |
| FF-02 points within a fixed time | `test_free_flight.test_the_clock_before_and_after_the_start`, `test_when_the_time_is_up_the_result_is_shown` |
| FF-03 shooting down flying objects | `test_free_flight.test_the_breath_shoots_an_object_down`, `test_out_of_reach_and_beside_the_stream_nothing_is_hit`, `test_touching_an_object_counts_too`, `test_a_burst_object_comes_back_elsewhere`, `test_the_pigeons_of_taubenstadt_give_points` |
| FF-04 objects of their own in every world | `test_free_flight.test_every_world_has_two_kinds_of_flying_objects`, `test_the_objects_fly_near_the_track_of_every_world`, `test_the_rare_object_is_worth_more`; how they look: by eye, `docs/images/free-flight-objects.png` |
| FF-05 further ways to win points | `test_free_flight.test_flying_through_a_ring_gives_points`, `test_past_a_ring_and_jumps_do_not_count`, `test_a_treat_gives_points_and_the_turbo`, `test_a_series_of_hits_counts_double_and_triple` |
| FF-06 offered in the training | `test_ui.test_training_as_free_flight`, `test_free_flight.test_what_the_training_can_be` |
| FF-07 points and time always shown | `test_free_flight.test_points_and_time_are_always_on_the_screen`, `test_the_miniature_shows_the_flying_objects`; `docs/images/free-flight-split.png` |
| FF-08 mode of the real game | not built yet (later version) |
| TT-01 training race for two players | `test_ui.test_training_for_two_players`, `test_free_flight.test_training_race_for_two_players`, `test_two_players_hunt_against_each_other`, `test_game.test_modes` |
| HS-01 points on the board | `test_board.test_points_are_kept_highest_first`, `test_free_flight.test_when_the_time_is_up_the_result_is_shown`, `test_computer_dragons_do_not_get_onto_the_board` |
| HS-02 best race times on the board | `test_board.test_race_times_are_kept_best_first`, `test_the_board_keeps_five_results` |
| HS-03 kept, with dragon and day | `test_board.test_the_board_survives_a_restart`, `test_old_best_times_are_taken_over`, `test_trial_runs_do_not_write_the_board` |
| HS-04 shown in the main menu | `test_board.test_board_page_of_the_menu`, `test_lines_of_the_board`; `docs/images/menu-board.png` |

### Version 1.24

| Requirement | Tests |
|-------------|-------|
| FR-01 rings give no points | `test_free_flight.test_the_rings_play_no_role` |
| FR-02 rings hidden | `test_free_flight.test_free_flight_sets_the_dragons_free`, `test_the_rings_play_no_role` (shown in a race) |
| FS-01 objects easy to recognise | `test_free_flight.test_every_object_carries_a_ring_of_light`; by eye: `docs/images/free-flight-objects.png` |
| FS-02 collecting is visible | `test_free_flight.test_points_rise_into_the_air_where_they_are_won`, `test_a_touched_object_bursts_in_sparks`, `test_a_treat_gives_points_and_the_turbo` |
| FS-03 shot objects turn into something that falls | `test_free_flight.test_a_shot_object_turns_into_its_remains`, `test_every_sort_of_remains_can_be_made` |
| FS-04 fitting every world | `test_free_flight.test_every_kind_turns_into_something_by_fire_and_by_ice`; by eye: `docs/images/free-flight-remains.png` |
| FB-01 things in fire burn | `test_blaze.test_fire_sets_a_tree_on_fire`, `test_a_building_burns_where_the_stream_hits_it`, `test_the_worlds_have_things_that_can_burn` |
| FB-02 things in ice are iced | `test_blaze.test_ice_ices_a_tree_over`, `test_fire_melts_ice_and_ice_puts_out_fire`, `test_fire_goes_out_and_ice_melts_after_a_while`, `test_there_are_never_too_many_fires`, `test_in_a_race_nothing_burns`; by eye: `docs/images/free-flight-blaze.png` |

## What the tests do not check

| Area | Why not | What instead |
|---------|-------------|-----------------|
| Appearance (S-04, K-10, A-36, S-23 …) | Whether something looks beautiful, gloomy or fitting can only be judged by a human. | Screenshots via `--shot`, playtest |
| Flight feel, difficulty for children | A matter of taste | Playtest with a controller |
| Free flight (FF-02 to FF-05): whether two minutes, the points and the number of flying objects are fun | A matter of taste; nobody has flown it by hand yet | Playtest in the training – that is what the training stage is for |
| Free flight effects (FS-01 to FS-04, FB-01, FB-02): how the rising points, sparks, falling remains, flames and ice look in motion, and what the fires cost in frame rate | The tests check that they are made, where and for how long; motion was only seen in stills, the frame rate with 40 fires was not measured | Playtest; `--show-remains`, `--show-blaze` |
| Sound | The tests run without sound output. | Playtest |
| Frame rate (N-01, N-02) | Without rendering, no frame rate can be measured. The tests only check the evaluation of the benchmark run. | Benchmark run with rendering: `run-benchmark.bat`, reports in [benchmarks/](benchmarks/); see [Concept for performance tests](performance-concept.md) |
| Real controllers | There is no device in the test run; menu inputs are fed in as actions. | Playtest; `--press-a` simulates the A button in the real game |
| VR / Quest 3 (P-02, M-04) | No device, no Android build | open |
| Look of the mountains and the ceremony (A-43, V-04 to V-07) | Whether the mountains look "a little frightening" and the dragons happy or crestfallen can only be judged by a human; the tests check positions, poses and parts. | Screenshots via `--shot`, `--ceremony`, playtest |
| Cross-fade (V-02) | The test run has no picture to fade. | Screenshot shortly after the start of the ceremony |
| How the music sounds (MU-02, MU-03, MU-05, MU-10, MU-12) | Whether a piece is catchy, beautiful, calm or fits its track can only be judged by ear. The tests check that the notation is correct, that the melodies stay in their key and that sound is produced. | Listening while playing |
| Beauty of the result banner (U-11, U-12) | A matter of taste | Screenshots, playtest |
| Likeness of the figures (RI-02) | Whether the figures resemble the picture can only be judged by a human; the tests check colors, hair, and the things each figure carries. | Screenshots via `--showcase --riders` |
| Feel of the breath and of the camera views (BR-04, CA-03 to CA-05) | Whether hitting an opponent is fun and the views are pleasant is a matter of play. | Playtest with controllers |
| EXE (B-01, B-02) | The tests run from the source code. | Quick test of the EXE with `--press-a` after every build |

## Bugs the tests have already found

| Bug | Since | Test |
|--------|------|------|
| AI opponent got stuck in the headwind forever in "Normal" (Silvesternacht, Wolkenreich) | 1.2 | `test_ai.test_never_stuck_in_headwind` |
| AI opponent steered per frame instead of per second – behavior depended on the frame rate | 1.0 | `test_ai.test_same_result_at_every_frame_rate` |
| Dragon walked from the watering trough straight through the pond | 1.2 | `test_meadow.test_dragons_live_on_their_own` |
| Vulkaninsel: flight through the crater too steep (48°), hairpin too tight | 1.2 | `test_tracks.test_course_is_flyable` |
| AI opponent bounced off small rings in "Schwer" (cutting corners) | 1.3 | `test_rings.test_computer_keeps_inside_small_rings` |
