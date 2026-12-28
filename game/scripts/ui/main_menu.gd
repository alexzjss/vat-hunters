extends CanvasLayer

## Menu principal: placas de rodovia sobre o Maverick numa estrada sem fim.
## "Jogar solo" abre o quadro de casos; "Multijogador" passa antes pelo rádio PX.

const UI := preload("res://scripts/ui_theme.gd")
const Backdrop := preload("res://scripts/ui/menu_backdrop.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const Options := preload("res://scripts/ui/options_panel.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Board := preload("res://scripts/ui/case_board.gd")
const Radio := preload("res://scripts/ui/radio_px.gd")
const Departure := preload("res://scripts/cinematics/departure.gd")

## Parado por este tempo, o menu some e a câmera passeia.
const IDLE_SECONDS := 25.0
const DEFAULT_STATUS := "Quando o parceiro entrar, o anfitrião escolhe o caso."

signal case_chosen(index: int)
signal difficulty_chosen(level: int)
signal solo_opened
signal start_requested
signal host_online_requested
signal join_online_requested
signal host_lan_requested
signal join_lan_requested
signal cancel_requested
signal departure_finished
signal departure_skip_held

var address: LineEdit
var worker: LineEdit
var code: LineEdit
var room: LineEdit
var status: Label
var board: Board
var radio: Radio
var _root: Control
var _backdrop: Control
var _title: Control
var _options: Control
var _notice: Label
var _idle := 0.0
var departure: Departure


func build(cases: Array, worker_url: String) -> void:
	_root = Control.new()
	_root.theme = UI.shared()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_backdrop()
	visibility_changed.connect(_on_visibility_changed)
	_build_title()

	board = Board.new()
	board.hide()
	_root.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.build(cases)
	board.case_chosen.connect(func(index: int) -> void: case_chosen.emit(index))
	board.difficulty_chosen.connect(func(level: int) -> void: difficulty_chosen.emit(level))
	board.start_requested.connect(func() -> void: start_requested.emit())
	board.back_requested.connect(_leave_screen)

	radio = Radio.new()
	radio.hide()
	_root.add_child(radio)
	radio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radio.build(worker_url, DEFAULT_STATUS)
	radio.host_online_requested.connect(func() -> void: host_online_requested.emit())
	radio.join_online_requested.connect(func() -> void: join_online_requested.emit())
	radio.host_lan_requested.connect(func() -> void: host_lan_requested.emit())
	radio.join_lan_requested.connect(func() -> void: join_lan_requested.emit())
	radio.back_requested.connect(_leave_screen)
	address = radio.address
	worker = radio.worker
	code = radio.code
	room = radio.room
	status = radio.status

	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options = Options.new()
	_options.hide()
	middle.add_child(_options)
	_options.closed.connect(show_title)
	show_title.call_deferred()


func _build_title() -> void:
	var margin := MarginContainer.new()
	_title = margin
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var shield := PanelContainer.new()
	shield.add_theme_stylebox_override("panel", Sign.plate(Sign.GREEN, Sign.WHITE, 4, 30, 14))
	column.add_child(shield)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -6)
	shield.add_child(names)
	Sign.text(names, "ROTA VF-17", 17, Sign.AMBER)
	Sign.text(names, "VAT HUNTERS", 66)

	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	column.add_child(gap)
	for entry: Array in [["Jogar solo", func() -> void: solo_opened.emit()],
			["Multijogador", open_radio],
			["Opções", _open_options],
			["Sair do jogo", func() -> void: get_tree().quit()]]:
		var button := Sign.button(column, entry[0] + "   ➔", entry[1], 28, 320)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_notice = Sign.text(column, "", 15, Sign.AMBER)


## O menu sai de cena e começa a viagem até o caso.
func depart(index: int, destination: String, short: bool, coop: bool) -> void:
	cancel_departure()
	_title.hide()
	radio.hide()
	_options.hide()
	departure = Departure.new()
	add_child(departure)
	departure.finished.connect(func() -> void: departure_finished.emit())
	departure.skip_held.connect(func() -> void: departure_skip_held.emit())
	departure.start(_backdrop, board, index, destination, short, coop)


func cancel_departure() -> void:
	if departure != null:
		departure.queue_free()
		departure = null
		# A cena da estrada volta ao normal.
		if _backdrop != null:
			_backdrop.queue_free()
			_show_backdrop()


func show_title() -> void:
	cancel_departure()
	board.hide()
	radio.hide()
	_options.hide()
	_title.show()
	_idle = 0.0
	var first := _title.find_children("*", "Button", true, false)
	if not first.is_empty():
		(first[0] as Button).grab_focus()


## Aviso sob as placas do título (conexão perdida, saída do caso).
func notify(message: String) -> void:
	_notice.text = message


func open_board(mode: String, progress: Dictionary) -> void:
	_leave_title()
	radio.hide()
	board.open(mode, progress)


func open_radio() -> void:
	_leave_title()
	board.hide()
	status.text = DEFAULT_STATUS
	radio.open()


func _leave_title() -> void:
	_title.hide()
	_options.hide()
	_notice.text = ""
	if _backdrop != null and _backdrop.touring:
		_backdrop.set_touring(false)


## Voltar do quadro ou do rádio; quem está na sala desliga a conexão.
func _leave_screen() -> void:
	var online := radio.visible or board.mode != "solo"
	show_title()
	if online:
		cancel_requested.emit()


func _open_options() -> void:
	_title.hide()
	_options.show()


func _process(delta: float) -> void:
	if _backdrop == null or departure != null:
		return
	_backdrop.still = bool(Settings.get_value("calm_menu"))
	if not _title.visible and not _backdrop.touring:
		return
	_idle += delta
	if _idle > IDLE_SECONDS and not _backdrop.touring and not _backdrop.still:
		_backdrop.set_touring(true)
		_title.hide()


func _input(event: InputEvent) -> void:
	if not visible or _backdrop == null or departure != null:
		return
	if not (event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton):
		return
	_idle = 0.0
	if _backdrop.touring:
		_backdrop.set_touring(false)
		show_title()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not _title.visible:
		if _options.visible:
			show_title()
		else:
			_leave_screen()
		get_viewport().set_input_as_handled()


func _show_backdrop() -> void:
	_backdrop = Backdrop.new()
	_root.add_child(_backdrop)
	_root.move_child(_backdrop, 0)


## A cena 3D sai da memória durante o caso e volta junto com o menu.
func _on_visibility_changed() -> void:
	if not visible and departure != null:
		departure.queue_free()
		departure = null
	if not visible and _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	elif visible and _backdrop == null:
		_show_backdrop()
		show_title()
