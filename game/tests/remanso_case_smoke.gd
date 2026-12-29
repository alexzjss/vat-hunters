## A investigação do Caso 5: a ficha tem resposta, as pistas falsas não passam,
## dá para pegar a lanterna, ler, grifar, fechar as três etapas e dirigir de volta.
extends SceneTree

const Scene := preload("res://scenes/remanso_investigacao.tscn")
const Case := preload("res://scripts/cases/remanso_case.gd")
const Story := preload("res://scripts/cases/remanso_story.gd")
const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var failures := 0
var case: Case


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		printerr("CASE5 FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("CASE5 FAIL: " + what)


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
			var eye: Vector3 = hunter.position + Vector3.UP * hunter.head.position.y
			var to := at - eye
			hunter.rotation.y = atan2(-to.x, -to.z)
			hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
			hunter.force_update_transform()
			if check.call(eye, -hunter.head.global_basis.z):
				return true
	return false


func _use() -> void:
	case._send_action(Case.ACT_USE)


func _run() -> void:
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

	var scene := Scene.instantiate()
	root.add_child(scene)
	case = scene.get_node("Case")
	for i in range(10):
		await physics_frame
	var id := root.multiplayer.get_unique_id()
	_expect(case.local_hunter != null and case.loadout[id].is_empty(), "chega de mãos vazias")
	case.local_hunter.set_physics_process(false)

	_expect(_face(RemansoMap.ITEM_SPOTS.lanterna, 0.05, case._aims_at_lamp), "alcança a lanterna")
	_use()
	await physics_frame
	_expect(Case.LAMP in case.loadout[id] and case.local_hunter.lamp.visible, "a lanterna acende")

	_expect(_face(RemansoMap.PROOF_SPOTS[6], RemansoMap.FLOOR_2 + 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(o, a) == 6), "alcança a carta")
	_use()
	_expect(not case.found_docs.has(6), "a carta não faz sentido antes da hora")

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
	_expect(case.investigation_done(), "a ficha inteira confere")

	for id_person: String in Story.NPCS:
		var at: Vector3 = RemansoMap.NPC_SPOTS[id_person][0] + Vector3.UP * 1.45
		_expect(_face(at, 0.05, func(o: Vector3, a: Vector3) -> bool: return case._aimed_person(o, a) == id_person), "conversa com " + id_person)

	await _car(true)
	scene.queue_free()
	await physics_frame
	# Segunda partida, direto ao carro, sem resistir.
	scene = Scene.instantiate()
	root.add_child(scene)
	case = scene.get_node("Case")
	for i in range(10):
		await physics_frame
	case.local_hunter.set_physics_process(false)
	case.solved_stages = {1: true, 2: true}
	await _car(false)
	if failures == 0:
		print("CASE5 OK")
	quit(0 if failures == 0 else 1)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


## Do sumiço do carro até sair dele, fugindo ou não.
func _car(escape: bool) -> void:
	var id := root.multiplayer.get_unique_id()
	var spot: Vector3 = RemansoMap.CAR_RETURNS[1]
	var hunter = case.local_hunter
	# Na cidade, olhando para onde o carro vai surgir.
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
	_expect(case.health[id] == (100 if escape else 100 - Case.TRANCE_DAMAGE), "vida depois do carro: %d" % case.health[id])
	_expect((hunter.position.x < -15.0) != escape, "fora do carro ou dentro da casa: %s" % hunter.position)
