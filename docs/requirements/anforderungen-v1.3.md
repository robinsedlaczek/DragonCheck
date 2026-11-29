# DragonCheck – Anforderungen Version 1.3

Stand: 29.11.2026 · Status: umgesetzt (Einschränkungen siehe Implementierungsplan); Nachtrag Abschnitt 7 umgesetzt, vollständiger Messlauf steht aus

Grundlage: [Version 1](anforderungen.md), [Version 1.1](anforderungen-v1.1.md) und [Version 1.2](anforderungen-v1.2.md).
Umsetzung: [Implementierungsplan Version 1.3](../plan/implementierungsplan-v1.3.md).
Tests: [Testabdeckung](../tests/testabdeckung.md).

## 1. Drachenwiese

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| A-30 | Die Drachenwiese liegt in einem Dorf. Im Dorf steht eine Kirche. | Muss |
| A-31 | Der See auf der Drachenwiese ist deutlich größer als bisher. | Muss |
| A-32 | Die Fische bleiben; die Drachen jagen sie weiterhin. | Muss |
| A-33 | Im See lebt ein Ungeheuer – nicht zu groß und nicht zu klein. | Muss |
| A-34 | Das Ungeheuer schnappt manchmal nach den Drachen, trifft sie aber nie. | Muss |
| A-35 | Manchmal kämpfen Drache und Ungeheuer ein bisschen miteinander. | Muss |
| A-36 | Der Schriftzug „Drachenstall" ist altertümlich und etwas rostig, passend zu Drachen. | Muss |

## 2. Drachen

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| K-10 | Jeder Drache trägt einen Sattel, der zu seiner Drachenart passt. | Muss |
| K-11 | Die Sättel sind nicht bunt, sondern aus Leder (Lederfarben). | Muss |
| K-12 | Jeder Drache trägt Zaumzeug: unauffällig und ebenfalls aus Leder. | Muss |

## 3. Rennen

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| R-10 | Leckerlis (Power-Ups) verschwinden praktisch nicht mehr: Ein eingesammeltes Leckerli erscheint nach 42 Millisekunden wieder, sodass auch der nachfolgende Drache es bekommt. | Muss |
| R-11 | Der nächste Ring, durch den ein Spieler fliegen muss, ist hervorgehoben (erleuchtet oder umrandet). | Muss |
| R-12 | Die Hervorhebung passt zur Szenerie der jeweiligen Strecke. | Muss |
| R-13 | Im Spiel zu zweit sieht jeder Spieler seinen eigenen nächsten Ring hervorgehoben. | Soll |

## 4. Schwierigkeitsgrade

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| G-10 | Es gibt einen dritten Schwierigkeitsgrad **Schwer**. | Muss |
| G-11 | „Schwer" enthält alle Regeln der anderen Grade (Abprallen am Rahmen, Ring-Pflicht mit 100 m Strafe). | Muss |
| G-12 | Zusätzlich sind die Ringe abwechselnd kleiner und größer. | Muss |
| G-13 | Die Regeln gelten auch für den Computergegner. | Soll |

## 5. Neue Strecken

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| S-20 | Strecke **Todesstern** (Star Wars): Man fliegt mit den Drachen über den Todesstern. | Muss |
| S-21 | Man überfliegt den Graben, der um den Todesstern läuft. | Muss |
| S-22 | Die Ventilationsöffnung ist zu sehen; man fliegt hinein oder darüber hinweg. | Muss |
| S-23 | Der Todesstern wirkt groß und düster. | Muss |
| S-24 | Strecke **Taubenstadt**: eine Großstadt, in der sehr viele Tauben durch die Luft fliegen. | Muss |
| S-25 | In der Mitte der Stadt liegen ein großer Markt und ein großer Springbrunnen; die Strecke führt darüber. | Muss |

## 6. Tests und Dokumentation

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| T-01 | Es gibt automatische Tests, die das Spiel so flächendeckend wie möglich prüfen. | Muss |
| T-02 | Die Tests laufen ohne Menschen, ohne Bild und ohne den Spielstand des Benutzers zu verändern. | Muss |
| T-03 | Jede neue Funktion bekommt eigene Tests; gefundene Fehler werden später als Tests ergänzt. | Muss |
| T-04 | Eine Übersicht zeigt, welche Anforderung von welchem Test geprüft wird und was sich nicht automatisch prüfen lässt. | Soll |
| D-20 | Anforderungen, Pläne und README sind aktuell; es wird häufig committet. | Muss |

