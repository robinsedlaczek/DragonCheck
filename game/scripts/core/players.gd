extends Node
## Input per player. Each player is assigned a device and is read directly
## from that device, so that two controllers stay cleanly separated.

enum Kind { JOYPAD, KEYS_A, KEYS_B, XR }

signal devices_changed

const DEADZONE := 0.2

var slots: Array[Dictionary] = []
## Invert "stick up", separately per player (index 0 = player 1).
var invert: Array[bool] = [false, false]
## Set by the VrRig in VR mode: {"steer": Vector2, "throttle": float, "brake": float}
var xr_state: Dictionary = {}

var _count := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The former shared value "invert_y" serves as the default for player 1.
	invert[0] = bool(Save.setting("invert_p1", Save.setting("invert_y", false)))
	invert[1] = bool(Save.setting("invert_p2", false))
	Input.joy_connection_changed.connect(_on_joy_changed)
	_map_menu_buttons()
	assign(1)
	for pad in Input.get_connected_joypads():
		print("Controller detected: ", Input.get_joy_name(pad), " (device ", pad, ", GUID ", Input.get_joy_guid(pad), ")")


## By default Godot binds "confirm" (ui_accept) only to Enter and Space and
## "back" (ui_cancel) only to Esc. So that the menus can be operated with the controller,
## A (confirm) and B (back) are added here - for all controllers (device = -1).
func _map_menu_buttons() -> void:
	var extra := {"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B}
	for action: String in extra:
		var ev := InputEventJoypadButton.new()
		ev.device = -1
		ev.button_index = extra[action]
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)


func _on_joy_changed(device: int, connected: bool) -> void:
	print("Controller ", device, " ", ("connected: " + Input.get_joy_name(device)) if connected else "disconnected")
	assign(_count)


## Distributes the connected controllers among the players. If a controller is missing,
## the player gets a keyboard layout.
func assign(count: int) -> void:
	_count = count
	slots.clear()
	var pads := Input.get_connected_joypads()
	var key_kinds := [Kind.KEYS_A, Kind.KEYS_B]
	var next_keys := 0
	for i in count:
		if i < pads.size():
			# In single player the keyboard may be used in addition.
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
			return "Tastatur (WASD, Leertaste = Gas, Umschalt = Bremse, F = Speien, C = Ansicht)"
		Kind.KEYS_B:
			return "Tastatur (Pfeiltasten, Eingabe = Gas, Rücktaste = Bremse, Ende = Speien, Bild ab = Ansicht)"
		Kind.XR:
			return "VR-Controller"
	return "-"


## Steering: x > 0 = right, y > 0 = climb.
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
			# VR controllers; an additionally connected gamepad works as well.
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
			# B or X. (LT was the brake up to version 1.5; it now triggers the breath.)
			var d: int = slot["device"]
			var t := 0.0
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
				if Input.is_joy_button_pressed(pad, JOY_BUTTON_B) or Input.is_joy_button_pressed(pad, JOY_BUTTON_X):
					t = 1.0
			return clampf(t, 0.0, 1.0)
	return 0.0


## Breathing fire or ice: LT on the controller, F or End on the keyboard.
func breath(player: int) -> bool:
	if player >= slots.size():
		return false
	var slot := slots[player]
	match slot["kind"]:
		Kind.JOYPAD:
			var d: int = slot["device"]
			if Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.3:
				return true
			return slot["also_keys"] and (Input.is_physical_key_pressed(KEY_F) or Input.is_physical_key_pressed(KEY_END))
		Kind.KEYS_A:
			return Input.is_physical_key_pressed(KEY_F)
		Kind.KEYS_B:
			return Input.is_physical_key_pressed(KEY_END)
		Kind.XR:
			if bool(xr_state.get("breath", false)):
				return true
			for pad in Input.get_connected_joypads():
				if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.3:
					return true
	return false


## Which player an input event asks to change the camera perspective for: RB on that player's
## controller, C (keyboard layout 1) or Page Down (keyboard layout 2). -1 if the event is none of these.
func view_player(event: InputEvent) -> int:
	if event is InputEventJoypadButton:
		if not event.pressed or event.button_index != JOY_BUTTON_RIGHT_SHOULDER:
			return -1
		for i in slots.size():
			if slots[i]["kind"] == Kind.JOYPAD and slots[i]["device"] == event.device:
				return i
		for i in slots.size():
			if slots[i]["kind"] == Kind.XR:
				return i
		return -1
	if event is InputEventKey and event.pressed and not event.echo:
		var want := Kind.KEYS_A if event.physical_keycode == KEY_C else (Kind.KEYS_B if event.physical_keycode == KEY_PAGEDOWN else -1)
		if want == -1:
			return -1
		for i in slots.size():
			if slots[i]["kind"] == want or (slots[i]["kind"] == Kind.JOYPAD and slots[i]["also_keys"]):
				return i
	return -1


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


## Short vibration of a player's controller.
func rumble(player: int, weak: float, strong: float, seconds: float) -> void:
	if player < slots.size() and slots[player]["kind"] == Kind.JOYPAD:
		Input.start_joy_vibration(slots[player]["device"], weak, strong, seconds)
