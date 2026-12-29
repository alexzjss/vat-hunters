## Joga o Caso 2 até o fim. Solo: sem argumentos (--loss para derrota).
## Dupla por ENet: um processo com --host, outro com --join (ambos com --loss na derrota).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const Story := preload("res://scripts/cases/wendigo_story.gd")
const TIMEOUT := 180.0
const RIGHT := {"n1_quem": "Davi Lobo", "n1_onde": "Torre", "n1_hora": "1h40", "n2_quem": "Rosa Quintela",
	"n2_onde": "varal", "n2_hora": "4h15", "n3_quem": "Nora", "n3_onde": "cemitério", "n3_hora": "19h30",
	"e_nome": "Elias Crane", "e_cargo": "capataz.", "e_dias": "61"}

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


## Procura em volta do alvo um lugar de onde o [E] o alcance.
func _approach(id: int, target: Vector3, reached: Callable) -> bool:
	for radius: float in [1.3, 0.9, 1.8, 2.3]:
		for step in range(12):
			var angle := step * TAU / 12.0
			var at := Vector3(target.x + cos(angle) * radius, 0, target.z + sin(angle) * radius)
			at.y = WendigoMap.floor_height(at) + 0.05
			_park()
			_place(id, at)
			(case.hunters[id] as Wendigo.Hunter).velocity = Vector3.ZERO
			await _wait(2)
			var origin: Vector3 = (case.hunters[id] as Wendigo.Hunter).head.global_position
			if reached.call(origin, origin.direction_to(target)):
				return true
	return false


func _read(id: int, index: int) -> bool:
	var target: Vector3 = case.map.clue_points[index]
	var seen := func(origin: Vector3, aim: Vector3) -> bool: return case._aimed_clue(origin, aim) == index
	if not await _approach(id, target, seen):
		return false
	_act(id, Wendigo.ACT_USE, 1, target)
	case.hud.close_document()
	return case.found_docs.has(index)


## Grifa o trecho no primeiro documento já achado que o contém; devolve a resposta.
func _highlight(id: int, phrase: String) -> String:
	var wanted := MarkedText.words(phrase)
	for document in range(Story.DOCUMENTS.size()):
		if not case.found_docs.has(document):
			continue
		var words := MarkedText.words(Story.DOCUMENTS[document].text)
		for start in range(words.size() - wanted.size() + 1):
			var found := true
			for i in range(wanted.size()):
				found = found and words[start + i].contains(wanted[i])
			if found:
				for i in range(wanted.size()):
					case._apply_mark(id, document, start + i, true)
				return Wendigo.SheetRules.option(" ".join(words.slice(start, start + wanted.size())))
	return ""


func _solve(id: int, stage: int, replace := {}) -> void:
	for entry: Dictionary in Story.SHEET[stage - 1]:
		case._apply_answer(id, entry.id, _highlight(id, replace.get(entry.id, RIGHT[entry.id])))
	case.sheet_cooldown = 0.0
	case._apply_check(id, stage)


func _aim(id: int, target: Vector3) -> Vector3:
	return (case.hunters[id] as Wendigo.Hunter).head.global_position.direction_to(target)


## Mantém a criatura fora do caminho enquanto o teste anda.
func _park() -> void:
	case.ai.state = WendigoAI.State.STUNNED
	case.ai.timer = 60.0
	case.creature.position = Vector3(64, 0, 24)


func _act(id: int, kind: int, slot: int, target: Vector3) -> void:
	case.cooldown[id] = 0.0
	case._handle_action(id, kind, slot, _aim(id, target))


