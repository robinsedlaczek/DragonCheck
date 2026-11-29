# DragonCheck – Implementierungsplan Version 1.2

Grundlage: [Anforderungen Version 1.2](../requirements/anforderungen-v1.2.md)

Legende: ⬜ offen · 🔄 in Arbeit · ✅ fertig · ⚠️ fertig mit Einschränkung

## Fortschritt

| Nr. | Anforderung | Status | Bemerkung |
|-----|-------------|--------|-----------|
| 1 | Einstellungen je Spieler, Schwierigkeit speichern (E-01 bis E-05) | ⚠️ | Seite und Speicherung umgesetzt; das Speichern wurde nicht automatisch getestet, um den Spielstand nicht zu verändern |
| 2 | Schwierigkeit „Normal": Abprallen und Ring-Pflicht (G-01 bis G-04) | ✅ | Testpilot 21 m versetzt prallt ab, 32 m versetzt bekommt 100 m Strafe, „Einfach" bleibt ohne Folgen |
| 3 | Trainingsmodus (M-10, M-11) | ✅ | startet direkt mit gewählter Strecke, ein Drache |
| 4 | Neue Oberfläche: Schrift, Flächen, gegliedertes Menü (U-10 bis U-12) | ✅ | Schrift Bahnschrift, Seiten Start / Rennen / Training / Einstellungen |
| 5 | Streckenkarte im Rennen (U-13, U-14) | ✅ | je Spieler unten rechts, auch im geteilten Bildschirm |
| 6 | Zufällige Streckenwahl mit Glücksrad (M-12 bis M-14) | ✅ | drei Durchläufe ergaben drei verschiedene Strecken |
| 7 | Strecke Berlin (S-10) | ✅ | 4222 m, 1 Runde, Computer 1:13–1:21 |
| 8 | Strecke Silvesternacht (S-11) | ✅ | 2698 m, 2 Runden, Computer 1:32–1:43; 80 Raketen, 16 Kühe in 5 Rassen |
| 9 | Strecken Vulkaninsel und Wolkenreich (S-12) | ✅ | Vulkan 2530 m × 2 (1:28–1:36), Wolken 2548 m × 2 (1:24–1:50) |
| 10 | Abwechslungsreiche Verläufe, Rundenzahl nach Länge (S-13, S-14) | ✅ | langer Kurs, Acht, Kraterdurchflug, Kleeblatt |
| 11 | Wiese: zufälliger Ablauf (A-20) | ✅ | drei Starts ergaben drei verschiedene Abläufe |
| 12 | Wiese: Landen auf dem Stalldach (A-21) | ✅ | Dachfirst korrigiert (quer), Bildschirmfoto |
| 13 | Wiese: Ball, gemeinsames Spielen (A-22) | ⚠️ | Stupsen im Dauerlauf und im Bild geprüft; das Zuspiel zu zweit wurde nicht im Bild beobachtet |
| 14 | Wiese: Schwimmen und Fische jagen (A-23, A-24) | ✅ | 15 geschnappte Fische in 10 Spielminuten |
| 15 | Wiese: Vögel, Mitfliegen (A-25) | ✅ | beide Drachen hinter dem Schwarm im Bild |
| 16 | Dokumentation (D-10, D-11) | ✅ | Anforderungen und Pläne für 1.0, 1.1 und 1.2; README verweist auf alle |

### Gemessen

Automatische Rennen der Computerpiloten, alle sechs Strecken, beide Schwierigkeitsgrade: alle zwölf Läufe
enden regulär. In „Normal" prallte ein Computerpilot einmal ab (Vulkaninsel), Strafen gab es keine.

### Offene Punkte

- **Probespiel:** Alles ist mit Computerpiloten, simulierten Tastendrücken und Bildschirmfotos geprüft,
  nicht durch Menschen am Controller. Das gilt besonders für das Gefühl beim Abprallen am Ring.
- **Berlin:** Die Häuserblocks sind schematisch; weitere Wahrzeichen (Potsdamer Platz ist nur angedeutet)
  lassen sich ergänzen.
- **Ball zu zweit:** Kreuzen sich die Wege, kann ein Drache kurz durch den anderen laufen.
- **VR:** Die neue Oberfläche und das Glücksrad liegen im VR-Modus auf der Menütafel; ungetestet.

## 1. Einstellungen je Spieler, Schwierigkeit speichern

- `Players.invert` wird ein Feld je Spieler (bisher ein gemeinsamer Wert); gespeichert als `invert_p1`, `invert_p2`.
  Der alte Wert `invert_y` wird für Spieler 1 übernommen.
- `Game.difficulty` (0 = Einfach, 1 = Normal), gespeichert als `difficulty`.
- Menüseite „Einstellungen": Schwierigkeit, Stick je Spieler, Anzeige der Controller-Zuordnung.
- **Abnahme:** Werte bleiben nach Neustart erhalten; Spieler 2 lässt sich unabhängig von Spieler 1 einstellen.

## 2. Schwierigkeit „Normal"

- `RaceScene` übergibt jedem `Racer` die Streckenmeter aller Ringe.
- `Racer._check_gates()` prüft bei jedem Überqueren einer Ringebene den Abstand zur Ringmitte:
  - innerhalb des Rings: durchgeflogen;
  - am Rahmen: abprallen (zurück und zur Mitte versetzen, Tempo × 0,45, Turbo endet, Hinweis und Vibration);
  - außerhalb: verpasst, 100 m zurück auf die Streckenmitte.
- Der Computergegner bleibt innerhalb des Rings (seitlicher Versatz begrenzt).
- **Abnahme:** automatischer Lauf im Modus „Normal" endet regulär; Prüfung von Abprallen und Strafe über einen
  Testpiloten, der absichtlich daneben fliegt.

