## Joga o Caso 2 até o fim. Solo: sem argumentos (--loss para derrota).
## Dupla por ENet: um processo com --host, outro com --join (ambos com --loss na derrota,
## ou ambos com --taken para a derrota com os dois presos).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const Capture := preload("res://scripts/cases/wendigo_capture.gd")
const TIMEOUT := 240.0
const ALONE := Vector3(0, 0.05, -44)
const CAMP := Vector3(0, 0.05, -18)

var game: Main
var case: Wendigo
var hosting := false
var joining := false
var losing := false
var taken := false


func _initialize() -> void:
	Progress.path = "user://progress_wendigo_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	joining = "--join" in args
	losing = "--loss" in args
	taken = "--taken" in args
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
	game.campaign_mode = false
	root.add_child(game)
	await process_frame
	game.cinematics = false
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
	if taken:
		await _both_taken()
		return
	# Antes da primeira etapa não há agarrão, mesmo com alguém sozinho.
	_place(host, ALONE)
	case.ai.state = WendigoAI.State.HUNT
	case.capture.cooldown = 0.0
	case.capture._isolated[host] = 100.0
	await _wait(3)
	if not _check(not case.capture.driving(), "agarrão antes da primeira etapa"):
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
		if index == 2:
			if pair:
				await _capture_pair(partner)
			else:
				await _capture_solo()
			if case.outcome != 0 or not _check(case.health[host] > 0, "a captura encerrou o caso"):
				return
			case.capture.cooldown = 100000.0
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


## Espera a condição por até `frames` quadros.
func _until(condition: Callable, frames: int) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _body(id: int) -> Wendigo.Hunter:
	return case.hunters[id]


func _grab(id: int) -> void:
	case.capture.cooldown = 100000.0
	case.creature.position = Vector3(ALONE.x, 0, ALONE.z + 2.5)
	case.ai.state = WendigoAI.State.HUNT
	case.capture.grab(id)


func _capture_solo() -> void:
	var host := 1
	_park()
	_place(host, Vector3(-3, 0.05, 13.0))
	await _wait(2)
	case._apply_loadout(host, [2, 9, 11])
	# No acampamento ele não agarra, mesmo com a etapa fechada.
	_place(host, CAMP)
	case.ai.state = WendigoAI.State.HUNT
	case.capture.cooldown = 0.0
	case.capture._isolated[host] = 100.0
	await _wait(3)
	if not _check(not case.capture.driving(), "agarrão no acampamento"):
		return
	_park()
	# Bote completo: aviso nas copas, salto e agarrão.
	_place(host, ALONE)
	case.ai.state = WendigoAI.State.CANOPY
	case.ai.timer = 60.0
	case.capture.cooldown = 0.0
	case.capture._isolated[host] = 100.0
	if not _check(await _until(func() -> bool: return case.capture.phase == Capture.Phase.WARN, 30), "sem aviso antes do bote"):
		return
	if not _check(await _until(func() -> bool: return _body(host).captive == &"dragged", 400), "o bote não agarrou quem estava sozinho"):
		return
	print("WENDIGO GRAB PASS")
	var start := _body(host).position
	await _wait(150)
	if not _check(case.map.gate_open[1] and _body(host).position.z < start.z - 1.5 \
			and case.capture.furrows.fresh_count() > 0, "o arrasto não andou, não deixou sulcos ou parou na porteira"):
		return
	# Sozinho, o sal não solta; fogo solta.
	case.creature.position.y = 0.0
	_act(host, Wendigo.ACT_ATTACK, 2, case.creature.position + Vector3.UP * 1.4)
	await _wait(2)
	if not _check(_body(host).captive == &"dragged", "o sal soltou o caçador sozinho"):
		return
	_act(host, Wendigo.ACT_ATTACK, 11, case.creature.position + Vector3.UP * 1.4)
	await _wait(3)
	if not _check(_body(host).captive == &"" and not case.capture.driving(), "o fogo não soltou o arrastado"):
		return
	print("WENDIGO STRUGGLE PASS")
	_park()
	await _wait(2)
	_grab(host)
	Engine.time_scale = 6.0
	var caged := await _until(func() -> bool: return _body(host).captive == &"caged", 3000)
	Engine.time_scale = 1.0
	if not _check(caged and case.outcome == 0 and case.capture.fugitive == host, "o arrasto não terminou na gaiola"):
		return
	await _wait(3)
	if not _check(_body(host).position.distance_to(Capture.CAGE_AT) < 1.0, "preso fora da gaiola"):
		return
	print("WENDIGO CAGE PASS")
	# Força as tábuas com a criatura longe.
	case.capture.set_hold(host, true)
	case.creature.position = Vector3(10, 0, -83)
	case.capture._round = 7
	await _wait(5)
	if not _check(_body(host).working, "forçar a gaiola não animou"):
		return
	var out := await _until(func() -> bool:
		if _body(host).captive == &"":
			return true
		case.creature.position = Vector3(10, 0, -83)
		case.capture._round = 7
		return false, 700)
	case.capture.set_hold(host, false)
	await _wait(60)
	if not _check(not _body(host).working and case.map.hunter_door.rotation.y < -1.5, "a porta não girou"):
		return
	if not _check(out and _body(host).position.distance_to(Capture.CAGE_EXIT) < 1.0, "a gaiola não abriu"):
		return
	# Flagrado, volta para a gaiola ferido.
	var health: int = case.health[host]
	case.creature.position = _body(host).position + Vector3(0, 0, 1.2)
	case.creature.position.y = 0.0
	case.capture.alert()
	if not _check(await _until(func() -> bool: return _body(host).captive == &"caged", 60) and case.health[host] < health, "flagrado e não voltou para a gaiola"):
		return
	case.capture._open(host)
	_place(host, Vector3(0, 0.05, -60))
	if not _check(await _until(func() -> bool: return case.capture.fugitive == 0, 30), "a saída da mina não contou como fuga"):
		return
	print("WENDIGO ESCAPE PASS")
	_park()
	# Devolve a carga que o resto do roteiro espera.
	_place(host, Vector3(-3, 0.05, 13.0))
	await _wait(2)
	case._apply_loadout(host, [1, 5, 9])
	_park()


