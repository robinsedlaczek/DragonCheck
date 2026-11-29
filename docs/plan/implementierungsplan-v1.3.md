# DragonCheck – Implementierungsplan Version 1.3

Grundlage: [Anforderungen Version 1.3](../requirements/anforderungen-v1.3.md)

Legende: ⬜ offen · 🔄 in Arbeit · ✅ fertig · ⚠️ fertig mit Einschränkung

## Fortschritt

| Nr. | Anforderung | Status | Bemerkung |
|-----|-------------|--------|-----------|
| 1 | Testgerüst und Tests für den Bestand (T-01 bis T-04) | ⬜ | |
| 2 | Leckerlis erscheinen nach 42 ms wieder (R-10) | ⬜ | |
| 3 | Nächsten Ring hervorheben (R-11 bis R-13) | ⬜ | |
| 4 | Schwierigkeitsgrad „Schwer" (G-10 bis G-13) | ⬜ | |
| 5 | Sättel und Zaumzeug (K-10 bis K-12) | ⬜ | |
| 6 | Wiese: Schriftzug „Drachenstall" (A-36) | ⬜ | |
| 7 | Wiese: größerer See, Fische (A-31, A-32) | ⬜ | |
| 8 | Wiese: Dorf mit Kirche (A-30) | ⬜ | |
| 9 | Wiese: Ungeheuer, Schnappen, Kampf (A-33 bis A-35) | ⬜ | |
| 10 | Strecke Todesstern (S-20 bis S-23) | ⬜ | |
| 11 | Strecke Taubenstadt (S-24, S-25) | ⬜ | |
| 12 | Dokumentation, EXE (D-20) | ⬜ | |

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

## Änderungsprotokoll

| Datum | Änderung |
|-------|----------|
| 29.11.2026 | Plan erstellt |
