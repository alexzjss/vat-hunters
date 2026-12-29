extends CanvasLayer

## Menu principal: placas de rodovia sobre o Maverick numa estrada sem fim. Cada opção
## leva a câmera para dentro do carro, até o objeto dela: o mapa nas mãos (jogar solo), o
## rádio PX (multijogador), o painel (opções) e o botão das luzes (sair).

const UI := preload("res://scripts/ui_theme.gd")
const Backdrop := preload("res://scripts/ui/menu_backdrop.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const Options := preload("res://scripts/ui/options_panel.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Board := preload("res://scripts/ui/case_board.gd")
const Radio := preload("res://scripts/ui/radio_px.gd")
const Departure := preload("res://scripts/cinematics/departure.gd")
## Tamanho, em pixels, das telas desenhadas nos objetos do carro.
const SCREENS := {"map": Vector2i(1280, 720), "radio": Radio.PIXELS, "options": Options.PIXELS}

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
signal quit_requested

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
var _screens := {}
var _fade: ColorRect


func build(cases: Array, worker_url: String) -> void:
	_root = Control.new()
	_root.theme = UI.shared()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id: String in SCREENS:
		_screens[id] = _screen(SCREENS[id])

	board = Board.new()
	board.hide()
	_screens.map.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.build(cases)
	board.case_chosen.connect(func(index: int) -> void: case_chosen.emit(index))
	board.difficulty_chosen.connect(func(level: int) -> void: difficulty_chosen.emit(level))
	board.start_requested.connect(func() -> void: start_requested.emit())
	board.back_requested.connect(_leave_screen)

	radio = Radio.new()
	radio.theme = UI.shared()
	board.theme = UI.shared()
	radio.hide()
	_screens.radio.add_child(radio)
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

	_options = Options.new()
	_options.theme = UI.shared()
	_options.hide()
	_screens.options.add_child(_options)
	_options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_options.closed.connect(show_title)

	_show_backdrop()
	visibility_changed.connect(_on_visibility_changed)
	_build_title()
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_title.call_deferred()


func _screen(pixels: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = pixels
	view.transparent_bg = true
	view.gui_embed_subwindows = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	return view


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
			["Sair do jogo", _quit_game]]:
		var button := Sign.button(column, entry[0] + "   ➔", entry[1], 28, 320)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_notice = Sign.text(column, "", 15, Sign.AMBER)


## O menu sai de cena e começa a viagem até o caso.
func depart(index: int, destination: String, short: bool, coop: bool) -> void:
	cancel_departure()
	_title.hide()
	radio.hide()
	_options.hide()
	_go("title", true)
	_notice.text = ""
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


## Do lado de fora, com o nome do jogo e as placas.
func show_title() -> void:
	cancel_departure()
	board.hide()
	radio.hide()
	_options.hide()
	_title.show()
	_idle = 0.0
	_go("title")
	var buttons := _title.find_children("*", "Button", true, false)
	if not buttons.is_empty() and visible:
		(buttons[0] as Button).grab_focus()


## Aviso sob as placas (conexão perdida, saída do caso).
func notify(message: String) -> void:
	_notice.text = message


func open_board(mode: String, progress: Dictionary) -> void:
	_leave_title()
	radio.hide()
	_options.hide()
	board.open(mode, progress)
	_go("map")


func open_radio() -> void:
	_leave_title()
	board.hide()
	_options.hide()
	status.text = DEFAULT_STATUS
	_go("radio")
	radio.open()


func _leave_title() -> void:
	_title.hide()
	_notice.text = ""
	if _backdrop != null and _backdrop.touring:
		_backdrop.set_touring(false)


## Voltar do mapa ou do rádio; quem está na sala desliga a conexão.
func _leave_screen() -> void:
	var online := radio.visible or board.mode != "solo"
	show_title()
	if online:
		cancel_requested.emit()


func _open_options() -> void:
	_leave_title()
	board.hide()
	radio.hide()
	_options.show()
	_go("options")


## Apaga os faróis e fecha o jogo quando tudo escurece.
func _quit_game() -> void:
	_leave_title()
	_go("quit")
	quit_requested.emit()
	await get_tree().create_timer(Backdrop.MOVE_SECONDS * 2.0 + Backdrop.BACK_HOLD + Backdrop.LIGHTS_OUT_SECONDS + 0.2).timeout
	if _backdrop != null and _backdrop.view == "quit":
		get_tree().quit()


func _go(view: String, instant := false) -> void:
	for id: String in _screens:
		(_screens[id] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if id == view else SubViewport.UPDATE_DISABLED
	if _backdrop != null:
		_backdrop.go(view, instant)


func _process(_delta: float) -> void:
	if _backdrop == null:
		return
	_backdrop.still = bool(Settings.get_value("calm_menu"))
	_fade.color.a = maxf(_backdrop.crossing_dark(), _backdrop.dark())
	if departure != null:
		# No corte da viagem o mapa volta a abrir dentro do carro.
		if board.visible and _backdrop.view != "map":
			_go("map", true)
		return
	if _backdrop.view != "title":
		return
	_idle += _delta
	if _idle > IDLE_SECONDS and not _backdrop.touring and not _backdrop.still:
		_backdrop.set_touring(true)
		_title.hide()


func _input(event: InputEvent) -> void:
	if not visible or _backdrop == null or departure != null:
		return
	if not (event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton
			or event is InputEventJoypadButton):
		return
	_idle = 0.0
	if _backdrop.view == "title":
		if _backdrop.touring:
			_backdrop.set_touring(false)
			_title.show()
			get_viewport().set_input_as_handled()
		return
	if _backdrop.view != "quit":
		_screen_input(_backdrop.view, event)
	get_viewport().set_input_as_handled()


## Repassa o mouse e o teclado para a tela desenhada no objeto.
func _screen_input(view: String, event: InputEvent) -> void:
	var screen: SubViewport = _screens[view]
	var capturing: bool = view == "options" and not (_options.get("_waiting") as String).is_empty()
	if event.is_action_pressed("ui_cancel") and not capturing:
		if view == "options":
			show_title()
		else:
			_leave_screen()
		return
	var copy := event.duplicate() as InputEvent
	if copy is InputEventMouse:
		var at: Vector2 = _backdrop.surface_uv(view, event.position) * Vector2(screen.size)
		(copy as InputEventMouse).position = at
		(copy as InputEventMouse).global_position = at
	screen.push_input(copy, true)


func _show_backdrop() -> void:
	_backdrop = Backdrop.new()
	_root.add_child(_backdrop)
	_root.move_child(_backdrop, 0)
	for id: String in _screens:
		var content: Control = {"map": board, "radio": radio, "options": _options}[id]
		_backdrop.cabin.add_screen(id, (_screens[id] as SubViewport).get_texture(), SCREENS[id], content)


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
