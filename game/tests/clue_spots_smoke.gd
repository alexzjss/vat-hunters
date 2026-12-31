extends SceneTree

## Em várias sementes, cada prova precisa ter um lugar de onde se mira nela.

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Progress := preload("res://scripts/progress.gd")
const SEEDS := [0, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144]

var game: Main


func _initialize() -> void:
	Audio.settings_path = "user://audio_spots_%d.cfg" % OS.get_process_id()
	Progress.path = "user://progress_spots_%d.cfg" % OS.get_process_id()
	create_timer(280.0).timeout.connect(func() -> void: _fail("Tempo excedido."))
	_run.call_deferred()


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.cinematics = false
	var seen := {}
	var broken := PackedStringArray()
	for seed_value: int in SEEDS:
		game.fixed_seed = seed_value
		game._start_solo()
		var case = game.pilot
		case._end_intro()
		case.moments_enabled = false
		for i in range(4):
			await physics_frame
		for slot in range(case.targets.size()):
			var document: int = case._target_document(slot)
			if document < 0:
				continue
			var index := slot
			var target: Vector3 = case.targets[slot]
			seen["%d:%s" % [index, target.snappedf(0.1)]] = true
			if not await _reachable(case, index, target):
				broken.append("%s em %s (semente %d)" % [case._document(document).name, target.snappedf(0.01), seed_value])
		game._leave_case()
		await process_frame
		await process_frame
	if not broken.is_empty():
		_fail("Provas sem acesso:\n" + "\n".join(broken))
		return
	print("CLUE SPOTS PASS: %d lugares em %d sementes" % [seen.size(), SEEDS.size()])
	quit()


## Procura um ponto em volta onde o caçador caiba em pé e a mira pegue a prova.
func _reachable(case: Node, index: int, target: Vector3) -> bool:
	var hunter: CharacterBody3D = case.local_hunter
	for radius: float in [1.0, 1.4, 1.9, 2.4]:
		for step in range(16):
			var angle := step * TAU / 16.0
			var at := Vector3(target.x + sin(angle) * radius, target.y, target.z + cos(angle) * radius)
			var space := hunter.get_world_3d().direct_space_state
			var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 3.0, 1)
			var floor_hit := space.intersect_ray(down)
			if floor_hit.is_empty():
				continue
			var feet: Vector3 = floor_hit.position + Vector3.UP * 0.05
			if absf(target.y - feet.y) > 2.0:
				continue
			var body := PhysicsShapeQueryParameters3D.new()
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.3
			capsule.height = 1.5
			body.shape = capsule
			body.collision_mask = 1
			body.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * 0.9)
			if not space.intersect_shape(body, 1).is_empty():
				continue
			hunter.global_position = feet
			var origin: Vector3 = hunter.head.global_position
			if case._target_at(origin, origin.direction_to(target)) == index:
				return true
	return false


func _fail(message: String) -> void:
	push_error(message)
	printerr("FAIL: ", message)
	quit(1)
