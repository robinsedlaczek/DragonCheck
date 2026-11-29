# DragonCheck – Konzept für Performance-Tests

Stand: 29.11.2026 · Status: **Eckpunkte abgestimmt (Abschnitt 8); der schlanke Messlauf ist gebaut, der Rest noch nicht**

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

**Zielrechner (am 29.11.2026 nachgesehen)**

| Teil | Wert |
|------|------|
| Prozessor | Intel Core i9-13980HX (24 Kerne) |
| Arbeitsspeicher | 64 GB |
| Grafik | NVIDIA RTX 4000 Ada (Laptop) **und** Intel UHD – zwei Grafikchips |
| Bildschirm | am 29.11.2026 aktiv: ein breiter Bildschirm mit 3840 × 1080 bei 60 Hz (vom Messlauf gemeldet) |

Zwei Dinge fallen dabei auf:

- **Die bisherigen Zahlen gelten nicht für das echte Spiel.** Die EXE startet im Vollbild, also in der
  Auflösung des Bildschirms. Die 104 bis 184 Bilder/s aus Version 1.2 stammen aus einem Fenster mit
  1600 × 900 – das sind deutlich weniger Bildpunkte.
- **Korrektur:** Zuerst stand hier „zwei Bildschirme mit 3840 × 2160 und 3840 × 2400". Das waren die
  Angaben der Grafiktreiber, nicht die tatsächlich eingestellte Auflösung. Der Messlauf meldet
  3840 × 1080 – rund halb so viele Bildpunkte wie 4K. Wird an einem anderen Bildschirm gespielt
  (z. B. einem 4K-Fernseher), muss dort neu gemessen werden.
- **Welcher Grafikchip zeichnet, wurde nie festgehalten.** Jeder Messlauf muss den Namen des Chips,
  die Auflösung und Netz- oder Akkubetrieb mitschreiben.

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

## 3. Ziele

Die Bildraten-Ziele sind abgestimmt (60 als Ziel, nie unter 30). Gemessen wird auf dem Zielrechner im
Vollbild in der echten Bildschirmauflösung, zusätzlich mit halb so großem 3D-Bild zum Vergleich.
Hält die volle Auflösung das Ziel nicht, darf das 3D-Bild intern kleiner gerechnet und hochskaliert werden.
Die „weiteren Grenzen" unten sind weiterhin Vorschläge.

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

- Vollbild in der Auflösung des Bildschirms und zum Vergleich mit halb so großem 3D-Bild; V-Sync aus, Bildratenbegrenzung aus,
  Fenster im Vordergrund, Netzbetrieb.
- Jeder Lauf schreibt mit: Name des Grafikchips, Auflösung, Netz- oder Akkubetrieb, Godot-Version, Commit.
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
| B | nach größeren Grafikänderungen und vor jedem EXE-Bau | etwa 15 Minuten | nein, nur warnen (entschieden) |
| C | vor einer neuen Version | etwa eine Stunde, unbeaufsichtigt | nein, Bericht |

## 7. Aufwand

| Teil | Aufwand |
|------|---------|
| Stufe A | klein – nutzt das vorhandene Testgerüst |
| Stufe B | mittel – Messrahmen im Spiel, Szenenliste, Bericht, Vergleich mit dem letzten Stand |
| Stufe C | klein, sobald B steht |
| Qualitätsstufen | mittel, nur falls nötig |

## 8. Entscheidungen und offene Punkte

Am 29.11.2026 abgestimmt:

| Frage | Entscheidung |
|-------|--------------|
| Zielrechner | Dieser Laptop an seinem Bildschirm (Daten siehe Abschnitt 1; gefragt war nach „4K" – tatsächlich aktiv sind 3840 × 1080). Kein zweiter, schwächerer Rechner. |
| Zielbildrate | 60 Bilder/s als Ziel, schlechtestes 1 % nicht unter 45 (zu zweit 40), nie unter 30. Reicht die volle Auflösung dafür nicht, darf das 3D-Bild intern kleiner gerechnet werden. |
| Strenge | Ein verfehltes Ziel im Messlauf mit Bild warnt nur; die EXE wird trotzdem gebaut. |
| Reihenfolge | Zuerst ein schlanker Messlauf mit Bild (siehe unten), danach Stufe A, dann der Rest von B und C. |

Noch nicht ausdrücklich entschieden – mein Vorschlag, solange niemand widerspricht:

- **Quest 3:** erst mitmessen, wenn der VR-Build steht.
- **Qualitätsstufen:** nicht vorsorglich einbauen, sondern erst, wenn eine Messung ein Problem zeigt.
- **Weitere Grenzen** (Ladezeit, Hänger, Speicher) aus Abschnitt 3: bleiben Vorschläge, bis erste
  Messwerte vorliegen.

### Erster Schritt: schlanker Messlauf

Er soll nur eine Frage beantworten: Gibt es im echten Spiel (Vollbild) überhaupt ein Problem?

- Szenen: jede der acht Strecken allein und zu zweit, dazu die Drachenwiese mit Menü.
- Auflösungen: volle Bildschirmauflösung und halb so großes 3D-Bild, V-Sync aus.
- Je Szene 5 Sekunden Aufwärmen, 30 Sekunden messen, Computerpilot mit festem Zufallsstartwert.
- Messwerte: Durchschnitt, schlechtestes 1 %, längster Hänger, Ladezeit; dazu Grafikchip, Auflösung,
  Netz- oder Akkubetrieb.
- Ergebnis: eine Tabelle mit Ampel je Szene. Noch kein Vergleich mit früheren Ständen, keine
  Dauerläufe.
- Ein Lauf zählt nur, wenn das Fenster im Vordergrund war und der Bildschirm nicht gesperrt.

**Status: gebaut (29.11.2026).** Start mit `run-benchmark.bat` oder `tools/run-benchmark.sh`; die Berichte
landen in [`docs/tests/messungen/`](messungen/). Ein Probelauf auf einer Strecke (6 Sekunden je Szene)
lief durch: Burg Drachenfels allein 149, zu zweit 120 Bilder/s bei 3840 × 1080. Der vollständige Lauf
über alle Szenen steht noch aus.

Zusätzlich zur Planung eingebaut:

- Esc bricht ab und schreibt den Bericht mit den bis dahin gemessenen Szenen.
- `--bench-quick` misst 10 statt 30 Sekunden je Szene (etwa 10 statt 25 Minuten).
- Der Messlauf läuft auch mit der fertigen EXE: `DragonCheck.exe -- --bench` (Berichte dann im Ordner
  `messungen` neben der EXE).
