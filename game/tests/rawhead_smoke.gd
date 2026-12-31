## Encontros do Cabeça-Crua. Sem argumentos, num processo só: silêncio, barulho,
## afogamento, resgates, vulto, pegadas e tocaia. Dupla: `-- --host` e `-- --join`,
## para o que atravessa a rede (ler, grifar e ser afogado como convidado).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Progress := preload("res://scripts/progress.gd")
const Hospital := preload("res://scripts/cases/hospital_case.gd")
const Map := preload("res://scripts/cases/hospital_map.gd")
const AI := preload("res://scripts/creatures/rawhead_ai.gd")
const Body := preload("res://scripts/creatures/rawhead_body.gd")
const WetMarks := preload("res://scripts/creatures/wet_marks.gd")

var case: Hospital
var me := 1


func _initialize() -> void:
	Progress.path = "user://progress_rawhead_smoke_%d.cfg" % OS.get_process_id()
	Hospital.Audio.settings_path = "user://audio_rawhead_smoke_%d.cfg" % OS.get_process_id()
	create_timer(90.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	for path: String in [Progress.path, Hospital.Audio.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _fail(message: String) -> void:
	printerr("RAWHEAD FAIL: " + message)
	quit(1)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _place(at: Vector3, yaw := 0.0) -> void:
	var hunter: Hospital.Hunter = case.local_hunter
	hunter.position = Vector3(at.x, Map.floor_y(at) + 0.02, at.z)
	hunter.rotation.y = yaw
	hunter.velocity = Vector3.ZERO


## Põe a criatura num ponto, quieta, na ronda.
func _set_creature(at: Vector3) -> void:
	case.ai.state = AI.State.PROWL
	case.ai.travel = 0.0
	case.ai.room = Map.room_of(at)
	case.ai.target = Vector3.ZERO
	case.ai.timer = 60.0
	case.ai.peek_wait = 60.0
	case.ai.rage = 0.5
	case.ai.quiet_for = 0.0
	case.ai._heard.clear()
	case.creature.position = Vector3(at.x, Map.floor_y(at), at.z)
	case._strike_left = 0.0
	case._strike_pose = 0.0
	case._attack_wait = 0.0


func _until(condition: Callable, frames: int) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _grab() -> bool:
	_place(Vector3(-14, 0, -8))
	_set_creature(Vector3(-14, 0, -9.2))
	case.ai.hear(case.creature.position, case.local_hunter.position, 14.0, case.lit_rooms(), me)
	return await _until(func() -> bool: return case.held == me, 240)


func _run() -> void:
	var game := MainScene.instantiate()
	game.campaign_mode = false
	root.add_child(game)
	await process_frame
	game._select_case(2)
	var args := OS.get_cmdline_user_args()
	var hosting := "--host" in args
	var joining := "--join" in args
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
	case = game.pilot as Hospital
	await _wait(3)
	if joining:
		await _guest()
		return
	if hosting:
		await _host()
		return
	case.second_wind = false
	case.doors[0] = true
	case.doors[1] = true

	# Parado encostado nele: não existe.
	_place(Vector3(-14, 0, -8))
	_set_creature(Vector3(-14, 0, -9))
	await _wait(150)
	if not _check(case.held == 0 and case.health[me] == 100, "ele pegou quem estava parado"):
		return
	print("RAWHEAD SILENCE PASS")

	# Barulho: agarra, afoga e a arma de choque solta.
	case.loadout[me] = [Hospital.STUN]
	case.supplies[me][Hospital.S_STUN] = 3
	if not _check(await _grab(), "o barulho não levou ao afogamento"):
		return
	await _wait(70)
	if not _check(case.health[me] < 100 and case.body.mode == Body.Mode.DROWN, "sem dano ou sem pose de afogamento"):
		return
	case.cooldown[me] = 0.0
	case._handle_action(me, Hospital.ACT_ATTACK, Hospital.STUN, Vector3.UP)
	await _wait(3)
	if not _check(case.held == 0 and case.ai.state == AI.State.STUNNED and case.local_hunter.is_physics_processing(),
			"o choque não soltou"):
		return
	print("RAWHEAD SHOCK PASS")

	# Sozinho: agarrar um cano.
	case.health[me] = 100
	if not _check(await _grab(), "não agarrou de novo"):
		return
	for i in range(Hospital.STRUGGLE_PRESSES):
		case._handle_action(me, Hospital.ACT_USE, 0, Vector3.FORWARD)
	if not _check(case.held == 0 and case.health[me] > 0 and case.health[me] <= 90, "debater-se não soltou"):
		return
	print("RAWHEAD STRUGGLE PASS")

	# Luz na sala: larga.
	case.health[me] = 100
	if not _check(await _grab(), "não agarrou para o teste da luz"):
		return
	case.powered[0] = true
	await _wait(3)
	if not _check(case.held == 0, "a luz não fez soltar"):
		return
	case.powered[0] = false
	print("RAWHEAD LIGHT PASS")

	# Segunda etapa: solta sozinho.
	case.doors[1] = false
	case.health[me] = 100
	if not _check(await _grab(), "não agarrou na etapa 2"):
		return
	if not _check(await _until(func() -> bool: return case.held == 0, 200) and case.health[me] >= 70, "etapa 2 não soltou"):
		return
	case.doors[1] = true
	print("RAWHEAD SHORT PASS")

	# Vulto: aparece na periferia, encarado some e deixa marca.
	case.health[me] = 100
	_place(Vector3(-10, 0, 1), 0.0)
	case.ai.stun(60.0)
	await _wait(45)
	_set_creature(Vector3(-20, 0, -17))
	case.ai.peek_wait = 0.0
	if not _check(await _until(func() -> bool: return case.ai.state == AI.State.PEEK, 120), "o vulto não apareceu"):
		return
	var spot := case.creature.position
	var look := spot - case.local_hunter.position
	case.local_hunter.rotation.y = atan2(-look.x, -look.z)
	if not _check(await _until(func() -> bool: return case.ai.hidden(), 90), "encarado, ele não sumiu: %s sala %d viu %s olha %s ele %s eu %s" % [case.ai.state, case.ai.room, case.ai.peek_seen, -case.local_hunter.head.global_basis.z, case.creature.position, case.local_hunter.position]):
		return
	await _wait(3)
	var left := 0
	for kind: int in [WetMarks.Kind.HAND, WetMarks.Kind.CHILD, WetMarks.Kind.STAIN]:
		left += case.wet.count(kind)
	if not _check(left > 0, "o vulto não deixou marca"):
		return
	print("RAWHEAD PEEK PASS")

	# Pegadas: sair da água marca o estrado, ele fareja e segue.
	_set_creature(Vector3(-14, 0, -14))
	case.ai.stun(60.0)
	_place(Vector3(-20, 0, -8))
	await _wait(5)
	for i in range(30):
		_place(Vector3(-19.4 + i * 0.16, 0, -8))
		await _wait(2)
	if not _check(case.wet.count(WetMarks.Kind.BOOT) >= 4, "sem pegadas de bota"):
		return
	_place(Vector3(-7, 0, 2))
	await _wait(45)
	_set_creature(Vector3(-20.6, 0, -8))
	if not _check(await _until(func() -> bool: return case.ai.state == AI.State.SNIFF, 30), "ele não farejou o rastro"):
		return
	var started := case.creature.position.x
	if not _check(await _until(func() -> bool: return case.creature.position.x > started + 3.0, 600), "ele não seguiu o rastro"):
		return
	if not _check(case.wet.count(WetMarks.Kind.CHILD) >= 1, "ele não deixou pegadas"):
		return
	var print_at := case.wet.nearest(case.creature.position, WetMarks.Kind.CHILD, 8.0)
	case.ai.stun(60.0)
	_place(print_at + Vector3(0, 0, 1.0))
	await _wait(3)
	case._handle_action(me, Hospital.ACT_USE, 0, case.local_hunter.head.global_position.direction_to(print_at))
	if not _check(case.clues[Hospital.PRINTS_DOC] and case.hud.reader.visible, "a pegada não virou documento"):
		return
	case.hud.close_document()
	print("RAWHEAD PRINTS PASS")

	# Tocaia: quem pisa no ralo é pego mesmo em silêncio.
	case.health[me] = 100
	_set_creature(Map.DRAINS[Map.WARD_A])
	case.ai.state = AI.State.LURK
	case.ai.timer = 30.0
	_place(Map.DRAINS[Map.WARD_A] + Vector3(1.0, 0, 0))
	if not _check(await _until(func() -> bool: return case.held == me, 120), "a tocaia não pegou"):
		return
	case._release()
	print("RAWHEAD LURK PASS")

	# Silêncio por muito tempo: volta à banheira.
	_place(Vector3(-3, 0, 13))
	_set_creature(Vector3(9, -1.2, -30))
	case.ai.rage = 0.0
	case.ai.quiet_for = AI.CALM_SECONDS
	if not _check(await _until(func() -> bool: return case.ai.state == AI.State.REST and case.ai.room == Map.POOL, 300),
			"calado, ele não voltou à banheira"):
		return
	print("RAWHEAD REST PASS")
	quit(0)


func _host() -> void:
	var guest := case.peer_ids[1]
	case.doors[0] = true
	case.doors[1] = true
	case.ai.stun(60.0)
	_place(Vector3(-3, 0, 13))
	await _wait(30)
	case._collect(guest, 0)
	if not _check(await _until(func() -> bool: return case.marks.get(0, []).size() == 1, 300), "o grifo do convidado não chegou"):
		return
	# Afoga o convidado, parado numa ala escura.
	await _wait(60)
	var there := (case.hunters[guest] as Hospital.Hunter).position
	_set_creature(Vector3(there.x, 0, there.z - 1.2))
	case.ai._heard[guest] = case.ai.clock
	if not _check(await _until(func() -> bool: return case.held == guest, 240), "o convidado não foi agarrado"):
		return
	await _wait(60)
	case.loadout[me] = [Hospital.STUN]
	case.supplies[me][Hospital.S_STUN] = 1
	_place(there + Vector3(1.0, 0, 0.6))
	await _wait(3)
	case.cooldown[me] = 0.0
	case._handle_action(me, Hospital.ACT_ATTACK, Hospital.STUN, case.local_hunter.head.global_position.direction_to(case.creature.position + Vector3.UP * 0.6))
	if not _check(case.held == 0 and case.health[guest] > 0, "o parceiro não resgatou"):
		return
	print("RAWHEAD HOST PASS")
	await _wait(90)
	quit(0)


func _guest() -> void:
	var id := root.multiplayer.get_unique_id()
	_place(Vector3(-14, 0, -8))
	if not _check(await _until(func() -> bool: return case.hud.reader.visible, 600), "o documento não abriu no convidado"):
		return
	case._send_mark(0, 2, true)
	if not _check(await _until(func() -> bool: return case.marks.get(0, []) == [2], 300), "o grifo não voltou"):
		return
	case.hud.close_document()
	if not _check(await _until(func() -> bool: return case.held == id, 900), "o convidado não soube que foi agarrado"):
		return
	if not _check(not case.local_hunter.is_physics_processing() and case.local_hunter.head.position.y < 0.5, "convidado preso ainda anda"):
		return
	if not _check(await _until(func() -> bool: return case.held == 0, 600), "a soltura não chegou"):
		return
	await _wait(5)
	if not _check(case.local_hunter.is_physics_processing() and case.local_hunter.head.position.y > 1.5, "não voltou a andar"):
		return
	print("RAWHEAD GUEST PASS")
	quit(0)
