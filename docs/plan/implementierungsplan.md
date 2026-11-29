# DragonCheck – Implementierungsplan (Version 1)

Grundlage: [Anforderungsdefinition](../requirements/anforderungen.md)

Spätere Versionen: [Plan 1.1](implementierungsplan-v1.1.md) · [Plan 1.2](implementierungsplan-v1.2.md)

## Fortschritt

Legende: ⬜ offen · 🔄 in Arbeit · ✅ fertig · ⚠️ fertig mit Einschränkung

| Phase | Inhalt | Status | Bemerkung |
|-------|--------|--------|-----------|
| 0 | Engine, Repository, Anforderungen, Plan | ✅ | Godot 4.7.2 per winget installiert |
| 1 | Projektgerüst, Eingabe, Spielzustand | ✅ | Xbox-Controller wird erkannt; Tastatur als Rückfall |
| 2 | Prozedurale Drachen (rot, blau) | ✅ | Glut und Azur, per Bildschirmfoto geprüft |
| 3 | Flugmodell und Kameras | ✅ | Verfolgerkamera, Sichtfeld weitet sich beim Turbo |
| 4 | Strecke, Tore, Rundenlogik | ✅ | automatischer Testlauf über 3 Runden bestanden |
| 5 | Leckerlis und Gegenwind | ✅ | Turbo 2,4 s; Wind schiebt mit bis zu 62 m/s zurück |
| 6 | Welt 1: Mittelalter | ✅ | 1645 m je Runde, Rennen ca. 1:25–1:35 |
| 7 | Welt 2: Science-Fiction | ✅ | 1712 m je Runde, Rennen ca. 1:30–1:40 |
| 8 | Drachenwiese mit Stall (Startbildschirm) | ✅ | Stationen Futter / Tränke / Ruheplatz / Stall; Drachen bewegen sich selbstständig |
| 9 | Menüs, HUD, Splitscreen, Rennablauf | ✅ | Pause, Ergebnis, Bestzeiten |
| 10 | Computergegner | ✅ | weicht Winden aus, holt Leckerlis, Gummiband |
| 11 | Ton (prozedural) | ⚠️ | erzeugt und fehlerfrei geladen, aber noch nicht nach Gehör abgestimmt |
| 12 | VR-Modus und Export (Windows, Quest 3) | ⚠️ | Windows-EXE gebaut und gestartet (Rennen, Menü, Splitscreen geprüft). VR-Code und Quest-Preset fertig, aber ohne Headset und Android-SDK nicht getestet |
| 13 | Test, Feinschliff, Dokumentation | ⚠️ | automatische Tests und README fertig; Probespiel mit Controller durch Menschen steht aus |

### Gemessen (Windows, RTX 4000 Ada, 1600×900, VSync aus)

| Szene | Bilder/s |
|-------|----------|
| Drachenwiese | 104 |
| Mittelalter, 1 Spieler | 113 |
| Science-Fiction, 1 Spieler | 184 |
| Science-Fiction, 2 Spieler (geteilter Bildschirm) | 184 |

### Offene Punkte

- **Probespiel:** Steuerungsgefühl (Wendigkeit, Tempo, Stärke des Gegenwinds) mit echten Spielern abstimmen.
- **VR:** am Headset testen (Sitzposition, Lesbarkeit der Anzeigetafel, Bildrate). Quest-Build braucht Android-SDK, JDK und das OpenXR-Vendors-Plugin.
- **Kollisionen:** Gelände, Burg, Felsinseln und Hochhäuser sind Hindernisse; Tore, Bäume und Dorfhäuser noch nicht.
- **Bewegung der Drachen:** Flügel und Beine sind starre Teile ohne Knie und Ellbogen; Laufen und Hinlegen wirken dadurch etwas steif. Ein Skelett mit mehr Gelenken würde natürlicher aussehen.

## 1. Architektur

### 1.1 Technische Basis

- **Engine:** Godot 4.7.2, Sprache GDScript.
- **Renderer:** Forward+ auf Windows (Schatten, SSAO, volumetrischer Nebel, Glow, ACES-Tonemapping),
  Mobile-Renderer auf Android/Quest 3 (Effekte reduziert). Umschaltung über Plattform-Overrides in
  `project.godot`.
- **Prozedural:** Alle Meshes entstehen zur Laufzeit per Code (`SurfaceTool`/`ArrayMesh`), alle
  Oberflächen über Shader mit Rauschfunktionen. Es gibt keine Textur- oder Modell-Dateien.
