class_name BenchStats
extends RefCounted
## Auswertung der Messlaeufe fuer die Bildrate (siehe core/benchmark.gd).
## Aus den Zeiten der einzelnen Bilder werden Kennzahlen, eine Ampel und ein lesbarer Bericht.
## Reine Rechnung ohne Bild - die automatischen Tests pruefen sie.

## Ziel im Durchschnitt (Bilder pro Sekunde).
const TARGET_AVG := 60.0
## "Nie unter 30": kein Bild soll laenger dauern als 1/30 Sekunde.
const FLOOR_FPS := 30.0
const SLOW_MS := 1000.0 / FLOOR_FPS + 0.05
## Ziel fuer das schlechteste 1 % der Bilder, je Art der Szene.
const LOW1_TARGETS := {"allein": 45.0, "zu zweit": 40.0, "wiese": 45.0}
## Wer ein Ziel um weniger als 10 % verfehlt, ist "knapp" (gelb) und nicht "verfehlt" (rot).
const NEAR := 0.9

const VARIANT_SINGLE := "allein"
const VARIANT_SPLIT := "zu zweit"
const VARIANT_MEADOW := "wiese"


## Kennzahlen aus den Zeiten der einzelnen Bilder (in Millisekunden).
static func summarize(frame_ms: PackedFloat64Array) -> Dictionary:
	var n := frame_ms.size()
	if n == 0:
		return {"frames": 0, "seconds": 0.0, "avg_fps": 0.0, "median_fps": 0.0, "low1_fps": 0.0,
			"low5_fps": 0.0, "worst_ms": 0.0, "slow_frames": 0}
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var total := 0.0
	var slow := 0
	for ms in sorted:
		total += ms
		if ms > SLOW_MS:
			slow += 1
	var median: float = sorted[n / 2]
	return {
		"frames": n,
		"seconds": total / 1000.0,
		"avg_fps": 1000.0 * n / maxf(total, 0.000001),
		"median_fps": 1000.0 / maxf(median, 0.000001),
		"low1_fps": _low(sorted, 0.01),
		"low5_fps": _low(sorted, 0.05),
		"worst_ms": sorted[n - 1],
		"slow_frames": slow,
	}


## Bildrate der langsamsten Bilder (Anteil share, z. B. 0.01 = schlechtestes 1 %).
static func _low(sorted: PackedFloat64Array, share: float) -> float:
	var n := sorted.size()
	var count := clampi(int(ceil(n * share)), 1, n)
	var total := 0.0
	for i in count:
		total += sorted[n - 1 - i]
	return 1000.0 * count / maxf(total, 0.000001)


static func low1_target(variant: String) -> float:
	return LOW1_TARGETS.get(variant, 45.0)


## Ampel: "gruen" = alle Ziele erreicht, "gelb" = knapp, "rot" = verfehlt.
static func rate(summary: Dictionary, variant: String) -> String:
	if int(summary.get("frames", 0)) == 0:
		return "rot"
	var avg: float = summary["avg_fps"]
	var low: float = summary["low1_fps"]
	var target := low1_target(variant)
	if avg < TARGET_AVG * NEAR or low < target * NEAR:
		return "rot"
	if avg < TARGET_AVG or low < target or int(summary["slow_frames"]) > 0:
		return "gelb"
	return "gruen"


## Liegt die Bildrate auffaellig genau und gleichmaessig auf einer Grenze (30, 60, Bildschirm-Hertz)?
## Dann begrenzt vermutlich etwas von aussen (V-Sync, Fernsitzung, Energiesparen) - nicht das Spiel.
static func looks_capped(summary: Dictionary, screen_hz: float = 60.0) -> bool:
	if int(summary.get("frames", 0)) == 0:
		return false
	var median: float = summary["median_fps"]
	var low5: float = summary["low5_fps"]
	for cap: float in [30.0, 60.0, screen_hz, screen_hz * 0.5]:
		if cap > 1.0 and absf(median - cap) <= cap * 0.01 and low5 >= cap * 0.95:
			return true
	return false


