## Joga o Caso 5 sozinho do começo ao fim: cena de chegada, itens, ficha, carro,
## perseguição, parede, os dois finais e a derrota. Também confere que a ficha
## tem resposta e que nenhuma pista falsa passa.
extends SceneTree

const Scene := preload("res://scenes/remanso_case.tscn")
const Case := preload("res://scripts/cases/remanso_case.gd")
const Story := preload("res://scripts/cases/remanso_story.gd")
const Threat := preload("res://scripts/cases/remanso_threat.gd")
const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var failures := 0
var case: Case
var me := 1


func _initialize() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		printerr("CASE5 FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("CASE5 FAIL: " + what)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


## Primeiro trecho de `doc` (índices das palavras) que vale para o campo.
func _find(entry: Dictionary, doc: int) -> Array:
	var words := MarkedText.words(Story.DOCUMENTS[doc].text)
	for length in range(1, SheetRules.MAX_WORDS + 1):
		for start in range(words.size() - length + 1):
			var picked := range(start, start + length)
			var option := SheetRules.option(MarkedText.excerpts(Story.DOCUMENTS[doc].text, picked)[0])
			if SheetRules.correct(entry, option):
				return [picked, option]
	return []


## Fica diante do ponto, de qualquer lado de onde a mira alcance, e olha para ele.
func _face(at: Vector3, floor_y: float, check: Callable) -> bool:
	var hunter = case.local_hunter
	for distance: float in [1.3, 1.8, 0.9]:
		for k in range(16):
			var side := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * distance
			hunter.position = Vector3(at.x, floor_y, at.z) + side
			_look(at)
			if check.call(hunter.head.global_position, -hunter.head.global_basis.z):
				return true
	return false


func _look(at: Vector3) -> void:
	var hunter = case.local_hunter
	var eye: Vector3 = hunter.position + Vector3.UP * hunter.head.position.y
	var to := at - eye
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()


func _use() -> void:
	case._send_action(Case.ACT_USE)


func _attack() -> void:
	case.cooldown[me] = 0.0
	case._send_action(Case.ACT_ATTACK)


func _open(with_intro := false) -> void:
	case = Scene.instantiate()
	case.peer_ids = PackedInt32Array([me])
	case.intro = with_intro
	root.add_child(case)
	await _frames(10)
	case.local_hunter.set_physics_process(false)


func _close() -> void:
	case.queue_free()
	await _frames(3)


func _sheet_is_sound() -> void:
	_expect(Story.DOCUMENTS.size() == RemansoMap.PROOF_SPOTS.size(), "um lugar para cada documento")
	for stage in range(Story.SHEET.size()):
		for entry: Dictionary in Story.SHEET[stage]:
			var sources := 0
			for doc in range(Story.DOCUMENTS.size()):
				var found := _find(entry, doc)
				if found.is_empty():
					continue
				var at_stage: int = Story.DOCUMENTS[doc].stage
				_expect(at_stage != 0, "%s: a pista falsa %d responde (%s)" % [entry.id, doc, found[1]])
				if at_stage != 0 and at_stage <= stage + 1:
					sources += 1
			_expect(sources > 0, "%s não tem resposta legível na etapa %d" % [entry.id, stage + 1])


func _investigate() -> void:
	for stage in range(1, 4):
		for index in range(Story.DOCUMENTS.size()):
			if case.found_docs.has(index) or int(Story.DOCUMENTS[index].stage) not in [0, stage]:
				continue
			var spot: Vector3 = RemansoMap.PROOF_SPOTS[index]
			var floor_y := RemansoMap.FLOOR_2 + 0.05 if spot.y > 3.0 else 0.05
			_expect(_face(spot, floor_y, func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(o, a) == index), "alcança o documento %d" % index)
			_use()
			_expect(case.found_docs.has(index), "lê o documento %d" % index)
			case.hud.reader.hide()
		for entry: Dictionary in Story.SHEET[stage - 1]:
			for doc: int in case.found_docs.keys():
				var found := _find(entry, doc)
				if found.is_empty():
					continue
				for word: int in found[0]:
					case._send_mark(doc, word, true)
				case._send_answer(entry.id, found[1])
				break
		case._send_check(stage)
		await physics_frame
		_expect(case.stage_done(stage), "etapa %d fecha: %s" % [stage, case.answers])


func _items() -> void:
	for key: String in ["lanterna", "ferro", "sal", "gravador", "radios"]:
		var at: Vector3 = RemansoMap.ITEM_SPOTS[key]
		_expect(_face(at, 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_item(me, o, a) == key), "alcança " + key)
		_use()
		await physics_frame
	_expect((case.loadout[me] as Array).size() == 4 and "radios" in case.taken, "carrega os quatro itens e os rádios: %s" % [case.loadout[me]])


## Do sumiço do carro até sair dele, fugindo ou não.
func _car(escape: bool) -> void:
	var spot: Vector3 = RemansoMap.CAR_RETURNS[1]
	var hunter = case.local_hunter
	hunter.position = spot + Vector3(0, 0.05, 30)
	hunter.rotation.y = 0.0
	hunter.head.rotation.x = 0.0
	case.car_phase = Case.CarPhase.GONE
	case._show_car()
	await _frames(5)
	_expect(case.car_phase == Case.CarPhase.GONE and not case.map.car.visible, "não surge na frente de quem olha")
	hunter.rotation.y = PI
	await _frames(5)
	_expect(case.car_phase == Case.CarPhase.RETURNED and case.map.car.visible, "surge pelas costas")
	_expect(case._car_sounds.all(func(p: AudioStreamPlayer3D) -> bool: return p.playing), "e se ouve de longe")
	var health: int = case.health[me]
	hunter.position = spot + Vector3(-2.5, 0.05, 0)
	await _frames(3)
	_expect(case.drive != null and not hunter.visible and not case.hud.visible, "quem chega perto vai ao volante")
	if case.drive == null:
		return
	var drive = case.drive
	var rules = drive.rules
	for i in range(9000):
		if case.drive == null:
			break
		drive.test_input = {"throttle": 1.0, "brake": 0.0, "steer": clampf(rules.x, -1.0, 1.0)}
		if rules.stage == Case.Rules.Stage.RESIST:
			drive.test_input = {"throttle": 0.0, "brake": 0.0, "steer": -rules.pull if escape else 0.0}
			if escape and rules.step != Case.Rules.Step.WHEEL:
				var targets := {Case.Rules.Step.RADIO: Case.Drive.RADIO_AT, Case.Rules.Step.MIRROR: Case.Drive.MIRROR_AT, Case.Rules.Step.DOOR: Case.Drive.DOOR_AT}
				drive.look_toward(targets[rules.step])
				drive.interact()
		await physics_frame
	await _frames(20)
	_expect(case.drive == null and hunter.visible and case.hud.visible and case.car_phase == Case.CarPhase.ARRIVED, "sai do carro (%s)" % escape)
	_expect(case.health[me] == (health if escape else health - Case.TRANCE_DAMAGE), "vida depois do carro: %d" % case.health[me])
	_expect((hunter.position.x < -15.0) != escape, "fora do carro ou dentro da casa: %s" % hunter.position)


func _chase() -> void:
	var hunter = case.local_hunter
	hunter.position = Vector3(-22, 0.05, 15)
	case.threat.repel(0.0)
	await _frames(3)
	_expect(case.threat.mode == Threat.Mode.CHASE and case.woman.visible, "ela entra atrás")
	var health: int = case.health[me]
	for i in range(900):
		if case.health[me] < health:
			break
		await physics_frame
	_expect(case.health[me] < health, "a perseguição alcança e fere")
	_expect(case.threat.mode == Threat.Mode.AWAY, "e depois ela recua")
	case.health[me] = 100
	# O ferro a desfaz.
	case.threat.repel(0.0)
	await _frames(3)
	case.threat.position = hunter.position + Vector3(-2.0, 0, 0)
	case._push_woman()
	await physics_frame
	case._select_kit(Case.IRON)
	_look(case.woman.position + Vector3.UP * 1.3)
	_attack()
	await physics_frame
	_expect(case.threat.mode == Threat.Mode.AWAY, "o ferro a espanta")
	# O sal barra a passagem.
	case.threat.repel(0.0)
	await _frames(3)
	case._select_kit(Case.SALT)
	hunter.position = Vector3(-24, 0.05, 15)
	case.threat.position = Vector3(-28.5, 0, 15)
	_look(Vector3(-28.5, 1.2, 15))
	_attack()
	await physics_frame
	_expect(case.salts.size() == 1 and case.supplies[me][Case.S_SALT] == Case.SALT_CHARGES - 1, "risca uma linha de sal")
	health = case.health[me]
	hunter.position = case.salts[0]
	await _frames(240)
	_expect(case.health[me] == health, "o sal segura (vida %d)" % case.health[me])
	case.health[me] = 100


func _break_wall() -> void:
	case._select_kit(Case.IRON)
	var hunter = case.local_hunter
	hunter.position = Vector3(-28.5, 0.05, 15.6)
	_look(Vector3(-28.5, 1.4, 16.9))
	for i in range(3):
		case.threat.repel(30.0)
		_attack()
		await physics_frame
	_expect(case.wall_open() and not case.map.sewing_wall.visible and case.girls[0].visible, "três golpes abrem o quarto")
	await _frames(3)
	hunter.position = Vector3(-28.5, 0.05, 19)
	await _frames(3)
	_expect(case.room_reached and case.woman.visible, "ela chega ao quarto e para")


func _wait_ending() -> void:
	for i in range(1500):
		if case.outcome != 0:
			break
		await physics_frame
	_expect(case.outcome == 1 and case.scene == null, "o amanhecer termina em vitória")


func _run() -> void:
	_sheet_is_sound()

	# Partida completa: liberta.
	await _open(true)
	_expect(case.scene != null and not case.local_hunter.visible, "começa na cena da estrada")
	for i in range(1500):
		if case.scene == null:
			break
		await physics_frame
	_expect(case.scene == null and case.local_hunter.visible and case.hud.visible, "a cena termina no casarão")
	case.local_hunter.set_physics_process(false)
	_expect(case.loadout[me].is_empty(), "chega de mãos vazias")
	await _items()
	_expect(_face(RemansoMap.PROOF_SPOTS[6], RemansoMap.FLOOR_2 + 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(o, a) == 6), "alcança a carta")
	_use()
	_expect(not case.found_docs.has(6), "a carta não faz sentido antes da hora")
	await _investigate()
	for id: String in Story.NPCS:
		var at: Vector3 = RemansoMap.NPC_SPOTS[id][0] + Vector3.UP * 1.45
		_expect(_face(at, 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_person(o, a) == id), "conversa com " + id)
	await _car(true)
	case.health[me] = 100
	await _chase()
	await _break_wall()
	_expect(_face(Case.HELENA_AT + Vector3.UP * 1.3, 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aims_at_woman(o, a, 5.0)), "encara Helena")
	_use()
	await physics_frame
	_expect(case.choice == Case.Choice.FREE and case.scene != null, "contar a verdade a liberta")
	await _wait_ending()
	_expect(case.finish_message.text.begins_with(Case.VICTORY_FREE), "texto da libertação")
	await _close()

	# Atalho até o carro, sem resistir, e prende com sal.
	await _open()
	case.solved_stages = {1: true, 2: true, 3: true}
	case.health[me] = 100
	_face(RemansoMap.ITEM_SPOTS.sal, 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_item(me, o, a) == "sal")
	_use()
	await physics_frame
	await _car(false)
	await _break_wall_by_hand()
	case._select_kit(Case.SALT)
	_attack()
	await physics_frame
	_expect(case.choice == Case.Choice.BIND, "o círculo de sal a prende")
	case.scene.skip.held.emit()
	await _frames(3)
	_expect(case.outcome == 1 and case.finish_message.text.begins_with(Case.VICTORY_BIND), "texto da prisão")
	await _close()

	# Derrota: sozinho, com o segundo fôlego gasto.
	await _open()
	case.damage(me, 100)
	case.damage(me, 100)
	await _frames(3)
	_expect(case.outcome == -1, "duas quedas encerram")
	await _close()

	if failures == 0:
		print("CASE5 OK")
	quit(0 if failures == 0 else 1)


func _break_wall_by_hand() -> void:
	var hunter = case.local_hunter
	hunter.position = Vector3(-28.5, 0.05, 15.6)
	_look(Vector3(-28.5, 1.4, 16.9))
	for i in range(8):
		case.threat.repel(30.0)
		_use()
		await physics_frame
	_expect(case.wall_open(), "oito golpes de mão abrem")
	await _frames(3)
	hunter.position = Vector3(-28.5, 0.05, 19)
	await _frames(3)
	_expect(case.room_reached, "chega ao quarto")
