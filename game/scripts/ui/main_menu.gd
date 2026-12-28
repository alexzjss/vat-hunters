extends CanvasLayer

## Menu principal: placas de rodovia sobre o Maverick numa estrada sem fim.
## "Jogar solo" e "Multijogador" abrem a pasta VF-17 (o mapa rodoviário e o rádio PX vêm depois).

const UI := preload("res://scripts/ui_theme.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")
const Backdrop := preload("res://scripts/ui/menu_backdrop.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const Options := preload("res://scripts/ui/options_panel.gd")
const Settings := preload("res://scripts/game_settings.gd")

## Parado por este tempo, o menu some e a câmera passeia.
const IDLE_SECONDS := 25.0
const DEFAULT_STATUS := "O caso começa quando o segundo caçador entra."

const CASE_FILES := [
	["01", "Fazenda Vale Frio", "O Peão Sem Nome"],
	["02", "Vale da Serraria", "O Espreitador da Névoa"],
	["03", "Vale da Represa", "A Sombra do Silêncio"],
	["04", "Vale do Motel", "O Colecionador de Espelhos"],
]

signal case_chosen(index: int)
signal solo_requested
signal host_online_requested
signal join_online_requested
signal host_lan_requested
signal join_lan_requested
signal cancel_requested

var address: LineEdit
var worker: LineEdit
var code: LineEdit
var room: LineEdit
var status: Label
var case_picker: OptionButton
var case_label: Label
var briefing_label: Label
var _root: Control
var _backdrop: Control
var _title: Control
var _desk: Control
var _options: Control
var _notice: Label
var _solo_block: Array[Control] = []
var _coop_block: Array[Control] = []
var _tabs: TabContainer
var _idle := 0.0
var _files: Array[PanelContainer] = []
var _file_stamps: Array[Label] = []


func build(cases: Array, worker_url: String) -> void:
	_root = Control.new()
	_root.theme = UI.shared()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_show_backdrop()
	visibility_changed.connect(_on_visibility_changed)

	_build_title()
	var frame := MarginContainer.new()
	_desk = frame
	frame.hide()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 26)
	var holder := UI.row(frame, 0)
	holder.alignment = BoxContainer.ALIGNMENT_BEGIN
	var folder := Dossier.sheet(holder, Dossier.KRAFT_TINT, 22, 16)
	folder.custom_minimum_size.x = 790
	folder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var content := Dossier.body(folder, 10)

	var header := UI.row(content, 14)
	var titles := UI.stack(header, 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(titles, "ARQUIVO FEDERAL   /   CASOS VF-17", 12)
	UI.label(titles, "VAT HUNTERS", 42, UI.INK, true)
	var seal := Dossier.Stamp.new("CONFIDENCIAL", UI.STAMP_RED, 18)
	seal.tilt = 0.09
	header.add_child(seal)

	var columns := UI.row(content, 16)
	var board := UI.stack(columns, 8)
	board.custom_minimum_size.x = 268
	UI.label(board, "QUADRO DE CASOS", 13, UI.INK, true)
	for i in range(CASE_FILES.size()):
		_add_case_file(board, i)
	var note := UI.label(board, "Quatro vales sob a mesma geada. Puxem a ficha do caso no despacho de campo.", 12)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var page := Dossier.sheet(columns, Dossier.SHEET_TINT, 18, 14)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu := Dossier.body(page, 8)
	case_label = UI.label(menu, "", 15, UI.INK, true)
	case_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	briefing_label = UI.label(menu, "", 13, UI.FADED_INK)
	briefing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	briefing_label.custom_minimum_size.y = 58
	# Modelo da seleção; quem o jogador usa são as fichas do quadro.
	case_picker = OptionButton.new()
	for entry: Dictionary in cases:
		case_picker.add_item("%s — %s" % [entry.title, entry.location])
	case_picker.item_selected.connect(func(index: int) -> void: case_chosen.emit(index))
	case_picker.hide()
	menu.add_child(case_picker)

	var tabs := TabContainer.new()
	_tabs = tabs
	menu.add_child(tabs)
	var open := UI.stack(tabs, 8)
	open.name = "Abertura de Caso"
	_solo_block.append(UI.label(open, "CAÇADA SOLO  /  1 CAÇADOR", 12, UI.FADED_INK))
	_solo_block.append(UI.button(open, "Jogar Solo — Caso Piloto", func() -> void: solo_requested.emit(), &"PrimaryButton"))
	var only := UI.label(open, "Por enquanto o solo abre o Caso 1. Os outros três entram na próxima etapa.", 12, UI.FADED_INK)
	only.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_solo_block.append(only)
	_coop_block.append(UI.label(open, "COOPERATIVO  /  2 CAÇADORES", 12, UI.FADED_INK))
	_coop_block.append(UI.button(open, "Criar sala online", func() -> void: host_online_requested.emit()))
	var join := UI.row(open, 8)
	_coop_block.append(join)
	code = LineEdit.new()
	code.placeholder_text = "Código (6 letras)"
	code.max_length = 6
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.add_child(code)
	UI.button(join, "Entrar na sala online", func() -> void: join_online_requested.emit())

	var advanced := UI.stack(tabs, 8)
	advanced.name = "LAN e avançado"
	UI.label(advanced, "REDE LOCAL  /  UDP 24680", 12, UI.FADED_INK)
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "Endereço do host"
	advanced.add_child(address)
	var lan := UI.row(advanced, 8)
	UI.button(lan, "Hospedar na LAN", func() -> void: host_lan_requested.emit()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.button(lan, "Entrar na LAN", func() -> void: join_lan_requested.emit()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(advanced, "SINALIZAÇÃO ONLINE  /  WEBRTC WORKER", 12, UI.FADED_INK)
	worker = LineEdit.new()
	worker.text = worker_url
	worker.placeholder_text = "https://seu-worker.workers.dev"
	advanced.add_child(worker)

	room = LineEdit.new()
	room.editable = false
	room.alignment = HORIZONTAL_ALIGNMENT_CENTER
	room.add_theme_font_size_override("font_size", 24)
	room.tooltip_text = "Código da sala"
	room.hide()
	menu.add_child(room)
	var footer := UI.row(menu, 10)
	status = UI.label(footer, DEFAULT_STATUS, 12, UI.FADED_INK)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_block.append(UI.button(footer, "Cancelar conexão", func() -> void: cancel_requested.emit()))
	UI.button(footer, "‹ Voltar", show_title)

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
	for entry: Array in [["Jogar solo", func() -> void: _open_desk(true)],
			["Multijogador", func() -> void: _open_desk(false)],
			["Opções", _open_options],
			["Sair do jogo", func() -> void: get_tree().quit()]]:
		var button := Sign.button(column, entry[0] + "   ➔", entry[1], 28, 320)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_notice = Sign.text(column, "", 15, Sign.AMBER)


func show_title() -> void:
	_desk.hide()
	_options.hide()
	_title.show()
	_idle = 0.0
	var first := _title.find_children("*", "Button", true, false)
	if not first.is_empty():
		(first[0] as Button).grab_focus()


func _open_desk(solo: bool) -> void:
	_title.hide()
	_notice.text = ""
	for item in _solo_block:
		item.visible = solo
	for item in _coop_block:
		item.visible = not solo
	_tabs.current_tab = 0
	_tabs.set_tab_title(0, "Abertura de Caso" if solo else "Sala online")
	_tabs.set_tab_hidden(1, solo)
	_desk.show()


func _open_options() -> void:
	_title.hide()
	_options.show()


func _process(delta: float) -> void:
	if _backdrop == null:
		return
	_backdrop.still = bool(Settings.get_value("calm_menu"))
	if not _title.visible and not _backdrop.touring:
		return
	_idle += delta
	if _idle > IDLE_SECONDS and not _backdrop.touring and not _backdrop.still:
		_backdrop.set_touring(true)
		_title.hide()


func _input(event: InputEvent) -> void:
	if not visible or _backdrop == null:
		return
	if not (event is InputEventMouseMotion or event is InputEventKey or event is InputEventMouseButton):
		return
	_idle = 0.0
	if _backdrop.touring:
		_backdrop.set_touring(false)
		show_title()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not _title.visible:
		show_title()
		get_viewport().set_input_as_handled()


func _add_case_file(parent: Control, index: int) -> void:
	var entry: Array = CASE_FILES[index]
	var file := PanelContainer.new()
	parent.add_child(file)
	var row := UI.row(file, 9)
	UI.label(row, entry[0], 18, UI.STAMP_RED, true)
	var copy := UI.stack(row, 1)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(copy, entry[1], 14, UI.INK, true)
	UI.label(copy, entry[2], 11, UI.FADED_INK)
	_file_stamps.append(UI.label(copy, "", 10, UI.STAMP_RED, true))
	var press := Button.new()
	press.tooltip_text = "Selecionar %s" % entry[1]
	for state in ["normal", "pressed"]:
		press.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	press.add_theme_stylebox_override("hover", UI.box(Color(UI.AMBER, 0.14), UI.STAMP_RED))
	press.pressed.connect(func() -> void:
		case_picker.selected = index
		case_chosen.emit(index))
	file.add_child(press)
	_files.append(file)


func highlight(index: int) -> void:
	for i in range(_files.size()):
		var active := i == index
		var style := UI.box(Color("#F3EAD2") if active else Color("#E6DCC390"), UI.STAMP_RED if active else Color(UI.INK, 0.3), 11, 7)
		if active:
			style.border_width_left = 7
			style.shadow_color = Color(0, 0, 0, 0.35)
			style.shadow_size = 5
			style.shadow_offset = Vector2(3, 3)
		_files[i].add_theme_stylebox_override("panel", style)
		_file_stamps[i].text = "▶ CASO ATIVO" if active else "DISPONÍVEL"
		_file_stamps[i].add_theme_color_override("font_color", UI.STAMP_RED if active else UI.FADED_INK)


func _show_backdrop() -> void:
	_backdrop = Backdrop.new()
	_root.add_child(_backdrop)
	_root.move_child(_backdrop, 0)


## A cena 3D sai da memória durante o caso e volta junto com o menu.
func _on_visibility_changed() -> void:
	if not visible and _backdrop != null:
		_backdrop.queue_free()
		_backdrop = null
	elif visible and _backdrop == null:
		_show_backdrop()
		show_title()
		# O motivo da volta chega logo depois de o menu reaparecer.
		(func() -> void: _notice.text = "" if status.text == DEFAULT_STATUS else status.text).call_deferred()
