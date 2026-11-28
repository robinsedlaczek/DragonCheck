# DragonCheck – Drachenrennen am Himmel

**Produziert von Berenike und Papi.**

Ein 3D-Rennspiel: Mit Drachen fliegt man ein Wettrennen durch Tore am Himmel – alleine gegen den
Computer oder zu zweit am geteilten Bildschirm. Gespielt wird mit Controllern.

- **Engine:** Godot 4.7 (GDScript), alles prozedural erzeugt – keine Textur- oder Modelldateien.
- **Plattformen:** Windows (getestet), Meta Quest 3 als VR-Einzelspieler (vorbereitet, noch nicht am Gerät getestet).
- **Dokumente:** [Anforderungen](docs/requirements/anforderungen.md) · [Implementierungsplan](docs/plan/implementierungsplan.md)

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
| Menü | Stick / Steuerkreuz, A | Pfeile, Eingabe | |

- Controller 1 gehört Spieler 1, Controller 2 Spieler 2. Fehlt ein Controller, nimmt der Spieler die Tastatur.
- Der Drache fliegt von selbst vorwärts und richtet sich waagerecht aus, wenn man den Stick loslässt.
- „Stick nach oben" = steigen. Im Menü lässt sich das umkehren.

## Spielregeln

- **3 Runden** durch die Tore, etwa 1,5 Minuten je Rennen.
- **Leckerlis** (Bratenkeule bzw. Energiefrucht): durchfliegen gibt kurz **Turbo**.
- **Gegenwind** (weiße bzw. violette Windschläuche): drückt den Drachen zurück – seitlich ausweichen!
- Wer die Strecke zu weit verlässt, wird nach 4 Sekunden zurückgesetzt.
- Bestzeiten werden je Strecke gespeichert.

## Inhalt von Version 1

- **Drachen:** *Glut* (rot, Schwanzzacken, große schlanke Flügel) und *Azur* (blau, braunes
  Hirschgeweih, lange kräftige Flügel). Beide sind Wyvern mit Krallen an den Flügeln und stehen am
  Boden auf Flügelkrallen und Hinterbeinen.
- **Strecken:** *Burg Drachenfels* (Mittelalter) und *Neonstadt Orbit 7* (Science-Fiction).
- **Drachenwiese:** Startbildschirm mit Stall, Futterplatz, Teich und Heunest unter dem Baum. Die
  Drachen beschäftigen sich dort selbst: Sie fressen, trinken, laufen umher, fliegen eine Runde,
  schlafen unter dem Baum und gehen in den Stall. Wählt man im Menü einen Drachen, folgt ihm die Kamera.

## Projektaufbau

```
docs/                  Anforderungen und Implementierungsplan
game/                  Godot-Projekt
  data/dragons/        ein Drache = eine .tres-Datei
  shaders/             prozedurale Oberflächen (Schuppen, Flughaut, Himmel, Gelände, Stadt …)
  scripts/core/        Spielzustand, Eingabe, Ton, Spielstand
  scripts/dragons/     Definition, Modell-Generator, Animation
  scripts/race/        Strecke, Flugphysik, Leckerli, Gegenwind, Computergegner, Rennszene
  scripts/worlds/      Mittelalter, Science-Fiction, Drachenwiese
  scripts/ui/          Menüs und Anzeigen
  scripts/vr/          VR-Modus
tools/                 Hilfsskripte
```

## Erweitern

**Neuer Drache:** `game/data/dragons/ember.tres` kopieren, `id`, Namen, Farben und Körperbau ändern
(Spannweite, Flügeltiefe, Hörner-Typ, Schwanzspitze, Flugwerte, Charakter). Der Drache erscheint
automatisch im Menü und auf der Wiese. Neue Körperteile (z. B. weitere Hörner-Typen) kommen als
Variante in `scripts/dragons/dragon_builder.gd`.

**Neue Strecke:** in `scripts/race/tracks.gd` eine Definition ergänzen (Kontrollpunkte, Leckerlis,
Winde) und ein Welt-Skript von `WorldBase` ableiten.

**Aufenthaltsorte:** Die Wiese besteht aus `Station`-Objekten (Futter, Wasser, Ruhe). Der Zustand
je Drache (Hunger, Durst, Müdigkeit, Zuneigung) ist im Spielstand bereits vorgesehen
(`Save.dragon_state`).

## Windows-Build (EXE)

Die fertige EXE liegt nach dem Build unter `build/windows/DragonCheck.exe` – eine einzelne Datei
(ca. 109 MB), die ohne installierte Engine läuft und sich auf andere Windows-PCs kopieren lässt.
Sie startet im Vollbild; **F11** schaltet zwischen Vollbild und Fenster um, `--windowed` startet im Fenster.
Der Ordner `build/` liegt nicht im Git-Repository.

Neu bauen nach Änderungen:

```sh
tools/godot.sh --headless --export-release "Windows Desktop"
```

Voraussetzung sind die Exportvorlagen für Godot 4.7.2 (Windows x86_64). Sie liegen unter
`%APPDATA%\Godot\export_templates\4.7.2.stable\`. Auf einem anderen Rechner: `Editor.bat` starten,
*Editor → Exportvorlagen verwalten → Herunterladen*.

## Meta Quest 3 (eigenständige App)

Das Projekt ist vorbereitet (Mobile-Renderer und OpenXR sind für Android eingeschaltet, Export-Preset
„Meta Quest 3" liegt bei). Für den Build fehlen noch Werkzeuge, die nicht im Repository liegen:

1. Android-Studio (SDK, NDK) und ein JDK 17 installieren; Pfade in den Godot-Editoreinstellungen eintragen.
2. Im Editor die Exportvorlagen herunterladen (installiert sind bisher nur die Windows-Vorlagen) und *Projekt → Android-Build-Vorlage installieren*.
3. In der AssetLib das Plugin **Godot OpenXR Vendors** installieren und aktivieren.
4. *Projekt → Exportieren → Meta Quest 3* → APK bauen und per USB auf die Quest laden.

In VR sitzt man auf dem Rücken des Drachen. Gesteuert wird mit dem linken Stick (lenken), dem rechten
Trigger (Gas) und dem linken Trigger (Bremse); ein angeschlossenes Gamepad funktioniert ebenfalls.

## Automatische Tests

```sh
# Skripte prüfen
tools/godot.sh --headless --import
# Komplettes Rennen mit Computerpiloten, ohne Bild, 12-fache Geschwindigkeit
tools/godot.sh --headless -- --race=medieval --autopilot --timescale=12 --quit-after
tools/godot.sh --headless -- --race=scifi --autopilot --timescale=12 --quit-after
# Bildschirmfotos (landen in game/_shots/)
tools/godot.sh -- --shot=_shots/wiese.png
tools/godot.sh -- --race=scifi --players=2 --shot=_shots/split.png --shot-delay=8
tools/godot.sh -- --showcase --view=close --shot=_shots/drache.png
# Drachenwiese im Zeitraffer mit Protokoll der Beschäftigungen (eat, drink, sleep, stable, fly, wander)
tools/godot.sh --headless -- --timescale=20 --meadow-log
# Eine Beschäftigung erzwingen und dem ersten Drachen mit der Kamera folgen
tools/godot.sh -- --menu=1 --meadow-plan=sleep
# Menübedienung: simulierter Druck auf die A-Taste nach 2 Sekunden (5 = Rennen starten, 6 = Beenden)
tools/godot.sh --headless -- --menu=5 --press-a=2
```
