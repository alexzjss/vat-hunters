## Joga o Caso 2 até o fim. Solo: sem argumentos (--loss para derrota).
## Dupla por ENet: um processo com --host, outro com --join (ambos com --loss na derrota).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const TIMEOUT := 90.0

var game: Main
var case: Wendigo
var hosting := false
var joining := false
var losing := false


func _initialize() -> void:
	Progress.path = "user://progress_wendigo_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	joining = "--join" in args
	losing = "--loss" in args
	Wendigo.Audio.settings_path = "user://audio_wendigo_smoke_%d.cfg" % OS.get_process_id()
	create_timer(TIMEOUT).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)
	if FileAccess.file_exists(Wendigo.Audio.settings_path):
		DirAccess.remove_absolute(Wendigo.Audio.settings_path)


func _fail(message: String) -> void:
	printerr("WENDIGO FAIL: " + message)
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
	root.add_child(game)
	await process_frame
	game._select_case(1)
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
	case = game.pilot as Wendigo
	if not _check(case != null, "o lobby não abriu o Caso 2"):
		return
	await _wait(3)
	var pair := hosting or joining
	if not _check(case.hunters.size() == (2 if pair else 1) and case.local_hunter.camera.current, "caçadores não iniciaram"):
		return
	print("WENDIGO BOOT PASS")
	if joining:
		await _guest()
	else:
		await _authority(pair)


func _place(id: int, at: Vector3) -> void:
	var hunter: Wendigo.Hunter = case.hunters[id]
	hunter.position = at


## Posição ao lado do alvo, do lado do caminho.
func _stand(at: Vector3) -> Vector3:
	var side := Vector3(-signf(at.x), 0, 0) if absf(at.x) > 1.0 else Vector3(0, 0, 1)
	return Vector3(at.x, 0.05, at.z) + side * 1.3


func _aim(id: int, target: Vector3) -> Vector3:
	return (case.hunters[id] as Wendigo.Hunter).head.global_position.direction_to(target)


## Mantém a criatura fora do caminho enquanto o teste anda.
func _park() -> void:
	case.ai.state = WendigoAI.State.STUNNED
	case.ai.timer = 60.0
	case.creature.position = Vector3(28, 0, 20)


func _act(id: int, kind: int, slot: int, target: Vector3) -> void:
	case.cooldown[id] = 0.0
	case._handle_action(id, kind, slot, _aim(id, target))


