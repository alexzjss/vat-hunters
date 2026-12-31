## Joga o Caso 3 até o fim. Solo: sem argumentos (--loss para derrota).
## Dupla por ENet: um processo com --host, outro com --join (ambos com --loss na derrota).
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Hospital := preload("res://scripts/cases/hospital_case.gd")
const Map := preload("res://scripts/cases/hospital_map.gd")
const AI := preload("res://scripts/creatures/rawhead_ai.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
## Respostas certas, tiradas dos documentos pelos mesmos caminhos do jogador.
const RIGHT := {"nome": "J. Couto,", "lugar": "sala das banheiras.", "hora": "às 2h40,",
	"quem": "Dalva Nogueira.", "apelido": "o Cabeça-Crua.", "atica": "faz barulho na água.",
	"dorme": "banheira do fundo", "mata": "corrente do gerador,", "cuidado": "alguém dentro da água.”"}
const TIMEOUT := 90.0

var game: Main
var case: Hospital
var hosting := false
var joining := false
var losing := false


func _initialize() -> void:
	Progress.path = "user://progress_hospital_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	joining = "--join" in args
	losing = "--loss" in args
	Hospital.Audio.settings_path = "user://audio_hospital_smoke_%d.cfg" % OS.get_process_id()
	create_timer(TIMEOUT).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)
	if FileAccess.file_exists(Hospital.Audio.settings_path):
		DirAccess.remove_absolute(Hospital.Audio.settings_path)


func _fail(message: String) -> void:
	printerr("HOSPITAL FAIL: " + message)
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
	game._select_case(2)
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
	case = game.pilot as Hospital
	if not _check(case != null, "o lobby não abriu o Caso 3"):
		return
	await _wait(3)
	var pair := hosting or joining
	if not _check(case.hunters.size() == (2 if pair else 1) and case.local_hunter.camera.current, "caçadores não iniciaram"):
		return
	print("HOSPITAL BOOT PASS")
	if joining:
		await _guest()
	else:
		await _authority(pair)


func _place(id: int, at: Vector3) -> void:
	var hunter: Hospital.Hunter = case.hunters[id]
	hunter.position = Vector3(at.x, Map.floor_y(at) + 0.05, at.z)
	hunter.velocity = Vector3.ZERO


## Deixa a criatura longe e quieta enquanto o teste anda.
func _park() -> void:
	case.ai.stun(60.0)
	case.ai.room = Map.GENERATOR
	case.creature.position = Vector3(-16, -1.2, -44)
	case._strike_left = 0.0


func _act(id: int, kind: int, slot: int, target: Vector3) -> void:
	case.cooldown[id] = 0.0
	var hunter: Hospital.Hunter = case.hunters[id]
	case._handle_action(id, kind, slot, hunter.head.global_position.direction_to(target))


func _take(id: int, bag: Array) -> void:
	_place(id, Vector3(-3, 0, 13.0))
	case._apply_loadout(id, bag)


func _clues(host: int, first: int) -> bool:
	var stands: Array[Vector3] = [Vector3(-3.6, 0, -7.8), Vector3(-16, 0, -0.6), Vector3(-19.5, 0, -15.0),
		Vector3(16, 0, -18.0), Vector3(12, 0, -2.2), Vector3(19, 0, -16.6),
		Vector3(14, 0, -28.6), Vector3(-16.5, 0, -35.8), Vector3(-1.2, 0, -38.5)]
	for index in range(first, first + 3):
		_park()
		_place(host, stands[index])
		await _wait(3)
		_act(host, Hospital.ACT_USE, 1, case.map.clue_points[index])
		if not _check(case.clues[index], "prova %d (%s) inalcançável" % [index, Hospital.PROOFS[index].name]):
			return false
	case.hud.close_document()
	return true


## Grifa o trecho num documento já achado e devolve a opção que a ficha oferece.
func _highlight(id: int, phrase: String) -> String:
	var wanted := MarkedText.words(phrase)
	for document in range(case.PROOFS.size()):
		if not case.clues[document]:
			continue
		var words := MarkedText.words(case._document_text(document))
		for start in range(words.size() - wanted.size() + 1):
			if words.slice(start, start + wanted.size()) == wanted:
				for i in range(wanted.size()):
					case._apply_mark(id, document, start + i, true)
				return Hospital.SheetRules.option(phrase)
	return ""


func _solve(id: int, stage: int) -> bool:
	for entry: Dictionary in case.SHEET[stage - 1]:
		case._apply_answer(id, entry.id, _highlight(id, RIGHT[entry.id]))
	case.sheet_cooldown = 0.0
	case._apply_check(id, stage)
	return _check(case.sheets[stage - 1], "folha %d não conferiu: %s" % [stage, case.answers])


func _fuse(host: int, panel: int, stand: Vector3) -> bool:
	_park()
	_place(host, stand)
	await _wait(3)
	_act(host, Hospital.ACT_USE, 1, Map.PANELS[panel])
	return _check(case.powered[panel], "quadro %d inalcançável" % panel)


