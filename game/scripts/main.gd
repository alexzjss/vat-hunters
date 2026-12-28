extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const Motel := preload("res://scripts/cases/motel_case.gd")
const MotelScene := preload("res://scenes/motel_case.tscn")
const SawmillCase := preload("res://scripts/sawmill_case.gd")
const SawmillScene := preload("res://scenes/sawmill_case.tscn")
const DamCase := preload("res://scripts/dam_case.gd")
const DamScene := preload("res://scenes/dam_case.tscn")
const CaseCatalog := preload("res://scripts/cases/case_catalog.gd")
const UI := preload("res://scripts/ui_theme.gd")
const Audio := preload("res://scripts/case_audio.gd")
const DEFAULT_WORKER_URL := "https://vat-hunters-signaling.alexzjs.workers.dev"

var network: Network
var pilot
var lobby: CanvasLayer
var address: LineEdit
var worker: LineEdit
var code: LineEdit
var status: Label
var room: LineEdit
var selected_case := Pilot.CASE_ID
var case_picker: OptionButton
var case_selector: OptionButton
var case_label: Label
var briefing_label: Label


func _ready() -> void:
	Audio.load_settings()
	network = Network.new()
	network.name = "Network"
	add_child(network)
	_build_lobby()
	network.status_changed.connect(func(message: String) -> void: status.text = message)
	network.room_ready.connect(func(value: String) -> void:
		room.text = value
		room.show())
	network.pair_ready.connect(_on_pair_ready)
	network.session_lost.connect(_return_to_lobby)


func _build_lobby() -> void:
	lobby = CanvasLayer.new()
	add_child(lobby)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#081018")
	backdrop.theme = UI.shared()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.add_child(backdrop)
	var frost := ColorRect.new()
	frost.color = Color("#13223238")
	frost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(frost)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1030, 0)
	var surface := UI.box(Color("#0E1720F5"), Color("#344657D8"), 27, 22)
	surface.border_width_top = 3
	surface.shadow_color = Color(0, 0, 0, 0.62)
	surface.shadow_size = 22
	card.add_theme_stylebox_override("panel", surface)
	center.add_child(card)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	card.add_child(columns)
	var board := UI.stack(columns, 9)
	board.custom_minimum_size.x = 330
	UI.label(board, "ARQUIVO FEDERAL   /   SELO VF-17", 13, UI.LIGHT_AMBER)
	UI.label(board, "Quadro de Casos", 31, UI.PAPER, true)
	var board_note := UI.label(board, "Quatro vales sob a mesma geada. Escolha o caso no despacho de campo.", 14, UI.MUTED)
	board_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board.add_child(HSeparator.new())
	_add_case_file(board, "01", "Fazenda Vale Frio", "O Peão Sem Nome", "CASO ATIVO", true)
	_add_case_file(board, "02", "Vale da Serraria", "O Espreitador da Névoa", "DISPONÍVEL", true)
	_add_case_file(board, "03", "Vale da Represa", "A Sombra do Silêncio", "DISPONÍVEL", true)
	_add_case_file(board, "04", "Vale do Motel", "O Colecionador de Espelhos", "DISPONÍVEL", true)
	columns.add_child(VSeparator.new())
	var menu := UI.stack(columns, 10)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(menu, "ARQUIVO FEDERAL   /   CASOS VF-17", 14, UI.LIGHT_AMBER)
	UI.label(menu, "VAT HUNTERS", 40, UI.PAPER, true)
	case_label = UI.label(menu, "Caso piloto: %s • %s" % [Pilot.CASE_TITLE, Pilot.CASE_LOCATION], 17)
	briefing_label = UI.label(menu, CaseCatalog.CASES[0].briefing, 15, UI.MUTED)
	briefing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var case_row := HBoxContainer.new()
	case_row.add_theme_constant_override("separation", 8)
	menu.add_child(case_row)
	UI.label(case_row, "Caso", 14, UI.MUTED)
	case_picker = OptionButton.new()
	case_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entry: Dictionary in CaseCatalog.CASES:
		case_picker.add_item("%s — %s" % [entry.title, entry.location])
	case_picker.item_selected.connect(_select_case)
	case_selector = case_picker
	case_row.add_child(case_picker)
	menu.add_child(HSeparator.new())
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(tabs)
	var open := VBoxContainer.new()
	open.name = "Abertura de Caso"
	open.add_theme_constant_override("separation", 10)
	tabs.add_child(open)
	UI.label(open, "CAÇADA SOLO   /   1 CAÇADOR", 13, UI.MUTED)
	UI.button(open, "Jogar Solo — Caso Piloto", _start_solo, &"PrimaryButton")
	UI.label(open, "DESPACHO DE CAMPO   /   COOPERATIVO PARA 2 CAÇADORES", 13, UI.MUTED)
	UI.button(open, "Criar sala online", func() -> void:
		room.hide()
		network.start_online(worker.text, "", true))
	var join := HBoxContainer.new()
	join.add_theme_constant_override("separation", 8)
	open.add_child(join)
	code = LineEdit.new()
	code.placeholder_text = "Código da sala · 6 caracteres"
	code.max_length = 6
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.add_child(code)
	UI.button(join, "Entrar na sala online", func() -> void:
		room.hide()
		network.start_online(worker.text, code.text, false))
	var advanced := VBoxContainer.new()
	advanced.name = "LAN e avançado"
	advanced.add_theme_constant_override("separation", 8)
	tabs.add_child(advanced)
	UI.label(advanced, "REDE LOCAL   /   UDP 24680", 13, UI.MUTED)
	var lan := HBoxContainer.new()
	lan.add_theme_constant_override("separation", 8)
	advanced.add_child(lan)
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "Endereço do host"
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan.add_child(address)
	UI.button(lan, "Hospedar na LAN", func() -> void:
		room.hide()
		network.host_lan())
	UI.button(lan, "Entrar na LAN", func() -> void:
		room.hide()
		network.join_lan(address.text))
	UI.label(advanced, "SINALIZAÇÃO ONLINE   /   WEBRTC WORKER", 13, UI.MUTED)
	worker = LineEdit.new()
	worker.text = DEFAULT_WORKER_URL
	worker.placeholder_text = "https://seu-worker.workers.dev"
	advanced.add_child(worker)
	room = LineEdit.new()
	room.editable = false
	room.tooltip_text = "Código da sala"
	room.hide()
	menu.add_child(room)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	menu.add_child(footer)
	status = UI.label(footer, "O caso começa quando o segundo caçador entra.", 15, UI.MUTED)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.button(footer, "Cancelar conexão", func() -> void:
		network.stop()
		_return_to_lobby("Conexão cancelada."))


