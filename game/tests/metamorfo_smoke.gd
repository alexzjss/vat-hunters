## Comportamento do Metamorfo (um processo, solo): animação, vulto, rastros,
## provas, captura, fuga e derrota. Com --host / --join: o resgate em dupla.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Town := preload("res://scripts/cases/shapeshifter_case.gd")
const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const Progress := preload("res://scripts/progress.gd")

var game: Node
var case: Town


func _initialize() -> void:
	Progress.path = "user://progress_metamorfo_%d.cfg" % OS.get_process_id()
	Town.Audio.settings_path = "user://audio_metamorfo_%d.cfg" % OS.get_process_id()
	create_timer(90.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	for path: String in [Progress.path, Town.Audio.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _fail(message: String) -> void:
	printerr("METAMORFO FAIL: " + message)
	quit(1)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _place(id: int, at: Vector3, yaw := 0.0) -> void:
	var hunter: Town.Hunter = case.hunters[id]
	hunter.position = Vector3(at.x, 0.05, at.z)
	hunter.velocity = Vector3.ZERO
	hunter.rotation.y = yaw
	hunter.head.rotation.x = 0.0


func _calm() -> void:
	case._swap_wait = 999.0
	case._mimic_wait = 999.0
	case._scatter_wait = 999.0


## Um passo do cérebro, sem esperar o relógio do jogo.
func _think(delta := 0.1) -> void:
	case._update_fake(delta)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hosting := "--host" in args
	var joining := "--join" in args
	game = MainScene.instantiate()
	game.campaign_mode = false
	root.add_child(game)
	await process_frame
	game._select_case(3)
	if hosting:
		game.network.host_lan()
		while game.partner == 0:
			await process_frame
		game._start_hunt()
	elif joining:
		game.network.join_lan("127.0.0.1")
	else:
		game._start_solo()
	while game.pilot == null:
		await process_frame
	case = game.pilot as Town
	await _wait(3)
	if joining:
		await _guest()
	elif hosting:
		await _host()
	else:
		await _solo()


func _body() -> bool:
	var body := case.faceless
	if not _check(body.rigged(), "o modelo sem rosto não carregou o esqueleto"):
		return false
	body.pose = Body.Pose.IDLE
	body.animate(1.0, 0.0)
	var idle := body.bone_rotation("RightArm")
	body.pose = Body.Pose.GRAB
	body.animate(1.0, 0.0)
	if not _check(idle.angle_to(body.bone_rotation("RightArm")) > 0.5, "o bote não mexe o braço"):
		return false
	body.pose = Body.Pose.WALK
	body.animate(0.3, 2.0)
	var leg := body.bone_rotation("LeftUpLeg")
	body.animate(0.3, 2.0)
	return _check(leg.angle_to(body.bone_rotation("LeftUpLeg")) > 0.05, "a passada não anda")


func _solo() -> void:
	case.set_physics_process(false)
	_calm()
	if not _body():
		return
	print("METAMORFO BODY PASS")
	# Vulto: parado sem rosto na periferia; encarado, some e deixa marca.
	_place(1, Vector3(0, 0, 0))
	case._mode = Town.Mode.WATCH
	case._spot = Vector3(3.5, 0, -7)
	case._mode_time = 20.0
	case.fake_at = case._spot
	_place(1, Vector3(0, 0, 0), 0.45)
	await _wait(2)
	_think()
	if not _check(case.look == Town.Look.FACELESS and case._mode == Town.Mode.WATCH, "na periferia o vulto devia ficar"):
		return
	var marks: int = case.prints.fresh_count()
	_place(1, Vector3(0, 0, 0), -atan2(3.5, 7.0))
	await _wait(2)
	_think()
	if not _check(case.look == Town.Look.HIDDEN and case.prints.fresh_count() == marks + 2, "encarado, devia sumir e deixar a marca"):
		return
	print("METAMORFO VULTO PASS")
	# Rastro que muda de pé, e a pele: as duas viram anotação.
	case._print.rpc(Vector3(0, 0, -10), 0.0, 1, false)
	case._print.rpc(Vector3(0, 0, -11), 0.0, -1, true)
	_place(1, Vector3(0, 0, -9))
	await _wait(2)
	var eye: Vector3 = case.local_hunter.head.global_position
	case._handle_action(1, Town.ACT_USE, 1, eye.direction_to(Vector3(0, 0.05, -11)))
	case._leave_skin.rpc(Vector3(2, 0, -10.5))
	case._handle_action(1, Town.ACT_USE, 1, eye.direction_to(Vector3(2, 0.05, -10.5)))
	if not _check(case.signs.prints and case.signs.skin, "pegadas e pele não foram registradas: %s" % case.signs):
		return
	if not _check("pé descalço" in case._case_journal()[0], "a prova não foi para o diário"):
		return
	print("METAMORFO SIGNS PASS")
	# Reflexo: criatura atrás do caçador aparece na vidraça à frente.
	var camera: Camera3D = case.local_hunter.camera
	var pane: Vector3 = case.reflection.panes[0]
	_place(1, Vector3(pane.x + pane.y * 3.0, 0, pane.z), PI / 2.0 * pane.y)
	await _wait(2)
	var behind := Vector3(pane.x + pane.y * 6.0, 0, pane.z)
	if not _check(case.reflection.advance(0.1, camera, behind, 0.0, true), "sem reflexo com a criatura atrás"):
		return
	if not _check(not case.reflection.advance(0.1, camera, Vector3(pane.x + pane.y * 6.0, 0, pane.z + 9.0), 0.0, true), "reflexo sem geometria"):
		return
	print("METAMORFO MIRROR PASS")
	# Caça: olhado, congela; sem olhar, chega por trás e toma o lugar.
	case.freed = true
	case.originals[case.form] = case.HIDES[case.form]
	case._grudge = 0
	_place(1, Vector3(0, 0, -12))
	await _wait(2)
	case._mode = Town.Mode.ROAM
	case._flee_left = 0.0
	case.fake_at = Vector3(0, 0, -17)
	case._attack_wait = 0.0
	_think()
	if not _check(case.fake_at.distance_to(Vector3(0, 0, -17)) < 0.01, "andou enquanto era olhado"):
		return
	_place(1, Vector3(0, 0, -12), PI)
	await _wait(2)
	for i in range(100):
		_think()
		if not case.captured.is_empty():
			break
	if not _check(case.captured.has(1) and case.mimic == 1 and case.outcome == 0, "não capturou pelas costas %s obs=%s hp=%s cap=%s gap=%s" % [case.fake_at, case.observed(case.fake_at), case.health, case.captured, case._capture_rest]):
		return
	if not _check(case.local_hunter.position.distance_to(case.captured[1]) < 0.2 and not case.local_hunter.is_physics_processing(), "o preso não foi para a cela"):
		return
	case.cooldown[1] = 0.0
	case._handle_action(1, Town.ACT_ATTACK, Town.BLADE, Vector3.FORWARD)
	if not _check(case.outcome == 0, "preso não pode atacar"):
		return
	print("METAMORFO CAPTURE PASS")
	# Debater-se com ele na cela perde o progresso; sozinho, solta.
	case._holding[1] = true
	case._update_captives(2.0)
	if not _check(case.bound_progress > 0.2, "segurar E não avança"):
		return
	case._visit_wait = 0.0
	for i in range(600):
		case._update_captives(0.1)
		if case.bound_progress == 0.0:
			break
	if not _check(case.bound_progress == 0.0, "ele não voltou para conferir a cela"):
		return
	case._visit_wait = 999.0
	case._visit_left = 0.0
	for i in range(100):
		case._update_captives(0.1)
		if case.captured.is_empty():
			break
	await _wait(2)
	if not _check(case.captured.is_empty() and case.local_hunter.is_physics_processing(), "não se soltou"):
		return
	print("METAMORFO ESCAPE PASS")
	case._capture(1)
	if not _check(case.outcome == -1 and case.hud.finish.visible, "a segunda captura devia encerrar o caso no solo"):
		return
	print("METAMORFO DEFEAT PASS")
	quit(0)


func _host() -> void:
	var guest: int = case.peer_ids[1]
	_calm()
	case._attack_wait = 999.0
	case._mode_time = 999.0
	case.fake_at = Vector3(0, 0, 8)
	_place(1, Vector3(0, 0, -12))
	await _wait(30)
	case._capture(guest)
	if not _check(case.outcome == 0 and case.mimic == 2, "a captura do convidado encerrou a partida ou não copiou"):
		return
	var cell: Vector3 = case.captured[guest]
	_place(1, cell + Vector3(-1.4, 0, 0), -PI / 2.0)
	case.local_hunter.head.rotation.x = -0.6
	await _wait(20)
	Input.action_press("interact")
	for i in range(600):
		_calm()
		case._attack_wait = 999.0
		if case.captured.is_empty():
			break
		await physics_frame
	Input.action_release("interact")
	if not _check(case.captured.is_empty(), "o parceiro não desamarrou (progresso %f)" % case.bound_progress):
		return
	print("METAMORFO RESCUE PASS")
	await _wait(60)
	case._capture_rest = 0.0
	case._capture(guest)
	case.damage(1, 999)
	if not _check(case.outcome == -1, "um preso e um caído devia ser derrota"):
		return
	print("METAMORFO OVERRUN PASS")
	await _wait(60)
	quit(0)


func _guest() -> void:
	var id := root.multiplayer.get_unique_id()
	for i in range(900):
		if case.captured.has(id):
			break
		await physics_frame
	await _wait(5)
	if not _check(case.captured.has(id) and not case.local_hunter.is_physics_processing() \
			and case.local_hunter.position.distance_to(case.captured[id]) < 0.3, "o convidado não se viu preso"):
		return
	case._request_action.rpc_id(1, Town.ACT_USE, 1, Vector3.FORWARD)
	for i in range(900):
		if case.captured.is_empty():
			break
		await physics_frame
	await _wait(3)
	if not _check(case.captured.is_empty() and case.local_hunter.is_physics_processing(), "o convidado não foi solto"):
		return
	for i in range(900):
		if case.outcome != 0:
			break
		await physics_frame
	if not _check(case.outcome == -1, "a derrota não chegou ao convidado"):
		return
	print("METAMORFO GUEST PASS")
	quit(0)
