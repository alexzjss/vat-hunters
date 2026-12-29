extends Control

## A frente do rádio PX no painel: o código da sala é a frequência.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Style := preload("res://scripts/ui/car_style.gd")

const METAL := Color("#C9CBC6")
const PIXELS := Vector2i(800, 500)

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
var _main: VBoxContainer
var _needle: Control


func build(worker_url: String, idle_status: String) -> void:
	var face := TextureRect.new()
	face.texture = Style.texture("black_metal")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 22)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	# O dial aceso, com a régua de canais e o ponteiro.
	_needle = Control.new()
	_needle.custom_minimum_size.y = 84
	_needle.draw.connect(_draw_scale)
	column.add_child(_needle)

	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 10)
	_main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_main)
	room = _field(_main, "- - - - - -", 52)
	room.editable = false
	room.tooltip_text = "Frequência da sua sala: passe ao parceiro"
	Style.key(_main, "ABRIR FREQUÊNCIA", func() -> void: host_online_requested.emit(), 28)
	var tune := HBoxContainer.new()
	tune.add_theme_constant_override("separation", 10)
	_main.add_child(tune)
	code = _field(tune, "", 28)
	code.placeholder_text = "Frequência do parceiro"
	code.max_length = 6
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.text_submitted.connect(func(_value: String) -> void: join_online_requested.emit())
	code.text_changed.connect(func(_value: String) -> void: _needle.queue_redraw())
	Style.key(tune, "SINTONIZAR", func() -> void: join_online_requested.emit(), 28, 220)

	_advanced = VBoxContainer.new()
	_advanced.add_theme_constant_override("separation", 6)
	_advanced.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_advanced.hide()
	column.add_child(_advanced)
	Style.tape(_advanced, "Rede local  /  UDP 24680", 16)
	address = _field(_advanced, "127.0.0.1", 22)
	address.placeholder_text = "Endereço do host"
	var lan := HBoxContainer.new()
	lan.add_theme_constant_override("separation", 10)
	_advanced.add_child(lan)
	Style.key(lan, "HOSPEDAR NA LAN", func() -> void: host_lan_requested.emit(), 22)
	Style.key(lan, "ENTRAR NA LAN", func() -> void: join_lan_requested.emit(), 22)
	Style.tape(_advanced, "Sinalização online  /  WebRTC", 16)
	worker = _field(_advanced, worker_url, 18)
	worker.placeholder_text = "https://seu-worker.workers.dev"

	status = Sign.text(column, idle_status, 18, Style.AMBER)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(700, 46)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	Style.key(foot, "‹ DESLIGAR", func() -> void: back_requested.emit(), 22, 220)
	var rest := Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(rest)
	Style.key(foot, "REDE LOCAL", func() -> void:
		_advanced.visible = not _advanced.visible
		_main.visible = not _advanced.visible, 22, 220)


func open() -> void:
	room.text = "- - - - - -"
	_needle.queue_redraw()
	show()
	if code.is_visible_in_tree():
		code.grab_focus()


func set_frequency(value: String) -> void:
	room.text = value
	_needle.queue_redraw()


func _field(parent: Control, value: String, size_px: int) -> LineEdit:
	var field := LineEdit.new()
	field.text = value
	Style.window(field, size_px)
	parent.add_child(field)
	return field


## A régua do dial; o ponteiro anda conforme o que está sintonizado.
func _draw_scale() -> void:
	var wide := _needle.size.x
	var font := Sign.font()
	_needle.draw_rect(Rect2(0, 0, wide, 84), Color("#140e06"))
	_needle.draw_rect(Rect2(4, 4, wide - 8, 76), Color(Style.AMBER, 0.13))
	_needle.draw_rect(Rect2(0, 0, wide, 84), METAL, false, 4.0)
	_needle.draw_string(font, Vector2(16, 24), "PX  •  FAIXA DO CIDADÃO", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.AMBER)
	for i in range(41):
		var x := 16.0 + (wide - 32.0) * i / 40.0
		_needle.draw_line(Vector2(x, 54), Vector2(x, 62 if i % 5 else 74), Style.AMBER, 2.0)
		if i % 10 == 0:
			_needle.draw_string(font, Vector2(x - 8, 48), str(26 + i / 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.AMBER)
	var tuned := room.text if not room.text.begins_with("-") else code.text
	var at := 0.5 if tuned.is_empty() else float(absi(tuned.to_upper().hash()) % 1000) / 1000.0
	var needle := 16.0 + (wide - 32.0) * at
	_needle.draw_line(Vector2(needle, 8), Vector2(needle, 78), Color("#E0432E"), 4.0)
