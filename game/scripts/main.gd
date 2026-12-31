extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const PilotScene := preload("res://scenes/pilot_case.tscn")
const CaseCatalog := preload("res://scripts/cases/case_catalog.gd")
const MainMenu := preload("res://scripts/ui/main_menu.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")
const Settings := preload("res://scripts/game_settings.gd")
const CampaignRun := preload("res://scripts/campaign/campaign_run.gd")
const CampaignRules := preload("res://scripts/campaign/campaign.gd")
const CampaignSave := preload("res://scripts/campaign/campaign_save.gd")
const CampaignState := preload("res://scripts/campaign/campaign_state.gd")
const Locations := preload("res://scripts/world/locations.gd")
## O Vale de Alkor com os casos novos dentro; só é lido ao abrir uma campanha.
const WORLD := "res://scripts/cases/fazenda/farm_world.gd"
## Os casos que já existem no mundo novo.
const CASES: Array[String] = ["case_01_peao_sem_nome"]
const CaseSheets := preload("res://scripts/campaign/case_sheets.gd")
const TestGround := preload("res://scripts/campaign/test_ground.gd")
const ContentWarning := preload("res://scripts/campaign/content_warning.gd")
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
## O parceiro ligado no rádio; 0 enquanto se joga sozinho.
var partner := 0
## Semente fixa para testes; -1 sorteia a cada caçada.
var fixed_seed := -1
## Partida e chegada animadas; os testes de jogo desligam a partida.
var cinematics := true
## O jogo é a campanha. Só os testes desligam, para abrir os casos antigos que ainda não
## foram refeitos: o código deles fica até o caso novo ser aprovado.
var campaign_mode := true
## Só os testes: o terreno em blocos no lugar do Vale de Alkor.
var test_ground := false
var run: CampaignRun
## Campanha escolhida, à espera do fim da partida: {state, slot}.
var _pending := {}
## Noite (caso e número) em que o parceiro caiu: quem volta nela joga já.
var _left_in := ""
var _departing := false
var _short_trip := false
var _skip_votes: Dictionary = {}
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
	network.room_ready.connect(func(value: String) -> void: lobby.radio.set_frequency(value))
	network.pair_ready.connect(_on_pair_ready)
	network.session_lost.connect(_return_to_lobby)
	network.partner_left.connect(_on_partner_left)
	if campaign_mode:
		Progress.erase()
		network.status_changed.connect(func(message: String) -> void:
			if run != null:
				run.notice(message))
		network.room_ready.connect(func(value: String) -> void:
			if run != null:
				run.show_frequency(value))
		if DisplayServer.get_name() != "headless":
			add_child(ContentWarning.new())


func _build_lobby() -> void:
	lobby = MainMenu.new()
	lobby.campaign = campaign_mode
	add_child(lobby)
	lobby.build(CaseCatalog.CASES, DEFAULT_WORKER_URL)
	address = lobby.address
	worker = lobby.worker
	code = lobby.code
	room = lobby.room
	status = lobby.status
	lobby.case_chosen.connect(_select_case)
	lobby.continue_requested.connect(_continue_campaign)
	lobby.campaigns_opened.connect(_open_folders)
	lobby.folder_opened.connect(_open_campaign)
	lobby.folder_created.connect(_create_campaign)
	lobby.folder_erased.connect(func(slot: int) -> void:
		CampaignSave.erase(slot)
		_open_folders())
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
		_show_choice.rpc_id(partner, index)


## Os dois se acharam no rádio: o anfitrião escolhe o caso no mesmo quadro do solo.
func _on_pair_ready(other: int) -> void:
	if pilot != null:
		return
	partner = other
	if run != null:
		network.wait_for_loading(other, true)
		_join_campaign.rpc_id(other)
		return
	if campaign_mode:
		_open_folders()
		return
	var progress := _progress()
	lobby.open_board("host", progress)
	_open_guest_board.rpc_id(other, progress, lobby.board.selected)


@rpc("authority", "call_remote", "reliable")
func _open_guest_board(progress: Dictionary, index: int) -> void:
	if pilot != null:
		return
	partner = multiplayer.get_remote_sender_id()
	lobby.open_board("guest", progress)
	_show_choice(index)


@rpc("authority", "call_remote", "reliable")
func _show_choice(index: int) -> void:
	_select_case(index)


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
	if campaign_mode:
		_launch_campaign()
		return
	if partner == 0 or multiplayer.is_server():
		_launch()


