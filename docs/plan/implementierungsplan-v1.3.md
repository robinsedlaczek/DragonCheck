# DragonCheck – Implementierungsplan Version 1.3

Grundlage: [Anforderungen Version 1.3](../requirements/anforderungen-v1.3.md)

Legende: ⬜ offen · 🔄 in Arbeit · ✅ fertig · ⚠️ fertig mit Einschränkung

## Fortschritt

| Nr. | Anforderung | Status | Bemerkung |
|-----|-------------|--------|-----------|
| 1 | Testgerüst und Tests für den Bestand (T-01 bis T-04) | ✅ | 140 Tests in 16 Dateien, rund 2600 Prüfungen, etwa 40 s; [Testabdeckung](../tests/testabdeckung.md) |
| 2 | Leckerlis erscheinen nach 42 ms wieder (R-10) | ✅ | nachfolgender Drache bekommt dasselbe Leckerli; derselbe nur einmal je Durchflug |
| 3 | Nächsten Ring hervorheben (R-11 bis R-13) | ✅ | acht Stile, je Welt einer; im geteilten Bildschirm sieht jeder nur den eigenen |
| 4 | Schwierigkeitsgrad „Schwer" (G-10 bis G-13) | ✅ | Ringe × 1,25 und × 0,75 im Wechsel; Computerrennen auf allen acht Strecken ohne Strafen |
| 5 | Sättel und Zaumzeug (K-10 bis K-12) | ✅ | Rennsattel (Glut), Wandersattel (Azur), Lederriemen am Kopf; Bildschirmfotos geprüft |
| 6 | Wiese: Schriftzug „Drachenstall" (A-36) | ✅ | 3D-Buchstaben in Fraktur aus rostigem Eisen auf Holzschild |
| 7 | Wiese: größerer See, Fische (A-31, A-32) | ✅ | Radius 21 m statt 13 m, neun Fische, Schilf |
| 8 | Wiese: Dorf mit Kirche (A-30) | ✅ | rund 30 Fachwerkhäuser, Kirche mit Turm, Kirchhof, Brunnen, Weg |
| 9 | Wiese: Ungeheuer, Schnappen, Kampf (A-33 bis A-35) | ✅ | knappster Abstand im Test 3 m; es schnappt höchstens etwa alle zwei Minuten |
| 10 | Strecke Todesstern (S-20 bis S-23) | ⚠️ | 4026 m, 1 Runde; der Computer braucht 1:08 – kürzer als die angestrebten 1,5 Minuten |
| 11 | Strecke Taubenstadt (S-24, S-25) | ✅ | 2724 m, 2 Runden, Computer 1:31; über 1500 Tauben, über 40 Marktstände |
| 12 | Dokumentation, EXE (D-20) | ✅ | README, Testabdeckung, EXE neu gebaut und mit simulierter A-Taste geprüft |
| 13 | Nachtrag: schlanker Messlauf für die Bildrate (P-01 bis P-09) | ⚠️ | gebaut, 18 Tests, Probelauf auf einer Strecke bestanden; der vollständige Lauf über alle Szenen steht aus |

### Gefundene und behobene Fehler

Die neuen Tests haben im bisherigen Stand Fehler aufgedeckt (Einzelheiten in der
[Testabdeckung](../tests/testabdeckung.md)):

- Der Computergegner blieb in „Normal" auf zwei Strecken für immer im Gegenwind hängen.
- Der Computergegner verhielt sich je nach Bildrate anders.
- Ein Drache lief von der Tränke quer durch den Teich.
- Die Vulkaninsel hatte eine zu steile Stelle und eine zu enge Kehre.

### Offene Punkte

- **Probespiel:** Alles ist mit Computerpiloten, simulierten Eingaben und Bildschirmfotos geprüft, nicht
  durch Menschen am Controller. Das gilt besonders für „Schwer" (kleine Ringe) und für die Flugstrecke
  im schmalen Graben des Todessterns.
- **Bildrate:** Kein automatischer Test sichert die Bildrate ab. Die Eckpunkte des
  [Konzepts für Performance-Tests](../tests/performance-konzept.md) sind abgestimmt (Zielrechner,
  60 Bilder/s, nur warnen, schlanker Messlauf zuerst). Der Messlauf ist gebaut (`run-benchmark.bat`);
  der vollständige Lauf über alle Szenen steht noch aus. Stufe A (Lastgrenzen ohne Bild) und der
  Vergleich mit früheren Ständen fehlen noch.
