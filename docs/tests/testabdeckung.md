# DragonCheck – Testabdeckung

Stand: 29.11.2026 · 140 Tests in 16 Dateien, rund 2600 Einzelprüfungen, Laufzeit etwa 40 Sekunden.

## Starten

| Was | Wie |
|-----|-----|
| Alle Tests | `tools/run-tests.sh` oder Doppelklick auf `run-tests.bat` |
| Nur ein Bereich | `tools/run-tests.sh meadow` (Name der Testdatei oder ein Teil davon) |

Der Lauf endet mit `ALLE TESTS BESTANDEN` (Rückgabe 0) oder `TESTS FEHLGESCHLAGEN` (Rückgabe 1).
Skriptfehler in der Ausgabe gelten ebenfalls als Fehlschlag.

## Wie die Tests arbeiten

- Die Tests laufen in der Engine selbst, ohne Bild (`--headless -- --test`). `Game` lädt dann den Runner
  `game/tests/test_runner.gd`, der alle Dateien `game/tests/test_*.gd` ausführt.
- Jede Testdatei erbt von `TestSuite`; jede Methode `test_…` ist ein Test. Prüfhilfen: `ok`, `eq`, `near`,
  `between`, `finite`.
- Rennen und Wiese werden **von Hand in festen Zeitschritten weitergerechnet**. Ein komplettes Rennen
  dauert so weniger als eine Sekunde und läuft bei jedem Durchgang gleich ab.
- Im Testlauf benutzt das Spiel die Datei `user://dragoncheck_test.json`. Der echte Spielstand
  (Bestzeiten, Einstellungen) wird nie angefasst; `test_save` prüft das als Erstes.
- Die Tests liegen nicht in der fertigen EXE.
- Regel: Jede neue Funktion bekommt eigene Tests. Jeder gefundene Fehler wird zuerst als Test
  nachgestellt und dann behoben.

## Testdateien

| Datei | Tests | Was geprüft wird |
|-------|------:|------------------|
| `test_track_path` | 6 | Streckenkurve: Länge, Streckenmeter, nächster Punkt, Koordinatensystem |
| `test_mesh_kit` | 7 | Baukasten für Modelle, alle Shader laden, Materialien |
| `test_save` | 6 | eigene Testdatei, Bestzeiten, Einstellungen bleiben nach Neustart erhalten |
| `test_players` | 5 | A/B-Taste im Menü, Geräte-Zuordnung, Stick je Spieler |
| `test_dragons` | 8 | Drachendaten, Modell, Haltungen, Stand auf Flügelkrallen, Sättel und Zaumzeug |
| `test_tracks` | 8 | alle Strecken: Daten, Länge, Steigung, Kurven, Abstand an Kreuzungen, Leckerlis, Winde |
| `test_race` | 16 | Countdown, Flugphysik, Turbo, Gegenwind, Zurücksetzen, Ringregeln, Platzierung, Ergebnis, Training, geteilter Bildschirm, Pause, Anzeige |
| `test_treat` | 6 | Leckerli nach 42 ms wieder da, nachfolgender Drache bekommt es, derselbe nur einmal je Durchflug |
| `test_rings` | 13 | drei Schwierigkeitsgrade, wechselnde Ringgrößen, Abprallen und Strafe in „Schwer", Hervorhebung des nächsten Rings je Spieler |
| `test_ai` | 2 | Computergegner verhält sich bei 20 bis 144 Bildern/s gleich und bleibt nie im Gegenwind hängen |
| `test_worlds` | 2 | **jede** Strecke: Welt bauen, Kurs frei von Boden und Hindernissen, komplettes Rennen in Einfach, Normal und Schwer |
| `test_new_tracks` | 9 | Todesstern (Gräben, Ventilationsöffnung, Schüssel, düster) und Taubenstadt (Tauben, Markt, Brunnen) |
| `test_meadow` | 17 | Aufbau, Wegfindung, 15 bis 60 Spielminuten Wiesenleben, Ball, Fische, Vögel, Ungeheuer, Dorf, See, Stallschild |
| `test_ui` | 13 | Menüliste, alle Menüseiten, Glücksrad, Einblendungen, Streckenkarte, Design |
| `test_game` | 4 | Spielmodi, Szenenwechsel Wiese ↔ Rennen, Menü startet Rennen und Training |
| `test_benchmark` | 18 | Messlauf für die Bildrate: Kennzahlen aus Bildzeiten, Ampel, Erkennen einer Begrenzung, Szenenliste, Bericht, geteilter Bildschirm mit Computerpiloten, verkleinertes 3D-Bild, Mini-Messlauf ohne Bild |

