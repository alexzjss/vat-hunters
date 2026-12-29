extends SceneTree

## Cada caso do catálogo com um caçador só: abre, usa o segundo fôlego, perde,
## recomeça e vence. O ritual de cada um é coberto pelo smoke próprio do caso.

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")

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
	game.fixed_seed = 0
	game.cinematics = false
	var cases: Array = game.CaseCatalog.CASES
	for index in range(cases.size()):
		var id: String = cases[index].id
		if not await _defeat(index, id):
			return
		if not await _victory(index, id):
			return
		print("SOLO CASE PASS: ", id)
	if not await _difficulties():
		return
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
	# As caçadas novas têm um ponto único de dano.
	if case.has_method("creature_damage"):
		case.damage(1, 100)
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
	var scene: Node = case.get_node_or_null("DefeatScene")
	if scene == null or case.hud.visible or not case.finish.visible:
		_fail("A derrota não abriu a cena por cima do resultado: " + id)
		return false
	scene.end()
	if not case.hud.visible:
		_fail("O resultado não voltou depois da cena de derrota: " + id)
		return false
	if case.finish_message.text.contains("dois caçadores"):
		_fail("A derrota solo fala em dois caçadores: " + id)
		return false
	await _close()
	if Progress.solved(id):
		_fail("Derrota não pode marcar o caso como resolvido.")
		return false
	return true


func _victory(index: int, id: String) -> bool:
	var case: Node = await _open(index, id)
	if case == null:
		return false
	case.outcome = 1
	await process_frame
	await process_frame
	if not Progress.solved(id):
		_fail("O solo não salvou " + id)
		return false
	if not case.finish_message.text.contains("Nota "):
		_fail("O relatório não mostrou a nota de " + id)
		return false
	await _close()
	return true


## A dificuldade escolhida no quadro chega à caçada.
func _difficulties() -> bool:
	var shells := []
	for level in range(3):
		game._select_difficulty(level)
		var case: Node = await _open(0, game.CaseCatalog.CASES[0].id)
		shells.append(case.trunk_shells)
		if case.difficulty != level or case.second_wind != (level != 2):
			_fail("A dificuldade %d não chegou ao caso." % level)
			return false
		await _close()
	if not (shells[0] > shells[1] and shells[1] > shells[2]):
		_fail("Os cartuchos deviam cair com a dificuldade: %s" % [shells])
		return false
	print("DIFFICULTY PASS: cartuchos ", shells)
	return true


func _fail(message: String) -> void:
	push_error(message)
	printerr("FAIL: ", message)
	quit(1)