- **Todesstern:** Das Rennen ist mit gut einer Minute das kürzeste. Eine zweite Schleife würde es verlängern.
- **Tauben:** Sie fliegen feste Kreisbahnen und weichen den Drachen nicht aus.
- **Ungeheuer:** Auf der Wiese fehlt noch ein eigener Ton (es nutzt vorhandene Geräusche).
- **VR:** weiterhin ungetestet.

## 1. Testgerüst

- Start über `tools/run-tests.sh` (bzw. `run-tests.bat`): Godot ohne Bild mit `-- --test`.
- `Game` lädt dann `res://tests/test_runner.gd`. Der Runner führt alle `tests/test_*.gd` aus, zählt
  bestandene und fehlgeschlagene Prüfungen und beendet Godot mit Code 0 oder 1.
- Jede Testdatei erbt von `TestSuite` (Prüfhilfen `ok`, `eq`, `near`, …); jede Methode `test_…` ist ein Test.
- Im Testlauf benutzt `Save` die Datei `user://dragoncheck_test.json` – der echte Spielstand bleibt unberührt.
- Szenen (Rennen, Wiese) werden im Test von Hand in festen Zeitschritten weitergerechnet. So läuft ein
  komplettes Rennen in Sekunden und immer gleich ab.
- Die Tests liegen nicht in der fertigen EXE (Export-Filter).
- **Abnahme:** `tools/run-tests.sh` läuft grün; ein absichtlich falscher Test lässt den Lauf scheitern.

## 2. Leckerlis

- `Treat.RESPAWN = 0.042`. `Treat.try_collect(racer)` merkt sich, welcher Drache gerade im Leckerli steckt;
  er bekommt es erst wieder, nachdem er es verlassen hat.
- **Abnahme (Test):** zweiter Drache 0,1 s später bekommt den Turbo; derselbe Drache bekommt ihn im
  Durchflug nur einmal.

## 3. Nächsten Ring hervorheben

- `RaceScene` führt je menschlichem Spieler einen Leuchtring, der jeweils am nächsten Ring sitzt.
- Aussehen je Welt über `WorldBase.highlight` (zwei Farben, Stil): Fackelgold (Burg), Neonweiß (Neonstadt),
  Gold (Berlin), Funkeln (Silvester), Lava (Vulkan), Regenbogen (Wolken), Lasergrün (Todesstern),
  Himmelblau (Taubenstadt). Shader `gate_glow`.
- Geteilter Bildschirm: die Ringe der Spieler liegen auf eigenen Render-Ebenen; jede Kamera zeigt nur die eigene.
- **Abnahme (Test):** der hervorgehobene Ring ist immer der nächste vor dem Drachen und wandert weiter;
  Bildschirmfotos je Welt.

## 4. Schwierigkeitsgrad „Schwer"

- `Game.difficulty` 0 bis 2; `Game.ring_rules()` (ab Normal), `Game.varied_rings()` (nur Schwer).
- `RaceScene` gibt jedem Ring einen eigenen Radius (× 1,25 und × 0,75 im Wechsel) und skaliert das Tor.
- `Racer` prüft je Ring mit dessen Radius; der Computergegner richtet sich nach dem nächsten Ring.
- Menü „Einstellungen": Schwierigkeit schaltet durch drei Werte. Testoption `--difficulty=0|1|2`.
- **Abnahme (Test):** Radien wechseln; Durchflug bei 16 m Versatz gelingt im großen und scheitert im
  kleinen Ring; komplette Computerrennen enden auf allen Strecken.

## 5. Sättel und Zaumzeug

- `DragonDefinition`: `saddle_style` (Rennsattel, Wandersattel, keiner) und `leather_color`.
- `DragonBuilder` legt Lederteile an die Körperform an (Sitz, Sattelblätter, Gurt, Steigbügel bzw.
  Deckenrolle) und lässt dort die Rückenzacken weg. Zaumzeug: Stirnriemen, Backenriemen, Nasenriemen
  (oben am Kopf, unten am Kiefer, damit das Maul aufgeht), Messingringe, kurze Zügel.
- **Abnahme:** Test (Bauteile vorhanden), Bildschirmfotos im Schaukasten.

## 6. Schriftzug „Drachenstall"

- Echte 3D-Buchstaben (`TextMesh`) in Frakturschrift (Systemschrift „Old English Text MT", Rückfall auf
  andere alte Schriften) aus Eisen mit Rostflecken (Shader `rust`), auf einem Holzschild mit Eisenbändern.

## 7. Größerer See

- Radius 21 m statt 13 m, in der Mitte tiefer. Ufersteine, Gras, Wegfindung, Tränke und Schwimmgrenze
  richten sich nach `POND_RADIUS`. Neun statt sechs Fische auf größeren Kreisen.