## 7. Nachtrag: Messlauf für die Bildrate

Grundlage: [Konzept für Performance-Tests](../tests/performance-konzept.md), Abschnitt 8 („schlanker Messlauf").

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| P-01 | Ein Befehl misst die Bildrate mit Bild: jede Strecke allein und zu zweit (geteilter Bildschirm) und die Drachenwiese mit Menü. | Muss |
| P-02 | Gemessen wird im Vollbild in voller Auflösung und zusätzlich mit halb so großem 3D-Bild (halbe Breite und halbe Höhe). | Muss |
| P-03 | Je Szene: Aufwärmen, dann feste Messdauer; der Computerpilot fliegt, V-Sync ist aus. | Muss |
| P-04 | Messwerte je Szene: Durchschnitt, schlechtestes 1 % der Bilder, längstes Einzelbild, Ladezeit. | Muss |
| P-05 | Der Lauf hält fest: Grafikchip, Auflösung, Bildschirm-Hertz, Netz- oder Akkubetrieb, Engine-Version, Commit. | Muss |
| P-06 | Ergebnis ist eine Tabelle mit Ampel je Szene (Ziel: 60 Bilder/s, schlechtestes 1 % nicht unter 45 bzw. zu zweit 40, kein Bild langsamer als 1/30 s) als lesbarer Bericht und als Datei mit allen Zahlen. | Muss |
| P-07 | Ein Lauf, bei dem das Fenster nicht im Vordergrund war oder die Bildrate auffällig genau auf einer Grenze liegt, wird als gestört gekennzeichnet. | Muss |
| P-08 | Ein verfehltes Ziel warnt nur; nichts wird blockiert. | Muss |
| P-09 | Das 3D-Bild lässt sich intern kleiner rechnen (Grundlage für eine spätere Einstellung). | Soll |

## 8. Annahmen

Diese Punkte waren offen und sind so festgelegt:

1. **Leckerli:** Genannt wurden nacheinander eine halbe Sekunde, eine Viertelsekunde und 42 Millisekunden.
   Es gilt der letzte Wert: 42 ms. Damit derselbe Drache ein Leckerli nicht mehrfach hintereinander
   bekommt, während er noch hindurchfliegt, zählt es für ihn erst wieder, wenn er es verlassen hat.
2. **Schwer:** Die Ringe haben abwechselnd das 0,75-Fache und das 1,25-Fache der normalen Größe.
   Der Startring ist groß.
3. **Hervorhebung:** Hervorgehoben wird der nächste Ring jedes menschlichen Spielers. Im geteilten
   Bildschirm sieht jeder nur die eigene Hervorhebung. Der Computergegner bekommt keine.
4. **Ungeheuer:** eine Seeschlange mit langem Hals, etwa 12 m lang; der Hals ragt gut 5 m aus dem Wasser.
   Es taucht von selbst auf und ab. Trinkt oder schwimmt ein Drache, schnappt es gelegentlich nach ihm –
   immer daneben. In etwa der Hälfte der Fälle wehrt sich der Drache, und beide drohen und schnappen
   einige Sekunden lang, ohne sich zu treffen.
5. **Dorf:** Fachwerkhäuser und Kirche stehen außerhalb des Zauns rund um die Wiese; die Kirche ist vom
   Menü aus zu sehen.
6. **Sättel:** Glut trägt einen schmalen Rennsattel aus dunklem Leder, Azur einen breiten Wandersattel
   aus hellem Leder mit Deckenrolle. Das Zaumzeug besteht aus schmalen Lederriemen am Kopf mit kurzen Zügeln.
7. **Todesstern:** frei nachempfunden, eine Runde. Der Kurs überquert zweimal den großen Äquatorgraben,
   führt durch einen schmalen Graben zur Ventilationsöffnung und darüber hinweg und durch die Schüssel
   des Superlasers.
8. **Taubenstadt:** frei erfundene Stadt, zwei Runden. Der Kurs ist eine schiefe Acht und kreuzt sich
   über dem Springbrunnen auf dem Marktplatz in zwei Höhen.
9. **Tests:** Bild und Ton prüft weiterhin ein Mensch (Aussehen, Fluggefühl). Die Tests prüfen Logik,
   Regeln, Aufbau aller Welten und komplette Rennen im Zeitraffer.
