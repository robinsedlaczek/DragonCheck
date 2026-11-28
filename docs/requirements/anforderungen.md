# DragonCheck – Anforderungsdefinition (Version 1)

Stand: 28.11.2026 · Status: freigegeben für die Umsetzung (laut Auftrag ohne gesonderte Abnahme)

## 1. Vision

DragonCheck ist ein 3D-Drachen-Rennspiel. Die Spieler fliegen mit Drachen ein Wettflugrennen auf
fantasievollen Rennstrecken in der Luft – wie ein Autorennen, nur am Himmel. Gespielt wird mit
Controllern, alleine oder lokal zu zweit. Zwischen den Rennen halten sich die Drachen auf einer
Drachenwiese mit Stall auf.

## 2. Zielplattformen und Technik

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| P-01 | Das Spiel läuft auf Windows (10/11, 64 Bit). | Muss |
| P-02 | Das Spiel läuft – wenn machbar – auf der Meta Quest 3 als VR-Erlebnis im Einzelspielermodus. | Soll |
| P-03 | Das Spiel wird mit Controllern (Gamepads, z. B. Xbox-/PlayStation-Controller) gespielt. | Muss |
| P-04 | Zusätzlich gibt es eine Tastatursteuerung als Rückfallebene (Entwicklung, fehlender Controller). | Kann |
| P-05 | Die Entwicklungsplattform (Engine) wird so gewählt, dass Windows und Quest 3 aus einem Projekt bedient werden. | Muss |
| P-06 | Die Umsetzung ist ressourcenschonend: Welten, Drachen und Texturen werden nach Möglichkeit prozedural erzeugt. Klassische Assets sind zulässig, wenn es anders nicht geht. | Soll |

**Rangfolge bei Zielkonflikten** (vom Auftraggeber festgelegt): Lauffähigkeit auf den Zielplattformen,
der 2-Spieler-Modus auf Windows mit 2 Controllern und das Aussehen der Drachen sind wichtiger als die
prozedurale Erzeugung.

### Plattformentscheidung

Gewählt: **Godot Engine 4.7** (Open Source, MIT-Lizenz).

| Kriterium | Godot 4 | Unity 6 | Unreal Engine 5 |
|-----------|---------|---------|-----------------|
| Windows-Export | ja | ja | ja |
| Quest 3 (OpenXR, Standalone) | ja (Mobile-Renderer + OpenXR-Vendors-Plugin) | ja | ja, aber schwergewichtig |
| Lokaler Mehrspieler mit 2 Controllern | ja (Geräte-IDs, Splitscreen über SubViewports) | ja | ja |
| Prozedurale Meshes/Shader/Himmel | sehr gut, komplett per Code | gut | gut |
| Projekt komplett als Textdateien (Git, automatisierbar) | ja | teilweise | nein |
| Lizenz/Kosten | frei, keine Konten | Konto + Lizenzbedingungen | Konto + Umsatzbeteiligung |
| Projektgröße / Installationsaufwand | ca. 150 MB Engine | mehrere GB | > 50 GB |

Begründung: Godot deckt beide Zielplattformen aus einem Projekt ab, braucht keine Lizenz und kein
Konto, und das ganze Spiel (Szenen, Meshes, Shader) lässt sich per Code erzeugen. Dadurch bleibt das
Repository klein, und neue Drachen oder Strecken entstehen aus Daten statt aus großen Asset-Dateien.

## 3. Spielmodi

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| M-01 | Einzelspieler: ein Spieler fliegt ein Rennen mit einem Drachen. | Muss |
| M-02 | Zwei Spieler lokal: zwei Spieler fliegen gleichzeitig an einem Windows-PC mit zwei Controllern (geteilter Bildschirm). | Muss |
| M-03 | Im Einzelspieler fliegt der zweite Drache als computergesteuerter Gegner mit, damit es ein echtes Wettrennen ist. | Soll |
| M-04 | VR-Modus (Quest 3): Einzelspieler; der Spieler reitet auf dem Drachen. | Soll |
| M-05 | Online-Mehrspieler ist nicht Teil von Version 1. | – |

## 4. Drachen