`test_tracks` und `test_worlds` gelten automatisch für jede Strecke, die in `tracks.gd` dazukommt.

## Anforderungen und Tests

### Version 1.3

| Anforderung | Test |
|-------------|------|
| A-30 Dorf mit Kirche | `test_meadow.test_village_with_church` |
| A-31 größerer See | `test_meadow.test_lake_is_much_bigger`, `test_route_avoids_obstacles` |
| A-32 Fische bleiben, werden gejagt | `test_meadow.test_fish`, `test_dragons_live_on_their_own` |
| A-33 Ungeheuer, mittlere Größe | `test_meadow.test_monster_size_and_shape`, `test_monster_surfaces_and_dives_on_its_own` |
| A-34 schnappt, trifft nie | `test_meadow.test_monster_snaps_at_drinking_dragon_and_misses`, Dauerlauf |
| A-35 Kampf | `test_meadow.test_monster_and_dragon_fight_without_hitting` |
| A-36 Stallschild altertümlich, rostig | `test_meadow.test_stable_sign_is_old_and_rusty` |
| K-10 bis K-12 Sättel, Leder, Zaumzeug | `test_dragons.test_every_dragon_has_saddle_and_bridle`, `test_saddle_matches_the_dragon_kind` |
| R-10 Leckerli nach 42 ms | `test_treat` (alle sechs Tests) |
| R-11 bis R-13 nächster Ring hervorgehoben | `test_rings.test_highlight_…` (sechs Tests) |
| G-10 bis G-13 „Schwer" | `test_rings.test_three_difficulty_levels`, `test_hard_…`, `test_worlds.test_every_track_with_ring_rules` |
| S-20 bis S-23 Todesstern | `test_new_tracks.test_deathstar_…` (fünf Tests), `test_worlds` |
| S-24, S-25 Taubenstadt | `test_new_tracks.test_pigeon_city_…` (vier Tests), `test_worlds` |
| T-01 bis T-04 Tests | dieses Dokument, `tools/run-tests.sh` |
| P-01 Szenen des Messlaufs | `test_benchmark.test_scenarios_cover_every_track_alone_and_split`, `test_split_screen_with_computer_pilots` |
| P-02, P-09 verkleinertes 3D-Bild | `test_benchmark.test_render_scale`, `test_mini_run_writes_report` |
| P-03 Ablauf, Optionen | `test_benchmark.test_options`, `test_mini_run_writes_report` |
| P-04 Kennzahlen | `test_benchmark.test_summary_…` (fünf Tests) |
| P-05 Umgebung festhalten | `test_benchmark.test_mini_run_writes_report`, `test_power_text` |
| P-06, P-08 Ampel und Bericht | `test_benchmark.test_rating`, `test_rating_is_milder_for_two_players`, `test_report_text`, `test_tally_and_labels` |
| P-07 gestörte Läufe | `test_benchmark.test_cap_detection`, `test_report_notes` |

### Version 1.2

| Anforderung | Test |
|-------------|------|
| A-20 jedes Mal anders | `test_meadow.test_every_visit_is_different` |
| A-21 Stalldach | `test_meadow.test_forced_plan`, Dauerlauf |
| A-22 Ball, auch gemeinsam | `test_meadow.test_playing_ball_together`, `test_ball_physics` |
| A-23, A-24 Schwimmen, Fische | `test_meadow.test_fish`, Dauerlauf |
| A-25 Vögel | `test_meadow.test_birds_fly_past`, Dauerlauf |
| E-01 bis E-05 Einstellungen | `test_ui.test_settings_page`, `test_save.test_difficulty_and_stick_are_saved`, `test_players.test_invert_per_player` |
| G-01 bis G-04 Einfach / Normal | `test_race.test_rings_…` (drei Tests), `test_worlds` |
| U-10 bis U-12 Oberfläche | `test_ui.test_ui_kit`, `test_home_page` |
| U-13, U-14 Streckenkarte | `test_ui.test_track_map`, `test_race.test_two_players_split_screen` |
| M-10, M-11 Training | `test_race.test_training_has_one_dragon`, `test_ui.test_training_page` |
| M-12 bis M-14 Glücksrad | `test_ui.test_roulette_…`, `test_game.test_meadow_menu_starts_training_and_race` |
| S-10 bis S-14 Strecken | `test_tracks`, `test_worlds` |