func _escort(id: int, stop: Vector3) -> void:
	_place(id, stop + Vector3.UP * 0.05)
	var frames := 0
	while case.nora_state == 1 and case.nora.position.distance_to(stop) > 2.2 and frames < 600:
		_park()
		case.nora_warmth = 1.0
		case.nora.position = case.nora.position.move_toward(stop, 0.25)
		frames += 1
		await physics_frame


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
	# A segunda noite não abre antes da primeira.
	if not _check(not await _read(host, 4), "documento fora de ordem foi aceito"):
		return
	for stage in range(1, 5):
		for index in range(Story.DOCUMENTS.size()):
			if int(Story.DOCUMENTS[index].stage) != stage or index == 17:
				continue
			if not _check(await _read(host, index), "documento %d (%s) inalcançável" % [index, Story.DOCUMENTS[index].name]):
				return
		if pair and stage == 1:
			var waiting := 0
			while not case.marks.has(0) and waiting < 900:
				_park()
				waiting += 1
				await physics_frame
			if not _check(case.marks.has(0), "o grifo do convidado não chegou"):
				return
		if stage == 1:
			_solve(host, 1, {"n1_hora": "23h00"})
			if not _check(not case.stage_done(1) and case.sheet_cooldown > 0.0, "ficha errada passou"):
				return
		_solve(host, stage)
		await _wait(2)
		if not _check(case.stage_done(stage), "a etapa %d não fechou: %s" % [stage, case.answers]):
			return
	for index in [18, 19, 20, 21, 22, 23, 24]:
		if not _check(await _read(host, index), "objeto %d inalcançável" % index):
			return
	if not _check(case.map.gate_open == [true, true, true] and case.investigation_done(), "as porteiras não abriram"):
		return
	print("WENDIGO SHEET PASS")
	# Desce ao nível lacrado.
	var lever := func(origin: Vector3, aim: Vector3) -> bool: return case._aimed_lift(origin, aim) == 1
	if not _check(await _approach(host, WendigoMap.LIFT_UP, lever), "alavanca de cima inalcançável"):
		return
	_act(host, Wendigo.ACT_USE, 1, WendigoMap.LIFT_UP)
	await _wait(3)
	if not _check(WendigoMap.is_lower((case.hunters[host] as Wendigo.Hunter).position), "o elevador não desceu"):
		return
	if not _check(await _read(host, 17), "aviso de 1980 inalcançável"):
		return
	for gallery: int in [1, WendigoMap.RIGHT_DOOR]:
		var front := Vector3(WendigoMap.DOOR_X[gallery], 1.4, WendigoMap.DOOR_Z + 0.25)
		var door := func(origin: Vector3, aim: Vector3) -> bool: return case._aimed_gallery(origin, aim) == gallery
		if not _check(await _approach(host, front, door), "galeria %d inalcançável" % gallery):
			return
		case.health[host] = 100
		_act(host, Wendigo.ACT_USE, 1, front)
		_park()
		await _wait(3)
	if not _check(case.galleries == [0, 2, 1], "galerias: %s" % [case.galleries]):
		return
	print("WENDIGO GALLERY PASS")
	case.health[host] = 100
	var nora_at: Vector3 = case.nora.position
	_park()
	_place(host, Vector3(nora_at.x - 1.2, 0.05, nora_at.z + 2.2))
	await _wait(3)
	_act(host, Wendigo.ACT_USE, 1, nora_at + Vector3.UP * 1.1)
	if not _check(case.nora_state == 1, "Nora não foi solta"):
		return
	for stop: Vector3 in [Vector3(12, 0, -160), Vector3(12, 0, -153), Vector3(0, 0, -153), Vector3(0, 0, -143)]:
		await _escort(host, stop)
	_place(host, Vector3(WendigoMap.LIFT_DOWN.x - 1.2, 0.05, WendigoMap.LIFT_DOWN.z + 0.5))
	await _wait(3)
	_act(host, Wendigo.ACT_USE, 1, WendigoMap.LIFT_DOWN)
	await _wait(3)
	if not _check(not WendigoMap.is_lower(case.nora.position), "Nora não subiu"):
		return
	# Leva Nora pela mina até o carro, em passos curtos.
	for stop: Vector3 in [Vector3(0, 0, -83), Vector3(0, 0, -68), Vector3(0, 0, -52), Vector3(0, 0, -33),
			Vector3(0, 0, -16), Vector3(0, 0, -6), Vector3(-3, 0, 13)]:
		await _escort(host, stop)
	var waited := 0
	while case.nora_state == 1 and waited < 600:
		_park()
		case.nora_warmth = 1.0
		waited += 1
		await physics_frame
	if not _check(case.nora_state == 2, "Nora não chegou ao Maverick: %s" % case.nora.position):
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
	# Só a partir da terceira noite os golpes ferem.
	case._sync_found.rpc(0)
	case._sync_sheet.rpc({}, {1: true, 2: true})
	var frames := 0
	while case.outcome == 0 and frames < 6000:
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
		var reading := 0
		while not case.found_docs.has(0) and reading < 900:
			reading += 1
			await physics_frame
		case._send_mark(0, 0, true)
		var frames := 0
		while case.nora_state != 2 and frames < 6000:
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
	while case.outcome == 0 and waiting < 7200:
		waiting += 1
		await physics_frame
	if not _check(case.outcome == (-1 if losing else 1) and case.hud.finish.visible, "resultado não chegou ao convidado"):
		return
	print("WENDIGO GUEST PASS")
	quit(0)
