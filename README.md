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

## Starten

| Was | Wie |
|-----|-----|
| Spiel starten (fertige EXE, Vollbild) | Doppelklick auf `build\windows\DragonCheck.exe` |
| Spiel aus dem Quelltext starten (Vollbild) | Doppelklick auf `DragonCheck.bat` |
| VR starten (Quest 3 über Link / Air Link, SteamVR …) | Doppelklick auf `DragonCheck-VR.bat` |
| Projekt im Editor öffnen | Doppelklick auf `Editor.bat` |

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

- **Leckerlis:** durchfliegen gibt kurz **Turbo**.
- **Gegenwind** (Windschläuche): drückt den Drachen zurück – seitlich ausweichen!
- Wer die Strecke zu weit verlässt, wird nach 4 Sekunden zurückgesetzt.
- Jeder Spieler sieht unten rechts eine **Streckenkarte** mit beiden Drachen.
- Bestzeiten werden je Strecke gespeichert.

| Schwierigkeit | Regeln |
|---------------|--------|
| **Einfach** | Die Ringe zeigen nur den Weg. |
| **Normal** | Wer gegen den Rahmen eines Rings fliegt, prallt ab und wird langsamer. Jeder Ring muss durchflogen werden – sonst geht es 100 m zurück. |

## Strecken

| Strecke | Welt | Verlauf | Runden | Leckerli |
|---------|------|---------|--------|----------|
| Burg Drachenfels | Mittelalter: Burg, Dorf, schwebende Felsen | Rundkurs um den Burgberg | 3 | Bratenkeule |
| Neonstadt Orbit 7 | Science-Fiction: Stadt bei Nacht | Rundkurs durch Häuserschluchten | 3 | Energiefrucht |
| Berlin | Brandenburger Tor, Dom, Fernsehturm, Spree, Reichstag, Siegessäule | langer Kurs von West nach Ost und zurück | 1 | Berliner Pfannkuchen |
| Silvesternacht | Sternennacht, Felder, Feuerwerk, Dorf, Kuhweide | liegende Acht | 2 | Zimtstern |
| Vulkaninsel Feuerschlund | Insel mit Vulkan, Lavasee und Lavaströmen | um den Berg und quer durch den Krater | 2 | Feuerfrucht |
| Wolkenreich | Wolkenmeer, Schlossinsel, Regenbögen, Ballons | Kleeblatt mit drei Kreuzungen | 2 | Zuckerwatte |

Ein Rennen dauert für den Computergegner zwischen etwa 1:15 und 1:50 Minuten.

## Drachen

*Glut* (rot, Schwanzzacken, große schlanke Flügel) und *Azur* (blau, braunes Hirschgeweih, lange
kräftige Flügel). Beide sind Wyvern mit Krallen an den Flügeln und stehen am Boden auf Flügelkrallen
und Hinterbeinen.

## Drachenwiese

Der Startbildschirm ist die Drachenwiese mit Stall, Futtertrog, Teich und Heunest unter dem Baum.
Die Drachen beschäftigen sich dort selbst, bei jedem Besuch in anderer, zufälliger Reihenfolge:
fressen, trinken, umherlaufen, eine Runde fliegen, auf dem Stalldach landen, mit dem Vogelschwarm
mitfliegen, im Teich schwimmen und Fische schnappen, mit dem Ball spielen (auch zu zweit), unter dem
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
  scripts/worlds/      die sechs Rennwelten und die Drachenwiese (Drachen, Ball, Vögel, Fische)
  scripts/ui/          Design (UiKit), Menüs, Anzeigen, Streckenkarte, Glücksrad
  scripts/vr/          VR-Modus
tools/                 Hilfsskripte
```

## Erweitern

**Neuer Drache:** `game/data/dragons/ember.tres` kopieren, `id`, Namen, Farben und Körperbau ändern.
Der Drache erscheint automatisch im Menü und auf der Wiese.

**Neue Strecke:** in `scripts/race/tracks.gd` eine Definition ergänzen (Verlauf über `ring`, `points`,
`figure_eight` oder `trefoil`, dazu Leckerlis und Winde) und ein Welt-Skript von `WorldBase` ableiten.
Die Strecke erscheint automatisch im Training und im Glücksrad.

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
# Skripte prüfen
tools/godot.sh --headless --import
# Komplettes Rennen mit Computerpiloten, ohne Bild, 12-fache Geschwindigkeit
# Strecken: medieval, scifi, berlin, silvester, volcano, clouds; --hard = Schwierigkeit Normal
tools/godot.sh --headless -- --race=berlin --autopilot --hard --timescale=12 --quit-after
# Ring-Regeln: Testpilot fliegt absichtlich 21 m (Rahmen) bzw. 32 m (daneben) seitlich versetzt
tools/godot.sh --headless -- --race=medieval --autopilot --hard --timescale=12 --race-log --ai-offset=21
# Menü: Seite und Zeile vorwählen, nach 2 Sekunden die A-Taste simulieren
tools/godot.sh --headless -- --page=race1 --menu=2 --press-a=2
# Drachenwiese im Zeitraffer mit Protokoll der Beschäftigungen
tools/godot.sh --headless -- --timescale=20 --meadow-log
# Eine Beschäftigung für den ersten Drachen erzwingen und ihm mit der Kamera folgen
tools/godot.sh -- --page=race1 --menu=0 --meadow-plan=roof
# Bildschirmfotos (landen in game/_shots/); --cam=x,y,z,zielx,ziely,zielz setzt eine feste Kamera
tools/godot.sh -- --race=silvester --autopilot --cam=255,26,62,300,10,0 --shot=_shots/kuehe.png
```