- **Szenen:** Es gibt nur eine Startszene (`main.tscn`). Alles Weitere bauen Skripte auf.

### 1.2 Verzeichnisstruktur

```
docs/requirements/      Anforderungen
docs/plan/              dieser Plan
game/                   Godot-Projekt
  project.godot
  main.tscn             Startszene (nur Wurzelknoten + Skript)
  data/dragons/*.tres   Drachen-Definitionen (ein Drache = eine Datei)
  shaders/              Himmel, Gelände, Schuppen, Flügelhaut, Wasser, Gras, Stadt, Wind, ...
  scripts/
    core/               Autoloads: Game (Zustand), Players (Eingabe), Sfx (Ton), Save
    util/               MeshKit (Mesh-Bausteine), Mat (Materialien), SkyKit (Himmel/Umgebung)
    dragons/            DragonDefinition, DragonCharacter, DragonBuilder, DragonVisual
    race/               TrackDefinition, TrackPath, Gate, Treat, WindZone, Racer, AIPilot, RaceScene
    worlds/             WorldBase, MedievalWorld, SciFiWorld, MeadowWorld
    ui/                 MainMenu, Hud, PauseMenu, Results
    vr/                 VrRig
tools/                  Startskripte (Editor, Spiel, VR, Screenshots)
```

### 1.3 Zentrale Bausteine

| Baustein | Aufgabe |
|----------|---------|
| `Game` (Autoload) | Spielzustand: Modus, Spieler-Slots (Drache, Eingabegerät), gewählte Strecke, Szenenwechsel Wiese ↔ Rennen, Einstellungen |
| `Players` (Autoload) | Eingabe je Spieler direkt vom zugewiesenen Gerät (Controller-ID oder Tastaturbelegung); Controller-Erkennung |
| `Save` (Autoload) | Bestzeiten und Einstellungen in `user://dragoncheck.json`; vorbereitet für Drachenzustände |
| `DragonDefinition` (Resource) | Daten eines Drachen: Farben, Flügelmaße, Hörner-Typ, Schwanz-Typ, Flugwerte, `DragonCharacter` |
| `DragonCharacter` (Resource) | Platzhalter für später: Wesen, Lieblingsfutter, Bedürfnisse |
| `DragonBuilder` | erzeugt aus einer Definition das Drachenmodell (Körper, Kopf, Hörner/Geweih, Flügel mit Krallen, Beine, Schwanzspitze) |
| `DragonVisual` | Knoten des Modells + Animation (Flug, Stand, Fressen) |
| `TrackDefinition` | Daten einer Strecke: Kontrollpunkte, Runden, Tore, Leckerlis, Windzonen, Welt |
| `TrackPath` | geschlossener Spline; Abfragen: Position/Richtung an Streckenmeter, nächster Streckenmeter |
| `Racer` | ein Drache im Rennen: Flugphysik, Turbo, Wind, Fortschritt, Runden |
| `RaceScene` | baut Welt + Strecke, Countdown, Platzierung, Ziel, Ergebnis |
| `WorldBase` | gemeinsame Welt-Schnittstelle: Geländehöhe, Himmel, Umgebung, Tor-/Leckerli-Stil |

### 1.4 Erweiterbarkeit (für Version 2)

- **Neuer Drache:** neue `.tres`-Datei in `data/dragons/`. Die Registry liest das Verzeichnis ein.
  Aussehen ergibt sich aus Parametern; neue Körperteile kommen als Variante in den `DragonBuilder`
  (z. B. weiterer Hörner-Typ).
- **Charaktere:** `DragonCharacter` hängt bereits an jeder Definition; `Save` hat einen Bereich je
  Drache für Zustände (Hunger, Durst, Müdigkeit, Zuneigung).
- **Aufenthaltsorte:** Die Wiese besteht aus `Station`-Knoten (Futter, Wasser, Ruhe) mit Typ und
  Standpunkt. Drachen wählen Stationen über dieselbe Schnittstelle, die später der Spieler bedient.
- **Neue Strecke:** neue `TrackDefinition` + Welt-Skript, Eintrag in der Streckenliste.

## 2. Phasen im Detail

### Phase 1 – Projektgerüst, Eingabe, Spielzustand
- `project.godot`: Name, Startszene, Autoloads, Renderer + Plattform-Overrides, Fenster 1920×1080.
- `Players`: Geräteerkennung (`Input.joy_connection_changed`), Zuweisung, Achsen mit Totzone,
  Tastatur-Rückfall (Spieler 1: WASD + Leertaste/Umschalt, Spieler 2: Pfeiltasten + Strg/Umschalt rechts).
