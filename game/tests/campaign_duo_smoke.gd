## A campanha em dupla por ENet: um processo com -- --host, outro com -- --join (sem
## --fixed-fps). Pastas vistas pelo convidado, chamado, segurar juntos, prova do
## convidado, queda e volta na mesma noite, entrada no meio da noite e vitória guardada.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Save := preload("res://scripts/campaign/campaign_save.gd")

const FARM := "case_01_peao_sem_nome"

var game: Main
var hosting := false
var _done := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	Save.folder = "user://campaign_duo_%d" % OS.get_process_id()
	create_timer(100.0).timeout.connect(func() -> void: _fail("tempo esgotado"))
	_run.call_deferred()


func _finalize() -> void:
	if not DirAccess.dir_exists_absolute(Save.folder):
		return
	for file in DirAccess.get_files_at(Save.folder):
		DirAccess.remove_absolute(Save.folder.path_join(file))
	DirAccess.remove_absolute(Save.folder)


func _fail(what: String) -> void:
	if _done:
		return
	_done = true
	printerr("CAMPAIGN DUO FAIL (%s): %s" % ["anfitrião" if hosting else "convidado", what])
	quit(1)


func _until(what: String, condition: Callable, seconds := 20.0) -> void:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not _done and not condition.call():
		if Time.get_ticks_msec() > limit:
			_fail(what)
		await physics_frame


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = true
	game.cinematics = false
	root.add_child(game)
	await process_frame
	if hosting:
		await _host()
	else:
		await _join()
	if not _done:
		_done = true
		print("CAMPAIGN DUO PASS (%s)" % ["anfitrião" if hosting else "convidado"])
		quit(0)


func _phase(phase: int, scene := "") -> Callable:
	return func() -> bool:
		return game.run != null and game.run.campaign.phase == phase \
			and (scene == "*" or (game.run.scene == null if scene.is_empty() else game.run.scene != null and game.run.scene.kind == scene))


func _seat_in_place() -> void:
	game.run.world.car.position = Vector3(-126, 0, 12)
	for peer: int in game.run.world.people:
		game.run.world._seat(peer, 0 if peer == 1 else 1)
		game.run.campaign.tell_node(game.run.world, &"_seat", [peer, 0 if peer == 1 else 1])


func _host() -> void:
	game.network.host_lan()
	await _until("o par não formou", func() -> bool: return game.partner != 0)
	await _until("as pastas não abriram", func() -> bool: return game.lobby.folders.visible)
	await create_timer(0.5).timeout
	game._create_campaign(0, 0, false)
	var run := game.run
	await _until("o convidado não montou a campanha", func() -> bool: return run.campaign.peers.size() == 2)
	run.campaign.advance_road(200.0 / run.campaign.road_pace)
	_seat_in_place()
	run.campaign.request_hold("enter_case", true)
	await _until("os dois seguraram e a chegada não veio", _phase(Campaign.Phase.DAY, "arrival"))
	run._on_skip()
	if run.scene == null:
		return _fail("um só pulou a cena da dupla")
	await _until("o voto do convidado não pulou a chegada", _phase(Campaign.Phase.DAY))
	for peer: int in run.world.people:
		run.world._seat(peer, -1)
		run.campaign.tell_node(run.world, &"_seat", [peer, -1])
	await _until("a prova do convidado não contou", func() -> bool: return run.campaign.state.found > 0.0)
	run.campaign.end_day()
	run._on_skip()
	await _until("o anoitecer não acabou", _phase(Campaign.Phase.NIGHT))
	run.world._creature_rest = 999.0
	await _until("a queda do convidado não chegou", func() -> bool: return run.campaign.peers.size() == 1)
	if game.run != run or run.campaign.phase != Campaign.Phase.NIGHT or not run.solo:
		return _fail("o anfitrião devia seguir sozinho na mesma noite")
	await _until("o convidado não voltou", func() -> bool: return run.campaign.peers.size() == 2)
	await _until("a segunda queda não chegou", func() -> bool: return run.campaign.peers.size() == 1)
	# Uma noite diferente da que ele deixou: agora espera amanhecer.
	run.campaign.lose_night()
	run._on_skip()
	run.campaign.end_day()
	run._on_skip()
	run.world._creature_rest = 999.0
	await _until("o convidado não chegou como espectador", func() -> bool: return run.campaign.waiting.size() == 1)
	if run.campaign.peers.size() != 1:
		return _fail("à noite só joga quem já estava nela")
	await create_timer(0.7).timeout
	run.campaign.win_night()
	if run.campaign.peers.size() != 2:
		return _fail("ao amanhecer o espectador entra")
	await _until("o convidado não guardou a vitória", func() -> bool: return run.campaign.peers.size() == 1)


func _connect() -> void:
	for attempt in range(20):
		game.network.join_lan("127.0.0.1")
		var limit := Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < limit:
			if game.partner != 0:
				return
			await physics_frame
	_fail("sem conexão")


func _join() -> void:
	await _connect()
	await _until("o convidado não viu as pastas", func() -> bool: return game.lobby.folders.visible or game.run != null)
	if game.run == null and not game.lobby.folders.guest:
		return _fail("o convidado não pode escolher a pasta")
	await _until("a campanha não abriu no convidado", func() -> bool: return game.run != null)
	var run := game.run
	await _until("o chamado não chegou ao convidado", func() -> bool: return run.campaign.state.call_case == FARM and run.radio.speaking)
	if run.solo:
		return _fail("o convidado acha que está sozinho")
	await _until("sem oferta de começar", func() -> bool: return run.offered() == "enter_case")
	run.campaign.request_hold("enter_case", true)
	await _until("a chegada não tocou no convidado", _phase(Campaign.Phase.DAY, "arrival"))
	await create_timer(0.4).timeout
	run._on_skip()
	await _until("a chegada não acabou no convidado", _phase(Campaign.Phase.DAY))
	await create_timer(0.3).timeout
	var me: Node3D = run.world.local_person()
	me.position = run.world._sites[FARM].clues[2].global_position * Vector3(1, 0, 1)
	await create_timer(0.4).timeout
	run.world.use()
	await _until("a prova não voltou ao convidado", func() -> bool: return is_equal_approx(run.campaign.state.found, 0.2) and not run.world._sites[FARM].clues[2].visible)
	await _until("o anoitecer não tocou no convidado", _phase(Campaign.Phase.NIGHT, "dusk"))
	await create_timer(0.3).timeout
	run._on_skip()
	await _until("a noite não começou no convidado", _phase(Campaign.Phase.NIGHT))
	await create_timer(0.4).timeout
	if Save.occupied(0):
		return _fail("o convidado não grava a campanha do anfitrião")
	game._leave_campaign()
	await create_timer(0.6).timeout
	await _connect()
	await _until("não voltou para a noite", _phase(Campaign.Phase.NIGHT))
	await _until("quem caiu na noite volta jogando", func() -> bool: return game.multiplayer.get_unique_id() in game.run.campaign.peers)
	# Fica um instante: o anfitrião confere a cada quadro que ele entrou.
	await create_timer(0.6).timeout
	game._leave_campaign()
	await create_timer(2.0).timeout
	await _connect()
	await _until("não entrou como espectador", func() -> bool: return game.run != null and game.multiplayer.get_unique_id() in game.run.campaign.waiting)
	await _until("não amanheceu para o espectador", func() -> bool: return game.run.campaign.phase == Campaign.Phase.DAWN and game.run.campaign.state.dawn == "victory")
	await _until("a vitória não ficou no convidado", func() -> bool: return Save.partner_record().solved == [FARM])
	game._leave_campaign()
	await create_timer(0.5).timeout
