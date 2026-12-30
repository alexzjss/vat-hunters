## As ações de dirigir, em teclado e gamepad. Criadas em tempo de execução para o
## project.godot, que é de todas as seções, não precisar mudar.
extends RefCounted

const KEYS := {
	"car_handbrake": [KEY_SPACE], "car_lights": [KEY_F], "car_horn": [KEY_H],
	"car_swap": [KEY_C], "car_window": [KEY_V], "paper_map": [KEY_M], "car_radio": [KEY_R],
}
const PADS := {
	"car_handbrake": [JOY_BUTTON_B], "car_lights": [JOY_BUTTON_DPAD_UP], "car_horn": [JOY_BUTTON_LEFT_STICK],
	"car_swap": [JOY_BUTTON_DPAD_RIGHT], "car_window": [JOY_BUTTON_DPAD_LEFT], "paper_map": [JOY_BUTTON_BACK],
	"car_radio": [JOY_BUTTON_DPAD_DOWN], "interact": [JOY_BUTTON_A], "flashlight": [JOY_BUTTON_Y],
	"sprint": [JOY_BUTTON_LEFT_SHOULDER],
}
## [ação, eixo, sentido]
const AXES := [
	["car_throttle", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["car_brake", JOY_AXIS_TRIGGER_LEFT, 1.0],
	["car_left", JOY_AXIS_LEFT_X, -1.0], ["car_right", JOY_AXIS_LEFT_X, 1.0],
	["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_forward", JOY_AXIS_LEFT_Y, -1.0], ["move_back", JOY_AXIS_LEFT_Y, 1.0],
	["look_left", JOY_AXIS_RIGHT_X, -1.0], ["look_right", JOY_AXIS_RIGHT_X, 1.0],
	["look_up", JOY_AXIS_RIGHT_Y, -1.0], ["look_down", JOY_AXIS_RIGHT_Y, 1.0],
]
const DRIVE_KEYS := {"car_throttle": KEY_W, "car_brake": KEY_S, "car_left": KEY_A, "car_right": KEY_D}

static var _done := false


static func ensure() -> void:
	if _done:
		return
	_done = true
	for action: String in KEYS:
		for key: Key in KEYS[action]:
			_key(action, key)
	for action: String in DRIVE_KEYS:
		_key(action, DRIVE_KEYS[action])
	for action: String in PADS:
		for button: JoyButton in PADS[action]:
			var event := InputEventJoypadButton.new()
			event.button_index = button
			event.device = -1
			_bind(action, event)
	for entry: Array in AXES:
		var event := InputEventJoypadMotion.new()
		event.axis = entry[1]
		event.axis_value = entry[2]
		event.device = -1
		_bind(entry[0], event)


static func _key(action: String, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	_bind(action, event)


static func _bind(action: String, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.12)
	InputMap.action_add_event(action, event)