- `Game`: Modi, Slots, Szenenwechsel, Kommandozeilen-Optionen für automatische Tests
  (`--race=medieval`, `--shot`, `--players=2`).
- `Save`: JSON laden/speichern.
- **Abnahme:** Projekt startet fehlerfrei, Controller werden erkannt und im Log gemeldet.

### Phase 2 – Prozedurale Drachen
- `MeshKit`: Röhre entlang einer Kurve mit elliptischen Querschnitten (Loft), Kegel/Kralle, Kugel,
  Flügelhaut-Fläche, Quader, alles mit Normalen und UVs.
- Körper: Loft von der Schwanzspitze über Rumpf und Hals; Kopf mit Schnauze, Kiefer, Augen, Nüstern.
- Rückenzacken entlang der Wirbelsäule.
- Flügel als Gelenkkette: Schulter → Oberarm → Handgelenk mit **Krallen** → Finger mit Flughaut.
  Zwei Gelenke je Flügel (Schulter, Handgelenk) für Flügelschlag und Standpose.
- Hinterbeine mit Krallenfüßen, anziehbar im Flug.
- Varianten: Schwanzspitze `SPIKE` (roter Drache), Hörner `ANTLERS` (blauer Drache, braun),
  Hörner `CURVED`.
- Shader `dragon_skin`: prozedurale Schuppen (Zellrauschen), heller Bauch, Glanz;
  Shader `wing_membrane`: Adern, Durchleuchten gegen das Licht.
- Definitionen: `ember.tres` (rot: Spannweite groß, Flügel schlank), `azur.tres` (blau: Flügel lang
  und kräftig, Geweih braun).
- **Abnahme:** Screenshots beider Drachen im Flug und im Stand; Merkmale laut D-02 bis D-04 erkennbar.

### Phase 3 – Flugmodell und Kameras
- Arcade-Flug: dauerhafter Vorwärtsflug, Gieren/Nicken über Stick, automatisches Rollen in Kurven,
  Gas/Bremse, Geschwindigkeitsgrenzen je Drache, sanfte Begrenzung nach unten (Gelände) und oben.
- Verfolgerkamera mit Federung, Sichtfeld weitet sich bei Turbo.
- **Abnahme:** Drache lässt sich mit Controller und Tastatur frei fliegen.

### Phase 4 – Strecke, Tore, Rundenlogik
- `TrackPath` aus Kontrollpunkten (geschlossener Catmull-Rom-Spline, vorab abgetastet).
- Tore entlang der Strecke, Stil kommt aus der Welt. Nächstes Tor wird hervorgehoben.
- Fortschritt je Drache über Streckenmeter; Tor zählt, wenn es im Korridor durchflogen wird.
- Streckenverlassen: Hinweis, nach 4 s Rücksetzen zum letzten Tor.
- Runden, Zielerkennung, Platzierung.
- **Abnahme:** Ein Rennen über 3 Runden wird korrekt gezählt und beendet.

### Phase 5 – Leckerlis und Gegenwind
- `Treat`: schwebend, drehend, leuchtend; Einsammeln → Turbo 3 s; erscheint nach 6 s wieder.
- `WindZone`: sichtbarer Windschlauch (Shader mit laufenden Streifen + Partikel); im Inneren wird der
  Drache gegen die Flugrichtung geschoben; seitlich versetzt platziert, damit Ausweichen möglich ist.
- **Abnahme:** Turbo und Zurückdrücken sind spürbar und im HUD sichtbar.

### Phase 6 – Welt 1: Mittelalter
- Gelände aus Rauschen (Hügel, Berge, Tal mit See), Shader mit Gras/Fels/Schnee nach Höhe und Neigung.
- Burg auf dem Hügel (Türme, Mauern, Zinnen, Fahnen), Dorf, Windmühle, Wald (MultiMesh),
  schwebende Felsinseln, Wasser-Shader, Wolkenhimmel zur goldenen Stunde.
- Tore: Steinringe mit Bannern und Fackeln. Leckerli: Bratenkeule.
- Strecke: ca. 1,35 km Rundkurs um Burg, durch das Tal und zwischen den Felsinseln; 3 Runden.

### Phase 7 – Welt 2: Science-Fiction
- Nachtstadt: Hochhäuser mit Leuchtfenster-Shader (MultiMesh), Leuchtboden mit Linienraster,
  Schwebeplattformen, Energiebahnen, Planeten/Sterne/Nebel im Himmels-Shader.
