# Messläufe für die Bildrate

Hier legt `run-benchmark.bat` (bzw. `tools/run-benchmark.sh`) seine Berichte ab:

- `messlauf-<Datum>-<Uhrzeit>.md` – lesbarer Bericht mit Ampel je Szene
- `messlauf-<Datum>-<Uhrzeit>.json` – alle Zahlen, auch Zeichenaufrufe, Dreiecke und Speicher

Ziele und Hintergrund: [Konzept für Performance-Tests](../performance-konzept.md).

Ein Bericht gilt nur für den Rechner, den Bildschirm und die Auflösung, die in seiner Tabelle „Umgebung"
stehen. Zeilen mit ⚪ (gestört) zählen nicht.

| Bericht | Was |
|---------|-----|
| [messlauf-2026-11-29-1600.md](messlauf-2026-11-29-1600.md) | Probelauf beim Bau des Messlaufs: nur Burg Drachenfels, 6 Sekunden je Szene |
