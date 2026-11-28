extends Node
## Eingabe je Spieler. Jeder Spieler bekommt ein Geraet zugewiesen und wird direkt
## von diesem Geraet gelesen, damit zwei Controller sauber getrennt bleiben.

enum Kind { JOYPAD, KEYS_A, KEYS_B, XR }

signal devices_changed

const DEADZONE := 0.2

var slots: Array[Dictionary] = []
## "Stick nach oben" umkehren, getrennt je Spieler (Index 0 = Spieler 1).
var invert: Array[bool] = [false, false]
## Wird im VR-Modus vom VrRig gesetzt: {"steer": Vector2, "throttle": float, "brake": float}
var xr_state: Dictionary = {}

var _count := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Der fruehere gemeinsame Wert "invert_y" gilt als Vorgabe fuer Spieler 1.
	invert[0] = bool(Save.setting("invert_p1", Save.setting("invert_y", false)))
	invert[1] = bool(Save.setting("invert_p2", false))
	Input.joy_connection_changed.connect(_on_joy_changed)
	_map_menu_buttons()
	assign(1)
	for pad in Input.get_connected_joypads():
		print("Controller erkannt: ", Input.get_joy_name(pad), " (Geraet ", pad, ", GUID ", Input.get_joy_guid(pad), ")")


## Godot belegt "Bestaetigen" (ui_accept) von Haus aus nur mit Eingabe und Leertaste und
## "Zurueck" (ui_cancel) nur mit Esc. Damit die Menues mit dem Controller bedienbar sind,
## kommen hier A (bestaetigen) und B (zurueck) dazu - fuer alle Controller (device = -1).
func _map_menu_buttons() -> void:
	var extra := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B}
	for action: String in extra:
		var ev := InputEventJoypadButton.new()
		ev.device = -1
		ev.button_index = extra[action]
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)


func _on_joy_changed(device: int, connected: bool) -> void:
	print("Controller ", device, " ", ("verbunden: " + Input.get_joy_name(device)) if connected else "getrennt")
	assign(_count)


## Verteilt die angeschlossenen Controller auf die Spieler. Fehlt ein Controller,
## bekommt der Spieler eine Tastaturbelegung.
func assign(count: int) -> void:
	_count = count
	slots.clear()
	var pads := Input.get_connected_joypads()
	var key_kinds := [Kind.KEYS_A, Kind.KEYS_B]
	var next_keys := 0
	for i in count:
		if i < pads.size():
			# Im Einzelspiel darf zusaetzlich die Tastatur benutzt werden.
			slots.append({"kind": Kind.JOYPAD, "device": pads[i], "also_keys": count == 1})
		else:
			slots.append({"kind": key_kinds[mini(next_keys, 1)], "device": -1, "also_keys": false})
			next_keys += 1
	devices_changed.emit()


func set_invert(player: int, value: bool) -> void:
	invert[player] = value
	Save.set_setting("invert_p%d" % (player + 1), value)


func use_xr(player: int) -> void:
	if player < slots.size():
		slots[player]["kind"] = Kind.XR


func device_label(player: int) -> String:
	if player >= slots.size():
		return "-"
	var slot := slots[player]
	match slot["kind"]:
		Kind.JOYPAD:
			return "Controller %d (%s)" % [player + 1, Input.get_joy_name(slot["device"])]
		Kind.KEYS_A:
			return "Tastatur (WASD, Leertaste = Gas, Umschalt = Bremse)"
		Kind.KEYS_B:
			return "Tastatur (Pfeiltasten, Eingabe = Gas, Rücktaste = Bremse)"
		Kind.XR:
			return "VR-Controller"
	return "-"


## Lenkung: x > 0 = rechts, y > 0 = steigen.
func steer(player: int) -> Vector2:
	if player >= slots.size():
		return Vector2.ZERO
	var slot := slots[player]
	var v := Vector2.ZERO
	match slot["kind"]:
		Kind.JOYPAD:
			var d: int = slot["device"]
			v = Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
			if v.length() < DEADZONE:
				v = Vector2.ZERO
			else:
				v = v.normalized() * ((minf(v.length(), 1.0) - DEADZONE) / (1.0 - DEADZONE))
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT):
				v.x -= 1.0
			if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT):
				v.x += 1.0
			if slot["also_keys"]:
				v += _keys_a_steer() + _keys_b_steer()
		Kind.KEYS_A:
			v = _keys_a_steer()
		Kind.KEYS_B:
			v = _keys_b_steer()
		Kind.XR:
			# VR-Controller; ein zusaetzlich angeschlossenes Gamepad funktioniert ebenfalls.
			v = xr_state.get("steer", Vector2.ZERO)
			for pad in Input.get_connected_joypads():
				var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), -Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
				if stick.length() > DEADZONE:
					v += stick
	v = v.limit_length(1.0)
	if invert[mini(player, 1)]:
		v.y = -v.y
	return v


func throttle(player: int) -> float:
	if player >= slots.size():
		return 0.0
	var slot := slots[player]
	match slot["kind"]:
		Kind.JOYPAD:
			var d: int = slot["device"]
			var t := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
			if Input.is_joy_button_pressed(d, JOY_BUTTON_A):
				t = 1.0
			if slot["also_keys"] and (Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER)):
				t = 1.0
			return clampf(t, 0.0, 1.0)
		Kind.KEYS_A:
			return 1.0 if Input.is_physical_key_pressed(KEY_SPACE) else 0.0
		Kind.KEYS_B:
			return 1.0 if Input.is_physical_key_pressed(KEY_ENTER) else 0.0
		Kind.XR:
			var t := float(xr_state.get("throttle", 0.0))
			for pad in Input.get_connected_joypads():
				t = maxf(t, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT))
			return clampf(t, 0.0, 1.0)
	return 0.0


func brake(player: int) -> float:
	if player >= slots.size():
		return 0.0
	var slot := slots[player]
	match slot["kind"]:
		Kind.JOYPAD:
			var d: int = slot["device"]
			var t := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
			if Input.is_joy_button_pressed(d, JOY_BUTTON_B) or Input.is_joy_button_pressed(d, JOY_BUTTON_X):
				t = 1.0
			if slot["also_keys"] and (Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_BACKSPACE)):
				t = 1.0
			return clampf(t, 0.0, 1.0)
		Kind.KEYS_A:
			return 1.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 0.0
		Kind.KEYS_B:
			return 1.0 if Input.is_physical_key_pressed(KEY_BACKSPACE) else 0.0
		Kind.XR:
			var t := float(xr_state.get("brake", 0.0))
			for pad in Input.get_connected_joypads():
				t = maxf(t, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT))
			return clampf(t, 0.0, 1.0)
	return 0.0


func _keys_a_steer() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y -= 1.0
	return v


func _keys_b_steer() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_UP):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_DOWN):
		v.y -= 1.0
	return v


## Kurzes Vibrieren des Controllers eines Spielers.
func rumble(player: int, weak: float, strong: float, seconds: float) -> void:
	if player < slots.size() and slots[player]["kind"] == Kind.JOYPAD:
		Input.start_joy_vibration(slots[player]["device"], weak, strong, seconds)