## Die Szenenliste: jede Strecke allein und zu zweit, dazu die Drachenwiese mit Menue.
## tracks: Liste aus [Kennung, Anzeigename].
static func scenarios(tracks: Array) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for t: Array in tracks:
		for variant: String in [VARIANT_SINGLE, VARIANT_SPLIT]:
			list.append({
				"id": "%s-%s" % [t[0], "allein" if variant == VARIANT_SINGLE else "zweit"],
				"track": String(t[0]), "name": String(t[1]), "variant": variant,
			})
	list.append({"id": "wiese", "track": "", "name": "Drachenwiese", "variant": VARIANT_MEADOW})
	return list


## Nur Szenen, deren Kennung den Text enthaelt (leer = alle).
static func filter_scenarios(list: Array[Dictionary], text: String) -> Array[Dictionary]:
	if text == "":
		return list
	var out: Array[Dictionary] = []
	for sc in list:
		if String(sc["id"]).contains(text):
			out.append(sc)
	return out


## Zaehlt die Ampeln eines Durchgangs: {"gruen": n, "gelb": n, "rot": n, "gestoert": n}.
static func tally(results: Array) -> Dictionary:
	var count := {"gruen": 0, "gelb": 0, "rot": 0, "gestoert": 0}
	for r: Dictionary in results:
		if r.get("disturbed", false):
			count["gestoert"] += 1
		else:
			count[r.get("rating", "rot")] += 1
	return count


static func label(result: Dictionary) -> String:
	if result.get("disturbed", false):
		return "⚪ gestört"
	var text := "🔴 verfehlt"
	match result.get("rating", "rot"):
		"gruen":
			text = "🟢 Ziel erreicht"
		"gelb":
			text = "🟡 knapp"
	if result.get("capped", false):
		text += " · Begrenzung?"
	return text


## Zahl mit Komma statt Punkt.
static func de(value: float, digits: int = 1) -> String:
	return ("%.*f" % [digits, value]).replace(".", ",")


## Hinweise, die man beim Lesen der Zahlen kennen muss.
static func notes(report: Dictionary) -> PackedStringArray:
	var env: Dictionary = report.get("env", {})
	var out := PackedStringArray()
	var gpu := String(env.get("gpu", ""))
	if gpu.containsn("Intel") or gpu.containsn("UHD"):
		out.append("Gezeichnet hat der sparsame Grafikchip (%s), nicht die eigene Grafikkarte. Die Zahlen gelten nur dafür." % gpu)
	if String(env.get("power", "")).begins_with("Akku"):
		out.append("Der Rechner lief auf Akku. Im Akkubetrieb drosseln Laptops die Grafik; bitte am Netz wiederholen.")
	if String(env.get("vsync", "aus")) != "aus":
		out.append("V-Sync ließ sich nicht abschalten; die Bildrate ist auf die Hertz-Zahl des Bildschirms begrenzt.")
	if not env.get("fullscreen", true):
		out.append("Gemessen wurde im Fenster, nicht im Vollbild.")
	if env.get("debug", false):
		out.append("Gemessen wurde mit der Engine in der Entwicklungsversion. Die fertige EXE rechnet die Skripte etwas schneller; die Grafikkarte arbeitet gleich.")
	var disturbed := 0
	var capped := 0
	for run: Dictionary in report.get("runs", []):
		for r: Dictionary in run.get("results", []):
			if r.get("disturbed", false):
				disturbed += 1
			if r.get("capped", false):
				capped += 1
	if disturbed > 0:
		out.append("%d Messung(en) sind gestört: Das Fenster war nicht durchgehend im Vordergrund. Diese Zeilen zählen nicht." % disturbed)
	if capped > 0:
		out.append("%d Messung(en) liegen auffällig genau auf einer runden Bildrate. Dann begrenzt vermutlich etwas von außen – der Wert zeigt nicht die Leistung des Spiels." % capped)
	if report.get("aborted", false):
		out.append("Der Lauf wurde abgebrochen; es fehlen Szenen.")
	return out


static func run_title(run: Dictionary) -> String:
	var render: Array = run.get("render", [0, 0])
	var scale: float = run.get("scale", 1.0)
	if scale >= 0.999:
		return "3D-Bild in voller Größe: %d × %d" % [render[0], render[1]]
	return "3D-Bild auf %d %% verkleinert: %d × %d" % [int(round(scale * 100.0)), render[0], render[1]]


