## Joga o Caso 4 até o fim. Solo: sem argumentos (--loss para derrota).
## Dupla por ENet: um processo com --host, outro com --join (ambos com --loss na derrota).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Town := preload("res://scripts/cases/shapeshifter_case.gd")
const TIMEOUT := 90.0

var game: Main
var case: Town
var hosting := false
var joining := false
var losing := false


func _initialize() -> void:
	Progress.path = "user://progress_town_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	joining = "--join" in args
	losing = "--loss" in args
	Town.Audio.settings_path = "user://audio_town_smoke_%d.cfg" % OS.get_process_id()
	create_timer(TIMEOUT).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)
	if FileAccess.file_exists(Town.Audio.settings_path):
		DirAccess.remove_absolute(Town.Audio.settings_path)


func _fail(message: String) -> void:
	printerr("TOWN FAIL: " + message)
	quit(1)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	await process_frame
	game._select_case(3)
	if hosting:
		game.network.host_lan()
	elif joining:
		game.network.join_lan("127.0.0.1")
	else:
		game._start_solo()
	if hosting:
		# No rádio o anfitrião escolhe no mapa e dá a partida.
		while game.partner == 0:
			await process_frame
		game._start_hunt()
	while game.pilot == null:
		await process_frame
	case = game.pilot as Town
	if not _check(case != null, "o lobby não abriu o Caso 4"):
		return
	await _wait(3)
	var pair := hosting or joining
	if not _check(case.hunters.size() == (2 if pair else 1) and case.local_hunter.camera.current, "caçadores não iniciaram"):
		return
	print("TOWN BOOT PASS")
	if joining:
		await _guest()
	else:
		await _authority(pair)


func _place(id: int, at: Vector3) -> void:
	var hunter: Town.Hunter = case.hunters[id]
	hunter.position = Vector3(at.x, 0.05, at.z)
	hunter.velocity = Vector3.ZERO


## A cópia fica parada onde o teste mandar, sem trocar de corpo.
func _hold(at: Vector3) -> void:
	case._swap_wait = 999.0
	case._mimic_wait = 999.0
	case._scatter_wait = 999.0
	case._attack_wait = 999.0
	case._mode = Town.Mode.ROAM
	case._mode_time = 999.0
	case.fake_at = at
	case._flee_left = 0.0


func _act(id: int, kind: int, slot: int, target: Vector3) -> void:
	case.cooldown[id] = 0.0
	var hunter: Town.Hunter = case.hunters[id]
	case._handle_action(id, kind, slot, hunter.head.global_position.direction_to(target))


func _take(id: int, bag: Array) -> void:
	_place(id, Vector3(-3, 0, 13.0))
	case._apply_loadout(id, bag)


