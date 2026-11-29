# DragonCheck – Anforderungen Version 1.2

Stand: 29.11.2026 · Status: umgesetzt (Einschränkungen siehe Implementierungsplan)

Grundlage: [Version 1](anforderungen.md) und [Version 1.1](anforderungen-v1.1.md).
Umsetzung: [Implementierungsplan Version 1.2](../plan/implementierungsplan-v1.2.md).

## 1. Drachenwiese

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| A-20 | Bei jedem Besuch der Drachenwiese verhalten sich die Drachen anders: Reihenfolge und Dauer der Beschäftigungen sind zufällig, es gibt keinen festen Rhythmus. | Muss |
| A-21 | Die Drachen können auf dem Dach des Stalls landen. | Muss |
| A-22 | Es gibt einen Ball. Die Drachen spielen damit, auch gemeinsam. | Muss |
| A-23 | Die Drachen können im Teich schwimmen. | Muss |
| A-24 | Im Teich gibt es Fische, die die Drachen gelegentlich jagen. | Soll |
| A-25 | Vögel fliegen vorbei. Ist ein Drache in der Luft, fliegt er ein Stück mit ihnen mit. | Soll |

## 2. Einstellungen

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| E-01 | Es gibt einen eigenen Bereich „Einstellungen" im Menü. | Muss |
| E-02 | „Stick nach oben" (steigen oder sinken) ist je Spieler einstellbar: getrennt für Spieler 1 und Spieler 2. | Muss |
| E-03 | Die Einstellungen zeigen, welcher Controller welchem Spieler zugeordnet ist. | Soll |
| E-04 | Es gibt zwei Schwierigkeitsgrade: **Einfach** und **Normal**. Sie werden in den Einstellungen gewählt. | Muss |
| E-05 | Einstellungen bleiben nach dem Beenden gespeichert. | Soll |

## 3. Schwierigkeitsgrade

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| G-01 | **Einfach:** Spiellogik, Physik und Regeln bleiben wie bisher. | Muss |
| G-02 | **Normal:** Fliegt ein Drache gegen den Rahmen eines Rings, prallt er ab und verliert Geschwindigkeit. | Muss |
| G-03 | **Normal:** Jeder Ring muss durchflogen werden. Wer einen Ring auslässt, wird zur Strafe 100 m zurückversetzt. | Muss |
| G-04 | Die Regeln gelten auch für den Computergegner. | Soll |

## 4. Oberfläche

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| U-10 | Menüs und Anzeigen wirken moderner und einheitlicher: eine durchgängige Schrift, klare Größenstufen, wenige Farben. | Muss |
| U-11 | Text steht auf halbtransparenten Flächen und ist auf jedem Hintergrund gut lesbar. | Muss |
| U-12 | Das Hauptmenü ist gestrafft und in Bereiche gegliedert, damit weitere Punkte dazukommen können. | Muss |
| U-13 | Im Rennen sieht jeder Spieler auf seinem Bildschirm eine schematische Karte der Strecke mit der eigenen Position und der des anderen Drachen. | Muss |
| U-14 | Das gilt im Einzelspiel und im Spiel zu zweit. | Muss |

## 5. Spielmodi und Streckenwahl

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| M-10 | Es gibt einen **Trainingsmodus**, nur für einen Spieler. | Muss |
| M-11 | Im Training wählt der Spieler Strecke und Drachen selbst. | Muss |
| M-12 | Im Rennen (1 oder 2 Spieler) wird die Strecke zufällig ausgewählt. | Muss |
| M-13 | Vor dem Rennen erscheint ein Bildschirm „Das Rennen geht gleich los" mit allen Strecken als kleine schematische Bilder. | Muss |
| M-14 | Die Auswahl läuft wie ein Glücksrad: die Strecken werden nacheinander hervorgehoben, dann bleibt die Markierung auf der Rennstrecke stehen. | Muss |

## 6. Neue Strecken

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| S-10 | Strecke **Berlin**: Rennen über Berlin mit erkennbaren Wahrzeichen. | Muss |
| S-11 | Strecke **Silvesternacht**: dunkle, klare Sternennacht über Feldern, viel buntes Feuerwerk in der Luft, unten eine Weide mit verschiedenen Kühen. | Muss |
| S-12 | Zwei weitere, frei erfundene Strecken. | Muss |
| S-13 | Die Streckenverläufe sind abwechslungsreicher als ein einfacher Kreis. | Muss |
| S-14 | Längere Strecken haben weniger Runden; ein Rennen dauert weiterhin etwa 1,5 Minuten. | Soll |

## 7. Dokumentation

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| D-10 | Alle Anforderungen stehen in Anforderungsdokumenten unter `docs/requirements/`. | Muss |
| D-11 | Zu den Anforderungen gibt es Implementierungspläne unter `docs/plan/` mit nachgeführtem Status. | Muss |

## 8. Annahmen

Diese Punkte waren offen und sind so festgelegt:

1. „Normal" ist der schwerere der beiden Grade (im Auftrag auch „schwierig" genannt).
2. Die zwei frei erfundenen Strecken sind **Vulkaninsel** und **Wolkenreich**. Zusammen mit Berlin und der
   Silvesternacht gibt es damit sechs Strecken.
3. Im Training fliegt der Spieler allein, ohne Computergegner; Zeit und Bestzeit werden angezeigt.
4. Berlin ist verkleinert und vereinfacht nachgebaut: Brandenburger Tor, Siegessäule, Reichstag, Spree,
   Berliner Dom und Fernsehturm liegen in der richtigen Reihenfolge, aber näher beieinander.
5. Beim Abprallen am Ring wird der Drache ein Stück zurück und zur Ringmitte hin versetzt und verliert gut
   die Hälfte seines Tempos.
6. Fische und Vögel sind einfache, schematische Tiere.