## 3. Trainingsmodus

- `Game.Mode.TRAINING`: ein Spieler, kein Computergegner, Strecke und Drache aus dem Menü.
- `RaceScene` startet dann nur einen Drachen; die Anzeige zeigt „Training" statt der Platzierung.
- **Abnahme:** Training startet mit gewählter Strecke und gewähltem Drachen und endet mit Zeit und Bestzeit.

## 4. Neue Oberfläche

- `UiKit`: gemeinsame Schrift (Systemschrift „Bahnschrift", Rückfall auf Segoe UI bzw. Standardschrift),
  Farben, abgerundete halbtransparente Flächen, Beschriftungen mit Schatten.
- `MenuList`: Zeilen als Flächen, gewählte Zeile hervorgehoben, Werte rechts mit ◀ ▶; B-Taste = zurück.
- `MainMenu` mit Seiten: Start · Rennen 1 Spieler · Rennen 2 Spieler · Training · Einstellungen.
- `Overlay` (Pause, Ergebnis) und `Hud` im selben Stil.
- **Abnahme:** Bildschirmfotos aller Seiten und des Rennens, auch im geteilten Bildschirm.

## 5. Streckenkarte

- `TrackDefinition.outline()` liefert den Verlauf von oben.
- `TrackMap` (Control) zeichnet Verlauf, Startlinie und Markierungen; wird vom HUD je Spieler mit den
  Positionen aller Drachen gefüttert (eigener Drache mit weißem Ring).
- **Abnahme:** Karte sichtbar im Einzelspiel und auf beiden Hälften des geteilten Bildschirms.

## 6. Glücksrad

- `TrackRoulette`: Bildschirm mit einer Karte je Strecke (Verlauf, Name, Runden). Die Markierung springt
  mit langsamer werdendem Takt weiter und bleibt auf der vorher ausgelosten Strecke stehen.
- Danach startet das Rennen. Im Training entfällt der Bildschirm.
- **Abnahme:** mehrere Durchläufe ergeben verschiedene Strecken; Bildschirmfoto.

## 7. Strecke Berlin

- Ein langer Rundkurs (eine Runde): Start über dem Brandenburger Tor, Unter den Linden zum Berliner Dom,
  Runde um die Kugel des Fernsehturms, an der Spree zurück, über die Kuppel des Reichstags, durch den
  Tiergarten, um die Siegessäule und über die Straße des 17. Juni zurück.
- Welt: Wahrzeichen als prozedurale Bauten, Häuserblocks als MultiMesh, Tiergarten mit Bäumen, Spree.
- Leckerli: Berliner Pfannkuchen.

## 8. Strecke Silvesternacht

- Verlauf als liegende Acht mit Höhenunterschied an der Kreuzung, zwei Runden.
- Welt: Felder im Mondlicht, Dorf mit beleuchteten Fenstern, Bauernhof, Weide mit Zaun und verschiedenen
  Kühen (schwarz-bunt, braun, weiß, Hochlandrind), klarer Sternenhimmel.
- Feuerwerk als Shader-Partikel: aufsteigende Raketen, die in bunten Kugeln zerplatzen.
- Leckerli: Zimtstern.

## 9. Strecken Vulkaninsel und Wolkenreich

- **Vulkaninsel:** um den Vulkan herum und einmal quer durch den Krater über dem Lavasee; Insel im Meer,
  Lavaströme, Palmen, Rauchsäule; zwei Runden.
- **Wolkenreich:** Verlauf als Kleeblattknoten mit drei Kreuzungen in verschiedenen Höhen; Wolkenmeer,
  schwebende Inseln, Regenbögen, Kristallschloss; zwei Runden.

## 10. Verläufe und Rundenzahl

- `TrackDefinition` bekommt freie Kontrollpunkte (`points`) und Formhelfer (Acht, Kleeblatt) zusätzlich zum Ring.
- Rundenzahl je Strecke so, dass der Computergegner etwa 1:20 bis 1:40 braucht (Messung im Zeitraffer).

## 11. Wiese: zufälliger Ablauf

- Zufallsgenerator je Besuch neu gestartet; Startplatz und erste Beschäftigung jedes Drachen zufällig.

## 12. Wiese: Stalldach

- Dach mit First quer zur Blickrichtung; Beschäftigung „Dach": hinfliegen, auf dem First landen, umschauen,
  wieder abfliegen.

## 13. Wiese: Ball

- `MeadowBall` mit einfacher Physik (Rollen, Hüpfen, Abprallen an Teich, Stall, Bäumen).
- Beschäftigung „Ball": zum Ball laufen und ihn anstupsen. Ist der andere Drache frei, spielt er mit; dann
  stupsen sie den Ball abwechselnd zueinander.

## 14. Wiese: Schwimmen und Fische

- Fische ziehen im Teich Kreise und springen gelegentlich.
- Beschäftigung „Schwimmen": in den Teich laufen, paddeln, einem Fisch nachsetzen und zuschnappen.

## 15. Wiese: Vögel

- Vogelschwarm fliegt eine weite Bahn über die Wiese. Beschäftigung „Mitfliegen": abheben, sich hinter den
  Schwarm setzen, ein Stück mitfliegen, landen.

## 16. Dokumentation

- Anforderungen und Pläne für Version 1.1 (nachgetragen) und 1.2; README verweist auf alle Dokumente.

## Änderungsprotokoll

| Datum | Änderung |
|-------|----------|
| 29.11.2026 | Plan erstellt |
| 29.11.2026 | Alle Punkte umgesetzt und automatisch getestet; Einschränkungen siehe Fortschritt |
| 29.11.2026 | Abweichung: Silvester-Acht und Wolken-Kleeblatt in der Größe angepasst, damit die Rennzeit passt |
