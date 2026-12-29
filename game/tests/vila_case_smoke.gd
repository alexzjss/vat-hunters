## Joga o Caso 7 sozinho do começo ao fim: cena de chegada, porta-malas,
## provas, ficha, espantalhos, poste, figueira, vitória e derrota. Também confere
## que a ficha tem resposta e que nenhuma pista falsa passa.
extends SceneTree

const Scene := preload("res://scenes/vila_case.tscn")
const Case := preload("res://scripts/cases/vila_case.gd")
const Story := preload("res://scripts/cases/vila_story.gd")
const Threat := preload("res://scripts/cases/vila_threat.gd")
const VilaMap := preload("res://scripts/cases/vila_map.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var failures := 0
var case: Case
var me := 1


func _initialize() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		printerr("CASE7 FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("CASE7 FAIL: " + what)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _find(entry: Dictionary, doc: int) -> Array:
	var words := MarkedText.words(Story.DOCUMENTS[doc].text)
	for length in range(1, SheetRules.MAX_WORDS + 1):
		for start in range(words.size() - length + 1):
			var picked := range(start, start + length)
			var option := SheetRules.option(MarkedText.excerpts(Story.DOCUMENTS[doc].text, picked)[0])
			if SheetRules.correct(entry, option):
				return [picked, option]
	return []


func _look(at: Vector3) -> void:
	var hunter = case.local_hunter
	var eye: Vector3 = hunter.position + Vector3.UP * hunter.head.position.y
	var to := at - eye
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()


## Fica diante do ponto, de qualquer lado de onde a mira alcance, e olha para ele.
func _face(at: Vector3, check: Callable) -> bool:
	var hunter = case.local_hunter
	for distance: float in [1.3, 1.8, 0.9]:
		for k in range(16):
			var side := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * distance
			hunter.position = Vector3(at.x, 0.05, at.z) + side
			_look(at)
			if check.call(hunter.head.global_position, -hunter.head.global_basis.z):
				return true
	return false


func _use() -> void:
	case._send_action(Case.ACT_USE)


func _attack() -> void:
	case.cooldown[me] = 0.0
	case._send_action(Case.ACT_ATTACK)


func _hold(seconds: float) -> void:
	Input.action_press("interact")
	await _frames(int(seconds * 60.0) + 12)
	Input.action_release("interact")
	await _frames(3)


## Sem ameaça andando, para o teste não depender do sorteio.
func _calm() -> void:
	for walker in case.threat.walkers:
		walker.mode = Threat.Mode.POSTED
		walker.at = walker.home
		walker.wait = 999.0
	case.threat.ally = Threat.Ally.HIDDEN
	case.threat.ally_wait = 999.0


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
	_expect(Story.DOCUMENTS.size() == VilaMap.PROOF_SPOTS.size(), "um lugar para cada documento: %d e %d" % [Story.DOCUMENTS.size(), VilaMap.PROOF_SPOTS.size()])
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


func _trunk() -> void:
	case.local_hunter.position = case.spawn_point(0)
	await _frames(2)
	for slot: int in [Case.LAMP, Case.FUEL, Case.SICKLE, Case.SHOTGUN]:
		case._apply_loadout(me, (case.loadout[me] as Array) + [slot])
		await physics_frame
	_expect((case.loadout[me] as Array).size() == 4, "leva quatro itens no solo: %s" % [case.loadout[me]])
	_expect(case.supplies[me][Case.S_FUEL] >= 4 and case.supplies[me][Case.S_LOADED] > 0, "galão e arma cheios")


func _read(index: int) -> void:
	var spot: Vector3 = VilaMap.PROOF_SPOTS[index]
	_expect(_face(spot, func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(o, a) == index), "alcança o documento %d em %s" % [index, spot])
	_use()
	await physics_frame
	_expect(case.found_docs.has(index), "lê o documento %d" % index)
	case.hud.reader.hide()


func _investigate() -> void:
	for stage in range(1, 4):
		for index in range(Story.DOCUMENTS.size()):
			if case.found_docs.has(index) or int(Story.DOCUMENTS[index].stage) not in [0, stage]:
				continue
			await _read(index)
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
		_calm()


## Parado onde está, de costas, ele chega; olhado, para.
func _hunt_rules() -> void:
	var hunter = case.local_hunter
	hunter.position = Vector3(0, 0.05, -61)
	hunter.rotation.y = 0.0
	hunter.head.rotation.x = 0.0
	_calm()
	var walker := case.threat.walkers[0]
	walker.mode = Threat.Mode.WALK
	walker.at = Vector3(0, 0, -68)
	walker.prey = me
	walker.left = 60.0
	await _frames(60)
	_expect(walker.at.distance_to(Vector3(0, 0, -68)) < 0.01, "não anda enquanto é olhado (%s)" % walker.at)
	hunter.rotation.y = PI
	await _frames(60)
	_expect(walker.at.z > -67.0, "anda quando ninguém olha (%s)" % walker.at)
	_expect(case._modes[0] == 1 and case._threat_position().distance_to(walker.at) < 1.0, "o boneco acompanha")
	# Sal no chão barra o passo.
	case._select_kit(Case.SHOTGUN)
	_look(walker.at + Vector3.UP * 1.3)
	_attack()
	await physics_frame
	_expect(walker.mode == Threat.Mode.STUNNED, "o sal derruba")
	_calm()
	# O aliado leva sal e some, sem aviso.
	case.threat.ally = Threat.Ally.GUARD
	case.threat.ally_at = hunter.position + Vector3(0, -0.05, -4)
	case.threat.ally_left = 60.0
	case._push_figures()
	await physics_frame
	case.cooldown[me] = 0.0
	_look(case.figures[4].position + Vector3.UP * 1.3)
	_attack()
	await physics_frame
	_expect(case.threat.ally == Threat.Ally.HIDDEN and case.threat.ally_wait > 60.0, "ferido, ele para de ajudar")
	_calm()


func _bound() -> void:
	var hunter = case.local_hunter
	case._capture(me)
	await _frames(3)
	_expect(case.captured.has(me) and hunter.captive == &"caged" and case.outcome == 0, "acorda amarrado no poste")
	_expect(hunter.position.distance_to(VilaMap.BIND_POSTS[0]) < 1.0, "no milharal")
	await _frames(int(Case.ALLY_RESCUE_SECONDS * 60.0) + 30)
	_expect(not case.captured.has(me) and hunter.captive == &"", "na primeira vez o aliado vem cortar")
	_calm()


func _burn() -> void:
	case._select_kit(Case.FUEL)
	for i in range(3):
		var at: Vector3 = VilaMap.ROOTS[i] + Vector3.UP * 0.2
		_expect(_face(at, func(o: Vector3, a: Vector3) -> bool: return case._aimed_root(o, a) == i), "alcança a raiz %d" % i)
		await _hold(Case.POUR_SECONDS)
		_expect(case.poured[i], "encharca a raiz %d" % i)
	_expect(_face(VilaMap.ROOTS[0] + Vector3.UP * 0.2, func(o: Vector3, a: Vector3) -> bool: return case._aimed_root(o, a) == 0), "volta à raiz")
	await _hold(Case.LIGHT_SECONDS)
	_expect(case.siege and case.burning.all(func(on: bool) -> bool: return on) and case.map.tree_fire.visible, "o fogo pega nas três")
	# Um espantalho que alcança a raiz a abafa.
	var walker := case.threat.walkers[0]
	walker.mode = Threat.Mode.WALK
	walker.at = VilaMap.ROOTS[1] + Vector3(0.3, 0, 0)
	case.local_hunter.position = Vector3(0, 0.05, -60)
	case.local_hunter.rotation.y = PI
	await _frames(5)
	_expect(not case.burning[1] and not case.poured[1], "a raiz alcançada apaga")
	for i in range(3):
		case.burn_time = Case.BURN_SECONDS - 0.5
		if case.finished:
			break
		for other in case.threat.walkers:
			other.mode = Threat.Mode.POSTED
			other.wait = 999.0
		await _frames(90)
	_expect(case.finished and case.scene != null, "a figueira queima e amanhece")
	for i in range(1500):
		if case.outcome != 0:
			break
		await physics_frame
	_expect(case.outcome == 1 and case.scene == null and case.finish_message.text.begins_with(Case.VICTORY), "vitória: %d" % case.outcome)


func _run() -> void:
	_sheet_is_sound()
	await _open(true)
	_expect(case.scene != null and not case.local_hunter.visible, "começa na cena da estrada")
	for i in range(1500):
		if case.scene == null:
			break
		await physics_frame
	_expect(case.scene == null and case.local_hunter.visible and case.hud.visible, "a cena termina na praça")
	case.local_hunter.set_physics_process(false)
	_calm()
	await _trunk()
	_expect(_face(VilaMap.PROOF_SPOTS[10], func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(o, a) == 10), "alcança o diário")
	_use()
	await physics_frame
	_expect(not case.found_docs.has(10), "o diário não faz sentido antes da hora")
	_expect(_face(VilaMap.ROOTS[0] + Vector3.UP * 0.2, func(o: Vector3, a: Vector3) -> bool: return case._aimed_root(o, a) == -1), "sem ficha não há o que encharcar")
	await _investigate()
	for id: String in VilaMap.NPC_SPOTS:
		var at: Vector3 = VilaMap.NPC_SPOTS[id][0] + Vector3.UP * 1.45
		_expect(_face(at, func(o: Vector3, a: Vector3) -> bool: return case._aimed_person(o, a) == id), "conversa com " + id)
	for id: String in VilaMap.OFFER_SPOTS:
		_expect(_face(VilaMap.OFFER_SPOTS[id], func(o: Vector3, a: Vector3) -> bool: return case._aimed_offer(o, a) == id), "alcança a oferta de " + id)
		if id == "zulmira":
			_use()
			await physics_frame
			_expect("zulmira" in case.accepted and case.marked.has(me), "quem aceita fica marcado")
	await _hunt_rules()
	await _bound()
	await _burn()
	await _close()

	# Derrota: sozinho, a segunda captura encerra.
	await _open()
	_calm()
	case._capture(me)
	await _frames(3)
	case._rescue_wait = -1.0
	_calm()
	# Forçar com ele olhando aperta as cordas de novo.
	case._visit_wait = 1.0
	await _hold(3.0)
	_expect(case.captured.has(me) and case._hold_progress.get(me, 0.0) == 0.0, "com ele por perto não solta (%s)" % case._hold_progress)
	case._end_visit()
	case._visit_wait = 999.0
	await _hold(Case.STRUGGLE_SECONDS)
	_expect(not case.captured.has(me), "solta-se sozinho (%s)" % case._hold_progress)
	case._capture(me)
	await _frames(3)
	_expect(case.outcome == -1 and case.finish_message.text.begins_with(Case.DEFEAT_SOLO), "a segunda captura encerra")
	await _close()

	if failures == 0:
		print("CASE7 OK")
	quit(0 if failures == 0 else 1)
