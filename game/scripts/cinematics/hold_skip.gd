extends Control

## "Segure para pular": enche enquanto Espaço ou E estiverem apertados.

const Sign := preload("res://scripts/ui/road_sign.gd")
const KeyPrompt := preload("res://scripts/ui/key_prompt.gd")
const HOLD_SECONDS := 1.0

signal held

var progress := 0.0
var done := false
var _label: Label
var _keys: KeyPrompt


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -160
	offset_right = 160
	offset_top = -92
	offset_bottom = -6
	_keys = KeyPrompt.new()
	add_child(_keys)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_keys.offset_top = 14
	_keys.show_keys(PackedStringArray(["ESPAÇO"]), KeyPrompt.Mode.HOLD, 0.0)
	_label = Sign.text(self, "", 12)
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)


## Na dupla, só lembra que os dois precisam segurar.
func set_note(text: String) -> void:
	_label.text = text


func _process(delta: float) -> void:
	if done:
		return
	var pressing := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E)
	progress = clampf(progress + (delta if pressing else -delta * 2.0) / HOLD_SECONDS, 0.0, 1.0)
	_keys.progress = progress
	if progress >= 1.0:
		complete()


func complete() -> void:
	if done:
		return
	done = true
	progress = 1.0
	_keys.progress = progress
	held.emit()