- **Abnahme (Test):** Drachen fangen weiterhin Fische; niemand läuft durch den See.

## 8. Dorf mit Kirche

- Rund um den Zaun: Fachwerkhäuser, Kirche mit Turm, Friedhofsmauer, Brunnen, Wege. Der Wald spart das Dorf aus.

## 9. Ungeheuer

- `MeadowMonster`: Körper mit Höckern, Hals aus Gelenken, Kopf mit Kiefer. Zustände: abgetaucht, lauern,
  auftauchen, schnappen, kämpfen, abtauchen.
- Schnappen: Das Ungeheuer stellt sich so, dass sein ausgestreckter Kopf vor dem Drachen endet.
  Der Drache erschrickt und springt zurück (`Act.STARTLE`).
- Kampf (`Act.FIGHT`): beide schnappen abwechselnd, weichen zurück und treffen nie. Danach taucht das
  Ungeheuer ab.
- Testoption `--monster=snap|fight` erzwingt den Ablauf.
- **Abnahme (Test):** Schnappen und Kampf kommen vor; der Kopf des Ungeheuers kommt dem Drachen nie näher
  als 1 m.

## 10. Strecke Todesstern

- Welt: Kugelkappe (Radius 3000 m) mit Plattenmuster und Lichtpunkten (Shader `deathstar`), Äquatorgraben,
  schmaler Graben mit Ventilationsschacht, Superlaser-Schüssel, Türme und Aufbauten als MultiMesh,
  schwarzer Sternenhimmel mit Planet.
- Kurs (eine Runde): Start südlich des Äquatorgrabens, darüber hinweg, in den schmalen Graben hinab,
  über den Ventilationsschacht, hinaus und durch die Superlaser-Schüssel, zurück über den Äquatorgraben.

## 11. Strecke Taubenstadt

- Welt: Großstadt am Nachmittag, Marktplatz mit Ständen und großem Springbrunnen in der Mitte, Rathausturm,
  Dom, Häuserblocks. Tauben als MultiMesh mit Shader-Bewegung: Schwärme kreisen über Platz und Dächern
  und entlang der Strecke; weitere sitzen auf dem Platz.
- Kurs (zwei Runden): schiefe Acht, Kreuzung über dem Springbrunnen in zwei Höhen.

## 12. Dokumentation und EXE

- README, Anforderungen, Plan und Testabdeckung nachführen; EXE neu bauen.

## 13. Schlanker Messlauf für die Bildrate (Nachtrag)

- Start über `tools/run-benchmark.sh` (bzw. `run-benchmark.bat`): Godot mit Bild und `-- --bench`.
- `Benchmark` (Skript `core/benchmark.gd`) spielt die Szenenliste nacheinander ab: Szene laden,
  Ladezeit messen, auf den Rennstart warten, aufwärmen, die Dauer jedes Bildes mitschreiben.
- `BenchStats` (Skript `util/bench_stats.gd`) rechnet aus den Bildzeiten Durchschnitt, schlechtestes 1 %,
  längstes Bild und die Ampel und schreibt den Bericht. Diese Rechnung prüfen die automatischen Tests.
- Zu zweit ohne Menschen: Testoption `--split` zeigt beide Computerpiloten im geteilten Bildschirm.
- Halbe Auflösung: `Game.render_scale` verkleinert nur das 3D-Bild; Anzeigen und Menüs bleiben scharf.
- Berichte landen in `docs/tests/messungen/` (lesbarer Bericht und JSON).
- **Abnahme:** Tests für die Auswertung; ein kurzer Probelauf mit Bild liefert einen Bericht.

## Änderungsprotokoll

| Datum | Änderung |
|-------|----------|
| 29.11.2026 | Plan erstellt |
| 29.11.2026 | Alle Punkte umgesetzt; 122 automatische Tests bestanden |
| 29.11.2026 | Abweichung: Der Computergegner wurde überarbeitet (zeitbasierte Lenkung, seitliches Entkommen aus dem Gegenwind, genaues Halten der Linie), weil die Tests Fehler zeigten |
| 29.11.2026 | Abweichung: Vulkanstrecke am Krater und an der Kehre geglättet |
| 29.11.2026 | Neu: Konzept für Performance-Tests als Entwurf (noch nicht umgesetzt) |
| 29.11.2026 | Performance-Konzept durchgesprochen: Zielrechner, Zielbildrate, Strenge und Reihenfolge entschieden |
| 29.11.2026 | Nachtrag Punkt 13: schlanker Messlauf gebaut (`--bench`, `--split`, `--render-scale`) |
| 29.11.2026 | Korrektur: Der aktive Bildschirm hat 3840 × 1080, nicht 4K |
