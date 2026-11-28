# DragonCheck – Anforderungen Version 1.1 (nachgetragen)

Stand: 29.11.2026 · Status: umgesetzt

Diese Anforderungen kamen nach der ersten Version hinzu und wurden direkt umgesetzt. Das Dokument
hält sie nachträglich fest. Grundlage bleibt die [Anforderungsdefinition Version 1](anforderungen.md).
Umsetzung: [Implementierungsplan Version 1.1](../plan/implementierungsplan-v1.1.md).

## 1. Windows-Build

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| B-01 | Das Spiel liegt als eigenständige Windows-EXE vor, die ohne installierte Engine startet. | Muss |
| B-02 | Die EXE startet im Vollbild; F11 schaltet zwischen Vollbild und Fenster um. | Soll |

## 2. Fehlerbehebung Controller

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| F-01 | Die A-Taste des Controllers bestätigt in allen Menüs (Rennen starten, Beenden, Pause, Ergebnis). | Muss |
| F-02 | Das gilt für alle angeschlossenen Controller, also auch für Spieler 2. | Muss |
| F-03 | Die Menübedienung lässt sich automatisch prüfen (simulierter Tastendruck). | Soll |

## 3. Nennung der Macher

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| C-01 | Im Startbildschirm steht „Produziert von Berenike und Papi". | Muss |
| C-02 | Dieselbe Angabe steht in der README. | Soll |

## 4. Belebte Drachenwiese

| ID | Anforderung | Priorität |
|----|-------------|-----------|
| A-10 | Die Drachen bewegen sich selbstständig auf der Drachenwiese. | Muss |
| A-11 | Sie fressen am Futtertrog und trinken am Teich; während der eine frisst, tut der andere etwas anderes. | Muss |
| A-12 | Sie laufen auf der Wiese hin und her. | Muss |
| A-13 | Sie fliegen gelegentlich ein Stück und landen wieder. | Muss |
| A-14 | Sie schlafen unter dem Baum. | Muss |
| A-15 | Sie gehen in den Stall. | Muss |
| A-16 | Die Kamera des Startbildschirms behält die Drachen im Bild; wählt man im Menü einen Drachen, folgt sie ihm. | Soll |

## 5. Annahmen

1. Die Drachen weichen Teich, Trog, Nest, Stall und Bäumen aus; untereinander lassen sie sich den Vortritt.
2. Schlafen wird durch „z Z z" über dem Kopf angezeigt.
3. Der Stallboden ist ebenerdig, damit die Drachen hineinlaufen können.
