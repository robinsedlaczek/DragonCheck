# DragonCheck – Drachenrennen am Himmel

**Produziert von Berenike und Papi.**

Ein 3D-Rennspiel: Mit Drachen fliegt man ein Wettrennen durch Ringe am Himmel – alleine gegen den
Computer, zu zweit am geteilten Bildschirm oder im Training. Gespielt wird mit Controllern.

- **Engine:** Godot 4.7 (GDScript), alles prozedural erzeugt – keine Textur- oder Modelldateien.
- **Plattformen:** Windows (getestet), Meta Quest 3 als VR-Einzelspieler (vorbereitet, noch nicht am Gerät getestet).

## Dokumente

| Version | Anforderungen | Implementierungsplan |
|---------|---------------|----------------------|
| 1.0 Grundspiel | [anforderungen.md](docs/requirements/anforderungen.md) | [implementierungsplan.md](docs/plan/implementierungsplan.md) |
| 1.1 EXE, A-Taste, belebte Wiese | [anforderungen-v1.1.md](docs/requirements/anforderungen-v1.1.md) | [implementierungsplan-v1.1.md](docs/plan/implementierungsplan-v1.1.md) |
| 1.2 Strecken, Training, Einstellungen, neue Oberfläche | [anforderungen-v1.2.md](docs/requirements/anforderungen-v1.2.md) | [implementierungsplan-v1.2.md](docs/plan/implementierungsplan-v1.2.md) |
| 1.3 Dorf, Ungeheuer, Sättel, „Schwer", Todesstern, Taubenstadt, Tests | [anforderungen-v1.3.md](docs/requirements/anforderungen-v1.3.md) | [implementierungsplan-v1.3.md](docs/plan/implementierungsplan-v1.3.md) |

Tests: [Testabdeckung](docs/tests/testabdeckung.md) · Entwurf: [Konzept für Performance-Tests](docs/tests/performance-konzept.md)

## Starten

| Was | Wie |
|-----|-----|
| Spiel starten (fertige EXE, Vollbild) | Doppelklick auf `build\windows\DragonCheck.exe` |
| Spiel aus dem Quelltext starten (Vollbild) | Doppelklick auf `DragonCheck.bat` |
| VR starten (Quest 3 über Link / Air Link, SteamVR …) | Doppelklick auf `DragonCheck-VR.bat` |
| Projekt im Editor öffnen | Doppelklick auf `Editor.bat` |
| Automatische Tests ausführen | Doppelklick auf `run-tests.bat` |
| Bildrate messen (etwa 25 Minuten, mit Bild) | Doppelklick auf `run-benchmark.bat` |

Die Skripte suchen die mit `winget install GodotEngine.GodotEngine` installierte Engine.

## Steuerung

| Aktion | Controller | Tastatur Spieler 1 | Tastatur Spieler 2 |
|--------|-----------|--------------------|--------------------|
| Lenken, Steigen, Sinken | Linker Stick | W A S D | Pfeiltasten |
| Gas (kräftiger Flügelschlag) | RT oder A | Leertaste | Eingabe |
| Bremsen | LT oder B / X | Umschalt | Rücktaste |
| Pause | Start | Esc | Esc |
| Menü | Stick / Steuerkreuz, A = bestätigen, B = zurück | Pfeile, Eingabe, Esc | |
| Vollbild / Fenster | | F11 | |

- Controller 1 gehört Spieler 1, Controller 2 Spieler 2. Fehlt ein Controller, nimmt der Spieler die Tastatur.
- Der Drache fliegt von selbst vorwärts und richtet sich waagerecht aus, wenn man den Stick loslässt.

## Menü

- **Rennen · 1 Spieler:** gegen einen Drachen, den der Computer steuert.
- **Rennen · 2 Spieler:** zu zweit am geteilten Bildschirm.
- **Training:** allein, Strecke und Drache frei wählbar.
- **Einstellungen:** Schwierigkeit und „Stick nach oben" (steigen oder sinken) getrennt für Spieler 1 und Spieler 2.

Im Rennen wird die Strecke ausgelost: Vor dem Start zeigt ein Glücksrad alle Strecken als kleine
Karten und bleibt auf einer stehen.

## Spielregeln

- **Leckerlis:** durchfliegen gibt kurz **Turbo**. Sie sind sofort wieder da – auch der Drache dahinter bekommt eins.
- Der **nächste Ring** leuchtet, passend zur Strecke (Fackelschein, Neon, Regenbogen …).
- **Gegenwind** (Windschläuche): drückt den Drachen zurück – seitlich ausweichen!
- Wer die Strecke zu weit verlässt, wird nach 4 Sekunden zurückgesetzt.
- Jeder Spieler sieht unten rechts eine **Streckenkarte** mit beiden Drachen.
- Bestzeiten werden je Strecke gespeichert.

