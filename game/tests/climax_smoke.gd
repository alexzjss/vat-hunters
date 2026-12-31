extends SceneTree
## Clímax sozinho: segurar para cavar, salgar e acender; círculo de sal; cerco ao fogo.

var pilot: Node


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _until(done: Callable, limit := 900) -> bool:
	for i in range(limit):
		if done.call():
			return true
		await physics_frame
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _aim(at: Vector3) -> Vector3:
	return pilot.local_hunter.head.global_position.direction_to(at)


func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	game.campaign_mode = false
	root.add_child(game)
	await _frames(5)
	game._start_case_instance(PackedInt32Array([1]), "case_01_peao_sem_nome", 4, 1)
	pilot = game.pilot
	await _frames(5)
	pilot._end_intro()
	pilot.moments_enabled = false
	pilot.solved = [true, true, true]
	pilot.loadout[1] = [2, 4, 5]
	pilot.supplies[1] = [6, 3, 1, 6]
	var id := 1
	var grave: Vector3 = pilot.targets[pilot._ritual_target()]
	var stand := Vector3(grave.x, 0, grave.z + 1.6)
	stand.y = pilot.Farm.terrain_height(stand.x, stand.z) + 0.04
	pilot.local_hunter.position = stand
	await _frames(5)

	# Segurar: soltar antes da hora não avança; um golpe derruba o passo.
	pilot._handle_action(id, 0, 4, _aim(grave))
	await _frames(30)
	pilot._handle_action(id, 3, 4, _aim(grave))
	await _frames(300)
	if pilot.grave_stage != 0:
		return _fail("Soltar o botão devia cancelar a escavação.")
	pilot._handle_action(id, 0, 4, _aim(grave))
	await _frames(30)
	pilot._wound(id)
	await _frames(300)
	if pilot.grave_stage != 0:
		return _fail("Um golpe devia interromper a escavação.")
	pilot.health[id] = 100
	var wrong: int = pilot.FIRST_GRAVE_TARGET + (pilot.vale.layout.correct + 1) % 6
	var other: Vector3 = pilot.targets[wrong]
	pilot.local_hunter.position = pilot.Farm.grounded(Vector3(other.x, 0.04, other.z + 1.6))
	await _frames(5)
	pilot._handle_action(id, 0, 4, _aim(other))
	if pilot.supplies[id][1] != 3:
		return _fail("A cova errada não pode castigar no primeiro toque.")
	if not await _until(func() -> bool: return pilot.supplies[id][1] == 2):
		return _fail("Cavar a cova errada devia gastar o sal.")
	pilot.health[id] = 100
	pilot.supplies[id][1] = 3
	pilot.ghost_ai.vanish()
	pilot._sync_apparition()
	pilot.local_hunter.position = stand
	await _frames(5)
	for slot: int in [4, 4, 5]:
		pilot._handle_action(id, 0, slot, _aim(grave))
		var before: int = pilot.grave_stage
		if not await _until(func() -> bool: return pilot.grave_stage == before + 1):
			return _fail("O passo %d do ritual não concluiu segurando." % before)
	if pilot.outcome != 0 or pilot.burn_left < 40.0:
		return _fail("Acender não devia vencer na hora.")
	print("RITE PASS: held steps, cancel and interrupt")

	# Sem defesa ele chega ao fogo e apaga.
	pilot.health[id] = 100
	pilot.local_hunter.position = pilot.Farm.grounded(Vector3(grave.x + 30.0, 0.04, grave.z + 20.0))
	if not await _until(func() -> bool: return pilot.grave_stage == 2, 1500):
		return _fail("A aparição não alcançou o fogo.")
	if pilot.supplies[id][2] != 1:
		return _fail("A gasolina devia voltar para reacender.")
	print("SIEGE PASS: the apparition put the fire out")

	# O círculo na cova segura a aparição; o sal da arma a dispersa.
	pilot.local_hunter.position = stand
	await _frames(5)
	pilot._handle_action(id, 0, 5, _aim(grave))
	if not await _until(func() -> bool: return pilot.grave_stage == 3):
		return _fail("Não foi possível reacender.")
	pilot.local_hunter.position = pilot.Farm.grounded(Vector3(grave.x, 0.04, grave.z))
	await _frames(2)
	pilot._handle_action(id, 6, 4, _aim(grave + Vector3.FORWARD))
	if pilot.circle_left <= 0.0 or pilot.supplies[id][1] != 1:
		return _fail("O círculo de sal não foi riscado.")
	var health: int = pilot.health[id]
	await _frames(int((pilot.circle_left - 0.5) * Engine.physics_ticks_per_second))
	var gap: float = Vector2(pilot.ghost.position.x - pilot.circle_at.x, pilot.ghost.position.z - pilot.circle_at.z).length()
	if pilot.grave_stage != 3 or pilot.health[id] != health or not pilot.ghost.visible or gap < pilot.CIRCLE_RADIUS - 0.01:
		return _fail("O círculo não segurou a aparição: etapa %d, distância %.2f." % [pilot.grave_stage, gap])
	print("CIRCLE PASS: held the apparition at the edge")
	var at: Vector3 = pilot.ghost.global_position
	pilot.local_hunter.position = pilot.Farm.grounded(Vector3(at.x, 0.04, at.z + 3.0))
	await physics_frame
	pilot.cooldown[id] = 0.0
	pilot._handle_action(id, 1, 2, _aim(pilot.ghost.global_position))
	if pilot.ghost.visible:
		return _fail("O sal da arma não dispersou a aparição no cerco.")
	print("SHOT PASS: shotgun dismissed the apparition")

	pilot.burn_left = 1.0
	if not await _until(func() -> bool: return pilot.outcome == 1):
		return _fail("O fogo queimou até o fim e o caso não fechou.")
	print("CLIMAX PASS: bones burned")
	quit(0)
