## A campanha no Vale de Alkor com a Fazenda, como o jogo abre pelo menu.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/campaign_alkor_smoke.gd
##   dupla, sem --fixed-fps: ... -- --host   e, em outro processo,   ... -- --join
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Save := preload("res://scripts/campaign/campaign_save.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const ALKOR := "res://scripts/cases/alkor_world.gd"
const FARM := "case_01_peao_sem_nome"

var _failed := false


func _initialize() -> void:
	Save.folder = "user://campaign_alkor_%d" % OS.get_process_id()
	create_timer(280.0).timeout.connect(func() -> void: _check(false, "tempo esgotado"))
	_run.call_deferred()


func _finalize() -> void:
	if DirAccess.dir_exists_absolute(Save.folder):
		for file in DirAccess.get_files_at(Save.folder):
			DirAccess.remove_absolute(Save.folder.path_join(file))
		DirAccess.remove_absolute(Save.folder)


func _check(good: bool, what: String) -> bool:
	if not good and not _failed:
		_failed = true
		printerr("ALKOR FAIL: ", what)
		quit(1)
	return good


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _run() -> void:
	var game: Node = MainScene.instantiate()
	game.cinematics = false
	root.add_child(game)
	await _frames(2)
	var args := OS.get_cmdline_user_args()
	if "--host" in args or "--join" in args:
		await _duo(game, "--host" in args)
		return
	game._create_campaign(0, 1, false)
	var run: Node = game.run
	var world: Node3D = run.world
	if not _check(world.get_script().resource_path == ALKOR and world.car != null, "o Vale de Alkor não abriu"):
		return
	await _frames(10)
	_check(world.case_place("posto").center.distance_to(world.car_transform().origin) < 80.0, "começa no posto")
	run.campaign.advance_road(200.0)
	_check(run.campaign.state.call_case == FARM, "chamado da Fazenda")
	_check(run.offered() == "", "do posto não se começa")
	var areas: Array = run._areas(FARM)
	_check(areas.size() == 2, "a Fazenda tem duas áreas: %s" % [areas])
	world.local_person().global_position = areas[1].center + Vector3.UP
	_check(run.offered() == "enter_case", "começa pela vila")
	# O caso aberto com o carro na vila deixa a dupla nela.
	var before: Dictionary = run.campaign.state.to_dict()
	world.car.place(Transform3D(Basis.IDENTITY, areas[1].center + Vector3.UP * 0.5))
	run.campaign.enter_case()
	run._on_skip()
	await _frames(3)
	_check(world.car_transform().origin.distance_to(areas[1].center) < 12.0, "começar pela vila não leva o carro à fazenda")
	_check(world.brother_of(1) == 1, "o anfitrião é o caçador escolhido")
	run.campaign.state = run.campaign.State.from_dict(before)
	run.campaign.state.lost.assign([FARM])
	await process_frame
	await process_frame
	_check(String(world.ui.map.notes.get(FARM, "")).contains("de novo"), "o caso perdido tem outro bilhete no mapa")
	run.campaign.state.lost.clear()
	world.bring_back(FARM)
	await _frames(5)
	_check(run.offered() == "enter_case", "ou pela fazenda")
	run.campaign.enter_case()
	run._on_skip()
	world.ask("sit", 0)
	await _frames(3)
	_check(world.is_seated(1) and run.offered() == "end_day", "no carro, na fazenda, encerra-se o dia")
	run.campaign.end_day()
	await _frames(3)
	_check(run.scene != null and run.scene.view.camera.is_current(), "a cena do anoitecer manda na câmera")
	run._on_skip()
	await _frames(3)
	_check(not world.is_seated(1) and run.cycle.is_dark() and run.mist.active, "a noite começa fora do carro")
	_check(world.hunters[1].lamp_power == 2.0, "a lanterna da noite tem o dobro da força")
	_check(world.hunters[1].camera.is_current(), "a câmera volta para a pessoa")
	# A pé, para fora, no fundo da névoa.
	var me: Node3D = world.hunters[1]
	var out: Vector3 = run.mist.center + Vector3(run.mist.radius + 45.0, 0, 0)
	me.global_position = Vector3(out.x, world.height_at(out.x, out.z) + 1.0, out.z)
	me.velocity = Vector3(4, 0, 0)
	var yaw := me.rotation.y
	world._physics_process(0.016)
	_check(absf(angle_difference(yaw, me.rotation.y)) > 3.0, "a névoa vira quem sai")
	await _frames(2)
	# A vista muda no quadro desenhado, que sem --fixed-fps pode vir depois.
	for i in range(2):
		await process_frame
	_check(run.cycle.mist >= 0.99, "e fecha a vista")
	run.campaign.lose_night()
	run._on_skip()
	await _frames(5)
	_check(run.campaign.phase == Campaign.Phase.DAY and run.campaign.night == 2, "segundo dia")
	_check(me.global_position.distance_to(world.car_transform().origin) < 6.0, "acorda-se junto do carro")
	var where: Vector3 = world.car_transform().origin
	game._leave_campaign()
	await _frames(3)
	game._continue_campaign()
	await _frames(5)
	_check(game.run != null and game.run.world.car_transform().origin.distance_to(where) < 3.0, "o carro volta onde estava")
	await _next_case(game)
	if not _failed:
		print("ALKOR PASS: posto, duas áreas, dia, noite, névoa, perda, retomada e os casos seguintes")
		quit(0)


func _until(what: String, condition: Callable, seconds := 45.0) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not _failed and not condition.call():
		if Time.get_ticks_msec() > limit:
			return _check(false, what)
		await physics_frame
	return not _failed


## Os dois pelo menu: as pastas, o mesmo vale, o chamado e o caso aberto nos dois lados.
func _duo(game: Node, hosting: bool) -> void:
	if hosting:
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	await _until("as pastas não abriram", func() -> bool: return game.partner != 0 and game.lobby.folders.visible)
	if hosting:
		await create_timer(0.5).timeout
		game._create_campaign(0, 1, false)
		await _until("o convidado não entrou", func() -> bool: return game.run.campaign.peers.size() == 2)
	await _until("a campanha não abriu", func() -> bool: return game.run != null and game.run.world.hunters.size() == 2)
	if _failed:
		return
	var run: Node = game.run
	_check(run.world.get_script().resource_path == ALKOR, "os dois no Vale de Alkor")
	if hosting:
		run.campaign.advance_road(200.0)
		await create_timer(1.0).timeout
		run.campaign.enter_case()
	await _until("o caso não abriu", func() -> bool: return run.world.case != null and run.campaign.active_case == FARM)
	_check(run.campaign.phase == Campaign.Phase.DAY and run.link != null, "o dia da Fazenda, com a investigação ligada")
	if hosting:
		await _until("o convidado não terminou", func() -> bool: return game.partner == 0)
	else:
		await create_timer(1.0).timeout
	if not _failed:
		print("ALKOR DUO PASS (%s)" % ["anfitrião" if hosting else "convidado"])
		quit(0)


## Vencida a Fazenda, a mesma campanha chama os outros casos, cada um uma vez, em qualquer
## ordem; cada um abre, é salvo e retoma. Depois do último, o rádio se cala.
func _next_case(game: Node) -> void:
	var left: Array[String] = game.CASES.duplicate()
	left.erase(FARM)
	while not left.is_empty() and not _failed:
		_win(game.run)
		await _frames(5)
		var run: Node = game.run
		_check(run.campaign.phase == Campaign.Phase.ROAD and run.world.case == null, "o caso vencido fecha")
		run.campaign.advance_road(400.0)
		var next: String = run.campaign.state.call_case
		if not _check(next in left and run.radio.speaking, "o rádio chama um caso que falta: " + next):
			return
		left.erase(next)
		run.world.bring_back(next)
		await _frames(5)
		_check(run.offered() == "enter_case", "dá para começar ao chegar: " + next)
		run.campaign.enter_case()
		run._finish_scene()
		await _frames(5)
		_check(run.world.case != null and run.link != null and run.campaign.phase == Campaign.Phase.DAY, "o dia de " + next)
		game._leave_campaign()
		await _frames(3)
		var folder: Dictionary = game._folders()[0]
		_check(folder.solved.size() == game.CASES.size() - left.size() - 1 and String(folder.where).begins_with(game._place_name(next)), "a pasta: %s" % folder)
		print("pasta: ", folder.where, " / ", folder.solved)
		game._continue_campaign()
		await _frames(5)
		_check(game.run != null and game.run.campaign.active_case == next and game.run.world.case != null, "e retoma em " + next)
	_win(game.run)
	await _frames(5)
	game.run.radio.clear()
	game.run.campaign.advance_road(2000.0)
	_check(game.run.campaign.state.call_case.is_empty() and not game.run.radio.speaking, "vencidos todos, o rádio se cala")


func _win(run: Node) -> void:
	run.campaign.end_day()
	run._finish_scene()
	run.campaign.win_night({})
	run._finish_scene()
	run.campaign.leave_dawn()