Alle Drachen sind **Wyvern**: zwei Hinterbeine, die Flügel sind die Vorderbeine. Am Flügelgelenk
sitzen Krallen. Am Boden steht der Drache auf den Flügelkrallen und den Hinterbeinen.

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| D-01 | Es gibt zu Beginn zwei spielbare Drachen. | Muss |
| D-02 | **Drache 1 (rot):** rote Schuppen, ein Zacken (Stachelspitze) am Schwanzende, größere Flügel (mehr Spannweite), dafür etwas schlankere Flügel – aber nicht zu dünn. | Muss |
| D-03 | **Drache 2 (blau):** blaue Schuppen, braune Hörner wie ein Hirschgeweih, lange Flügel, etwas kräftiger/breiter – aber nicht zu dick. | Muss |
| D-04 | Beide Drachen haben Krallen an den Flügeln und an den Hinterbeinen. | Muss |
| D-05 | Die Drachen sind animiert: Flügelschlag, Schwanzbewegung, Neigen in Kurven, Stand- und Fresspose auf der Wiese. | Muss |
| D-06 | Jeder Spieler wählt seinen Drachen vor dem Rennen. | Muss |
| D-07 | Drachen sind datengetrieben definiert (Aussehen, Flugwerte, Charakterdaten), sodass später neue Drachen ohne Programmänderung ergänzt werden können. | Muss |
| D-08 | Das Datenmodell enthält bereits Felder für spätere Charaktere (Wesen, Lieblingsfutter, Bedürfnisse Hunger/Durst/Müdigkeit). Die Spielmechanik dazu folgt in einer späteren Version. | Soll |

## 5. Rennen und Flug

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| R-01 | Das Rennen findet in der Luft statt. Die Rennstrecke ist ein sichtbarer Kurs aus Toren/Ringen am Himmel. | Muss |
| R-02 | Ablauf wie beim Autorennen: Startaufstellung, Countdown, Runden, Zieldurchflug, Siegerehrung mit Zeiten. | Muss |
| R-03 | Eine Rennstrecke dauert etwa 1,5 Minuten Flugzeit (gesamtes Rennen). | Muss |
| R-04 | Steuerung: Lenken und Steigen/Sinken mit dem linken Stick, Gas geben und Bremsen mit den Triggern. | Muss |
| R-05 | Die Steuerung ist einsteigerfreundlich (automatischer Vorwärtsflug, kein Absturz, Hilfen beim Verlassen der Strecke). | Muss |
| R-06 | Wer die Strecke verlässt oder ein Tor auslässt, bekommt einen Hinweis und wird notfalls zum letzten Tor zurückgesetzt. | Soll |
| R-07 | Anzeige im Rennen (HUD): Runde, Platz, Zeit, Geschwindigkeit, Turbo-Anzeige. | Muss |
| R-08 | Bestzeiten je Strecke werden gespeichert. | Soll |
| R-09 | Pause-Menü (Weiter, Neustart, zurück zur Wiese). | Soll |

### 5.1 Leckerlis (Power-up)

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| L-01 | Auf der Strecke schweben Leckerlis für die Drachen in der Luft. | Muss |
| L-02 | Fliegt ein Drache durch ein Leckerli, fliegt er für kurze Zeit schneller (Turbo). | Muss |
| L-03 | Eingesammelte Leckerlis erscheinen nach kurzer Zeit wieder. | Soll |

### 5.2 Gegenwind (Hindernis)

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| W-01 | Auf der Strecke gibt es Gegenwind-Zonen als Hindernis. | Muss |
| W-02 | Gerät ein Drache in einen Gegenwind, wird er zurückgedrückt. | Muss |
| W-03 | Gegenwinde sind sichtbar und man kann ihnen ausweichen. | Muss |