| Schwierigkeit | Regeln |
|---------------|--------|
| **Einfach** | Die Ringe zeigen nur den Weg. |
| **Normal** | Wer gegen den Rahmen eines Rings fliegt, prallt ab und wird langsamer. Jeder Ring muss durchflogen werden – sonst geht es 100 m zurück. |
| **Schwer** | Wie Normal, und die Ringe sind abwechselnd größer und kleiner. |

## Strecken

| Strecke | Welt | Verlauf | Runden | Leckerli |
|---------|------|---------|--------|----------|
| Burg Drachenfels | Mittelalter: Burg, Dorf, schwebende Felsen | Rundkurs um den Burgberg | 3 | Bratenkeule |
| Neonstadt Orbit 7 | Science-Fiction: Stadt bei Nacht | Rundkurs durch Häuserschluchten | 3 | Energiefrucht |
| Berlin | Brandenburger Tor, Dom, Fernsehturm, Spree, Reichstag, Siegessäule | langer Kurs von West nach Ost und zurück | 1 | Berliner Pfannkuchen |
| Silvesternacht | Sternennacht, Felder, Feuerwerk, Dorf, Kuhweide | liegende Acht | 2 | Zimtstern |
| Vulkaninsel Feuerschlund | Insel mit Vulkan, Lavasee und Lavaströmen | um den Berg und quer durch den Krater | 2 | Feuerfrucht |
| Wolkenreich | Wolkenmeer, Schlossinsel, Regenbögen, Ballons | Kleeblatt mit drei Kreuzungen | 2 | Zuckerwatte |
| Todesstern | Star Wars: düstere Raumstation, Äquatorgraben, Ventilationsöffnung, Superlaser | über die Gräben, durch den schmalen Graben und die Schüssel | 1 | Sternenkeks |
| Taubenstadt | Großstadt voller Tauben, Marktplatz mit Springbrunnen, Rathaus, Dom | schiefe Acht über dem Brunnen | 2 | Brezel |

Ein Rennen dauert für den Computergegner zwischen etwa 1:00 und 1:40 Minuten.

## Drachen

*Glut* (rot, Schwanzzacken, große schlanke Flügel) und *Azur* (blau, braunes Hirschgeweih, lange
kräftige Flügel). Beide sind Wyvern mit Krallen an den Flügeln und stehen am Boden auf Flügelkrallen
und Hinterbeinen. Beide tragen Sattel und Zaumzeug aus Leder: Glut einen schmalen Rennsattel, Azur
einen breiten Wandersattel mit Deckenrolle.

## Drachenwiese

Der Startbildschirm ist die Drachenwiese mit Stall, Futtertrog, See und Heunest unter dem Baum. Sie
liegt mitten in einem Dorf mit Fachwerkhäusern und einer Kirche. Im See lebt ein Ungeheuer: Es taucht
auf und ab, schnappt manchmal nach einem trinkenden oder schwimmenden Drachen – immer daneben – und
manchmal wehrt sich der Drache.
Die Drachen beschäftigen sich dort selbst, bei jedem Besuch in anderer, zufälliger Reihenfolge:
fressen, trinken, umherlaufen, eine Runde fliegen, auf dem Stalldach landen, mit dem Vogelschwarm
mitfliegen, im See schwimmen und Fische schnappen, mit dem Ball spielen (auch zu zweit), unter dem
Baum schlafen und in den Stall gehen. Wählt man im Menü einen Drachen, folgt ihm die Kamera.

## Projektaufbau

```
docs/                  Anforderungen und Implementierungspläne je Version
game/                  Godot-Projekt
  data/dragons/        ein Drache = eine .tres-Datei
  shaders/             prozedurale Oberflächen (Schuppen, Himmel, Gelände, Stadt, Lava, Feuerwerk …)
  scripts/core/        Spielzustand, Eingabe, Ton, Spielstand
  scripts/dragons/     Definition, Modell-Generator, Animation
  scripts/race/        Strecken, Flugphysik, Leckerli, Gegenwind, Computergegner, Rennszene
  scripts/worlds/      die acht Rennwelten und die Drachenwiese (Drachen, Ball, Vögel, Fische, Ungeheuer)
  scripts/ui/          Design (UiKit), Menüs, Anzeigen, Streckenkarte, Glücksrad
  scripts/vr/          VR-Modus
  tests/               automatische Tests (nicht in der EXE)
tools/                 Hilfsskripte
```

## Erweitern

**Neuer Drache:** `game/data/dragons/ember.tres` kopieren, `id`, Namen, Farben und Körperbau ändern.
Der Drache erscheint automatisch im Menü und auf der Wiese.

**Neue Strecke:** in `scripts/race/tracks.gd` eine Definition ergänzen (Verlauf über `ring`, `points`,
`figure_eight` oder `trefoil`, dazu Leckerlis und Winde) und ein Welt-Skript von `WorldBase` ableiten.
Die Strecke erscheint automatisch im Training und im Glücksrad, und die Tests `test_tracks` und
`test_worlds` prüfen sie automatisch mit (Kurs frei, komplettes Rennen in allen Schwierigkeitsgraden).