func _authority(pair: bool) -> void:
	var host := 1
	if losing:
		await _lose(pair)
		return
	_take(host, [1, Town.BLADE, Town.CAMERA])
	await _wait(2)
	if not _check(case.supplies[host][Town.S_FILM] == Town.FILM_STOCK, "carga do porta-malas"):
		return
	case.hud.open_wheel(Town.CAMERA)
	await _wait(2)
	case.hud.close_wheel(false)
	print("TOWN TRUNK PASS")
	# A foto da cópia denuncia; a lâmina sem o original não mata.
	var square := Vector3(0, 0, -12)
	_hold(square)
	_place(host, Vector3(0, 0, -10.4))
	await _wait(3)
	_act(host, Town.ACT_ATTACK, Town.CAMERA, square + Vector3.UP * 1.5)
	if not _check(case.identified == case.form and case.supplies[host][Town.S_FILM] == Town.FILM_STOCK - 1, "a foto não revelou a cópia"):
		return
	_hold(square)
	_act(host, Town.ACT_ATTACK, Town.BLADE, square + Vector3.UP * 1.2)
	if not _check(case.outcome == 0 and not case.harmed, "a prata matou sem o original"):
		return
	print("TOWN PHOTO PASS")
	var stands: Array[Vector3] = [Vector3(12.3, 0, -9.0), Vector3(8.2, 0, -5.5), Vector3(-12.2, 0, -0.5),
		Vector3(-12.2, 0, -22.0), Vector3(-14.6, 0, -26.0), Vector3(-16.7, 0, -10.0),
		Vector3(19.2, 0, -55.0), Vector3(16.6, 0, -47.0), Vector3(16.6, 0, -41.0)]
	for index in range(9):
		_hold(Vector3(0, 0, 8))
		_place(host, stands[index])
		await _wait(3)
		_act(host, Town.ACT_USE, 1, case.map.clue_points[index])
		if not _check(case.clues[index], "prova %d (%s) inalcançável" % [index, Town.PROOFS[index].name]):
			return
	await _wait(2)
	if not _check(case.doors[0] and case.doors[1] and case.map.door_open[1], "as portas não abriram"):
		return
	print("TOWN CLUES PASS")
	var form := case.form
	var hide: Vector3 = Town.HIDES[form]
	_hold(Vector3(0, 0, 8))
	_place(host, hide + Vector3(-1.5, 0, 0))
	await _wait(3)
	_act(host, Town.ACT_USE, 1, hide + Vector3.UP * 1.2)
	if not _check(case.freed, "o original de %s não foi solto" % Town.NAMES[form]):
		return
	for stop: Vector3 in [Vector3(10.5, 0, -46), Vector3(10.5, 0, -40), Vector3(7, 0, -40), Vector3(0, 0, -40), Vector3(0, 0, -24), Vector3(0, 0, -12)]:
		_place(host, stop)
		var frames := 0
		while case.originals[form].distance_to(stop) > 2.2 and frames < 900:
			_hold(Vector3(0, 0, 8))
			case.originals[form] = case.originals[form].move_toward(stop, 0.25)
			frames += 1
			await physics_frame
	print("TOWN ESCORT PASS")
	var spot := Vector3(0, 0, -16)
	_place(host, Vector3(0, 0, -12))
	case.originals[form] = Vector3(1.2, 0, -12.5)
	if pair:
		# Na dupla, é o parceiro que dá o golpe.
		_place(host, Vector3(-3, 0, 13.0))
		case._apply_loadout(host, [1, Town.CAMERA])
		_place(host, Vector3(0, 0, -12))
		var waiting := 0
		while case.outcome == 0 and waiting < 1200:
			_hold(spot)
			waiting += 1
			await physics_frame
	else:
		_place(host, Vector3(-1.0, 0, -14.6))
		_hold(spot)
		await _wait(3)
		_hold(spot)
		_act(host, Town.ACT_ATTACK, Town.BLADE, spot + Vector3.UP * 1.2)
	if not _check(case.outcome == 1, "a prata não matou diante do original"):
		return
	if not _check(case.hud.finish.visible and Town.CLEAN_ENDING in case.hud.finish_message.text, "tela de vitória"):
		return
	print("TOWN WIN PASS")
	await _wait(60)
	quit(0)


func _lose(pair: bool) -> void:
	case.freed = true
	var frames := 0
	while case.outcome == 0 and frames < 3000:
		case._mimic_wait = 999.0
		case._scatter_wait = 999.0
		for id in case.peer_ids:
			if case.health[id] > 0:
				_place(id, Vector3(0, 0, -12))
				case._attack_wait = minf(case._attack_wait, 0.1)
				case._flee_left = 0.0
				case.fake_at = Vector3(0, 0, -13)
				break
		frames += 1
		await physics_frame
	if not _check(case.outcome == -1 and case.hud.finish.visible, "a criatura não derrubou os caçadores (dupla: %s)" % pair):
		return
	print("TOWN DEFEAT PASS")
	await _wait(60)
	quit(0)


func _guest() -> void:
	var id := root.multiplayer.get_unique_id()
	if not losing:
		var frames := 0
		while not (case.freed and case.fake_at.z < -15.0 and case.fake_at.z > -17.0) and frames < 3000:
			frames += 1
			await physics_frame
		if not _check(case.freed, "o convidado não viu o original solto"):
			return
		case.local_hunter.position = Vector3(-3, 0.05, 13.0)
		await _wait(20)
		case._request_loadout.rpc_id(1, [2, 6, Town.BLADE])
		await _wait(20)
		if not _check(Town.BLADE in case.loadout[id], "carga do convidado"):
			return
		case.local_hunter.position = Vector3(-1.0, 0.05, -14.6)
		await _wait(60)
		var target := Vector3(0, 1.2, -16)
		case._request_action.rpc_id(1, Town.ACT_ATTACK, Town.BLADE, case.local_hunter.head.global_position.direction_to(target))
	var waiting := 0
	while case.outcome == 0 and waiting < 3600:
		waiting += 1
		await physics_frame
	if not _check(case.outcome == (-1 if losing else 1) and case.hud.finish.visible, "resultado não chegou ao convidado"):
		return
	print("TOWN GUEST PASS")
	quit(0)