func _launch() -> void:
	_departing = false
	if partner == 0:
		_start_solo()
	else:
		var pair := PackedInt32Array([1, partner])
		var seed_value := _roll_seed()
		_start_case.rpc_id(partner, pair, selected_case, seed_value, _short_trip)
		_start_case(pair, selected_case, seed_value, _short_trip)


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
func _start_case(pair: PackedInt32Array, case_id := Pilot.CASE_ID, seed_value := 0, short := false) -> void:
	if pilot != null or pair.size() != 2 or not multiplayer.get_unique_id() in pair:
		return
	_start_case_instance(pair, case_id, seed_value, short)


func _start_solo() -> void:
	if pilot != null:
		return
	partner = 0
	_departing = false
	network.stop()
	_start_case_instance(PackedInt32Array([multiplayer.get_unique_id()]), selected_case, _roll_seed(), Progress.travelled(selected_case))


func _start_case_instance(pair: PackedInt32Array, case_id: String, seed_value: int, short := false) -> void:
	var entry := CaseCatalog.definition(case_id)
	pilot = (load(entry.scene) as PackedScene).instantiate()
	pilot.peer_ids = pair
	# Todos os casos sorteiam pela semente.
	pilot.case_seed = seed_value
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
	_case_health = {}
	_case_recorded = false
	lobby.hide()


## Vale o caso do anfitrião: quem está na sala salva a vitória no próprio computador.
func _process(delta: float) -> void:
	if pilot == null or _case_recorded:
		return
	# A chegada não conta no tempo.
	if not (pilot is Pilot and pilot.arrival != null):
		_case_seconds += delta
	for id: int in pilot.health:
		if pilot.health[id] == 0 and _case_health.get(id, 100) > 0:
			_case_falls += 1
			if pilot is Pilot:
				pilot.falls = _case_falls
		_case_health[id] = pilot.health[id]
	if pilot.outcome == 1:
		_case_recorded = true
		# O segundo fôlego levanta no mesmo instante da queda, mas conta como queda.
		var falls := _case_falls
		if pilot.peer_ids.size() == 1 and not pilot.second_wind:
			falls += 1
		if pilot is Pilot:
			pilot.falls = falls
		Progress.record(_case_id, _case_seconds, falls)


func _leave_case() -> void:
	if pilot == null:
		return
	network.stop()
	_return_to_lobby("Vocês saíram do caso.")


func _return_to_lobby(message: String) -> void:
	_departing = false
	_pending = {}
	if run != null:
		remove_child(run)
		run.queue_free()
		run = null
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


# --- Campanha ---

## O resumo de cada pasta, como a tela mostra.
func _folders() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in range(CampaignSave.SLOTS):
		var state := CampaignSave.read(slot)
		if state == null:
			out.append({"broken": true} if CampaignSave.occupied(slot) else {})
			continue
		var where := "Na estrada"
		if not state.active_case.is_empty():
			where = "%s, %s" % [_place_name(state.active_case), ["", "dia %d" % state.night, "%dª noite" % state.night, "amanhecer"][state.phase]]
		var when := Time.get_datetime_dict_from_unix_time(state.saved_at + Time.get_time_zone_from_system().bias * 60)
		out.append({
			"hunter": state.hunter, "where": where, "saved": "%02d/%02d, %02d:%02d" % [when.day, when.month, when.hour, when.minute],
			"solved": state.solved.map(_place_name), "lost": state.lost.map(_place_name),
		})
	return out


func _place_name(case_id: String) -> String:
	var place: Dictionary = TestGround.PLACES.get(case_id, {}) if test_ground else Locations.find(case_id)
	return place.get("name", CaseCatalog.definition(case_id).location)


func _open_folders() -> void:
	var list := _folders()
	lobby.folders.online = partner != 0
	lobby.open_folders(list, false, not CampaignSave.partner_record().solved.is_empty())
	if partner != 0:
		_show_folders.rpc_id(partner, list)


@rpc("authority", "call_remote", "reliable")
func _show_folders(list: Array[Dictionary]) -> void:
	if run != null or not campaign_mode:
		return
	partner = multiplayer.get_remote_sender_id()
	lobby.folders.online = true
	lobby.open_folders(list, true, false)


func _continue_campaign() -> void:
	var slot := CampaignSave.latest()
	if slot < 0:
		_open_folders()
	else:
		_open_campaign(slot)


func _open_campaign(slot: int) -> void:
	var state := CampaignSave.read(slot)
	if state != null:
		_run_campaign(state, slot)


func _create_campaign(slot: int, hunter: int, carry: bool) -> void:
	# Uma pasta ocupada, mesmo ilegível, só sai com o Apagar.
	if CampaignSave.occupied(slot):
		return
	_run_campaign(CampaignRules.fresh(hunter, CampaignSave.partner_record() if carry else {}), slot)


