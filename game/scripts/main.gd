extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const CaseCatalog := preload("res://scripts/cases/case_catalog.gd")
const MainMenu := preload("res://scripts/ui/main_menu.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Difficulty := preload("res://scripts/cases/difficulty.gd")
const Rating := preload("res://scripts/cases/rating.gd")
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
var difficulty := Difficulty.CACADA
## O parceiro ligado no rádio; 0 enquanto se joga sozinho.
var partner := 0
## Semente fixa para testes; -1 sorteia a cada caçada.
var fixed_seed := -1
## Partida e chegada animadas; os testes de jogo desligam a partida.
var cinematics := true
var _departing := false
var _short_trip := false
var _skip_votes: Dictionary = {}
var _case_id := ""
var _case_seconds := 0.0
var _case_falls := 0
var _case_shots := 0
var _case_health: Dictionary = {}
var _case_chambers: Dictionary = {}
var _case_recorded := false


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
	network = Network.new()
	network.name = "Network"
	add_child(network)
	_build_lobby()
	network.status_changed.connect(func(message: String) -> void: status.text = message)
	network.room_ready.connect(func(value: String) -> void: lobby.radio.set_frequency(value))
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
	lobby.case_chosen.connect(_select_case)
	lobby.difficulty_chosen.connect(_select_difficulty)
	lobby.solo_opened.connect(func() -> void: lobby.open_board("solo", _progress()))
	lobby.start_requested.connect(_start_hunt)
	lobby.departure_finished.connect(_on_departure_finished)
	lobby.departure_skip_held.connect(_on_departure_skip)
	lobby.host_online_requested.connect(func() -> void: network.start_online(worker.text, "", true))
	lobby.join_online_requested.connect(func() -> void: network.start_online(worker.text, code.text, false))
	lobby.host_lan_requested.connect(func() -> void: network.host_lan())
	lobby.join_lan_requested.connect(func() -> void: network.join_lan(address.text))
	lobby.cancel_requested.connect(func() -> void:
		partner = 0
		_departing = false
		network.stop())
	_select_case(0)


func _progress() -> Dictionary:
	var solved := {}
	for entry: Dictionary in CaseCatalog.CASES:
		var result := Progress.summary(entry.id)
		if not result.is_empty():
			solved[entry.id] = result
	return solved


func _select_case(index: int) -> void:
	index = clampi(index, 0, CaseCatalog.CASES.size() - 1)
	selected_case = CaseCatalog.CASES[index].id
	lobby.board.selected = index
	lobby.board.refresh()
	if partner != 0 and multiplayer.is_server():
		_show_choice.rpc_id(partner, index, difficulty)


func _select_difficulty(level: int) -> void:
	difficulty = Difficulty.clamped(level)
	lobby.board.set_difficulty(difficulty)
	if partner != 0 and multiplayer.is_server():
		_show_choice.rpc_id(partner, lobby.board.selected, difficulty)


## Os dois se acharam no rádio: o anfitrião escolhe o caso no mesmo quadro do solo.
func _on_pair_ready(other: int) -> void:
	if pilot != null:
		return
	partner = other
	var progress := _progress()
	lobby.open_board("host", progress)
	_open_guest_board.rpc_id(other, progress, lobby.board.selected, difficulty)


@rpc("authority", "call_remote", "reliable")
func _open_guest_board(progress: Dictionary, index: int, level: int) -> void:
	if pilot != null:
		return
	partner = multiplayer.get_remote_sender_id()
	lobby.open_board("guest", progress)
	_show_choice(index, level)


@rpc("authority", "call_remote", "reliable")
func _show_choice(index: int, level: int) -> void:
	_select_case(index)
	_select_difficulty(level)


func _start_hunt() -> void:
	if pilot != null or _departing:
		return
	if partner != 0 and not multiplayer.is_server():
		return
	if partner == 0:
		network.stop()
	_short_trip = Progress.travelled(selected_case)
	if not cinematics:
		_launch()
		return
	# A viagem é para o caso escolhido no jogo, o mesmo que vai abrir no fim dela.
	var index := CaseCatalog.CASES.find(CaseCatalog.definition(selected_case))
	if partner != 0:
		_depart.rpc_id(partner, index, _short_trip)
	_depart(index, _short_trip)


@rpc("authority", "call_remote", "reliable")
func _depart(index: int, short: bool) -> void:
	_select_case(index)
	_departing = true
	_skip_votes = {}
	var entry: Dictionary = CaseCatalog.CASES[index]
	lobby.depart(index, entry.location, short, partner != 0)


## Fim da viagem: o anfitrião (ou o solo) abre o caso; o convidado espera o aviso dele.
func _on_departure_finished() -> void:
	if partner == 0 or multiplayer.is_server():
		_launch()


func _launch() -> void:
	_departing = false
	if partner == 0:
		_start_solo()
	else:
		var pair := PackedInt32Array([1, partner])
		var seed_value := _roll_seed()
		_start_case.rpc_id(partner, pair, selected_case, seed_value, difficulty, _short_trip)
		_start_case(pair, selected_case, seed_value, difficulty, _short_trip)


## Pular a viagem: sozinho basta segurar; em dupla, os dois precisam.
func _on_departure_skip() -> void:
	if partner == 0:
		_end_departure()
	elif multiplayer.is_server():
		_vote_skip(1)
	else:
		_request_skip.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_skip() -> void:
	if multiplayer.is_server():
		_vote_skip(multiplayer.get_remote_sender_id())


func _vote_skip(id: int) -> void:
	_skip_votes[id] = true
	if _departing and _skip_votes.has(1) and _skip_votes.has(partner):
		_end_departure.rpc_id(partner)
		_end_departure()


@rpc("authority", "call_remote", "reliable")
func _end_departure() -> void:
	if lobby.departure != null:
		lobby.departure.finish()


func _roll_seed() -> int:
	return fixed_seed if fixed_seed >= 0 else randi()


@rpc("authority", "call_remote", "reliable")
func _start_case(pair: PackedInt32Array, case_id := Pilot.CASE_ID, seed_value := 0, level := Difficulty.CACADA, short := false) -> void:
	if pilot != null or pair.size() != 2 or not multiplayer.get_unique_id() in pair:
		return
	_start_case_instance(pair, case_id, seed_value, level, short)


func _start_solo() -> void:
	if pilot != null:
		return
	partner = 0
	_departing = false
	network.stop()
	_start_case_instance(PackedInt32Array([multiplayer.get_unique_id()]), selected_case, _roll_seed(), difficulty, Progress.travelled(selected_case))


func _start_case_instance(pair: PackedInt32Array, case_id: String, seed_value: int, level: int, short := false) -> void:
	var entry := CaseCatalog.definition(case_id)
	pilot = (load(entry.scene) as PackedScene).instantiate()
	pilot.peer_ids = pair
	# Todos os casos sorteiam pela semente e respeitam a dificuldade.
	pilot.case_seed = seed_value
	pilot.difficulty = level
	# A chegada e a volta filmadas existem, por enquanto, só na fazenda.
	if pilot is Pilot:
		pilot.short_arrival = short
		pilot.solved_before = Progress.solved(entry.id)
	# Casos com cena de estrada própria.
	if "intro" in pilot:
		pilot.intro = cinematics
	pilot.leave_requested.connect(_leave_case, CONNECT_DEFERRED)
	add_child(pilot)
	Progress.mark_travelled(entry.id)
	_case_id = entry.id
	_case_seconds = 0.0
	_case_falls = 0
	_case_shots = 0
	_case_health = {}
	_case_chambers = {}
	_case_recorded = false
	lobby.hide()


## Vale o caso do anfitrião: quem está na sala salva a vitória no próprio computador.
func _process(delta: float) -> void:
	if pilot == null or _case_recorded:
		return
	# A chegada não conta no tempo da nota.
	if not (pilot is Pilot and pilot.arrival != null):
		_case_seconds += delta
	for id: int in pilot.health:
		if pilot.health[id] == 0 and _case_health.get(id, 100) > 0:
			_case_falls += 1
			if pilot is Pilot:
				pilot.falls = _case_falls
		_case_health[id] = pilot.health[id]
		var chamber: int = pilot.supplies[id][0]
		_case_shots += maxi(0, int(_case_chambers.get(id, chamber)) - chamber)
		_case_chambers[id] = chamber
	if pilot.outcome == 1:
		_case_recorded = true
		var level: int = pilot.difficulty
		# O segundo fôlego levanta no mesmo instante da queda, mas conta como queda.
		var falls := _case_falls
		if pilot.peer_ids.size() == 1 and level != Difficulty.PESADELO and not pilot.second_wind:
			falls += 1
		if pilot is Pilot:
			pilot.falls = falls
		var grade := Rating.grade(_case_seconds, falls, _case_shots, level)
		Progress.record(_case_id, _case_seconds, falls, grade, level)
		pilot.finish_message.text += "\nNota %s • %s • %d queda(s) • %d tiro(s)" % [grade, Difficulty.NAMES[level], falls, _case_shots]


func _leave_case() -> void:
	if pilot == null:
		return
	network.stop()
	_return_to_lobby("Vocês saíram do caso.")


func _return_to_lobby(message: String) -> void:
	_departing = false
	if pilot != null:
		remove_child(pilot)
		pilot.queue_free()
		pilot = null
	partner = 0
	lobby.show()
	lobby.show_title()
	status.text = message
	lobby.notify(message)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
