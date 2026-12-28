extends Control

## O rádio PX do painel: o código da sala é a frequência.

const Sign := preload("res://scripts/ui/road_sign.gd")
const UI := preload("res://scripts/ui_theme.gd")

const CASE := Color("#171A1C")
const METAL := Color("#8B9094")
const GLASS := Color("#1D2B14")
const DIGITS := Color("#B8F060")

signal host_online_requested
signal join_online_requested
signal host_lan_requested
signal join_lan_requested
signal back_requested

var address: LineEdit
var worker: LineEdit
var code: LineEdit
var room: LineEdit
var status: Label
var _advanced: VBoxContainer
var _needle: Control


func build(worker_url: String, idle_status: String) -> void:
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body := PanelContainer.new()
	body.custom_minimum_size.x = 620
	var shell := Sign.plate(CASE, METAL, 4, 26, 18)
	body.add_theme_stylebox_override("panel", shell)
	middle.add_child(body)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	body.add_child(column)
	Sign.text(column, "RÁDIO PX  •  FAIXA DO CIDADÃO", 14, Sign.AMBER)

	_needle = Control.new()
	_needle.custom_minimum_size.y = 34
	_needle.draw.connect(_draw_scale)
	column.add_child(_needle)

	room = _lcd(column, "- - - - - -", 40)
	room.editable = false
	room.tooltip_text = "Frequência da sua sala: passe ao parceiro"

	Sign.button(column, "Abrir frequência", func() -> void: host_online_requested.emit(), 22)
	var tune := HBoxContainer.new()
	tune.add_theme_constant_override("separation", 10)
	column.add_child(tune)
	code = _lcd(tune, "", 22)
	code.placeholder_text = "Frequência do parceiro"
	code.max_length = 6
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.text_submitted.connect(func(_value: String) -> void: join_online_requested.emit())
	code.text_changed.connect(func(_value: String) -> void: _needle.queue_redraw())
	Sign.button(tune, "Sintonizar", func() -> void: join_online_requested.emit(), 22)

	status = Sign.text(column, idle_status, 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(560, 40)

	_advanced = VBoxContainer.new()
	_advanced.add_theme_constant_override("separation", 8)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	Sign.button(foot, "‹ Desligar e voltar", func() -> void: back_requested.emit(), 16)
	Sign.button(foot, "Rede local e avançado", func() -> void: _advanced.visible = not _advanced.visible, 16)
	column.add_child(_advanced)
	_advanced.hide()
	Sign.text(_advanced, "REDE LOCAL  /  UDP 24680", 12, METAL)
	address = _lcd(_advanced, "127.0.0.1", 16)
	address.placeholder_text = "Endereço do host"
	var lan := HBoxContainer.new()
	lan.add_theme_constant_override("separation", 10)
	_advanced.add_child(lan)
	Sign.button(lan, "Hospedar na LAN", func() -> void: host_lan_requested.emit(), 16)
	Sign.button(lan, "Entrar na LAN", func() -> void: join_lan_requested.emit(), 16)
	Sign.text(_advanced, "SINALIZAÇÃO ONLINE  /  WEBRTC WORKER", 12, METAL)
	worker = _lcd(_advanced, worker_url, 14)
	worker.placeholder_text = "https://seu-worker.workers.dev"


func open() -> void:
	room.text = "- - - - - -"
	_needle.queue_redraw()
	show()
	code.grab_focus()


func set_frequency(value: String) -> void:
	room.text = value
	_needle.queue_redraw()


func _lcd(parent: Control, value: String, size_px: int) -> LineEdit:
	var field := LineEdit.new()
	field.text = value
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", UI.title_font())
	field.add_theme_font_size_override("font_size", size_px)
	for role in ["font_color", "font_uneditable_color", "caret_color"]:
		field.add_theme_color_override(role, DIGITS)
	field.add_theme_color_override("font_placeholder_color", Color(DIGITS, 0.45))
	var glass := Sign.plate(GLASS, Color(METAL, 0.7), 2, 12, 6)
	field.add_theme_stylebox_override("normal", glass)
	field.add_theme_stylebox_override("read_only", glass)
	field.add_theme_stylebox_override("focus", Sign.plate(Color.TRANSPARENT, Sign.AMBER, 3))
	parent.add_child(field)
	return field


## A régua do dial; o ponteiro anda conforme o que está sintonizado.
func _draw_scale() -> void:
	var wide := _needle.size.x
	for i in range(41):
		var x := 4.0 + (wide - 8.0) * i / 40.0
		_needle.draw_line(Vector2(x, 18), Vector2(x, 24 if i % 5 else 32), METAL, 1.0)
		if i % 10 == 0:
			_needle.draw_string(UI.title_font(), Vector2(x - 8, 14), str(26 + i / 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, METAL)
	var tuned := room.text if not room.text.begins_with("-") else code.text
	var at := 0.5 if tuned.is_empty() else float(absi(tuned.to_upper().hash()) % 1000) / 1000.0
	var needle := 4.0 + (wide - 8.0) * at
	_needle.draw_line(Vector2(needle, 0), Vector2(needle, 34), Color("#E0432E"), 3.0)
