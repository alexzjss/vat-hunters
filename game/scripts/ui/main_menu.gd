extends CanvasLayer

## Menu principal: o Maverick parado na beira da estrada, com o outdoor do jogo e um
## poste de setas. Cada opção leva a câmera para dentro do carro, até o objeto dela: o
## mapa sobre o painel (jogar solo), o
## rádio PX (multijogador), o painel (opções) e o botão das luzes (sair).

const UI := preload("res://scripts/ui_theme.gd")
const Backdrop := preload("res://scripts/ui/menu_backdrop.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const Options := preload("res://scripts/ui/options_panel.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Board := preload("res://scripts/ui/case_board.gd")
const Radio := preload("res://scripts/ui/radio_px.gd")
const Folders := preload("res://scripts/campaign/campaign_folders.gd")
const CampaignDeparture := preload("res://scripts/campaign/campaign_departure.gd")
const Departure := preload("res://scripts/cinematics/departure.gd")
## Tamanho, em pixels, das telas desenhadas nos objetos do carro.
const SCREENS := {"map": Vector2i(1280, 720), "radio": Radio.PIXELS, "options": Options.PIXELS}

const DEFAULT_STATUS := "Quando o parceiro entrar, o anfitrião escolhe o caso."
const CAMPAIGN_STATUS := "Quando o parceiro entrar, o anfitrião escolhe a campanha."

signal case_chosen(index: int)
signal continue_requested
signal campaigns_opened
signal folder_opened(slot: int)
signal folder_created(slot: int, hunter: int, carry: bool)
signal folder_erased(slot: int)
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
## Com a campanha ligada, o mapa mostra as pastas e o poste ganha uma seta.
var campaign := false
var folders: Folders
var radio: Radio
var _root: Control
var _backdrop: Control
var _title: Control
var _options: Control
var _notice: Label
var _buttons: Array[Button] = []
## A viagem em curso: departure.gd ou campaign_departure.gd.
var departure: Node
var _on_the_road := false
var _screens := {}
var _fade: ColorRect
var _loading: ColorRect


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
	board.start_requested.connect(func() -> void: start_requested.emit())
	board.back_requested.connect(_leave_screen)

	folders = Folders.new()
	folders.hide()
	_screens.map.add_child(folders)
	folders.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folders.build()
	folders.opened.connect(func(slot: int) -> void: folder_opened.emit(slot))
	folders.created.connect(func(slot: int, hunter: int, carry: bool) -> void: folder_created.emit(slot, hunter, carry))
	folders.erased.connect(func(slot: int) -> void: folder_erased.emit(slot))
	folders.back_requested.connect(_leave_screen)

	radio = Radio.new()
	radio.theme = UI.shared()
	board.theme = UI.shared()
	radio.hide()
	_screens.radio.add_child(radio)
	radio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radio.build(worker_url, CAMPAIGN_STATUS if campaign else DEFAULT_STATUS)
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
	get_tree().root.size_changed.connect(_fit_screens)
	_fit_screens()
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
	view.size_2d_override = pixels
	view.size_2d_override_stretch = true
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	return view


## Texto das telas do carro: desenhado com folga sobre os pixels da janela, para não
## serrilhar no papel inclinado. O layout continua nas medidas de SCREENS.
func _fit_screens() -> void:
	var factor := clampf(get_tree().root.get_final_transform().get_scale().x * 1.25, 1.0, 2.0)
	for id: String in _screens:
		(_screens[id] as SubViewport).size = Vector2i((Vector2(SCREENS[id]) * factor).round())


## Botões invisíveis em cima das setas do poste: dão o mouse, o teclado e o controle.
func _build_title() -> void:
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title)
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var actions := [func() -> void: solo_opened.emit(), open_radio, _open_options, _quit_game]
	var options := Backdrop.OPTIONS
	if campaign:
		actions = [func() -> void: continue_requested.emit(), func() -> void: campaigns_opened.emit(), open_radio, _open_options, _quit_game]
		options = Backdrop.CAMPAIGN_OPTIONS
	for i in range(options.size()):
		var button := Button.new()
		button.text = options[i]
		for style: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		for role: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(role, Color.TRANSPARENT)
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(actions[i])
		_title.add_child(button)
		_buttons.append(button)
	for i in range(_buttons.size()):
		_buttons[i].focus_neighbor_top = _buttons[i].get_path_to(_buttons[wrapi(i - 1, 0, _buttons.size())])
		_buttons[i].focus_neighbor_bottom = _buttons[i].get_path_to(_buttons[wrapi(i + 1, 0, _buttons.size())])
	_notice = Sign.text(_title, "", 18, Sign.AMBER)
	_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	_notice.grow_vertical = Control.GROW_DIRECTION_BEGIN


