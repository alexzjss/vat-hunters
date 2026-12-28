extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const DamScene := preload("res://scenes/dam_case.tscn")
const CASES := {
	"pilot": {"title": "O Peão Sem Nome", "location": "Fazenda Vale Frio", "scene": preload("res://scenes/pilot_case.tscn")},
	"dam": {"title": "A Sombra do Silêncio", "location": "Vale da Represa", "scene": preload("res://scenes/dam_case.tscn")},
}
const UI := preload("res://scripts/ui_theme.gd")
const Audio := preload("res://scripts/case_audio.gd")
const DEFAULT_WORKER_URL := "https://vat-hunters-signaling.alexzjs.workers.dev"

var network: Network
var pilot: Node3D
var lobby: CanvasLayer
var address: LineEdit
var worker: LineEdit
var code: LineEdit
var status: Label
var room: LineEdit
var case_picker: OptionButton
var selected_case := "pilot"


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
	backdrop.color = UI.SLATE
	backdrop.theme = UI.shared()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 650
	var surface := UI.box(UI.METAL, UI.BORDER, 30, 24)
	surface.border_width_top = 3
	surface.shadow_color = Color(0, 0, 0, 0.45)
	surface.shadow_size = 16
	card.add_theme_stylebox_override("panel", surface)
	center.add_child(card)
	var menu := UI.stack(card, 11)
	UI.label(menu, "ARQUIVO FEDERAL   /   CASO PILOTO", 14, UI.LIGHT_AMBER)
	UI.label(menu, "VAT HUNTERS", 42, UI.PAPER, true)
	UI.label(menu, "Caso piloto: %s • %s" % [Pilot.CASE_TITLE, Pilot.CASE_LOCATION], 17)
	var briefing := UI.label(menu, "Escolham o caso: a fazenda da geada ou o vale da represa, onde a criatura caça pelo som. Comecem pelo almoxarifado.", 15, UI.MUTED)
	briefing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(HSeparator.new())
	var tabs := TabContainer.new()
	menu.add_child(tabs)
	var open := VBoxContainer.new()
	open.name = "Abertura de Caso"
	open.add_theme_constant_override("separation", 10)
	tabs.add_child(open)
	UI.label(open, "DESPACHO DE CAMPO   /   COOPERATIVO PARA 2 CAÇADORES", 13, UI.MUTED)
	case_picker = OptionButton.new()
	case_picker.add_item("Caso 1 — O Peão Sem Nome · Fazenda Vale Frio", 0)
	case_picker.add_item("Caso 3 — A Sombra do Silêncio · Vale da Represa", 1)
	case_picker.selected = 0
	case_picker.item_selected.connect(func(index: int) -> void:
		selected_case = "pilot" if index == 0 else "dam")
	open.add_child(case_picker)
	UI.button(open, "Criar sala online", func() -> void:
		room.hide()
		network.start_online(worker.text, "", true), &"PrimaryButton")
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


func _on_pair_ready(other: int) -> void:
	if pilot != null:
		return
	var pair := PackedInt32Array([1, other])
	_start_case.rpc_id(other, pair, selected_case)
	_start_case.call_deferred(pair, selected_case)


@rpc("authority", "call_remote", "reliable")
func _start_case(pair: PackedInt32Array, case_id := "pilot") -> void:
	if pilot != null or pair.size() != 2 or not multiplayer.get_unique_id() in pair:
		return
	if not CASES.has(case_id):
		case_id = "pilot"
	pilot = (CASES[case_id].scene as PackedScene).instantiate()
	pilot.peer_ids = pair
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