## 6. Rennstrecken und Welten

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| S-01 | **Strecke 1 – Mittelalter:** fantasievolle mittelalterliche Welt (Burg, Türme, Dorf, Berge, schwebende Felsen, Banner, Fackeln). | Muss |
| S-02 | **Strecke 2 – Science-Fiction:** futuristische Welt (Hochhäuser mit Leuchtfenstern, Neon-Ringe, Planeten am Himmel, Energiebahnen). | Muss |
| S-03 | Auf beiden Strecken fliegt man mit denselben Drachen. | Muss |
| S-04 | Die Grafik ist 3D und möglichst fotorealistisch (physikalisch basierte Materialien, Schatten, Nebel, Himmel, Leuchteffekte). | Soll |
| S-05 | Welten, Himmel und Oberflächen werden prozedural erzeugt (Rauschfunktionen, Shader), um Speicherplatz zu sparen. | Soll |
| S-06 | Strecken sind datengetrieben (Streckenpunkte, Tore, Leckerlis, Winde), sodass weitere Strecken ergänzt werden können. | Soll |

## 7. Aufenthaltsort der Drachen (Drachenwiese)

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| A-01 | Es gibt einen Aufenthaltsort für die Drachen: eine Wiese mit Stall. Er ist der Hintergrund des Startbildschirms und der Ort zwischen den Rennen. | Soll |
| A-02 | Dort gibt es einen Futterplatz, eine Wasserstelle (Teich/Tränke) und einen Ruheplatz. | Soll |
| A-03 | Die Drachen stehen dort auf Flügelkrallen und Hinterbeinen, bewegen sich leicht und fressen/trinken gelegentlich. | Soll |
| A-04 | Der Ort ist so aufgebaut (Stationen als eigene Objekte), dass in späteren Versionen Füttern, Tränken und Ausruhen als Spielmechanik ergänzt werden können. | Soll |

## 8. Bedienung und Menüs

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| U-01 | Alle Menüs sind vollständig mit dem Controller bedienbar. | Muss |
| U-02 | Hauptmenü: Spielmodus (1 Spieler / 2 Spieler), Drachenwahl je Spieler, Streckenwahl, Start. | Muss |
| U-03 | Die Spielsprache ist Deutsch. | Muss |
| U-04 | Controller werden automatisch erkannt und den Spielern zugewiesen (Controller 1 = Spieler 1, Controller 2 = Spieler 2). | Muss |

## 9. Nichtfunktionale Anforderungen

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| N-01 | Flüssige Darstellung: Ziel 60 Bilder/s auf einem Windows-PC mit dedizierter Grafikkarte, auch im Splitscreen. | Soll |
| N-02 | VR: reduzierte Effekte (Mobile-Renderer), Ziel 72 Bilder/s auf der Quest 3. | Soll |
| N-03 | Erweiterbarkeit: neue Drachen, Strecken und Aufenthaltsbereiche lassen sich als Daten/Module ergänzen. | Muss |
| N-04 | Der Quellcode liegt in einem lokalen Git-Repository mit kleinteiligen Commits. | Muss |
| N-05 | Der Implementierungsfortschritt wird im Implementierungsplan phasenweise nachgeführt. | Muss |

## 10. Ausblick (nicht Teil von Version 1)

- Charaktere der Drachen (Wesen, Vorlieben, Entwicklung) und weitere Drachen.
- Weitere Bereiche: Stall von innen, Wiese als begehbarer Ort, Füttern, Tränken, Ausruhen.
- Weitere Strecken und Welten.
- Online-Mehrspieler, VR-Mehrspieler.

## 11. Annahmen

Diese Punkte waren im Auftrag offen und wurden für Version 1 so festgelegt:

1. „1,5 Minuten Fluglänge" gilt für das gesamte Rennen (3 Runden zu je etwa 30 Sekunden).
2. „Dünnere/dickere Flügel" wird als Flügeltiefe und Knochenstärke umgesetzt: der rote Drache hat
   schlanke, weit gespannte Flügel, der blaue breitere und kräftigere.
3. Im 2-Spieler-Modus wird der Bildschirm senkrecht geteilt (links Spieler 1, rechts Spieler 2).
4. Stick nach oben = Drache steigt. Die Umkehrung ist im Menü einstellbar.
5. Leckerlis sind je Welt passend gestaltet (Mittelalter: Bratenkeule, Science-Fiction: Energiefrucht).
6. In VR sitzt der Spieler auf dem Rücken des Drachen (Reiterperspektive).
