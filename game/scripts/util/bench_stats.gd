class_name BenchStats
extends RefCounted
## Evaluation of the frame-rate benchmark runs (see core/benchmark.gd).
## Turns the durations of the individual frames into key figures, a traffic-light rating and a
## readable report. Pure calculation without rendering - covered by the automated tests.

## Target for the average (frames per second).
const TARGET_AVG := 60.0
## "Never below 30": no frame should take longer than 1/30 of a second.
const FLOOR_FPS := 30.0
const SLOW_MS := 1000.0 / FLOOR_FPS + 0.05
## Target for the slowest 1 % of the frames, per kind of scene.
const LOW1_TARGETS := {"single": 45.0, "split": 40.0, "meadow": 45.0}
## Missing a target by less than 10 % counts as "close" (yellow) instead of "missed" (red).
const NEAR := 0.9

const VARIANT_SINGLE := "single"
const VARIANT_SPLIT := "split"
const VARIANT_MEADOW := "meadow"


## Key figures from the durations of the individual frames (in milliseconds).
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


## Frame rate of the slowest frames (share, e.g. 0.01 = slowest 1 %).
static func _low(sorted: PackedFloat64Array, share: float) -> float:
	var n := sorted.size()
	var count := clampi(int(ceil(n * share)), 1, n)
	var total := 0.0
	for i in count:
		total += sorted[n - 1 - i]
	return 1000.0 * count / maxf(total, 0.000001)


static func low1_target(variant: String) -> float:
	return LOW1_TARGETS.get(variant, 45.0)


## Traffic light: "green" = all targets met, "yellow" = close, "red" = missed.
static func rate(summary: Dictionary, variant: String) -> String:
	if int(summary.get("frames", 0)) == 0:
		return "red"
	var avg: float = summary["avg_fps"]
	var low: float = summary["low1_fps"]
	var target := low1_target(variant)
	if avg < TARGET_AVG * NEAR or low < target * NEAR:
		return "red"
	if avg < TARGET_AVG or low < target or int(summary["slow_frames"]) > 0:
		return "yellow"
	return "green"


## Does the frame rate sit suspiciously exactly and evenly on a limit (30, 60, screen refresh rate)?
## Then something external is probably capping it (V-Sync, remote session, power saving) - not the game.
static func looks_capped(summary: Dictionary, screen_hz: float = 60.0) -> bool:
	if int(summary.get("frames", 0)) == 0:
		return false
	var median: float = summary["median_fps"]
	var low5: float = summary["low5_fps"]
	for cap: float in [30.0, 60.0, screen_hz, screen_hz * 0.5]:
		if cap > 1.0 and absf(median - cap) <= cap * 0.01 and low5 >= cap * 0.95:
			return true
	return false


## The scene list: every track alone and in split screen, plus the dragon meadow with its menu.
## tracks: list of [id, display name].
static func scenarios(tracks: Array) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for t: Array in tracks:
		for variant: String in [VARIANT_SINGLE, VARIANT_SPLIT]:
			list.append({
				"id": "%s-%s" % [t[0], variant],
				"track": String(t[0]), "name": String(t[1]), "variant": variant,
			})
	list.append({"id": "meadow", "track": "", "name": "Drachenwiese", "variant": VARIANT_MEADOW})
	return list


## Only scenes whose id contains the text (empty = all).
static func filter_scenarios(list: Array[Dictionary], text: String) -> Array[Dictionary]:
	if text == "":
		return list
	var out: Array[Dictionary] = []
	for sc in list:
		if String(sc["id"]).contains(text):
			out.append(sc)
	return out


## Counts the ratings of one pass: {"green": n, "yellow": n, "red": n, "disturbed": n}.
static func tally(results: Array) -> Dictionary:
	var count := {"green": 0, "yellow": 0, "red": 0, "disturbed": 0}
	for r: Dictionary in results:
		if r.get("disturbed", false):
			count["disturbed"] += 1
		else:
			count[r.get("rating", "red")] += 1
	return count


static func label(result: Dictionary) -> String:
	if result.get("disturbed", false):
		return "⚪ disturbed"
	var text := "🔴 missed"
	match result.get("rating", "red"):
		"green":
			text = "🟢 target met"
		"yellow":
			text = "🟡 close"
	if result.get("capped", false):
		text += " · capped?"
	return text


static func num(value: float, digits: int = 1) -> String:
	return "%.*f" % [digits, value]


## Notes a reader needs to know to interpret the numbers.
static func notes(report: Dictionary) -> PackedStringArray:
	var env: Dictionary = report.get("env", {})
	var out := PackedStringArray()
	var gpu := String(env.get("gpu", ""))
	if gpu.containsn("Intel") or gpu.containsn("UHD"):
		out.append("The power-saving GPU (%s) rendered the game, not the dedicated graphics card. The numbers only apply to that chip." % gpu)
	if String(env.get("power", "")).begins_with("battery"):
		out.append("The machine ran on battery. Laptops throttle graphics on battery; please repeat on mains power.")
	if String(env.get("vsync", "off")) != "off":
		out.append("V-Sync could not be switched off; the frame rate is capped at the screen's refresh rate.")
	if not env.get("fullscreen", true):
		out.append("Measured in a window, not in fullscreen.")
	if env.get("debug", false):
		out.append("Measured with the development build of the engine. The exported EXE runs the scripts somewhat faster; the graphics card works the same.")
	var disturbed := 0
	var capped := 0
	for run: Dictionary in report.get("runs", []):
		for r: Dictionary in run.get("results", []):
			if r.get("disturbed", false):
				disturbed += 1
			if r.get("capped", false):
				capped += 1
	if disturbed > 0:
		out.append("%d measurement(s) are disturbed: the window was not in the foreground the whole time. These rows do not count." % disturbed)
	if capped > 0:
		out.append("%d measurement(s) sit suspiciously exactly on a round frame rate. Something external is probably capping it - the value does not show what the game can do." % capped)
	if report.get("aborted", false):
		out.append("The run was aborted; scenes are missing.")
	return out