### Version 1.0 und 1.1

| Anforderung | Test |
|-------------|------|
| M-01 bis M-03 Spielmodi, Computergegner | `test_game.test_modes`, `test_race.test_ai_adapts_to_the_player`, `test_two_players_split_screen` |
| D-01 bis D-08 Drachen | `test_dragons` |
| R-01 bis R-03 Kurs, Ablauf, Renndauer | `test_race.test_countdown`, `test_full_race_and_results`, `test_worlds` |
| R-04, R-05 Steuerung, automatischer Flug | `test_race.test_dragon_flies_forward_and_levels_out`, `test_ground_and_ceiling` |
| R-06 Strecke verlassen | `test_race.test_respawn_after_leaving_the_track` |
| R-07 Anzeige | `test_race.test_hud_shows_race_state` |
| R-08 Bestzeiten | `test_save.test_best_times` |
| R-09 Pause | `test_race.test_pause_menu` |
| L-01 bis L-03 Leckerlis | `test_race.test_treat_gives_boost`, `test_treat` |
| W-01 bis W-03 Gegenwind | `test_race.test_headwind_pushes_back`, `test_tracks.test_treats_and_winds`, `test_ai` |
| S-01 bis S-03, S-06 Strecken | `test_tracks`, `test_worlds` |
| A-01 bis A-04 Wiese, Stationen | `test_meadow.test_world_layout` |
| A-10 bis A-15 belebte Wiese | `test_meadow.test_dragons_live_on_their_own` |
| U-01, U-02, U-04 Menüs, Controller | `test_ui`, `test_players` |
| F-01 bis F-03 A-Taste | `test_players.test_menu_buttons_on_controller`, `test_ui` |
| C-01 Credits | `test_ui.test_credits_are_shown` |

## Was die Tests nicht prüfen

| Bereich | Warum nicht | Wie stattdessen |
|---------|-------------|-----------------|
| Aussehen (S-04, K-10, A-36, S-23 …) | Ob etwas schön, düster oder passend aussieht, kann nur ein Mensch beurteilen. | Bildschirmfotos über `--shot`, Probespiel |
| Fluggefühl, Schwierigkeit für Kinder | Geschmacksfrage | Probespiel mit Controller |
| Ton | Die Tests laufen ohne Tonausgabe. | Probespiel |
| Bildrate (N-01, N-02) | Ohne Bild lässt sich keine Bildrate messen. Die Tests prüfen nur die Auswertung des Messlaufs. | Messlauf mit Bild: `run-benchmark.bat`, Berichte in [messungen/](messungen/); siehe [Konzept Performance-Tests](performance-konzept.md) |
| Echte Controller | Es gibt kein Gerät im Testlauf; Menüeingaben werden als Aktionen eingespeist. | Probespiel; `--press-a` simuliert die A-Taste im echten Spiel |
| VR / Quest 3 (P-02, M-04) | Kein Gerät, kein Android-Build | offen |
| EXE (B-01, B-02) | Die Tests laufen aus dem Quelltext. | Schnelltest der EXE mit `--press-a` nach jedem Bau |

## Fehler, die die Tests schon gefunden haben

| Fehler | Seit | Test |
|--------|------|------|
| Computergegner blieb in „Normal" für immer im Gegenwind hängen (Silvesternacht, Wolkenreich) | 1.2 | `test_ai.test_never_stuck_in_headwind` |
| Computergegner lenkte je Bild statt je Sekunde – Verhalten hing von der Bildrate ab | 1.0 | `test_ai.test_same_result_at_every_frame_rate` |
| Drache lief von der Tränke quer durch den Teich | 1.2 | `test_meadow.test_dragons_live_on_their_own` |
| Vulkaninsel: Kraterdurchflug zu steil (48°), Kehre zu eng | 1.2 | `test_tracks.test_course_is_flyable` |
| Computergegner prallte in „Schwer" an kleinen Ringen ab (Kurvenschneiden) | 1.3 | `test_rings.test_computer_keeps_inside_small_rings` |
