# DragonCheck – Konzept für Performance-Tests

Stand: 29.11.2026 · Status: **Entwurf zur Diskussion – nichts davon ist umgesetzt**

## 1. Ausgangslage

**Wird die Performance heute automatisch abgesichert? Nein.**

- Die Anforderungen nennen Ziele: N-01 „60 Bilder/s auf einem Windows-PC mit dedizierter Grafikkarte,
  auch im geteilten Bildschirm" und N-02 „72 Bilder/s auf der Quest 3". Kein Test prüft sie.
- Die 122 automatischen Tests laufen ohne Bild. Sie prüfen Logik, nicht Geschwindigkeit.
- Die Bildrate wurde bisher nur nebenbei gemessen: Jedes Bildschirmfoto (`--shot`) schreibt die
  aktuelle Bildrate in die Ausgabe. In Version 1.2 waren das 104 bis 184 Bilder/s (1600 × 900, ohne
  V-Sync, auf diesem Rechner).

**Was heute beobachtet wurde**

| Beobachtung | Einordnung |
|-------------|------------|
| 3 bis 4 Bilder/s in mehreren Läufen | Trat gleichzeitig auch mit der alten Version 1.2 auf (Gegenprobe). Die Ursache lag also außerhalb des Spiels – vermutlich gesperrter Bildschirm oder verdecktes Fenster. |
| Später genau 30,0 Bilder/s, auf jeder Strecke und auf der Wiese | Ein so glatter Wert deutet auf eine Begrenzung hin (V-Sync an einer 30-Hz-Ausgabe, Fernsitzung, Energiesparmodus), nicht auf die Leistung des Spiels. |

Daraus folgt: **Eine einzelne Zahl aus einem Nebenbei-Lauf sagt nichts.** Ob wir ein Performance-Problem
bekommen, lässt sich heute weder bestätigen noch ausschließen. Messungen brauchen feste Bedingungen.

## 2. Wo die Performance kippen kann

| Risiko | Wo | Warum |
|--------|-----|-------|
| Sehr viele Grashalme | Drachenwiese | 110.000 Halme mit Wind-Shader |
| Geteilter Bildschirm | Rennen zu zweit | Die ganze Welt wird zweimal gezeichnet. |
| Schatten und Nebel | alle Welten | vier Schattenstufen mit 4096 Pixeln, volumetrischer Nebel im Einzelspiel |
| Leuchteffekte übereinander | Ring-Hervorhebung, Gegenwind, Feuerwerk | durchscheinende Flächen kosten bei großem Bildanteil viel |
| Viele bewegte Objekte | Taubenstadt (über 1500 Tauben), Neonstadt (Verkehr) | laufen im Shader, kosten aber Eckpunkte |
| Große Flächen | Todesstern (Gitter mit rund 10.000 Zellen, 2600 Aufbauten) | viele Dreiecke im Bild |
| Rechenzeit der Spiellogik | Flugphysik, Computergegner, Wiesenleben | GDScript; heute klein, wächst mit jeder Funktion |
| Ladezeit | jeder Rennstart | Alle Welten werden beim Start im Skript erzeugt (heute etwa 1 bis 3 Sekunden je Strecke). |
| Speicher | Wechsel Wiese ↔ Rennen | nicht freigegebene Objekte würden sich über einen Spielabend ansammeln |
| Quest 3 | VR | strengste Plattform: 72 Bilder/s, zwei Augen, Handy-Grafikchip |

## 3. Ziele (Vorschlag)

Die Zahlen sind eine Diskussionsgrundlage. Gemessen wird in 1920 × 1080 auf einem festgelegten Zielrechner.

| Situation | Durchschnitt | Schlechtestes 1 % der Bilder | Nie unter |
|-----------|-------------:|-----------------------------:|----------:|
| Rennen allein, jede Strecke | 60 Bilder/s | 45 | 30 |
| Rennen zu zweit (geteilter Bildschirm) | 60 Bilder/s | 40 | 30 |
| Drachenwiese mit Menü | 60 Bilder/s | 45 | 30 |
| Quest 3 (später) | 72 Bilder/s | 72 | 60 |

| Weitere Grenzen | Vorschlag |
|-----------------|-----------|
| Start der EXE bis zum Menü | höchstens 6 Sekunden |
| Rennstart (Welt bauen) | höchstens 5 Sekunden je Strecke |
| Längster einzelner Hänger im Rennen | höchstens 50 Millisekunden |
| Arbeitsspeicher | höchstens 1,5 GB |
| Speicherzuwachs nach 20 Szenenwechseln | praktisch null |

## 4. Die drei Stufen

### Stufe A – Lastgrenzen ohne Bild (in der normalen Testsuite)

Läuft bei jedem `tools/run-tests.sh`, auf jedem Rechner, auch ohne Grafikkarte. Misst keine Bildrate,
sondern die Ursachen, die sie später drücken.

| Prüfung | Beispiel für eine Grenze |
|---------|--------------------------|
| Dreiecke je Welt | Jede Welt bleibt unter einem Budget; ein versehentlich verzehnfachtes Gras fällt sofort auf. |
| Anzahl einzelner Zeichenobjekte je Welt | höchstens einige hundert; Massenobjekte müssen als MultiMesh gebaut sein |
| Anzahl Lichter mit Schatten | höchstens eine Handvoll je Welt |
| Rechenzeit je Simulationsschritt | Flugphysik und Computergegner je Drache, Wiesenleben je Schritt – mit großzügiger Grenze |
| Aufbauzeit jeder Welt | unter dem Ladezeit-Ziel |
| Speicherlecks | zehnmal Wiese → Rennen → Wiese; die Zahl der Objekte bleibt gleich |

