## Caso 6 em dupla por ENet (um processo com -- --host, outro com -- --join, sem
## --fixed-fps). Confere o mesmo sorteio dos dois lados, a maleta dividida, a luz
## UV do parceiro, grifo e prova compartilhados, o cerco e o tiro do convidado.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Case := preload("res://scripts/cases/lobo_case.gd")
const Story := preload("res://scripts/cases/lobo_story.gd")
const LoboMap := preload("res://scripts/cases/lobo_map.gd")
const CaseCatalog := preload("res://scripts/cases/case_catalog.gd")

var game: Main
var case: Case
var hosting := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	Progress.path = "user://progress_lobo_duo_%d.cfg" % OS.get_process_id()
	create_timer(200.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)


func _fail(what: String) -> void:
	printerr("DUO6 FAIL (%s): %s" % ["anfitrião" if hosting else "convidado", what])
	quit(1)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _until(condition: Callable, what: String, frames := 3600) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await physics_frame
	_fail(what)
	return false


func _look(at: Vector3) -> void:
	var hunter = case.local_hunter
	var to: Vector3 = at - (hunter.position + Vector3.UP * hunter.head.position.y)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()


func _partner() -> int:
	for id in case.peer_ids:
		if id != game.multiplayer.get_unique_id():
			return id
	return 0


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.cinematics = false
	game.fixed_seed = 7
	await process_frame
	var index := CaseCatalog.CASES.find(CaseCatalog.definition(Case.CASE_ID))
	game._select_case(index)
	if game.selected_case != Case.CASE_ID:
		return _fail("o Caso 6 não está na seleção")
	if hosting:
		game.network.host_lan()
		while game.partner == 0:
			await process_frame
		game._start_hunt()
	else:
		game.network.join_lan("127.0.0.1")
	while game.pilot == null:
		await process_frame
	case = game.pilot as Case
	if case == null or case.hunters.size() != 2:
		return _fail("o lobby não abriu o Caso 6 para dois")
	await _wait(30)
	case.local_hunter.set_physics_process(false)
	var expected := Story.new(7)
	if case.story.elder != expected.elder or case.story.young != expected.young:
		return _fail("sorteio diferente do esperado: %s %s" % [case.story.elder, case.story.young])
	if hosting:
		await _host()
	else:
		await _guest()


func _host() -> void:
	var me := 1
	case._apply_cradle(me, Case.CHALK, true)
	if not await _until(func() -> bool: return Case.SHOTGUN in case.loadout[_partner()] and Case.UV in case.loadout[_partner()], "o convidado não pegou os itens"):
		return
	case._apply_cradle(me, Case.UV, true)
	if Case.UV in case.loadout[me]:
		return _fail("o mesmo item saiu da maleta duas vezes")
	if not await _until(func() -> bool: return (case.hunters[_partner()].uv_lamp as SpotLight3D).visible, "não vejo a luz UV do parceiro"):
		return
	# A cerca é prova da segunda etapa.
	case._sync_sheet.rpc({}, {1: true})
	if not await _until(func() -> bool: return case.found_docs.has(Story.FENCE) and not (case.marks.get(Story.FENCE, []) as Array).is_empty(), "a prova do convidado não chegou"):
		return
	case._sync_sheet.rpc({}, {1: true, 2: true, 3: true})
	case.pieces = [0, 1, 2]
	case.forged = 3
	case.rounds = 3
	case._send_state()
	case._begin_siege()
	if not await _until(func() -> bool: return case.integrity.any(func(v: float) -> bool: return v < 100.0), "a fera não força nada"):
		return
	case.siege_left = 0.05
	if not await _until(func() -> bool: return case.phase == Case.Phase.HUNT, "sem caçada"):
		return
	case.local_hunter.position = Vector3(-12, 0.05, -52)
	for i in range(1200):
		if case.ending != Case.Ending.NONE:
			break
		for beast in case.beasts:
			beast.stagger(2.0)
		case.beasts[0].position = Vector3(-20, 0, -67)
		case.beasts[1].position = Vector3(-29, 0, -58)
		await physics_frame
	if case.ending != Case.Ending.CURED:
		return _fail("o tiro do convidado não curou (%d)" % case.ending)
	if not await _until(func() -> bool: return case.outcome == 1 and case.hud.finish.visible, "sem vitória"):
		return
	await _wait(150)
	print("DUO6 HOST PASS")
	quit(0)


func _guest() -> void:
	var me := game.multiplayer.get_unique_id()
	case._use_cradle(Case.SHOTGUN)
	await _wait(10)
	case._use_cradle(Case.UV)
	if not await _until(func() -> bool: return Case.UV in case.loadout[me] and Case.SHOTGUN in case.loadout[me], "a maleta não respondeu"):
		return
	case._select_kit(Case.UV)
	# Diante da dentada na cerca, por dentro do pátio.
	var spot: Vector3 = LoboMap.PROOF_SPOTS[Story.FENCE]
	case.local_hunter.position = Vector3(spot.x, 0.05, spot.z - 1.6)
	_look(spot)
	if not await _until(func() -> bool: return case.stage_done(1), "a ficha não chegou"):
		return
	await _wait(30)
	case._send_action(Case.ACT_USE)
	if not await _until(func() -> bool: return case.found_docs.has(Story.FENCE), "não li a cerca"):
		return
	case.hud.reader.hide()
	case._send_mark(Story.FENCE, 0, true)
	if not await _until(func() -> bool: return case.phase == Case.Phase.SIEGE, "o cerco não chegou"):
		return
	if not await _until(func() -> bool: return LoboMap.CHURCH.has_point(Vector2(case.local_hunter.position.x, case.local_hunter.position.z)), "não fui para dentro da igreja"):
		return
	if not await _until(func() -> bool: return case.stalker.visible, "não vejo a fera no cerco"):
		return
	if not await _until(func() -> bool: return case.phase == Case.Phase.HUNT and case.elder_wolf.visible, "sem lobos"):
		return
	case._select_kit(Case.SHOTGUN)
	case.local_hunter.position = Vector3(-15, 0.05, -67)
	_look(Vector3(-20, 1.25, -67))
	if not await _until(func() -> bool: return case.elder_wolf.position.distance_to(Vector3(-20, 0, -67)) < 0.3, "o lobo não chegou ao ponto"):
		return
	await _wait(40)
	case._send_action(Case.ACT_ATTACK)
	if not await _until(func() -> bool: return case.scene != null, "a cena final não começou"):
		return
	if not await _until(func() -> bool: return case.outcome == 1 and case.hud.finish.visible, "resultado não chegou"):
		return
	print("DUO6 GUEST PASS")
	quit(0)
