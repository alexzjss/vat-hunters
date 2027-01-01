## Folha das poses do Hospital São Lázaro, de frente, sem o mundo:
##   godot4 --path game --rendering-method gl_compatibility --script res://tools/hospital_poses.gd -- ARQUIVO.jpg
extends SceneTree

const Map := preload("res://scripts/cases/hospital/ward_map.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#6f7678")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.7
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	stage.add_child(sun)
	var map := Map.new()
	var row := [["c2_lauro", 1.76, "couto"], ["c2_lauro", 1.76, "couto_moved"], ["c1_teresa", 1.3, "lia"], ["c1_teresa", 1.3, "lia_count"]]
	for i in range(row.size()):
		var figure: Node3D = map._figure(row[i][0], row[i][1], row[i][2])
		stage.add_child(figure)
		figure.position.x = 1.2 - i * 0.85
		figure.get_meta(&"rig").animate(0.1, 0.0)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(-0.1, 1.15, -3.0)
	camera.look_at(Vector3(-0.1, 1.0, 0))
	camera.fov = 55
	for i in range(6):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	map.free()
	quit()
