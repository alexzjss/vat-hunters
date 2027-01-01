extends SceneTree

## Estados do caçador pedidos pelas outras bases: sentado, escondido, na
## lembrança, com peso e lanterna falhando.

const Hunter := preload("res://scripts/hunter.gd")

var hunter: Hunter
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("HUNTER STATES FAIL: ", what)
		failures += 1


func walked(frames := 40) -> float:
	var from := hunter.position
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in range(frames):
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await physics_frame
	return Vector2(hunter.position.x - from.x, hunter.position.z - from.z).length()


func _run() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	hunter = Hunter.new()
	hunter.is_local = true
	root.add_child(hunter)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for i in range(10):
		await physics_frame
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		print("HUNTER STATES: sem captura do mouse aqui; andar não testado")
	else:
		var free := await walked()
		hunter.burden = true
		var loaded := await walked()
		hunter.burden = false
		check(free > 2.0 and loaded < free * 0.45, "peso devia frear (%.2f x %.2f)" % [free, loaded])
		hunter.set_captive(&"hidden")
		check(await walked() < 0.01, "escondido não anda")
		hunter.set_captive(&"memory")
		check(await walked() > 2.0, "na lembrança anda")
		hunter.set_captive(&"")
	var seat := Node3D.new()
	root.add_child(seat)
	seat.position = Vector3(5, 0.6, 5)
	hunter.set_seated(seat)
	for i in range(20):
		seat.position.x += 0.3
		seat.rotation.y += 0.05
		await physics_frame
	await physics_frame
	check(hunter.is_seated() and hunter.global_position.distance_to(seat.global_position) < 0.35, "segue o banco")
	check(absf(angle_difference(hunter.rotation.y, seat.rotation.y)) < 0.06, "gira com o banco")
	hunter.set_seated(null)
	for i in range(3):
		await physics_frame
	check(not hunter.is_seated() and not (hunter.get_child(0) as CollisionShape3D).disabled, "levantar devolve a física")
	hunter.blackout(0.3)
	var dark := false
	var warned := false
	for i in range(80):
		await process_frame
		await physics_frame
		warned = warned or (hunter.lamp_fault > 0.0 and hunter.lamp_fault < 1.0 and not dark)
		dark = dark or hunter.lamp_fault == 0.0
	check(warned and dark and hunter.lamp_fault == 1.0, "apagão avisa, apaga e volta")
	print("HUNTER STATES ", "PASS" if failures == 0 else "FAIL")
	quit(mini(failures, 1))