## Der lesbare Bericht (Markdown).
static func markdown(report: Dictionary) -> String:
	var env: Dictionary = report.get("env", {})
	var out := PackedStringArray()
	out.append("# Messlauf vom %s" % report.get("date", "?"))
	out.append("")
	out.append("Ziel: im Durchschnitt %d Bilder/s, schlechtestes 1 %% nicht unter %d (zu zweit %d), kein Bild langsamer als 1/%d s." % [
		int(TARGET_AVG), int(LOW1_TARGETS[VARIANT_SINGLE]), int(LOW1_TARGETS[VARIANT_SPLIT]), int(FLOOR_FPS)])
	out.append("Je Szene %s s Aufwärmen und %s s Messen; der Computerpilot fliegt." % [
		de(report.get("warmup", 0.0), 0), de(report.get("seconds", 0.0), 0)])
	out.append("")
	out.append("| Umgebung | Wert |")
	out.append("|---|---|")
	out.append("| Grafikchip | %s |" % env.get("gpu", "?"))
	out.append("| Prozessor | %s |" % env.get("cpu", "?"))
	out.append("| Fenster | %s, %s |" % [env.get("window", "?"), "Vollbild" if env.get("fullscreen", true) else "Fenster"])
	out.append("| Bildschirm | %s Hz |" % de(env.get("screen_hz", 0.0), 0))
	out.append("| V-Sync | %s |" % env.get("vsync", "?"))
	out.append("| Strom | %s |" % env.get("power", "?"))
	out.append("| Programm | %s, Godot %s |" % [env.get("program", "?"), env.get("engine", "?")])
	out.append("| Stand | %s |" % env.get("commit", "?"))
	var hints := notes(report)
	if not hints.is_empty():
		out.append("")
		out.append("**Hinweise**")
		out.append("")
		for h in hints:
			out.append("- " + h)
	for run: Dictionary in report.get("runs", []):
		var results: Array = run.get("results", [])
		out.append("")
		out.append("## %s" % run_title(run))
		out.append("")
		var count := tally(results)
		out.append("%d von %d Szenen erreichen das Ziel, %d knapp, %d verfehlt, %d gestört." % [
			count["gruen"], results.size(), count["gelb"], count["rot"], count["gestoert"]])
		out.append("")
		out.append("| Szene | Art | Ø Bilder/s | schlechtestes 1 % | längstes Bild | Bilder über 33 ms | Ladezeit | Ampel |")
		out.append("|---|---|---:|---:|---:|---:|---:|---|")
		for r: Dictionary in results:
			out.append("| %s | %s | %s | %s | %s ms | %d | %s s | %s |" % [
				r.get("name", "?"), _variant_text(r.get("variant", "")),
				de(r.get("avg_fps", 0.0), 0), de(r.get("low1_fps", 0.0), 0), de(r.get("worst_ms", 0.0), 1),
				int(r.get("slow_frames", 0)), de(r.get("load_s", 0.0), 1), label(r)])
	out.append("")
	out.append("## Lesehilfe")
	out.append("")
	out.append("- **Ø Bilder/s:** Durchschnitt über die Messdauer.")
	out.append("- **Schlechtestes 1 %:** Bildrate der langsamsten Bilder – zeigt Ruckler, die der Durchschnitt versteckt.")
	out.append("- **Längstes Bild:** der längste einzelne Hänger; 33 ms entsprechen 30 Bildern/s.")
	out.append("- **Ladezeit:** vom Start der Szene bis zum ersten fertigen Bild.")
	out.append("- **Ampel:** 🟢 alle Ziele erreicht · 🟡 ein Ziel um weniger als 10 % verfehlt oder einzelne Bilder über 33 ms · 🔴 verfehlt · ⚪ gestört, zählt nicht.")
	return "\n".join(out) + "\n"


static func _variant_text(variant: String) -> String:
	return "mit Menü" if variant == VARIANT_MEADOW else variant


## Eine Zeile fuer die Konsole (ohne Sonderzeichen).
static func console_line(r: Dictionary) -> String:
	var state := "GESTOERT" if r.get("disturbed", false) else String(r.get("rating", "rot")).to_upper()
	return "%-22s %-9s %6.1f Bilder/s   1%%: %6.1f   laengstes Bild %6.1f ms   Laden %4.1f s   %s%s" % [
		r.get("name", "?"), r.get("variant", ""), r.get("avg_fps", 0.0), r.get("low1_fps", 0.0),
		r.get("worst_ms", 0.0), r.get("load_s", 0.0), state, "  (Begrenzung?)" if r.get("capped", false) else ""]