func _add_case_file(parent: Control, number: String, location: String, detail: String, state: String, active: bool) -> void:
	var file := PanelContainer.new()
	var fill := Color("#172534E8") if active else Color("#101A24B8")
	var edge := Color("#C89B54A8") if active else Color("#3B4A59A8")
	file.add_theme_stylebox_override("panel", UI.box(fill, edge, 13, 9))
	parent.add_child(file)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	file.add_child(row)
	var index := UI.label(row, number, 19, UI.LIGHT_AMBER if active else UI.MUTED, true)
	index.custom_minimum_size.x = 28
	var copy := UI.stack(row, 1)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(copy, location, 16, UI.PAPER if active else UI.MUTED, true)
	var detail_label := UI.label(copy, detail, 12, UI.MUTED)
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var stamp := UI.label(row, state, 10, UI.LIGHT_AMBER if active else Color("#778896"))
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _select_case(index: int) -> void:
	index = clampi(index, 0, CaseCatalog.CASES.size() - 1)
	case_picker.selected = index
	var entry: Dictionary = CaseCatalog.CASES[index]
	selected_case = entry.id
	case_label.text = "%s: %s • %s" % ["Caso piloto" if index == 0 else "Caso %d" % (index + 1), entry.title, entry.location]
	briefing_label.text = entry.briefing


func _on_pair_ready(other: int) -> void:
	if pilot != null:
		return
	_select_case(case_picker.selected)
	var pair := PackedInt32Array([1, other])
	var seed := randi()
	_start_case.rpc_id(other, pair, selected_case, seed)
	_start_case.call_deferred(pair, selected_case, seed)


@rpc("authority", "call_remote", "reliable")
func _start_case(pair: PackedInt32Array, case_id := Pilot.CASE_ID, seed := 0) -> void:
	if pilot != null or pair.size() != 2 or not multiplayer.get_unique_id() in pair:
		return
	_start_case_instance(pair, case_id, seed)


func _start_solo() -> void:
	if pilot != null:
		return
	_select_case(case_picker.selected)
	network.stop()
	room.hide()
	_start_case_instance(PackedInt32Array([multiplayer.get_unique_id()]), Pilot.CASE_ID, randi())


func _start_case_instance(pair: PackedInt32Array, case_id: String, seed: int) -> void:
	if case_id == Motel.CASE_ID:
		pilot = MotelScene.instantiate()
	elif case_id == SawmillCase.CASE2_ID:
		pilot = SawmillScene.instantiate()
	elif case_id == DamCase.CASE_ID:
		pilot = DamScene.instantiate()
	else:
		pilot = PilotScene.instantiate()
	pilot.peer_ids = pair
	if pilot is Pilot:
		pilot.case_seed = seed
	pilot.leave_requested.connect(_leave_case, CONNECT_DEFERRED)
	add_child(pilot)
	lobby.hide()


func _leave_case() -> void:
	if pilot == null:
		return
	network.stop()
	_return_to_lobby("Vocês saíram do caso.")


func _return_to_lobby(message: String) -> void:
	if pilot != null:
		remove_child(pilot)
		pilot.queue_free()
		pilot = null
	room.hide()
	lobby.show()
	status.text = message
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
