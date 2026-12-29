## Anda pelo mapa do Caso 5 com um corpo do tamanho do caçador: portas, escada,
## ponte, quarto murado, rio intransponível e personagens provisórios.
extends SceneTree

const RemansoMap := preload("res://scripts/cases/remanso_map.gd")

var map: RemansoMap
var body: CharacterBody3D
var failures := 0


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		printerr("REMANSO FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	map = RemansoMap.new()
	root.add_child(map)
	body = CharacterBody3D.new()
	body.collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.75
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.88
	body.add_child(collider)
	root.add_child(body)
	for i in range(3):
		await physics_frame

	# Do carro ao casarão e pela escada até o andar de cima.
	await _route("frente do casarão", [Vector3(-2, 0, 23), Vector3(-6, 0, 15), Vector3(-17, 0, 15), Vector3(-20, 0, 15)])
	await _route("sala e cozinha", [Vector3(-21.5, 0, 15), Vector3(-21.5, 0, 11), Vector3(-24, 0, 10.5), Vector3(-26.5, 0, 10.5), Vector3(-24, 0, 10.5), Vector3(-21.5, 0, 11), Vector3(-21.5, 0, 15)])
	await _route("escada", [Vector3(-21.5, 0, 18), Vector3(-18.7, 0, 18.2), Vector3(-18.7, 0, 21), Vector3(-24.3, 3.3, 21), Vector3(-24.3, 3.3, 18), Vector3(-24.3, 3.3, 15)])
	_expect(body.position.y > 3.1, "subiu ao andar de cima (y=%.2f)" % body.position.y)
	await _route("banheiro", [Vector3(-28.5, 3.3, 15), Vector3(-28.5, 3.3, 10)])
	await _route("quarto do casal", [Vector3(-28.5, 3.3, 15), Vector3(-21.5, 3.3, 15), Vector3(-21.5, 3.3, 10)])
	await _route("descida", [Vector3(-21.5, 3.3, 15), Vector3(-24.3, 3.3, 15), Vector3(-24.3, 3.3, 21), Vector3(-18.7, 0, 21), Vector3(-18.7, 0, 18.2), Vector3(-21.5, 0, 18), Vector3(-21.5, 0, 15)])
	_expect(body.position.y < 0.2, "desceu ao térreo")

	# O quarto de costura só abre quando a parede cai.
	body.position = Vector3(-28.5, 0.05, 15.5)
	_expect(not await _walk(Vector3(-28.5, 0, 20)), "a parede fecha o quarto de costura")
	map.open_sewing_room(true)
	await physics_frame
	await _route("quarto de costura", [Vector3(-28.5, 0, 15.5), Vector3(-28.5, 0, 20)])

	# Casarão -> ponte -> cidade -> portas.
	body.position = Vector3(0, 0.05, 15)
	await _route("ponte", [Vector3(0, 0, -38), Vector3(0, 0, -52), Vector3(0, 0, -60)])
	for key: String in RemansoMap.LOTS:
		if key.begins_with("fechada"):
			continue
		var rect := map.lot_rect(key)
		var west := rect.get_center().x < 0.0
		var front := rect.end.x if west else rect.position.x
		var out := 1.0 if west else -1.0
		var z := rect.get_center().y
		body.position = Vector3(front + out * 1.0, 0.05, z)
		await _route("porta " + key, [Vector3(front - out * 1.0, 0, z)])
	body.position = Vector3(-7, 0.05, -124.5)
	await _route("capela", [Vector3(-12, 0, -124.5), Vector3(-20, 0, -124.5)])
	body.position = Vector3(-25.8, 0.05, -124.0)
	await _route("cemitério", [Vector3(-28.5, 0, -124.0)])

	body.position = Vector3(12, 0.05, -35)
	_expect(not await _walk(Vector3(12, 0, -55)), "o rio não deixa atravessar fora da ponte")

	map.set_car(RemansoMap.CAR_RETURNS[0], 0.0, false)
	_expect(not map.car.visible, "o carro some")
	map.set_car(RemansoMap.CAR_RETURNS[0], 0.0, true)
	_expect(map.car.visible and map.car.position == RemansoMap.CAR_RETURNS[0], "o carro reaparece")
	_expect(map.npcs.size() == 5, "cinco moradores provisórios")

	if failures == 0:
		print("REMANSO OK")
	quit(0 if failures == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("REMANSO FAIL: " + what)


func _route(label: String, points: Array) -> void:
	for point: Vector3 in points:
		if not await _walk(point):
			_expect(false, "%s: parou em %s indo para %s" % [label, body.position, point])
			body.position = point + Vector3.UP * 0.05
			return


## Anda em linha reta até o ponto (x, z), com gravidade. Falso se travar.
func _walk(to: Vector3) -> bool:
	var stuck := 0
	for i in range(900):
		var flat := Vector3(to.x - body.position.x, 0, to.z - body.position.z)
		if flat.length() < 0.2:
			return true
		var before := body.position
		var direction := flat.normalized() * minf(4.1, flat.length() * 60.0)
		body.velocity.x = direction.x
		body.velocity.z = direction.z
		if not body.is_on_floor():
			body.velocity.y -= 17.0 / 60.0
		body.move_and_slide()
		await physics_frame
		stuck = stuck + 1 if body.position.distance_to(before) < 0.005 else 0
		if stuck > 30:
			return false
	return false
