class_name AiPilot
extends Pilot
## Computergegner: folgt der Strecke mit Vorausschau, steuert Leckerlis an,
## weicht Gegenwinden aus und passt sein Tempo leicht an die Spieler an.

var racer: Racer
var race: RaceScene
## 0..1: wie gut der Gegner fliegt.
var skill := 0.8

var _lateral := Vector2.ZERO


func _init(r: Racer, scene: RaceScene, skill_level: float = 0.8) -> void:
	racer = r
	race = scene
	skill = skill_level


func steer() -> Vector2:
	var path := race.path
	var s := racer.offset
	# Grundlinie: leichtes Pendeln, damit zwei Computergegner nicht aufeinander kleben
	var want := Vector2(sin(s * 0.013 + racer.index * 2.1) * 5.0, cos(s * 0.017 + racer.index) * 3.0)
	for t: Treat in race.treats:
		if not t.available:
			continue
		var d := path.delta(s, t.offset)
		if d > 4.0 and d < 120.0:
			want = t.lateral
			break
	for w: WindZone in race.winds:
		var d := path.delta(s, w.offset)
		if d > -w.half_length - 15.0 and d < 170.0:
			var away := want - w.lateral
			if away.length() < w.radius + 8.0:
				if away.length() < 0.5:
					away = -w.lateral if w.lateral.length() > 0.5 else Vector2.RIGHT
				want = w.lateral + away.normalized() * (w.radius + 10.0)
	want = want.limit_length(race.def.gate_radius - 4.0)
	_lateral = _lateral.lerp(want, 0.06)

	var look := clampf(racer.speed * 0.95, 32.0, 75.0)
	var target := path.point(s + look, _lateral)
	var to := (target - racer.global_position).normalized()
	var want_yaw := atan2(-to.x, -to.z)
	var want_pitch := asin(clampf(to.y, -1.0, 1.0))
	var dyaw := wrapf(want_yaw - racer.yaw, -PI, PI)
	return Vector2(clampf(-dyaw * 2.6, -1.0, 1.0), clampf(want_pitch / deg_to_rad(48.0) * 1.35, -1.0, 1.0))


func throttle() -> float:
	# Gummiband: liegt der Gegner weit vor den Spielern, laesst er nach; liegt er hinten, gibt er Gas.
	var gap := racer.progress - race.human_progress()
	if race.human_count() == 0:
		return skill
	return clampf(skill - gap / 180.0, 0.0, 1.0)


func brake() -> float:
	var gap := racer.progress - race.human_progress()
	if race.human_count() > 0 and gap > 260.0:
		return 0.5
	return 0.0
