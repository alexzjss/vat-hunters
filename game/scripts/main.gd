extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const DEFAULT_WORKER_URL := "https://vat-hunters-signaling.alexzjs.workers.dev"

var network: Network
var pilot: Pilot
var lobby: CanvasLayer
var address: LineEdit
var worker: LineEdit
var code: LineEdit
var status: Label
var room: LineEdit


func _ready() -> void:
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
	backdrop.color = Color("#18222e")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var menu := VBoxContainer.new()
	menu.custom_minimum_size.x = 570
	menu.add_theme_constant_override("separation", 9)
	center.add_child(menu)
	var title := _label(menu, "VAT HUNTERS")
	title.add_theme_font_size_override("font_size", 34)
	_label(menu, "Caso piloto: %s • %s" % [Pilot.CASE_TITLE, Pilot.CASE_LOCATION])
	_label(menu, "Outra fazenda isolada. Outra noite de geada.")
	_label(menu, "Confiram o porta-malas antes da neblina. Comecem pelo casarão ou pelo celeiro.")
	menu.add_child(HSeparator.new())
	_label(menu, "LOCAL / LAN • UDP 24680")
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "Endereço do host"
	menu.add_child(address)
	_button(menu, "Hospedar na LAN", func() -> void:
		room.hide()
		network.host_lan())
	_button(menu, "Entrar na LAN", func() -> void:
		room.hide()
		network.join_lan(address.text))
	menu.add_child(HSeparator.new())
	_label(menu, "ONLINE • WebRTC com código de seis caracteres")
	worker = LineEdit.new()
	worker.text = DEFAULT_WORKER_URL
	worker.placeholder_text = "https://seu-worker.workers.dev"
	menu.add_child(worker)
	code = LineEdit.new()
	code.placeholder_text = "Código da sala para entrar"
	code.max_length = 6
	menu.add_child(code)
	_button(menu, "Criar sala online", func() -> void:
		room.hide()
		network.start_online(worker.text, "", true))
	_button(menu, "Entrar na sala online", func() -> void:
		room.hide()
		network.start_online(worker.text, code.text, false))
	room = LineEdit.new()
	room.editable = false
	room.hide()
	menu.add_child(room)
	_button(menu, "Cancelar conexão", func() -> void:
		network.stop()
		_return_to_lobby("Conexão cancelada."))
	status = _label(menu, "O caso começa quando o segundo caçador entra.")
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 45


func _label(parent: Control, value: String) -> Label:
	var label := Label.new()
	label.text = value
	parent.add_child(label)
	return label


func _button(parent: Control, value: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = value
	button.pressed.connect(callback)
	parent.add_child(button)


func _on_pair_ready(other: int) -> void:
	if pilot != null:
		return
	var pair := PackedInt32Array([1, other])
	_start_case.rpc_id(other, pair)
	_start_case(pair)


@rpc("authority", "call_remote", "reliable")
func _start_case(pair: PackedInt32Array) -> void:
	if pilot != null or pair.size() != 2 or not multiplayer.get_unique_id() in pair:
		return
	pilot = PilotScene.instantiate() as Pilot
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
