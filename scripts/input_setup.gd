class_name InputSetup
extends RefCounted
## Builds the input map at runtime so keyboard and gamepad defaults live in
## code and player rebinds (keyboard) can be stored in settings.

const ACTIONS := {
	"move_forward": [KEY_W, [JOY_AXIS_LEFT_Y, -1.0]],
	"move_back": [KEY_S, [JOY_AXIS_LEFT_Y, 1.0]],
	"move_left": [KEY_A, [JOY_AXIS_LEFT_X, -1.0]],
	"move_right": [KEY_D, [JOY_AXIS_LEFT_X, 1.0]],
	"look_left": [null, [JOY_AXIS_RIGHT_X, -1.0]],
	"look_right": [null, [JOY_AXIS_RIGHT_X, 1.0]],
	"look_up": [null, [JOY_AXIS_RIGHT_Y, -1.0]],
	"look_down": [null, [JOY_AXIS_RIGHT_Y, 1.0]],
	"jump": [KEY_SPACE, JOY_BUTTON_A],
	"sprint": [KEY_SHIFT, JOY_BUTTON_LEFT_STICK],
	"crouch": [KEY_CTRL, JOY_BUTTON_RIGHT_STICK],
	"interact": [KEY_E, JOY_BUTTON_X],
	"phone": [KEY_TAB, JOY_BUTTON_BACK],
	"pause": [KEY_ESCAPE, JOY_BUTTON_START],
	"inventory": [KEY_I, JOY_BUTTON_Y],
	"vehicle": [KEY_F, JOY_BUTTON_B],
	"camera": [KEY_V, JOY_BUTTON_DPAD_UP],
	"build": [KEY_B, JOY_BUTTON_DPAD_DOWN],
	"attack": [null, [JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"flashlight": [KEY_L, null],
	"reload": [KEY_R, JOY_BUTTON_DPAD_LEFT],
	"aim": [null, [JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"hotbar_next": [null, JOY_BUTTON_RIGHT_SHOULDER],
	"hotbar_prev": [null, JOY_BUTTON_LEFT_SHOULDER],
	"debug_overlay": [KEY_F3, null],
	"quick_save": [KEY_F5, null],
	"quick_load": [KEY_F9, null],
	"debug_skip_hour": [KEY_F6, null],
	"debug_money": [KEY_F7, null],
}
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "crouch", "interact", "phone", "inventory", "vehicle", "camera", "build", "reload", "flashlight"]

static func setup(bindings: Dictionary = {}) -> void:
	for action in ACTIONS:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.25)
		var spec: Array = ACTIONS[action]
		var key: Variant = spec[0]
		if bindings.has(action):
			key = int(bindings[action])
		if key != null:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(key)
			InputMap.action_add_event(action, ev)
		var pad: Variant = spec[1]
		if pad is Array:
			var jm := InputEventJoypadMotion.new()
			jm.axis = int(pad[0])
			jm.axis_value = float(pad[1])
			InputMap.action_add_event(action, jm)
		elif pad != null:
			var jb := InputEventJoypadButton.new()
			jb.button_index = int(pad)
			InputMap.action_add_event(action, jb)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	var rclick := InputEventMouseButton.new()
	rclick.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("aim", rclick)
	for i in 9:
		var a := "hotbar_%d" % (i + 1)
		if InputMap.has_action(a):
			InputMap.erase_action(a)
		InputMap.add_action(a)
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_1 + i
		InputMap.action_add_event(a, ev)

static func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
	return "-"
