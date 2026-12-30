extends CanvasLayer

## Aviso de violência na abertura, uma vez por sessão. Qualquer tecla segue.

const Sign := preload("res://scripts/ui/road_sign.gd")
const SECONDS := 7.0
const LOCK := 0.8

var _elapsed := 0.0
var _root: Control


func _ready() -> void:
	layer = 20
	_root = ColorRect.new()
	(_root as ColorRect).color = Color.BLACK
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	_root.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for line: Array in [["Este jogo tem violência crua, mortes e cenas perturbadoras.", 26], ["Não é recomendado para menores de 18 anos.", 20]]:
		var label := Sign.text(column, line[0], line[1])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _process(delta: float) -> void:
	_elapsed += delta
	_root.modulate.a = smoothstep(0.0, 0.5, SECONDS - _elapsed)
	if _elapsed >= SECONDS:
		queue_free()


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if _elapsed > LOCK and event.is_pressed() and not event.is_echo():
		_elapsed = maxf(_elapsed, SECONDS - 0.5)
