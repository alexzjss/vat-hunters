## Os moradores de São Brás em fila, para conferir rosto, roupa, mãos e postura:
##   ... --script res://tools/moradores_capture.gd -- PASTA
extends SceneTree

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/fazenda/villager_rig.gd")
const WHO := ["cida", "olivia", "teresa", "caio", "norberto", "simao"]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#3a3f42")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab4bd")
	env.ambient_light_energy = 0.6
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 215, 0)
	sun.light_color = Color("#ffe0b8")
	sun.light_energy = 1.0
	stage.add_child(sun)
	for i in range(WHO.size()):
		var figure := Node3D.new()
		var model := HeroModel.load_model("townsfolk/c1_" + WHO[i])
		HeroModel.fit(model, PI, Vector3.AXIS_Y, 1.72, Vector3.ZERO)
		figure.add_child(model)
		stage.add_child(figure)
		figure.position.x = (i - 2.5) * 0.95
		var rig := Rig.new()
		rig.bind(model, figure, i)
		rig.who = WHO[i]
		for k in range(30):
			rig.animate(0.1, 0.0)
	var camera := Camera3D.new()
	camera.fov = 40.0
	stage.add_child(camera)
	var folder: String = OS.get_cmdline_user_args()[0]
	for shot: Array in [["corpos", Vector3(0, 1.0, -6.2), Vector3(0, 0.9, 0), 40.0], ["rostos_a", Vector3(-1.42, 1.55, -2.6), Vector3(-1.42, 1.5, 0), 38.0],
			["rostos_b", Vector3(1.42, 1.55, -2.6), Vector3(1.42, 1.5, 0), 38.0], ["maos", Vector3(1.0, 1.1, -1.7), Vector3(0.95, 0.95, 0), 52.0]]:
		camera.look_at_from_position(shot[1], shot[2])
		camera.fov = shot[3]
		for i in range(6):
			await process_frame
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, shot[0]], 0.92)
	print("CAPTURAS OK")
	quit()
