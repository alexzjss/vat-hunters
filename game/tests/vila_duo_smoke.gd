## Caso 7 em dupla por ENet (um processo com -- --host, outro com -- --join, sem
## --fixed-fps). O convidado abre um retrato, é levado ao poste e o anfitrião
## corta as cordas; os dois assistem a figueira queimar até o fim.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Case := preload("res://scripts/cases/vila_case.gd")
const Threat := preload("res://scripts/cases/vila_threat.gd")
const VilaMap := preload("res://scripts/cases/vila_map.gd")
const Catalog := preload("res://scripts/cases/case_catalog.gd")

const PHOTO := 16

var game: Main
var case: Case
var hosting := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	Progress.path = "user://progress_vila_duo_%d.cfg" % OS.get_process_id()
	create_timer(220.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)


func _fail(what: String) -> void:
	printerr("DUO7 FAIL (%s): %s" % ["anfitrião" if hosting else "convidado", what])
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


func _hold(until: Callable, what: String) -> bool:
	Input.action_press("interact")
	var ok: bool = await _until(until, what, 900)
	Input.action_release("interact")
	await _wait(10)
	return ok


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.cinematics = false
	await process_frame
	game._select_case(Catalog.CASES.find(Catalog.definition(Case.CASE_ID)))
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
		return _fail("o lobby não abriu o Caso 7 para dois")
	await _wait(20)
	case.local_hunter.set_physics_process(false)
	if hosting:
		await _host()
	else:
		await _guest()


func _calm() -> void:
	for walker in case.threat.walkers:
		walker.mode = Threat.Mode.POSTED
		walker.at = walker.home
		walker.wait = 999.0
	case.threat.ally_wait = 999.0


func _host() -> void:
	var guest: int = case.peer_ids[1]
	_calm()
	case.local_hunter.position = case.spawn_point(0)
	await _wait(10)
	for slot: int in [Case.FUEL, Case.SICKLE, Case.LAMP]:
		case._apply_loadout(1, (case.loadout[1] as Array) + [slot])
	# Espera o convidado achar o retrato (RPC de documento).
	if not await _until(func() -> bool: return case.found_docs.has(PHOTO), "o convidado não abriu o retrato"):
		return
	# A captura fecha o que ele está lendo: dá tempo de o retrato ser visto.
	await _wait(150)
	case._rescue_used = true
	case._capture(guest)
	var post: Vector3 = VilaMap.BIND_POSTS[0]
	case.local_hunter.position = post + Vector3(0, 0.05, 2.0)
	_look(post + Vector3(0, 0.8, 0.45))
	await _wait(30)
	if not await _hold(func() -> bool: return not case.captured.has(guest), "não cortei as cordas"):
		return
	case._sync_sheet.rpc({}, {1: true, 2: true, 3: true})
	case._select_kit(Case.FUEL)
	for i in range(3):
		case.local_hunter.position = VilaMap.ROOTS[i] + Vector3(0, 0.05, 1.6)
		_look(VilaMap.ROOTS[i] + Vector3.UP * 0.2)
		if not await _hold(func() -> bool: return case.poured[i], "raiz %d não encharcou" % i):
			return
	case.local_hunter.position = VilaMap.ROOTS[0] + Vector3(0, 0.05, 1.6)
	_look(VilaMap.ROOTS[0] + Vector3.UP * 0.2)
	if not await _hold(func() -> bool: return case.siege, "não acendeu"):
		return
	await _wait(60)
	_calm()
	case.burn_time = Case.BURN_SECONDS - 0.5
	if not await _until(func() -> bool: return case.outcome == 1, "sem vitória"):
		return
	if not case.hud.finish.visible:
		return _fail("sem relatório")
	await _wait(120)
	print("DUO7 HOST PASS")
	quit(0)


func _guest() -> void:
	var spot: Vector3 = VilaMap.PROOF_SPOTS[PHOTO]
	case.local_hunter.position = Vector3(spot.x, 0.05, spot.z + 1.4)
	await _wait(30)
	_look(spot)
	await _wait(30)
	case._send_action(Case.ACT_USE)
	if not await _until(func() -> bool: return case.hud.reader.visible and case._photo_layer.visible, "o retrato não abriu na minha tela"):
		return
	case.hud.reader.hide()
	if not await _until(func() -> bool: return case.captured.has(case.multiplayer.get_unique_id()), "não fui levado"):
		return
	if not await _until(func() -> bool: return case.local_hunter.captive == &"caged", "não fiquei amarrado"):
		return
	if not await _until(func() -> bool: return case.captured.is_empty() and case.local_hunter.captive == &"", "o parceiro não me soltou"):
		return
	if not await _until(func() -> bool: return case.siege and case.map.tree_fire.visible, "não vi o fogo"):
		return
	if not await _until(func() -> bool: return case.scene != null, "a cena final não começou"):
		return
	if not await _until(func() -> bool: return case.outcome == 1 and case.hud.finish.visible, "resultado não chegou"):
		return
	print("DUO7 GUEST PASS")
	quit(0)
