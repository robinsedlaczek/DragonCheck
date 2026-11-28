# DragonCheck – Implementierungsplan Version 1.1 (nachgetragen)

Grundlage: [Anforderungen Version 1.1](../requirements/anforderungen-v1.1.md)

Legende: ⬜ offen · 🔄 in Arbeit · ✅ fertig · ⚠️ fertig mit Einschränkung

## Fortschritt

| Nr. | Anforderung | Status | Bemerkung |
|-----|-------------|--------|-----------|
| 1 | Windows-Build (B-01, B-02) | ✅ | `build/windows/DragonCheck.exe`, 109 MB |
| 2 | A-Taste in Menüs (F-01 bis F-03) | ✅ | geprüft mit simuliertem Tastendruck, auch in der EXE |
| 3 | Nennung der Macher (C-01, C-02) | ✅ | Startbildschirm und README |
| 4 | Belebte Drachenwiese (A-10 bis A-16) | ✅ | Dauerlauf über 10 Spielminuten ohne Fehler |

## 1. Windows-Build

- Exportvorlagen für Godot 4.7.2 (Windows x86_64) installieren, Prüfsumme kontrollieren.
- Export über das Preset „Windows Desktop": `tools/godot.sh --headless --export-release "Windows Desktop"`.
- In `Game._ready`: fertiges Spiel startet im Vollbild, F11 schaltet um, `--windowed` startet im Fenster.
- **Abnahme:** EXE startet, automatisches Rennen läuft durch, Startbildschirm und Splitscreen per Bildschirmfoto geprüft.

## 2. A-Taste in Menüs

- **Ursache:** Godot belegt die Aktion `ui_accept` nur mit Eingabe und Leertaste, nicht mit einer Controller-Taste.
- `Players._map_menu_buttons()` ergänzt die A-Taste für alle Controller (`device = -1`).
- Testhilfe `--press-a=<Sekunden>` simuliert den Tastendruck; `--menu=<Zeile>` wählt die Menüzeile vor.
- **Abnahme:** A startet das Rennen, beendet das Spiel und wählt „Nochmal fliegen" im Ergebnis.

## 3. Nennung der Macher

- Zeile „Produziert von Berenike und Papi" unter dem Titel im Hauptmenü, in der README und in der Projektbeschreibung.
- **Abnahme:** Bildschirmfoto des Startbildschirms.

## 4. Belebte Drachenwiese

- `DragonVisual`: Haltung wird aus Stehen/Laufen, Schlafen und Fliegen gemischt (`Frame`), dadurch weiche
  Übergänge beim Hinlegen, Abheben und Landen. Neue Regler: `air`, `walk`, `walk_phase`, `sleep`.
- `MeadowDragon`: Beschäftigungen als Schrittfolgen (laufen, drehen, fressen, schlafen, fliegen). Ist eine
  Folge abgearbeitet, wird eine neue gewählt. Stationen sind exklusiv belegt.
- `MeadowWorld`: Station „Stall", ebenerdiger Stallboden, Heunest unter dem Baum, Wegfindung mit
  Ausweichpunkten (`route`), freie Plätze (`random_spot`), Standhöhe (`ground_at`).
- `MeadowScene`: Übersichtskamera hält alle Drachen im Bild, Folgekamera für den gewählten Drachen.
- Testhilfen: `--meadow-log` (Protokoll), `--meadow-plan=<Beschäftigung>` (erzwingen), `--timescale`.
- **Abnahme:** Bildschirmfotos von Schlafen, Stall, Flug und Übersicht; Zeitraffer-Dauerlauf ohne Fehler.

## Änderungsprotokoll

| Datum | Änderung |
|-------|----------|
| 28.11.2026 | Windows-Build, A-Taste, Nennung der Macher umgesetzt |
| 29.11.2026 | Belebte Drachenwiese umgesetzt; Plan nachträglich dokumentiert |
