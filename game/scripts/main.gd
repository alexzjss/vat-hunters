extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const CaseCatalog := preload("res://scripts/cases/case_catalog.gd")
const MainMenu := preload("res://scripts/ui/main_menu.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")
const Settings := preload("res://scripts/game_settings.gd")
const DEFAULT_WORKER_URL := "https://vat-hunters-signaling.alexzjs.workers.dev"

var network: Network
var pilot
var lobby: MainMenu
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
var _case_id := ""
var _case_seconds := 0.0
var _case_falls := 0
var _case_health: Dictionary = {}
var _case_recorded := false


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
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
	lobby = MainMenu.new()
	add_child(lobby)
	lobby.build(CaseCatalog.CASES, DEFAULT_WORKER_URL)
	address = lobby.address
	worker = lobby.worker
	code = lobby.code
	room = lobby.room
	status = lobby.status
	case_picker = lobby.case_picker
	case_selector = case_picker
	case_label = lobby.case_label
	briefing_label = lobby.briefing_label
	lobby.case_chosen.connect(_select_case)
	lobby.solo_requested.connect(_start_solo)
	lobby.host_online_requested.connect(func() -> void:
		room.hide()
		network.start_online(worker.text, "", true))
	lobby.join_online_requested.connect(func() -> void:
		room.hide()
		network.start_online(worker.text, code.text, false))
	lobby.host_lan_requested.connect(func() -> void:
		room.hide()
		network.host_lan())
	lobby.join_lan_requested.connect(func() -> void:
		room.hide()
		network.join_lan(address.text))
	lobby.cancel_requested.connect(func() -> void:
		network.stop()
		_return_to_lobby("Conexão cancelada."))
	_select_case(0)


func _select_case(index: int) -> void:
	index = clampi(index, 0, CaseCatalog.CASES.size() - 1)
	case_picker.selected = index
	var entry: Dictionary = CaseCatalog.CASES[index]
	selected_case = entry.id
	case_label.text = "%s: %s • %s" % ["Caso piloto" if index == 0 else "Caso %d" % (index + 1), entry.title, entry.location]
	briefing_label.text = entry.briefing
	lobby.highlight(index)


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
	_start_case_instance(PackedInt32Array([multiplayer.get_unique_id()]), selected_case, randi())


func _start_case_instance(pair: PackedInt32Array, case_id: String, seed: int) -> void:
	var entry := CaseCatalog.definition(case_id)
	pilot = (load(entry.scene) as PackedScene).instantiate()
	pilot.peer_ids = pair
	if pilot is Pilot:
		pilot.case_seed = seed
	pilot.leave_requested.connect(_leave_case, CONNECT_DEFERRED)
	add_child(pilot)
	_case_id = entry.id
	_case_seconds = 0.0
	_case_falls = 0
	_case_health = {}
	_case_recorded = false
	lobby.hide()


## Vale o caso do anfitrião: quem está na sala salva a vitória no próprio computador.
func _process(delta: float) -> void:
	if pilot == null or _case_recorded:
		return
	_case_seconds += delta
	for id: int in pilot.health:
		if pilot.health[id] == 0 and _case_health.get(id, 100) > 0:
			_case_falls += 1
		_case_health[id] = pilot.health[id]
	if pilot.outcome == 1:
		_case_recorded = true
		Progress.record(_case_id, _case_seconds, _case_falls)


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