**Neue Beschäftigung auf der Wiese:** in `scripts/worlds/meadow_dragon.gd` einen Eintrag in `PLANS`
und die Schrittfolge in `_plan()` ergänzen.

## Windows-Build (EXE)

Die fertige EXE liegt nach dem Build unter `build/windows/DragonCheck.exe` – eine einzelne Datei
(ca. 109 MB), die ohne installierte Engine läuft. Der Ordner `build/` liegt nicht im Git-Repository.

```sh
tools/godot.sh --headless --export-release "Windows Desktop"
```

Voraussetzung sind die Exportvorlagen für Godot 4.7.2 unter `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
Auf einem anderen Rechner: `Editor.bat` starten, *Editor → Exportvorlagen verwalten → Herunterladen*.

## Meta Quest 3 (eigenständige App)

Das Projekt ist vorbereitet (Mobile-Renderer und OpenXR sind für Android eingeschaltet, Export-Preset
„Meta Quest 3" liegt bei). Für den Build fehlen noch Werkzeuge, die nicht im Repository liegen:

1. Android-Studio (SDK, NDK) und ein JDK 17 installieren; Pfade in den Godot-Editoreinstellungen eintragen.
2. Im Editor die Exportvorlagen herunterladen (installiert sind bisher nur die Windows-Vorlagen) und *Projekt → Android-Build-Vorlage installieren*.
3. In der AssetLib das Plugin **Godot OpenXR Vendors** installieren und aktivieren.
4. *Projekt → Exportieren → Meta Quest 3* → APK bauen und per USB auf die Quest laden.

## Automatische Tests

```sh
tools/run-tests.sh           # alle 140 Tests, etwa 40 Sekunden
tools/run-tests.sh meadow    # nur Testdateien, deren Name "meadow" enthält
```

Die Tests laufen ohne Bild in der Engine und rechnen Rennen und Wiese in festen Zeitschritten durch.
Sie benutzen eine eigene Spielstand-Datei; Bestzeiten und Einstellungen bleiben unberührt.
Was geprüft wird und was nicht, steht in der [Testabdeckung](docs/tests/testabdeckung.md).
Jede neue Funktion bekommt eigene Tests in `game/tests/`.

### Bildrate messen

```sh
tools/run-benchmark.sh                     # alle Szenen, etwa 25 Minuten
tools/run-benchmark.sh "" --bench-quick    # Kurzlauf: 10 statt 30 Sekunden je Szene, etwa 10 Minuten
tools/run-benchmark.sh pigeons             # nur Szenen, deren Kennung "pigeons" enthält (auch: wiese, zweit, allein)
```

Der Messlauf spielt jede Strecke allein und zu zweit und die Drachenwiese ab – im Vollbild, einmal in
voller Auflösung und einmal mit halb so großem 3D-Bild. Der Computerpilot fliegt, V-Sync ist aus.
Der Bericht mit Ampel je Szene landet in `docs/tests/messungen/` (lesbar als `.md`, alle Zahlen als `.json`).

Damit die Zahlen stimmen: Netzteil anschließen, das Spielfenster im Vordergrund lassen, den Bildschirm
nicht sperren, Maus und Tastatur nicht benutzen. Esc bricht ab. Ziele und Hintergrund stehen im
[Konzept für Performance-Tests](docs/tests/performance-konzept.md).

Weitere Optionen: `--bench-seconds=<s>`, `--bench-warmup=<s>`, `--bench-scale=1,0.5` (Größe des 3D-Bilds
je Durchgang), `--windowed`, `--screen=<Nummer>`, `--bench-out=<Ordner>`.

### Hilfen für Probeläufe und Bildschirmfotos

```sh
# Komplettes Rennen mit Computerpiloten ansehen; --difficulty=0|1|2 (Einfach, Normal, Schwer)
tools/godot.sh -- --race=deathstar --autopilot --difficulty=2
# Menü: Seite und Zeile vorwählen, nach 2 Sekunden die A-Taste simulieren
tools/godot.sh -- --page=race1 --menu=2 --press-a=2 --roulette-track=pigeons
# Drachenwiese ohne Menü; Ungeheuer greift an, sobald der erste Drache trinkt (snap = nur schnappen)
tools/godot.sh -- --no-menu --meadow-plan=drink --monster=fight --meadow-log
# Bildschirmfotos (landen in game/_shots/); --cam=x,y,z,zielx,ziely,zielz setzt eine feste Kamera
tools/godot.sh -- --race=pigeons --autopilot --cam=60,34,90,0,14,0 --shot=_shots/markt.png
# Beide Computerpiloten im geteilten Bildschirm; 3D-Bild in halber Größe rechnen
tools/godot.sh -- --race=medieval --players=2 --autopilot --split --render-scale=0.5
# Drachen im Schaukasten von nah
tools/godot.sh -- --showcase --cam=12.5,3.4,1.8,7.5,2.0,0.3 --shot=_shots/sattel.png
```