## O menu sai de cena e começa a viagem até o caso.
func depart(index: int, destination: String, short: bool, coop: bool) -> void:
	cancel_departure()
	_title.hide()
	radio.hide()
	_options.hide()
	_go("title", true)
	_notice.text = ""
	departure = Departure.new()
	_on_the_road = false
	add_child(departure)
	departure.finished.connect(func() -> void: departure_finished.emit())
	departure.skip_held.connect(func() -> void: departure_skip_held.emit())
	departure.start(_backdrop, board, index, destination, short, coop)


## A partida da campanha: `driver` é quem dirige, e no solo o outro fica.
func depart_campaign(driver: int, alone: bool, short: bool) -> void:
	cancel_departure()
	_title.hide()
	radio.hide()
	folders.hide()
	_options.hide()
	if _backdrop == null or _backdrop.driver != driver:
		if _backdrop != null:
			_backdrop.free()
		_show_backdrop(driver)
	_go("title", true)
	_notice.text = ""
	departure = CampaignDeparture.new()
	_on_the_road = true
	add_child(departure)
	departure.finished.connect(func() -> void: departure_finished.emit())
	departure.skip_held.connect(func() -> void: departure_skip_held.emit())
	departure.start(_backdrop, driver, alone, short)


func cancel_departure() -> void:
	if departure != null:
		departure.queue_free()
		departure = null
		# A cena da estrada volta ao normal.
		if _backdrop != null:
			_backdrop.queue_free()
			_show_backdrop()


## Tudo escuro com um aviso, enquanto o mundo monta.
func show_loading() -> void:
	if _loading == null:
		_loading = ColorRect.new()
		_loading.color = Color.BLACK
		_root.add_child(_loading)
		_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var line := Sign.text(_loading, "A caminho do Vale de Alkor…", 24, Sign.AMBER)
		line.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		line.grow_horizontal = Control.GROW_DIRECTION_BOTH
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.show()


## Do lado de fora, com o outdoor e as setas.
func show_title() -> void:
	if _loading != null:
		_loading.hide()
	cancel_departure()
	board.hide()
	folders.hide()
	radio.hide()
	_options.hide()
	_title.show()
	_go("title")
	if not _buttons.is_empty() and visible:
		_buttons[0].grab_focus()


## Aviso no canto (conexão perdida, saída do caso).
func notify(message: String) -> void:
	_notice.text = message


func open_board(mode: String, progress: Dictionary) -> void:
	_leave_title()
	radio.hide()
	_options.hide()
	board.open(mode, progress)
	_go("map")


## As pastas de campanha, no mapa do carro; o convidado só olha.
func open_folders(list: Array[Dictionary], guest: bool, can_carry: bool) -> void:
	_leave_title()
	radio.hide()
	_options.hide()
	board.hide()
	folders.open(list, guest, can_carry)
	_go("map")


func open_radio() -> void:
	_leave_title()
	board.hide()
	folders.hide()
	_options.hide()
	status.text = CAMPAIGN_STATUS if campaign else DEFAULT_STATUS
	_go("radio")
	radio.open()


func _leave_title() -> void:
	_title.hide()
	_notice.text = ""
	if _backdrop != null:
		_backdrop.signs.light(-1)


## Voltar do mapa ou do rádio; quem está na sala desliga a conexão.
func _leave_screen() -> void:
	var online := radio.visible or board.mode != "solo" or (folders.visible and folders.online)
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
	await get_tree().create_timer(Backdrop.MOVE_SECONDS + Backdrop.LIGHTS_OUT_SECONDS + 0.2).timeout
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
		if not _on_the_road and board.visible and _backdrop.view != "map":
			_go("map", true)
		return
	if _backdrop.view != "title":
		return
	if not _title.visible:
		return
	var lit := -1
	for i in range(_buttons.size()):
		var rect: Rect2 = _backdrop.signs.screen_rect(i, _backdrop._camera)
		_buttons[i].position = rect.position
		_buttons[i].size = rect.size
		if _buttons[i].has_focus():
			lit = i
	_backdrop.signs.light(lit if _backdrop.settled() else -1)


func _input(event: InputEvent) -> void:
	if not visible or _backdrop == null or departure != null:
		return
	if not (event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton
			or event is InputEventJoypadButton):
		return
	if _backdrop.view == "title":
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
		var at: Vector2 = _backdrop.surface_uv(view, event.position) * Vector2(SCREENS[view])
		(copy as InputEventMouse).position = at
		(copy as InputEventMouse).global_position = at
	screen.push_input(copy, true)


func _show_backdrop(driver := 0) -> void:
	_backdrop = Backdrop.new()
	_backdrop.driver = driver
	if campaign:
		_backdrop.options = Backdrop.CAMPAIGN_OPTIONS
	_root.add_child(_backdrop)
	_root.move_child(_backdrop, 0)
	for id: String in _screens:
		var content: Control = {"map": folders if campaign else board, "radio": radio, "options": _options}[id]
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
