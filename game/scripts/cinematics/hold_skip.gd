extends Control

## "Segure para pular": enche enquanto Espaço ou E estiverem apertados.

const Sign := preload("res://scripts/ui/road_sign.gd")
const HOLD_SECONDS := 1.0

signal held

var progress := 0.0
var done := false
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -380
	offset_top = -64
	offset_right = -28
	offset_bottom = -20
	_label = Sign.text(self, "Segure [Espaço] para pular", 14)
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)


func set_note(text: String) -> void:
	_label.text = text


func _process(delta: float) -> void:
	if done:
		return
	var pressing := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_E)
	progress = clampf(progress + (delta if pressing else -delta * 2.0) / HOLD_SECONDS, 0.0, 1.0)
	queue_redraw()
	if progress >= 1.0:
		complete()


func complete() -> void:
	if done:
		return
	done = true
	progress = 1.0
	queue_redraw()
	held.emit()


func _draw() -> void:
	var bar := Rect2(size.x - 220, 26, 220, 5)
	# Fundo para ler também em cima do mapa claro.
	draw_rect(Rect2(size.x - 236, -4, 244, 42), Color(0, 0, 0, 0.6))
	draw_rect(bar, Color(1, 1, 1, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * progress, bar.size.y)), Sign.AMBER)
