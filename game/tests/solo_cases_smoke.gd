extends SceneTree

## Os quatro casos com um caçador só: abre pelo quadro, usa o segundo fôlego,
## perde, recomeça e vence.

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")
const Sawmill := preload("res://scripts/sawmill.gd")
const MotelEnvironment := preload("res://scripts/cases/motel_environment.gd")
const Equipment := preload("res://scripts/equipment_view.gd")

var game: Main


func _initialize() -> void:
	Audio.settings_path = "user://audio_solo_cases_%d.cfg" % OS.get_process_id()
	Progress.path = "user://progress_solo_cases_%d.cfg" % OS.get_process_id()
	create_timer(200.0).timeout.connect(func() -> void: _fail("Tempo excedido."))
	_run.call_deferred()


func _finalize() -> void:
	for path: String in [Audio.settings_path, Progress.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _run() -> void:
	game = MainScene.instantiate() as Main
	root.add_child(game)
	var cases: Array = game.CaseCatalog.CASES
	for index in range(cases.size()):
		var id: String = cases[index].id
		if not await _defeat(index, id):
			return
		if not await _victory(index, id):
			return
		print("SOLO CASE PASS: ", id)
	print("SOLO CASES PASS: ", cases.size())
	quit()


func _open(index: int, id: String) -> Node:
	game._select_case(index)
	game._start_solo()
	await physics_frame
	await physics_frame
	var case: Node = game.pilot
	if case == null or case.peer_ids.size() != 1 or case.hunters.size() != 1 or game._case_id != id:
		_fail("O solo não abriu o caso " + id)
		return null
	if case.has_method("_end_intro"):
		case._end_intro()
	if "moments_enabled" in case:
		case.moments_enabled = false
	case._update_hud()
	return case


func _close() -> void:
	game._leave_case()
	await process_frame
	await process_frame


func _hurt(case: Node, id: String) -> void:
	# O motel tem um ponto único de dano; nos outros o teste zera a vida pelo mesmo caminho do ataque.
	if case.has_method("_damage_hunter"):
		for i in range(4):
			case._damage_hunter(1, 25)
		return
	var hunter: Node3D = case.hunters[1]
	var frames := 0
	case.health[1] = 25
	while case.health[1] == 25 and frames < 900:
		case.attack_timer = 0.0 if case._ghost_pose != 0 else case.attack_timer
		case.ghost.position = hunter.position + Vector3(0.6, 1.2, 0.0)
		if case._ghost_pose == 0:
			case._ghost_attack_target = 1
			case._ghost_phase_left = 1.0
			case._set_ghost_attack_pose.rpc(2, 1)
		await physics_frame
		frames += 1
	if frames >= 900:
		_fail("A criatura não acertou o caçador em " + id)


func _defeat(index: int, id: String) -> bool:
	var case: Node = await _open(index, id)
	if case == null:
		return false
	await _hurt(case, id)
	if case.health[1] != 50 or case.outcome != 0 or case.second_wind:
		_fail("Sem segundo fôlego em %s (vida %d)." % [id, case.health[1]])
		return false
	case._update_hud()
	await _hurt(case, id)
	if case.health[1] != 0 or case.outcome != -1:
		_fail("A segunda queda devia encerrar " + id)
		return false
	case._update_hud()
	if case.finish_message.text.contains("dois caçadores"):
		_fail("A derrota solo fala em dois caçadores: " + id)
		return false
	await _close()
	if Progress.solved(id):
		_fail("Derrota não pode marcar o caso como resolvido.")
		return false
	return true


## Põe o caçador perto do alvo, mira e age como o anfitrião faria.
func _act(case: Node, target: Vector3, slot: int, offset := Vector3(0.0, 0.0, 1.3)) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.position = target + offset
	hunter.position.y = case.hunters[1].position.y if absf(target.y) < 0.2 else hunter.position.y
	if case.farm != null if "farm" in case else false:
		if case.farm.has_method("grounded"):
			hunter.position = case.farm.grounded(Vector3(hunter.position.x, 0.05, hunter.position.z))
	await physics_frame
	var aim: Vector3 = (target - hunter.head.global_position).normalized()
	case.kit = slot
	case._handle_action(1, 0, slot, aim)


func _victory(index: int, id: String) -> bool:
	var case: Node = await _open(index, id)
	if case == null:
		return false
	# Criatura longe para o ritual não ser interrompido.
	if "ghost" in case:
		case.ghost_ai.vanish()
		case.banished_for = 600.0
	match index:
		0:
			# O caso piloto já é coberto pelo solo_smoke: aqui só o limite de itens e o registro.
			if case._loadout_limit() != 4:
				_fail("O solo devia levar 4 itens no caso 1.")
				return false
			case.outcome = 1
		1:
			await _act(case, Sawmill.office_clue(), 1, Vector3(0.8, 0.0, 1.2))
			await _act(case, Sawmill.mill_clue(), 1, Vector3(0.8, 0.0, 1.2))
			for slot: int in [1, 4, 5]:
				if slot == 5:
					case._handle_action(1, 4, case.FLARE_SLOT, Vector3.FORWARD)
					var flare: Node3D = case.flares.values()[0]
					case.ghost.position = Sawmill.ritual_heart() + Vector3(2.0, 1.2, 0.0)
					flare.burning = true
					flare.resting = true
					flare.position = case.ghost.position + Vector3(0.6, -0.7, 0.3)
					if case._flare_lighting_stalker() == null:
						_fail("O sinalizador não iluminou o Espreitador.")
						return false
				await _act(case, Sawmill.ritual_heart(), slot, Vector3(1.2, 0.0, 1.2))
		2:
			await _act(case, case.TARGETS[0], 1)
			await _act(case, case.TARGETS[1], 1)
			for slot: int in [1, 4, 5]:
				await _act(case, case.TARGETS[2], slot, Vector3(0.0, 0.0, 1.6))
		3:
			for target in range(4):
				var at: Vector3 = MotelEnvironment.TARGETS[target]
				var side := Vector3(-1.25, 0.0, 0.8) if at.x > 5.0 else (Vector3(1.25, 0.0, 0.8) if at.x < -8.0 else Vector3(0.0, 0.0, 1.35))
				await _act(case, at, 1, side)
			for step in range(4):
				case.collector.position = MotelEnvironment.MIRROR_ANCHORS[4]
				case.collector_ai.mirror_index = 4
				case.collector_ai.teleport_left = 99.0
				await _act(case, MotelEnvironment.TARGETS[4], Equipment.RITUAL_CHALK_SLOT)
			for i in range(3):
				await physics_frame
			case._set_light_mode(case.LIGHT_UV)
			await _act(case, case.collector.global_position + Vector3.UP * 0.65, Equipment.UV_FLASHLIGHT_SLOT)
	await process_frame
	await process_frame
	if case.outcome != 1 or not Progress.solved(id):
		_fail("O solo não venceu ou não salvou %s (resultado %d, aviso '%s')." % [id, case.outcome, case.notice])
		return false
	await _close()
	return true


func _fail(message: String) -> void:
	push_error(message)
	printerr("FAIL: ", message)
	quit(1)