func _run_campaign(state: CampaignState, slot: int) -> void:
	if run != null or pilot != null or not _pending.is_empty() or (partner != 0 and not multiplayer.is_server()):
		return
	if partner == 0:
		network.stop()
	_pending = {"state": state, "slot": slot}
	# Quem retoma no meio de um caso já está no lugar: não há partida.
	if not cinematics or state.phase != CampaignRules.Phase.ROAD:
		_launch_campaign()
		return
	var short := CampaignSave.occupied(slot)
	if partner != 0:
		_depart_campaign.rpc_id(partner, state.hunter, false, short)
	_depart_campaign(state.hunter, partner == 0, short)


@rpc("authority", "call_remote", "reliable")
func _depart_campaign(driver: int, alone: bool, short: bool) -> void:
	_departing = true
	_skip_votes = {}
	lobby.depart_campaign(driver, alone, short)


## O convidado não tem campanha à espera: ele entra quando o anfitrião chama.
func _launch_campaign() -> void:
	_departing = false
	if _pending.is_empty():
		return
	await _show_loading()
	# Na espera, o parceiro pode ter caído e a volta ao menu desfeito a escolha.
	if _pending.is_empty() or run != null:
		return
	var state: CampaignState = _pending.state
	var slot: int = _pending.slot
	_pending = {}
	if partner != 0:
		network.persistent = true
		# Os dois montam o mundo ao mesmo tempo.
		network.wait_for_loading(partner, true)
		_join_campaign.rpc_id(partner)
		network.flush()
	_left_in = ""
	_build_run()
	run.campaign.playable.assign(TestGround.PLACES.keys() if test_ground else CASES)
	for case_id in run.campaign.playable:
		var sheet := CaseSheets.sheet(case_id)
		run.campaign.rewards[case_id] = sheet.get("reward", TestGround.REWARDS.get(case_id, []) if test_ground else [])
		run.campaign.supply_floor[case_id] = sheet.get("floor", {"cartuchos": TestGround.SHELL_FLOOR} if test_ground else {})
	run.begin(state, slot)


## O mundo leva alguns segundos para montar e a tela para: antes, um aviso no escuro.
func _show_loading() -> void:
	if not cinematics or DisplayServer.get_name() == "headless":
		return
	lobby.show_loading()
	for i in range(2):
		await get_tree().process_frame


func _build_run() -> void:
	run = CampaignRun.new()
	# No ar antes de montar: os nós perguntam quem é o anfitrião.
	add_child(run)
	run.build(TestGround.new() if test_ground else (load(WORLD) as GDScript).new())
	run.leave_requested.connect(_leave_campaign, CONNECT_DEFERRED)
	run.frequency_requested.connect(func(local: bool) -> void:
		if local:
			network.host_lan(true)
		else:
			network.start_online(worker.text, "", true, true))
	lobby.hide()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


@rpc("authority", "call_remote", "reliable")
func _join_campaign() -> void:
	if run != null or pilot != null or not campaign_mode:
		return
	partner = multiplayer.get_remote_sender_id()
	_departing = false
	network.wait_for_loading(partner, true)
	await _show_loading()
	if run != null or partner == 0:
		return
	_build_run()
	run.campaign.synced.connect(func() -> void: network.wait_for_loading(1, false))
	run.world.add_person(partner)
	_campaign_ready.rpc_id(partner)


## O convidado montou o mundo: só agora ele começa a receber a campanha.
@rpc("any_peer", "call_remote", "reliable")
func _campaign_ready() -> void:
	if run == null or not multiplayer.is_server() or multiplayer.get_remote_sender_id() != partner:
		return
	network.wait_for_loading(partner, false)
	run.partner_joined(partner, _left_in == _night_key())


func _night_key() -> String:
	var rules := run.campaign
	return "%s/%d" % [rules.active_case, rules.night] if rules.phase == CampaignRules.Phase.NIGHT else "-"


func _on_partner_left(peer: int) -> void:
	partner = 0
	if run != null:
		_left_in = _night_key()
		run.partner_gone(peer)


## De noite nada é gravado: a campanha volta ao anoitecer, sem gastar a noite.
func _leave_campaign() -> void:
	if run == null:
		return
	if run.campaign.phase in [CampaignRules.Phase.ROAD, CampaignRules.Phase.DAY]:
		run.campaign.save()
	network.stop()
	_return_to_lobby("Campanha salva." if multiplayer.is_server() else "Você saiu da campanha.")
