extends SceneTree

## Mouse e teclado de verdade na bancada: abrir com E, arrastar item para a
## grade, girar, largar com G, prender resposta e puxar barbante no quadro.

const Case := preload("res://scripts/investigation/training_case.gd")
const BoardView := preload("res://scripts/investigation/board_view.gd")

var case: Case


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: fail("tempo limite"))
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func fail(what: String) -> void:
	printerr("INPUT FAIL: ", what)
	quit(1)


func wait(frames := 4) -> void:
	for i in range(frames):
		await physics_frame


func press(action: String, down := true) -> void:
	for event in InputMap.action_get_events(action):
		var copy: InputEvent = event.duplicate()
		copy.set(&"pressed", down)
		if copy is InputEventMouseButton:
			copy.position = case.bench.pointer
			copy.global_position = copy.position
		root.push_input(copy, true)
		return


func tap(action: String) -> void:
	press(action)
	await wait(2)
	press(action, false)
	await wait(2)


func point_at(world: Vector3) -> void:
	var event := InputEventMouseMotion.new()
	event.position = case.bench.camera.unproject_position(world)
	event.global_position = event.position
	root.push_input(event, true)
	await wait(2)


func board_spot(at: Vector2) -> Vector3:
	return case.trunk_case.board.to_global(BoardView.to_local_point(at))


func _run() -> void:
	case = Case.new()
	case.peer_ids = PackedInt32Array([1])
	root.add_child(case)
	await wait(20)
	var inv = case.inv
	var bay = case.trunk_case
	_stand(Vector3(-2.6, 0.05, 11.9), Vector3(-3, 1.0, 14.05))
	await wait(6)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	case._interact()
	await wait(40)
	if case.bench.mode != "trunk":
		return fail("porta-malas não abriu")
	# Câmera (L) do berço para a grade, girada uma vez.
	var berth: Rect2 = bay._berth(bay.berths.find("camera"))
	await point_at(bay.to_global(Vector3(berth.position.x, 0, berth.position.y)))
	await tap("defend")
	if case.bench.held != "camera":
		return fail("clique no berço não pegou: " + case.bench.held)
	await tap("reload")
	await point_at(bay.bag.to_global(Vector3(bay.bag.cell, 0, bay.bag.cell)))
	await tap("defend")
	if inv.bags[1].get("camera") != {"x": 0, "y": 0, "r": 1}:
		return fail("encaixe pelo mouse: %s" % inv.bags[1])
	# De volta ao berço.
	await point_at(bay.bag.to_global(Vector3(bay.bag.cell * 0.5, 0, bay.bag.cell * 0.5)))
	await tap("defend")
	await point_at(bay.to_global(Vector3(berth.position.x, 0, berth.position.y)))
	await tap("defend")
	if not inv.trunk.has("camera"):
		return fail("devolver ao berço")
	await tap("backpack")
	if case.bench.mode != "" or inv.is_packing(1):
		return fail("B não fechou")
	# Quadro.
	inv.discover("neck", 1)
	inv.discover("new_string", 1)
	case.act("board", "")
	await wait(40)
	await point_at(board_spot(inv.board.pieces.neck))
	press("defend")
	await wait()
	await point_at(board_spot(BoardView.slip_center("how")))
	press("defend", false)
	await wait()
	if inv.conclusion("how") != "string" or not ["neck", "how"] in inv.board.strings:
		return fail("soltar a prova na pergunta: %s" % inv.board.answers)
	await point_at(board_spot(inv.board.pieces.new_string))
	press("aim")
	await wait()
	await point_at(board_spot(BoardView.slip_center("why")))
	press("aim", false)
	await wait()
	if not ["new_string", "why"] in inv.board.strings:
		return fail("barbante com o botão direito")
	var before: Vector2 = inv.board.pieces.new_string
	await point_at(board_spot(before))
	press("defend")
	await wait()
	await point_at(board_spot(Vector2(0.7, 0.85)))
	press("defend", false)
	await wait()
	if inv.board.pieces.new_string.distance_to(Vector2(0.7, 0.85)) > 0.02:
		return fail("arrastar a prova: %s" % inv.board.pieces.new_string)
	# Clique parado na beira não desloca; arraste entre dois quadros vale.
	var rest: Vector2 = inv.board.pieces.new_string
	await point_at(board_spot(rest + Vector2(0.05, 0.03)))
	press("defend")
	await process_frame
	await process_frame
	press("defend", false)
	await wait()
	if not inv.board.pieces.new_string.is_equal_approx(rest):
		return fail("clique na beira moveu a prova: %s" % inv.board.pieces.new_string)
	await point_at(board_spot(rest))
	press("defend")
	point_at(board_spot(Vector2(0.4, 0.85)))
	press("defend", false)
	await wait()
	if inv.board.pieces.new_string.distance_to(Vector2(0.4, 0.85)) > 0.02:
		return fail("arraste rápido: %s" % inv.board.pieces.new_string)
	await tap("ui_cancel")
	if case.bench.mode != "" or case.pause_menu.visible:
		return fail("Esc devia fechar só o quadro")
	# No campo: largar, ver no chão e pegar.
	inv.request(&"put", {"item": "uv", "x": 0, "y": 0, "r": 0})
	case._select_kit(7)
	case._send_action(case.ACT_ATTACK)
	await wait(6)
	inv.request(&"drop", {"item": "uv"})
	await wait(6)
	if inv.ultraviolet.beam.is_empty() or case.kit != 0:
		return fail("ultravioleta largada devia seguir acesa")
	_stand(case.local_hunter.position, inv.dropped.uv)
	await wait(6)
	if case.target().get("id", "") != "uv":
		return fail("item no chão fora da mira: %s" % case.target())
	case._interact()
	await wait(6)
	if not inv.bags[1].has("uv"):
		return fail("pegar do chão")
	print("INPUT PASS")
	quit()


func _stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.position = at
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.4, 1.4)
	hunter.force_update_transform()