static func run_title(run: Dictionary) -> String:
	var render: Array = run.get("render", [0, 0])
	var scale: float = run.get("scale", 1.0)
	if scale >= 0.999:
		return "3D image at full size: %d × %d" % [render[0], render[1]]
	return "3D image scaled down to %d %%: %d × %d" % [int(round(scale * 100.0)), render[0], render[1]]


## The readable report (Markdown).
static func markdown(report: Dictionary) -> String:
	var env: Dictionary = report.get("env", {})
	var out := PackedStringArray()
	out.append("# Benchmark run of %s" % report.get("date", "?"))
	out.append("")
	out.append("Target: %d fps on average, 1%% low not below %d (split screen %d), no frame slower than 1/%d s." % [
		int(TARGET_AVG), int(LOW1_TARGETS[VARIANT_SINGLE]), int(LOW1_TARGETS[VARIANT_SPLIT]), int(FLOOR_FPS)])
	out.append("Per scene %s s warm-up and %s s measuring; the AI pilot flies." % [
		num(report.get("warmup", 0.0), 0), num(report.get("seconds", 0.0), 0)])
	out.append("")
	out.append("| Environment | Value |")
	out.append("|---|---|")
	out.append("| GPU | %s |" % env.get("gpu", "?"))
	out.append("| CPU | %s |" % env.get("cpu", "?"))
	out.append("| Window | %s, %s |" % [env.get("window", "?"), "fullscreen" if env.get("fullscreen", true) else "windowed"])
	out.append("| Screen | %s Hz |" % num(env.get("screen_hz", 0.0), 0))
	out.append("| V-Sync | %s |" % env.get("vsync", "?"))
	out.append("| Power | %s |" % env.get("power", "?"))
	out.append("| Program | %s, Godot %s |" % [env.get("program", "?"), env.get("engine", "?")])
	out.append("| Commit | %s |" % env.get("commit", "?"))
	out.append("| Graphics | %s |" % env.get("graphics", "standard"))
	var hints := notes(report)
	if not hints.is_empty():
		out.append("")
		out.append("**Notes**")
		out.append("")
		for h in hints:
			out.append("- " + h)
	for run: Dictionary in report.get("runs", []):
		var results: Array = run.get("results", [])
		out.append("")
		out.append("## %s" % run_title(run))
		out.append("")
		var count := tally(results)
		out.append("%d of %d scenes meet the target, %d close, %d missed, %d disturbed." % [
			count["green"], results.size(), count["yellow"], count["red"], count["disturbed"]])
		out.append("")
		out.append("| Scene | Mode | Avg fps | 1% low | Longest frame | Frames over 33 ms | Load time | Rating |")
		out.append("|---|---|---:|---:|---:|---:|---:|---|")
		for r: Dictionary in results:
			out.append("| %s | %s | %s | %s | %s ms | %d | %s s | %s |" % [
				r.get("name", "?"), variant_text(r.get("variant", "")),
				num(r.get("avg_fps", 0.0), 0), num(r.get("low1_fps", 0.0), 0), num(r.get("worst_ms", 0.0), 1),
				int(r.get("slow_frames", 0)), num(r.get("load_s", 0.0), 1), label(r)])
	out.append("")
	out.append("## How to read this")
	out.append("")
	out.append("- **Avg fps:** average over the measuring time.")
	out.append("- **1% low:** frame rate of the slowest frames - shows stutter that the average hides.")
	out.append("- **Longest frame:** the longest single hitch; 33 ms equal 30 fps.")
	out.append("- **Load time:** from starting the scene to the first finished frame.")
	out.append("- **Rating:** 🟢 all targets met · 🟡 one target missed by less than 10 % or single frames over 33 ms · 🔴 missed · ⚪ disturbed, does not count.")
	return "\n".join(out) + "\n"


static func variant_text(variant: String) -> String:
	match variant:
		VARIANT_SINGLE:
			return "single player"
		VARIANT_SPLIT:
			return "split screen"
		VARIANT_MEADOW:
			return "with menu"
	return variant


## One line for the console (ASCII only).
static func console_line(r: Dictionary) -> String:
	var state := "DISTURBED" if r.get("disturbed", false) else String(r.get("rating", "red")).to_upper()
	return "%-22s %-7s %6.1f fps   1%% low: %6.1f   longest frame %6.1f ms   load %4.1f s   %s%s" % [
		r.get("name", "?"), r.get("variant", ""), r.get("avg_fps", 0.0), r.get("low1_fps", 0.0),
		r.get("worst_ms", 0.0), r.get("load_s", 0.0), state, "  (capped?)" if r.get("capped", false) else ""]