func _capture_pair(partner: int) -> void:
	var host := 1
	_park()
	_place(host, Vector3(-3, 0.05, 13.0))
	await _wait(2)
	case._apply_loadout(host, [2, 5, 9])
	if not _check(await _until(func() -> bool:
			_park()
			return _body(partner).position.distance_to(ALONE) < 0.6, 600), "o convidado não se afastou"):
		return
	_grab(partner)
	await _wait(180)
	if not _check(_body(partner).captive == &"dragged" and _body(partner).position.distance_to(case.creature.position) < 3.0, "o arrasto não levou o convidado"):
		return
	_place(host, case.creature.position + Vector3(2.5, 0.05, 0.5))
	await _wait(2)
	_act(host, Wendigo.ACT_ATTACK, 2, case.creature.position + Vector3.UP * 1.4)
	await _wait(3)
	if not _check(_body(partner).captive == &"", "o sal do parceiro não soltou o arrastado"):
		return
	print("WENDIGO RESCUE PASS")
	_park()
	await _wait(60)
	_grab(partner)
	await _wait(10)
	case.capture._path.clear()
	await _wait(120)
	if not _check(_body(partner).captive == &"caged" and case.outcome == 0, "convidado não ficou preso vivo"):
		return
	print("WENDIGO CAGE PASS")
	_park()
	_place(host, Capture.CAGE_EXIT)
	await _wait(3)
	case.capture.set_hold(host, true)
	await _wait(5)
	if not _check(_body(host).working, "abrir a gaiola não animou o parceiro"):
		return
	var opened := await _until(func() -> bool:
		_park()
		return _body(partner).captive == &"", 400)
	case.capture.set_hold(host, false)
	if not _check(opened, "o parceiro não abriu a gaiola"):
		return
	print("WENDIGO FREE PASS")
	_park()
	# Devolve a carga que o resto do roteiro espera.
	_place(host, Vector3(-3, 0.05, 13.0))
	await _wait(2)
	case._apply_loadout(host, [1, 5, 9])
	_park()


## Os dois levados até a despensa: derrota.
func _both_taken() -> void:
	var partner: int = case.peer_ids[1]
	for i in range(3):
		case.clues[i] = true
	case._send_state()
	await _wait(30)
	_grab(partner)
	await _wait(10)
	case.capture._path.clear()
	await _wait(30)
	if not _check(case.outcome == 0, "derrota com um só preso"):
		return
	_grab(1)
	await _wait(10)
	case.capture._path.clear()
	if not _check(await _until(func() -> bool: return case.outcome == -1, 60) and case.hud.finish.visible, "dois presos não deram derrota"):
		return
	print("WENDIGO TAKEN PASS")
	await _wait(60)
	quit(0)


## Lado do convidado: se afasta, é arrastado, resgatado, preso e solto.
func _guest_captured(id: int) -> void:
	if not _check(await _until(func() -> bool: return case.stage_count(1) == 3, 900), "etapa 1 não chegou"):
		return
	case.local_hunter.position = ALONE
	if not _check(await _until(func() -> bool: return _body(id).captive == &"dragged", 900), "o convidado não se viu arrastado"):
		return
	await _wait(60)
	case.local_hunter.position = Vector3(20, 0.05, 20)
	await _wait(30)
	if not _check(case.local_hunter.position.z < 0.0 and case.local_hunter.position.x < 10.0, "o arrastado conseguiu andar"):
		return
	case._request_action.rpc_id(1, Wendigo.ACT_USE, case.kit, Vector3.FORWARD)
	if not _check(await _until(func() -> bool: return _body(id).captive == &"", 900), "o resgate não chegou ao convidado"):
		return
	if not _check(await _until(func() -> bool: return _body(id).captive == &"caged", 900), "o convidado não se viu preso"):
		return
	if not _check(await _until(func() -> bool: return _body(id).captive == &"", 900), "a gaiola não abriu para o convidado"):
		return
	print("WENDIGO GUEST CAPTURE PASS")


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
	if not losing and not taken:
		await _guest_captured(id)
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
	if not _check(case.outcome == (-1 if losing or taken else 1) and case.hud.finish.visible, "resultado não chegou ao convidado"):
		return
	print("WENDIGO GUEST PASS")
	quit(0)
