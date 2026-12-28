extends VBoxContainer
## Tela da ficha: escolhe um campo e depois um dos trechos grifados.

const UI := preload("res://scripts/ui_theme.gd")

signal answer_requested(field: String, text: String)
signal check_requested(stage: int)

var selected := ""
var _state: Dictionary = {}
var _seen := ""


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 6)


## `state`: {stages: [{title, solved, open, fields: [{id, label, value}]}], options}
func refresh(state: Dictionary) -> void:
	var key := str(state)
	if key == _seen:
		return
	_seen = key
	_state = state
	_rebuild()


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var open_fields: Array = []
	for stage: Dictionary in _state.stages:
		if stage.open and not stage.solved:
			open_fields = stage.fields
	if not open_fields.any(func(entry: Dictionary) -> bool: return entry.id == selected):
		selected = open_fields[0].id if not open_fields.is_empty() else ""
	# Os grifos ficam colados na etapa aberta; as folhas lacradas vêm depois.
	for i in range(_state.stages.size()):
		var stage: Dictionary = _state.stages[i]
		UI.label(self, stage.title.to_upper() + ("   ■ CONFERE" if stage.solved else ""), 15, UI.STAMP_RED, true)
		if not stage.open:
			UI.label(self, "Folha ainda lacrada.", 12, UI.FADED_INK)
			continue
		if stage.solved:
			for entry: Dictionary in stage.fields:
				_wrapped("%s: %s" % [entry.label, entry.value], 13, UI.INK)
			continue
		for entry: Dictionary in stage.fields:
			_field_line(entry)
		_options()
		var number := i + 1
		_button(self, "Conferir ficha", func() -> void: check_requested.emit(number)).name = "Check"


func _field_line(entry: Dictionary) -> void:
	var id: String = entry.id
	var value: String = entry.value if not entry.value.is_empty() else "________"
	var line := _button(self, "%s %s: %s" % ["▸" if id == selected else "  ", entry.label, value],
		func() -> void:
			selected = id
			_rebuild.call_deferred())
	line.alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.name = "Field_" + id


func _options() -> void:
	UI.label(self, "SEUS GRIFOS — clique para preencher o campo marcado", 11, UI.FADED_INK)
	if _state.options.is_empty():
		_wrapped("Grifem trechos curtos nos documentos: eles viram as respostas possíveis.", 12, UI.FADED_INK)
		return
	var flow := HFlowContainer.new()
	flow.name = "Options"
	add_child(flow)
	for option: String in _state.options:
		_button(flow, option, func() -> void: _choose(option))


## Preenche o campo marcado e passa para o próximo ainda em branco.
func _choose(option: String) -> void:
	var filled := selected
	for stage: Dictionary in _state.stages:
		if stage.open and not stage.solved:
			for entry: Dictionary in stage.fields:
				if entry.id != filled and entry.value.is_empty():
					selected = entry.id
					break
	answer_requested.emit(filled, option)
	_rebuild.call_deferred()


func _wrapped(text: String, size_px: int, tint: Color) -> void:
	var label := UI.label(self, text, size_px, tint)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _button(parent: Control, text: String, pressed: Callable) -> Button:
	var button := UI.button(parent, text, pressed)
	button.add_theme_font_size_override("font_size", 13)
	button.focus_mode = Control.FOCUS_NONE
	return button