func _authority(pair: bool) -> void:
	var host := 1
	var partner: int = case.peer_ids[1] if pair else 0
	if losing:
		await _lose(pair)
		return
	_park()
	_take(host, [Hospital.EMF, Hospital.FUSES, Hospital.CABLE])
	await _wait(2)
	if not _check(case.supplies[host][Hospital.S_FUSES] == Hospital.FUSE_STOCK, "carga do porta-malas"):
		return
	# A roda monta a miniatura de cada item levado.
	case.hud.open_wheel(Hospital.FUSES)
	await _wait(2)
	case.hud.close_wheel(false)
	print("HOSPITAL TRUNK PASS")
	_park()
	_place(host, Vector3(12, 0, -2.2))
	await _wait(3)
	_act(host, Hospital.ACT_USE, 1, case.map.clue_points[4])
	if not _check(not case.clues[4], "prova fora de ordem foi aceita"):
		return
	if not await _fuse(host, 0, Vector3(-20.2, 0, -9)):
		return
	if not await _clues(host, 0):
		return
	# Resposta errada custa espera e não diz o campo.
	for entry: Dictionary in case.SHEET[0]:
		case._apply_answer(host, entry.id, _highlight(host, RIGHT[entry.id]))
	case._apply_answer(host, "nome", _highlight(host, "O. Prates,"))
	case._apply_check(host, 1)
	if not _check(not case.sheets[0] and case.sheet_cooldown > 0.0, "folha errada passou"):
		return
	_park()
	if not _solve(host, 1):
		return
	if not _check(case.doors[0] and case.map.door_open[0], "a grade da ala leste não abriu"):
		return
	if not await _fuse(host, 1, Vector3(20.2, 0, -9)):
		return
	if not await _clues(host, 3):
		return
	if not _solve(host, 2):
		return
	if not _check(case.doors[1], "a grade da rampa não abriu"):
		return
	if not await _fuse(host, 2, Vector3(-9, 0, -27.8)):
		return
	if not await _clues(host, 6):
		return
	if not _solve(host, 3):
		return
	if not _check(case.solved(), "faltam folhas"):
		return
	print("HOSPITAL CLUES PASS")
	_park()
	_place(host, Vector3(1, 0, -33.0))
	await _wait(3)
	_act(host, Hospital.ACT_USE, 1, Map.SOCKET_AT)
	if not _check(case.cable_placed and case.map.cable.visible, "o cabo não foi para a água"):
		return
	# Alavanca com ele fora da água: nada morre.
	_park()
	_place(host, Vector3(-2.6, 0, -32.4))
	await _wait(3)
	_act(host, Hospital.ACT_USE, 1, Map.LEVER_AT)
	if not _check(case.outcome == 0 and case._current_left > 0.0, "o gerador não ligou"):
		return
	case._lever_wait = 0.0
	case._current_left = 0.0
	# Na dupla, o parceiro fica na água e leva o choque.
	var victim_health := 0
	if pair:
		await _wait(150)
		if not _check(case.in_pool((case.hunters[partner] as Hospital.Hunter).position), "o parceiro não entrou na piscina"):
			return
		victim_health = case.health[partner]
	case.ai.room = Map.POOL
	case.ai.stun(20.0)
	case.creature.position = Vector3(5, Map.POOL_Y, -43)
	_place(host, Vector3(-2.6, 0, -32.4))
	await _wait(3)
	_act(host, Hospital.ACT_USE, 1, Map.LEVER_AT)
	if not _check(case.outcome == 1, "a corrente não matou a criatura na água"):
		return
	if pair and not _check(case.health[partner] == maxi(0, victim_health - Hospital.POOL_SHOCK), "quem estava na água não levou choque"):
		return
	if not _check(case.hud.finish.visible, "tela de vitória"):
		return
	print("HOSPITAL WIN PASS")
	await _wait(60)
	quit(0)


func _lose(pair: bool) -> void:
	# Na ala oeste escura, faz barulho perto dele até afogar todo mundo.
	case.doors[0] = true
	case.doors[1] = true
	var frames := 0
	var drowned := false
	while case.outcome == 0 and frames < 5000:
		drowned = drowned or case.held != 0
		if case.held == 0:
			for id in case.peer_ids:
				if case.health[id] > 0:
					_place(id, Vector3(-14, 0, -8))
					case._attack_wait = minf(case._attack_wait, 0.1)
					case.ai._heard[id] = case.ai.clock
					if case._strike_left <= 0.0:
						case.ai.state = AI.State.PROWL
						case.ai.travel = 0.0
						case.ai.peek_wait = 60.0
						case.ai.room = Map.WARD_A
						case.creature.position = Vector3(-14, 0, -9)
					break
		frames += 1
		await physics_frame
	if not _check(drowned and case.outcome == -1 and case.hud.finish.visible,
			"a criatura não afogou os caçadores (dupla: %s)" % pair):
		return
	print("HOSPITAL DEFEAT PASS")
	await _wait(60)
	quit(0)


func _guest() -> void:
	var id := root.multiplayer.get_unique_id()
	if not losing:
		var frames := 0
		while not case.cable_placed and frames < 3000:
			frames += 1
			await physics_frame
		if not _check(case.cable_placed, "o convidado não viu o cabo"):
			return
		# O convidado entra na piscina e espera a corrente.
		_place(id, Vector3(5, 0, -40))
	var waiting := 0
	while case.outcome == 0 and waiting < 3600:
		waiting += 1
		await physics_frame
	if not _check(case.outcome == (-1 if losing else 1) and case.hud.finish.visible, "resultado não chegou ao convidado"):
		return
	print("HOSPITAL GUEST PASS")
	quit(0)
