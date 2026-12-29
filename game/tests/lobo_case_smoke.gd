## Joga o Caso 6 sozinho: cena de chegada, maleta, ficha, prata, cerco, caçada,
## os dois finais e as derrotas. Confere em várias sementes que a ficha tem
## resposta e que nenhuma pista falsa passa, e que se chega andando a cada prova.
extends SceneTree

const Scene := preload("res://scenes/lobo_case.tscn")
const Case := preload("res://scripts/cases/lobo_case.gd")
const Story := preload("res://scripts/cases/lobo_story.gd")
const Threat := preload("res://scripts/cases/lobo_threat.gd")
const LoboMap := preload("res://scripts/cases/lobo_map.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var failures := 0
var case: Case
var me := 1


func _initialize() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		printerr("CASE6 FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("CASE6 FAIL: " + what)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


## Primeiro trecho do documento que vale para o campo.
func _find(entry: Dictionary, text: String) -> Array:
	var words := MarkedText.words(text)
	for length in range(1, SheetRules.MAX_WORDS + 1):
		for start in range(words.size() - length + 1):
			var picked := range(start, start + length)
			var option := SheetRules.option(MarkedText.excerpts(text, picked)[0])
			if SheetRules.correct(entry, option):
				return [picked, option]
	return []


func _sheet_is_sound() -> void:
	var elders := {}
	var youngs := {}
	for seed_value in range(40):
		var story := Story.new(seed_value)
		elders[story.elder] = true
		youngs[story.young] = true
		_expect(story.elder != story.young, "o velho e o novo são pessoas diferentes")
		_expect(story.documents.size() == LoboMap.PROOF_SPOTS.size(), "um lugar para cada documento")
		for stage in range(story.sheet.size()):
			for entry: Dictionary in story.sheet[stage]:
				var sources := 0
				for doc: Dictionary in story.documents:
					var found := _find(entry, doc.text)
					if found.is_empty():
						continue
					_expect(int(doc.stage) != 0, "semente %d, %s: pista falsa responde (%s)" % [seed_value, entry.id, found[1]])
					if int(doc.stage) != 0 and int(doc.stage) <= stage + 1:
						sources += 1
				_expect(sources > 0, "semente %d: %s sem resposta na etapa %d" % [seed_value, entry.id, stage + 1])
	_expect(elders.size() == 8 and youngs.size() == 8, "todos os oito podem ser cada lobo")


## Varre o chão em grade a partir da chegada: toda prova, prata e ponto de uso
## precisa estar ao alcance de quem anda.
func _walkable() -> void:
	const CELL := 0.5
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var space := case.get_world_3d().direct_space_state
	var bounds: Rect2 = LoboMap.LIMITS
	var start := Vector2i(roundi((0.0 - bounds.position.x) / CELL), roundi((12.0 - bounds.position.y) / CELL))
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + step
			if seen.has(next):
				continue
			var point := bounds.position + Vector2(next) * CELL
			if not bounds.has_point(point):
				continue
			query.transform = Transform3D(Basis.IDENTITY, Vector3(point.x, 0.9, point.y))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			seen[next] = true
			queue.append(next)
	var spots: Array = LoboMap.PROOF_SPOTS.duplicate()
	spots.append_array(LoboMap.SILVER_SPOTS)
	spots.append_array([LoboMap.FORGE_AT, LoboMap.BELL_AT, Vector3(-6, 1, -167), Vector3(-45, 1, -96)])
	for spot: Vector3 in spots:
		var near := false
		for cell: Vector2i in seen:
			if (bounds.position + Vector2(cell) * CELL).distance_to(Vector2(spot.x, spot.z)) < 2.2:
				near = true
				break
		_expect(near, "não se chega andando a %s" % spot)


func _face(at: Vector3, check: Callable) -> bool:
	var hunter = case.local_hunter
	for distance: float in [1.3, 1.8, 0.9, 2.2]:
		for k in range(16):
			var side := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * distance
			hunter.position = Vector3(at.x, 0.05, at.z) + side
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


func _open(seed_value := 3, with_intro := false) -> void:
	case = Scene.instantiate()
	case.peer_ids = PackedInt32Array([me])
	case.case_seed = seed_value
	case.intro = with_intro
	root.add_child(case)
	await _frames(10)
	case.local_hunter.set_physics_process(false)


func _close() -> void:
	case.queue_free()
	await _frames(3)


## Pega os itens na maleta, pelo mesmo caminho do jogador.
func _take(slots: Array) -> void:
	case.local_hunter.position = case.spawn_point(0)
	for slot: int in case.loadout[me].duplicate():
		case._apply_cradle(me, slot, false)
	for slot: int in slots:
		case._apply_cradle(me, slot, true)
	await _frames(3)
	_expect(slots.all(func(slot: int) -> bool: return slot in case.loadout[me]), "carga na maleta: %s" % [case.loadout[me]])


func _investigate() -> void:
	await _take([Case.UV, Case.SALT, Case.IRON])
	_expect(case.loadout[me].size() == 3, "leva três itens: %s" % [case.loadout[me]])
	for stage in range(1, 4):
		for index in range(case.story.documents.size()):
			if case.found_docs.has(index) or int(case.story.documents[index].stage) not in [0, stage]:
				continue
			var spot: Vector3 = LoboMap.PROOF_SPOTS[index]
			case._select_kit(Case.UV if index in Story.UV_DOCUMENTS else 0)
			await physics_frame
			_expect(_face(spot, func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(me, o, a) == index), "alcança o documento %d" % index)
			case.threat.repel(999.0)
			_use()
			_expect(case.found_docs.has(index), "lê o documento %d" % index)
			case.hud.reader.hide()
		for entry: Dictionary in case.story.sheet[stage - 1]:
			for doc: int in case.found_docs.keys():
				var found := _find(entry, case.story.documents[doc].text)
				if found.is_empty():
					continue
				for word: int in found[0]:
					case._send_mark(doc, word, true)
				case._send_answer(entry.id, found[1])
				break
		case.sheet_cooldown = 0.0
		case._send_check(stage)
		await physics_frame
		_expect(case.stage_done(stage), "etapa %d fecha: %s" % [stage, case.answers])


func _silver_and_bell() -> void:
	case._select_kit(0)
	for i in range(3):
		_expect(_face(LoboMap.SILVER_SPOTS[i], func(o: Vector3, a: Vector3) -> bool: return case._aimed_silver(o, a) == i), "alcança a prata %d" % i)
		_use()
		await physics_frame
	_expect(case.pieces.size() == 3, "recolhe as três peças")
	_expect(_face(LoboMap.FORGE_AT, func(o: Vector3, a: Vector3) -> bool: return case._aims_at_forge(o, a)), "alcança a forja")
	_use()
	await physics_frame
	_expect(case.rounds == 3, "funde três balas")
	_expect(_face(LoboMap.BELL_AT, func(o: Vector3, a: Vector3) -> bool: return case._aims_at_bell(o, a)), "alcança o sino")
	case.local_hunter.position = Vector3(3.4, 0.05, -50.5)
	_look(LoboMap.BELL_AT)
	_use()
	await physics_frame
	_expect(case.phase == Case.Phase.SIEGE, "o sino começa o cerco")
	_expect(LoboMap.CHURCH.has_point(Vector2(case.local_hunter.position.x, case.local_hunter.position.z)), "quem tocou vai para dentro")
	_expect(not (case.map.npcs[case.story.elder] as Node3D).visible, "os suspeitos somem no cerco")


func _siege() -> void:
	await _take([Case.CHALK, Case.SALT, Case.SHOTGUN])
	await _frames(800)
	var opening: int = case.threat.opening
	var at: Vector3 = case.map.OPENINGS[opening].at
	_expect(case.threat.at_opening and case.stalker.visible, "a fera chega a uma abertura")
	_expect(case.integrity[opening] < 100.0, "e a força: %s" % [case.integrity])
	var inside := at + (Vector3(0, 0, -61) - at).normalized() * 2.0 + Vector3(0, 0.05, 0)
	case.local_hunter.position = inside
	_look(at + Vector3.UP * 1.4)
	case._select_kit(Case.CHALK)
	_attack()
	await physics_frame
	_expect(case.seal[opening] > 10.0, "o giz sela a %s" % case.map.OPENINGS[opening].name)
	var held: float = case.integrity[opening]
	await _frames(120)
	_expect(is_equal_approx(case.integrity[opening], held), "selada, não cede")
	await _frames(240)
	_expect(case.threat.opening != opening, "ela procura outra entrada")
	var health: int = case.health[me]
	case.integrity[case.threat.opening] = 1.0
	case.seal = [0.0, 0.0, 0.0]
	var target: Vector3 = case.map.OPENINGS[case.threat.opening].at
	case.local_hunter.position = target + (Vector3(0, 0, -61) - target).normalized() * 1.6 + Vector3(0, 0.05, 0)
	await _frames(600)
	_expect(case.lost.size() >= 1 and case.health[me] < health, "a abertura rompida mata um abrigado e fere (%s)" % [case.lost])
	_expect(not (case.map.npcs[case.lost[0]] as Node3D).visible, "o abrigado some")
	case.health[me] = 100
	case.siege_left = 0.05
	await _frames(20)
	_expect(case.phase == Case.Phase.HUNT, "o cerco acaba na caçada")
	_expect(case.elder_wolf.visible and case.young_wolf.visible and not case.stalker.visible, "os dois no curtume")
	_expect(case.elder_wolf.find_child("Mark_" + case.story.elder, true, false) != null, "cada um com a sua marca")


## Atira no lobo pedido (1 velho, 2 novo), mirando de perto.
func _shoot(which: int) -> void:
	case._select_kit(Case.SHOTGUN)
	var hunter = case.local_hunter
	for i in range(60):
		var beast = case.beasts[which - 1]
		beast.stagger(5.0)
		beast.position = Vector3(-20, 0, -67)
		case.beasts[2 - which].position = Vector3(-29, 0, -58)
		case.beasts[2 - which].stagger(5.0)
		case._push_wolves()
		hunter.position = Vector3(-15, 0.05, -67)
		_look(Vector3(-20, 1.25, -67))
		await physics_frame
		if i > 8:
			break
	_attack()
	await physics_frame


func _hunt_hurts() -> void:
	var health: int = case.health[me]
	case.local_hunter.position = Vector3(-20, 0.05, -66)
	for i in range(900):
		if case.health[me] < health:
			break
		await physics_frame
	_expect(case.health[me] < health, "a caçada fere")
	case.health[me] = 100


func _wait_ending() -> void:
	for i in range(1500):
		if case.outcome != 0:
			break
		await physics_frame
	_expect(case.outcome == 1 and case.scene == null, "o amanhecer termina o caso")


func _run() -> void:
	_sheet_is_sound()

	# Partida completa: cura.
	await _open(3, true)
	_expect(case.scene != null and not case.local_hunter.visible, "começa na cena da estrada")
	for i in range(1500):
		if case.scene == null:
			break
		await physics_frame
	_expect(case.scene == null and case.local_hunter.visible and case.hud.visible, "a cena termina na estrada")
	case.local_hunter.set_physics_process(false)
	await _walkable()
	_expect(case.loadout[me].is_empty(), "chega de mãos vazias")
	case.threat.repel(999.0)
	case._select_kit(0)
	_face(LoboMap.PROOF_SPOTS[Story.FENCE], func(o: Vector3, a: Vector3) -> bool: return case._aimed_clue(me, o, a) == Story.FENCE)
	_expect(not case.found_docs.has(Story.FENCE), "sem luz UV não há prova na cerca")
	await _investigate()
	for id: String in ["jonas", "rosa", "zulmira"]:
		var figure: Node3D = case.map.npcs[id]
		var at := figure.position + Vector3.UP * 1.3
		_expect(_face(at, func(o: Vector3, a: Vector3) -> bool: return case._aimed_person(o, a) == id), "conversa com " + id)
	await _silver_and_bell()
	await _siege()
	await _hunt_hurts()
	var rounds: int = case.rounds
	case._select_kit(Case.SHOTGUN)
	case.local_hunter.position = Vector3(-15, 0.05, -67)
	_look(Vector3(-15, 1.6, -40))
	_attack()
	await physics_frame
	_expect(case.rounds == rounds - 1 and case.ending == Case.Ending.NONE, "errar gasta a prata")
	await _shoot(1)
	_expect(case.ending == Case.Ending.CURED and case.scene != null, "a prata no velho cura")
	await _wait_ending()
	_expect(case.finish_message.text.contains("acorda") and case.finish_message.text.contains(case.story.name_of(case.story.young)), "texto da cura")
	await _close()

	# Matar o mordido.
	await _open(11)
	case.rounds = 1
	await _take([Case.SHOTGUN])
	case._begin_siege()
	case.siege_left = 0.05
	await _frames(20)
	await _shoot(2)
	_expect(case.ending == Case.Ending.KILLED, "a prata no novo mata o inocente")
	case.scene.skip.held.emit()
	await _frames(3)
	_expect(case.outcome == 1 and case.finish_message.text.contains("não sabia de nada"), "texto da morte")
	await _close()

	# A lua alta começa o cerco sozinha, e o amanhecer encerra a caçada.
	await _open(5)
	case.night = Case.MOONRISE - 0.05
	await _frames(10)
	_expect(case.phase == Case.Phase.SIEGE, "a lua alta começa o cerco")
	case.siege_left = 0.05
	await _frames(10)
	case.hunt_left = 0.05
	await _frames(10)
	_expect(case.outcome == -1 and case.finish_message.text.begins_with(Case.DEFEAT_DAWN), "o amanhecer é derrota")
	await _close()

	# Derrota por feridas.
	await _open()
	case.damage(me, 100)
	case.damage(me, 100)
	await _frames(3)
	_expect(case.outcome == -1, "duas quedas encerram")
	await _close()

	if failures == 0:
		print("CASE6 OK")
	quit(0 if failures == 0 else 1)
