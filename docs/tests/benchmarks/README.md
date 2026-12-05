# Frame rate benchmark runs

This is where `run-benchmark.bat` (or `tools/run-benchmark.sh`) stores its reports:

- `benchmark-<date>-<time>.md` – readable report with a traffic-light rating per scene
- `benchmark-<date>-<time>.json` – all numbers, including draw calls, triangles and memory

Targets and background: [Performance testing concept](../performance-concept.md).

A report only applies to the machine, the display and the resolution listed in its "Environment"
table. Rows marked ⚪ (disturbed) do not count.

| Report | What |
|---------|-----|
| [benchmark-2026-11-29-1600.md](benchmark-2026-11-29-1600.md) | Trial run while building the benchmark: only Burg Drachenfels, 6 seconds per scene |
| [graphics-steps-2026-12-05.md](graphics-steps-2026-12-05.md) | Version 1.11: what every graphics step costs, and the limit (level "Hoch"); short runs at 3840 × 2400, written by hand from the console output |
| [benchmark-2026-12-02-0855.md](benchmark-2026-12-02-0855.md) | First full run (commit 7ce633a, 3840 × 1080, 30 seconds per scene): all 16 race scenes meet the target; the dragon meadow is just below it (59.8 fps on average) |