Rechenzeiten schwanken je Rechner. Deshalb sind die Grenzen großzügig (Faktor 3 bis 5 über dem
heutigen Wert) und fangen nur grobe Ausreißer.

### Stufe B – Messläufe mit Bild (eigener Befehl `tools/run-benchmark.sh`)

Die eigentliche Bildraten-Messung. Läuft auf dem Zielrechner, mit Fenster im Vordergrund.

**Feste Bedingungen**

- Auflösung 1920 × 1080, V-Sync aus, Bildratenbegrenzung aus, Fenster im Vordergrund.
- Jede Szene wird vom Computerpiloten mit festem Zufallsstartwert geflogen – immer derselbe Flug.
- 5 Sekunden Aufwärmen, dann 30 Sekunden messen; jede Szene dreimal, gewertet wird der mittlere Lauf.
- Ein Lauf wird verworfen, wenn das Fenster verdeckt war oder die Bildrate auffällig genau auf 30 oder
  60 liegt (Zeichen für eine Begrenzung von außen – genau der Fall von heute).

**Szenen**

| Szene | Varianten |
|-------|-----------|
| alle acht Strecken | allein · zu zweit im geteilten Bildschirm |
| Drachenwiese | mit Menü · Ungeheuer kämpft · beide Drachen fliegen |
| Glücksrad und Ergebnis | je einmal |
| schlimmster Fall | zu zweit, beide im Turbo, Ring-Hervorhebung und Gegenwind im Bild |

**Messwerte je Szene**

- Zeit jedes einzelnen Bildes; daraus Durchschnitt, Median, schlechtestes 1 % und 5 %, längster Hänger,
  Anzahl der Bilder über 33 Millisekunden
- Zeichenaufrufe, Dreiecke im Bild, Grafikspeicher, Arbeitsspeicher, Rechenzeit der Skripte
- Ladezeit der Szene

**Auswertung**

- Ergebnis als Datei (JSON) und als lesbarer Bericht mit Ampel je Szene: Ziel erreicht · knapp · verfehlt.
- Vergleich mit dem letzten gespeicherten Stand **desselben Rechners**: Wird eine Szene mehr als 10 %
  langsamer, meldet der Lauf einen Rückschritt – auch wenn das Ziel noch erreicht ist.
- Der Bericht liegt im Repository, damit man den Verlauf über die Versionen sieht.

### Stufe C – Dauer- und Belastungsläufe (vor einer neuen EXE)

| Lauf | Zweck |
|------|-------|
| 30 Minuten Drachenwiese, danach 20 Rennen hintereinander | Speicher und Bildrate bleiben über einen Spielabend stabil |
| Auflösungsreihe 720p · 1080p · 1440p · 4K | zeigt, ob die Grafikkarte oder der Prozessor die Grenze setzt |
| schwächerer Rechner (z. B. Laptop ohne eigene Grafikkarte) | zeigt, ob Qualitätsstufen nötig sind |

## 5. Wenn ein Ziel verfehlt wird

Mögliche Folgen – jede wäre eine eigene Anforderung:

- **Qualitätsstufen** in den Einstellungen (Niedrig · Mittel · Hoch): Grasmenge, Schattenauflösung, Nebel,
  Kantenglättung, Sichtweite.
- Automatische Wahl der Stufe nach einem kurzen Messlauf beim ersten Start.
- Gezieltes Nacharbeiten der teuersten Szene; der Bericht aus Stufe B zeigt, welche das ist.
- Eine einblendbare Bildratenanzeige im Spiel (z. B. Taste F3) für das Probespiel.

## 6. Einbindung in den Ablauf

| Stufe | Wann | Dauer | Bricht den Lauf ab? |
|-------|------|-------|---------------------|
| A | bei jedem Testlauf | wenige Sekunden zusätzlich | ja, wie jeder andere Test |
| B | nach größeren Grafikänderungen und vor jedem EXE-Bau | etwa 15 Minuten | Vorschlag: nur warnen |
| C | vor einer neuen Version | etwa eine Stunde, unbeaufsichtigt | nein, Bericht |

## 7. Aufwand

| Teil | Aufwand |
|------|---------|
| Stufe A | klein – nutzt das vorhandene Testgerüst |
| Stufe B | mittel – Messrahmen im Spiel, Szenenliste, Bericht, Vergleich mit dem letzten Stand |
| Stufe C | klein, sobald B steht |
| Qualitätsstufen | mittel, nur falls nötig |

## 8. Offene Fragen an euch

1. **Zielrechner:** Auf welchem Rechner soll das Spiel flüssig laufen (Grafikkarte, Bildschirm mit wie viel
   Hertz)? Gibt es einen zweiten, schwächeren Rechner, der auch reichen soll?
2. **Zielbildrate:** Bleibt es bei 60 Bildern/s aus Anforderung N-01, oder genügen 30 als Untergrenze?
3. **Strenge:** Soll ein verfehltes Ziel in Stufe B den Bau der EXE verhindern oder nur warnen?
4. **Quest 3:** Soll die Quest schon jetzt mitgemessen werden, oder erst, wenn der VR-Build steht?
5. **Qualitätsstufen:** Vorsorglich einbauen oder erst, wenn eine Messung ein Problem zeigt?
6. **Reihenfolge:** Erst Stufe A (schnell, läuft immer) und dann B, oder gleich B, weil nur B echte
   Bildraten liefert?
