extends SceneTree
## Pegadas e vulto (um processo): rastro só depois da primeira prova, marca ao sumir,
## encarar dispersa o vulto e a periferia não.

var pilot: Node


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _walk_ghost(meters: float) -> void:
	for i in range(int(meters / 0.25)):
		pilot.ghost.position.x += 0.25
		pilot._leave_tracks()


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await _frames(5)
	game._start_case_instance(PackedInt32Array([1]), "case_01_peao_sem_nome", 4, 1)
	pilot = game.pilot
	await _frames(5)
	pilot._end_intro()
	pilot.set_physics_process(false)
	pilot.ghost.position = pilot.Farm.grounded(Vector3(0, 1.2, 20))
	_walk_ghost(6.0)
	if pilot.tracks.fresh_count() != 0:
		return _fail("Antes da primeira prova não pode haver pegadas.")
	pilot.targets_checked[0] = true
	_walk_ghost(6.0)
	var walked: int = pilot.tracks.fresh_count()
	if walked < 6:
		return _fail("A caminhada não deixou rastro: %d." % walked)
	pilot.ghost.position.x += 12.0
	pilot._leave_tracks()
	if pilot.tracks.fresh_count() != walked:
		return _fail("Teleporte não pode deixar pegada.")
	print("TRACKS PASS: trail only after the first proof, none on teleport")

	pilot._set_apparition.rpc(pilot.ghost.position, 0.0, true, false)
	pilot._set_apparition.rpc(pilot.ghost.position, 0.0, false, false)
	if pilot.tracks.fresh_count() != walked + 2:
		return _fail("Sumir devia deixar a marca dos dois pés.")
	print("MARK PASS: vanishing leaves a standing mark")

	var hunter = pilot.local_hunter
	hunter.position = pilot.Farm.grounded(Vector3(0, 0.05, 30))
	hunter.rotation.y = 0.0
	hunter.head.rotation.x = 0.0
	await _frames(2)
	var eye: Vector3 = hunter.head.global_position
	pilot.ghost.visible = true
	pilot.ghost.global_position = eye + Vector3(0, 0, -8)
	if not pilot._sees_ghost(hunter):
		return _fail("De frente devia contar como encarar.")
	pilot.ghost.global_position = eye + Vector3(8.0 * sin(deg_to_rad(30.0)), 0, -8.0 * cos(deg_to_rad(30.0)))
	if pilot._sees_ghost(hunter):
		return _fail("A 30 graus o vulto está na periferia, não encarado.")
	print("STARE PASS: centre of view dismisses, periphery does not")

	for i in range(200):
		pilot.tracks.stamp(Vector3(i * 0.1, 0, 0), 0.0, 1, 0.0)
	if pilot.tracks.fresh_count() != pilot.tracks.LIMIT:
		return _fail("O limite de pegadas não foi respeitado.")
	pilot.tracks._process(pilot.tracks.LIFE + 1.0)
	if pilot.tracks.fresh_count() != 0:
		return _fail("As pegadas deviam sumir com o tempo.")
	print("FADE PASS: pooled and expiring")
	quit(0)