- Tore: Neon-Ringe. Leckerli: Energiefrucht.
- Strecke: ca. 1,4 km Rundkurs durch Häuserschluchten und um den Zentralturm; 3 Runden.

### Phase 8 – Drachenwiese mit Stall
- Wiese mit Gras (MultiMesh + Wind-Shader), Blumen, Bäume, Zaun, Stall (Holz, Giebeldach, Heu),
  Teich, Futtertrog, Ruheplatz – jeweils als `Station`.
- Drachen stehen auf Flügelkrallen und Hinterbeinen, atmen, schauen sich um, fressen/trinken.
- Dient als Hintergrund für Hauptmenü und Ergebnis.

### Phase 9 – Menüs, HUD, Splitscreen, Rennablauf
- Hauptmenü (Controller-bedienbar): Modus, Drachenwahl je Spieler, Strecke, Optionen, Start.
- Splitscreen: je Spieler ein `SubViewport` mit eigener Kamera auf dieselbe 3D-Welt.
- HUD je Spieler: Runde, Platz, Zeit, Tempo, Turbo-Balken, Hinweise, Countdown.
- Pause-Menü, Ergebnisbildschirm mit Bestzeit.

### Phase 10 – Computergegner
- Folgt dem Spline mit Vorausschau, weicht Windzonen aus, steuert Leckerlis an, leichtes Gummiband.

### Phase 11 – Ton
- Prozedural erzeugte Klänge (keine Audiodateien): Fahrtwind, Flügelschlag, Leckerli, Turbo,
  Countdown, Zielfanfare.

### Phase 12 – VR und Export
- `VrRig`: OpenXR-Start, `XROrigin3D` auf dem Drachenrücken, 3D-HUD.
- Start auf Windows mit `--xr-mode on` (Quest 3 über Link/Air Link) – Startskript in `tools/`.
- `export_presets.cfg` für Windows und Android/Quest 3; Anleitung für den Quest-Build.

### Phase 13 – Test, Feinschliff, Dokumentation
- Automatische Testläufe mit Screenshots (Wiese, beide Strecken, Splitscreen).
- Leistungsprüfung, Fehlerbehebung, README mit Start- und Bedienungsanleitung.

## 3. Risiken

| Risiko | Gegenmaßnahme |
|--------|---------------|
| Quest-3-Build braucht Android-SDK, JDK und Export-Vorlagen | Projekt und Preset werden vorbereitet; der Build selbst wird dokumentiert. VR wird über OpenXR auf Windows (Link) lauffähig gemacht. |
| Prozedurale Drachen wirken zu kantig | Hohe Auflösung der Lofts, glatte Normalen, Schuppen-Shader; bei Bedarf später Austausch durch modellierte Assets ohne Änderung der Spiellogik (`DragonVisual` kapselt das Modell). |
| Leistung im Splitscreen | Effekte je Modus abgestuft (Nebel/SSAO im Splitscreen reduziert). |
| Fotorealismus ohne Texturen begrenzt | Schwerpunkt auf Licht, Himmel, Nebel, Materialien; Texturen können später ergänzt werden. |

## 4. Änderungsprotokoll

| Datum | Änderung |
|-------|----------|
| 28.11.2026 | Plan erstellt, Phase 0 abgeschlossen |
| 28.11.2026 | Phasen 1–10 umgesetzt und automatisch getestet; Phasen 11–13 mit Einschränkungen (siehe Fortschritt) |
| 28.11.2026 | Windows-EXE exportiert (`build/windows/DragonCheck.exe`), startet im Vollbild, F11 schaltet um |
| 28.11.2026 | Fehler behoben: A-Taste des Controllers bestätigte in Menüs nicht (Godot belegt `ui_accept` nur mit Tastatur). A ist jetzt für alle Controller belegt; Test über `--press-a` |
| 29.11.2026 | Drachenwiese belebt: Drachen fressen, trinken, laufen, fliegen, schlafen unter dem Baum und gehen in den Stall (`MeadowDragon`). Animation um Laufen, Schlafen, Abheben und Landen erweitert. Dauerlauf über 10 Spielminuten ohne Fehler |
| 28.11.2026 | Abweichung vom Plan: Streckenlänge auf ca. 1,65 km erhöht und Leckerlis reduziert, damit ein Rennen etwa 1,5 Minuten dauert |