func _authority(pair: bool) -> void:
	var host := 1
	var partner: int = case.peer_ids[1] if pair else 0
	if losing:
		await _lose(pair)
		return
	_park()
	_place(host, Vector3(-3, 0.05, 13.0))
	await _wait(2)
	case._apply_loadout(host, [1, 5, 9])
	if not _check(case.loadout[host] == [1, 5, 9] and case.supplies[host][1] == Wendigo.GAS_STOCK, "carga do porta-malas"):
		return
	# A roda monta a miniatura de cada item levado, inclusive os novos.
	case._apply_loadout(host, [11, 12, 9])
	case.hud.open_wheel(11)
	await _wait(2)
	case.hud.close_wheel(false)
	case._apply_loadout(host, [1, 5, 9])
	print("WENDIGO TRUNK PASS")
	# A segunda etapa não abre antes da primeira.
	_place(host, _stand(case.map.clue_points[3]))
	_park()
	await _wait(2)
	_act(host, Wendigo.ACT_USE, 1, case.map.clue_points[3])
	if not _check(not case.clues[3], "prova fora de ordem foi aceita"):
		return
	for index in range(9):
		_park()
		var at: Vector3 = case.map.clue_points[index]
		_place(host, _stand(at))
		await _wait(2)
		_act(host, Wendigo.ACT_USE, 1, at)
		if not _check(case.clues[index], "prova %d (%s) inalcançável" % [index, Wendigo.PROOFS[index].name]):
			return
	await _wait(2)
	if not _check(case.map.gate_open[0] and case.map.gate_open[1] and case.solved(), "as porteiras não abriram"):
		return
	print("WENDIGO CLUES PASS")
	_park()
	var nora_at: Vector3 = case.nora.position
	_place(host, Vector3(nora_at.x - 1.6, 0.05, nora_at.z + 1.2))
	await _wait(2)
	_act(host, Wendigo.ACT_USE, 1, nora_at + Vector3.UP * 1.1)
	if not _check(case.nora_state == 1, "Nora não foi solta"):
		return
	# Leva Nora pela mina até o carro, em passos curtos.
	for stop: Vector3 in [Vector3(0, 0, -96), Vector3(0, 0, -83), Vector3(0, 0, -68), Vector3(0, 0, -52),
			Vector3(0, 0, -33), Vector3(0, 0, -16), Vector3(0, 0, -6), Vector3(-3, 0, 13)]:
		_place(host, stop + Vector3.UP * 0.05)
		var frames := 0
		while case.nora_state == 1 and case.nora.position.distance_to(stop) > 2.2 and frames < 900:
			_park()
			case.nora.position = case.nora.position.move_toward(stop, 0.25)
			frames += 1
			await physics_frame
	var waited := 0
	while case.nora_state == 1 and waited < 600:
		_park()
		waited += 1
		await physics_frame
	if not _check(case.nora_state == 2, "Nora não chegou ao Maverick"):
		return
	print("WENDIGO NORA PASS")
	# Encharca de perto com o anfitrião; na dupla, quem acende é o parceiro.
	_place(host, Vector3(0, 0.05, -12))
	case.ai.state = WendigoAI.State.STUNNED
	case.ai.timer = 30.0
	case.creature.position = Vector3(0, 0, -14.2)
	await _wait(3)
	_act(host, Wendigo.ACT_ATTACK, 5, case.creature.position + Vector3.UP * 1.4)
	if not _check(case.soaked_left > 0.0, "a gasolina não encharcou a criatura"):
		return
	var shooter := partner if pair else host
	if pair:
		var waiting := 0
		while case.outcome == 0 and waiting < 900:
			case.ai.state = WendigoAI.State.STUNNED
			case.ai.timer = 30.0
			case.soaked_left = 20.0
			case.creature.position = Vector3(0, 0, -14.2)
			waiting += 1
			await physics_frame
	else:
		case._apply_loadout(shooter, [1, 5, 9])
		case.ai.state = WendigoAI.State.STUNNED
		case.ai.timer = 30.0
		case.creature.position = Vector3(0, 0, -14.2)
		_place(shooter, Vector3(0, 0.05, -9))
		await _wait(2)
		_act(shooter, Wendigo.ACT_ATTACK, 9, case.creature.position + Vector3.UP * 0.4)
		var burning := 0
		while case.outcome == 0 and burning < 400:
			case.ai.timer = 30.0
			burning += 1
			await physics_frame
	if not _check(case.outcome == 1, "o fogo não matou a criatura encharcada"):
		return
	if not _check(case.hud.finish.visible and Wendigo.NORA_SAVED in case.hud.finish_message.text, "tela de vitória: %s %s nora=%d" % [case.hud.finish.visible, case.hud.finish_message.text, case.nora_state]):
		return
	print("WENDIGO WIN PASS")
	await _wait(60)
	quit(0)


func _lose(pair: bool) -> void:
	var frames := 0
	while case.outcome == 0 and frames < 3000:
		for id in case.peer_ids:
			if case.health[id] > 0:
				# Sem fogo por perto, a criatura em caça alcança quem fica parado.
				_place(id, Vector3(0, 0.05, -18))
				case.ai.state = WendigoAI.State.HUNT
				case.ai.hunt_left = 30.0
				case._attack_wait = minf(case._attack_wait, 0.1)
				if case._strike_left <= 0.0:
					case.creature.position = Vector3(0, 0, -18.9)
				break
		frames += 1
		await physics_frame
	if not _check(case.outcome == -1, "a criatura não derrubou os caçadores (dupla: %s)" % pair):
		return
	if not _check(case.hud.finish.visible, "tela de derrota"):
		return
	print("WENDIGO DEFEAT PASS")
	await _wait(60)
	quit(0)


func _guest() -> void:
	var id := root.multiplayer.get_unique_id()
	if not losing:
		var frames := 0
		while case.nora_state != 2 and frames < 3000:
			frames += 1
			await physics_frame
		if not _check(case.nora_state == 2, "o convidado não viu Nora chegar ao carro"):
			return
		# O convidado pega o sinalizador no porta-malas e acende a criatura encharcada.
		case.local_hunter.position = Vector3(-3, 0.05, 13.0)
		await _wait(20)
		case._request_loadout.rpc_id(1, [2, 6, 11])
		await _wait(20)
		if not _check(case.loadout[id] == [2, 6, 11] and case.supplies[id][4] == Wendigo.GUN_STOCK, "carga do convidado"):
			return
		case.local_hunter.position = Vector3(0, 0.05, -9)
		await _wait(60)
		var target := case.creature.position + Vector3.UP * 1.4
		case._request_action.rpc_id(1, Wendigo.ACT_ATTACK, 11, case.local_hunter.head.global_position.direction_to(target))
	var waiting := 0
	while case.outcome == 0 and waiting < 3600:
		waiting += 1
		await physics_frame
	if not _check(case.outcome == (-1 if losing else 1) and case.hud.finish.visible, "resultado não chegou ao convidado"):
		return
	print("WENDIGO GUEST PASS")
	quit(0)
