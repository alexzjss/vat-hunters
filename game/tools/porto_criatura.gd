## O Metamorfo sem rosto de perto, em cada pose:
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/porto_criatura.gd -- saida.jpg
extends SceneTree

const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const Marks := preload("res://scripts/cases/porto/port_marks.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1500, 900)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1c232b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb3c8")
	env.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 35, 0)
	sun.light_energy = 1.5
	sun.light_color = Color("#ffe6c4")
	root.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.1
	root.add_child(camera)
	var looks := [[Body.Pose.WATCH, PI], [Body.Pose.WATCH, PI + 1.2], [Body.Pose.STALK, PI + 0.5], [Body.Pose.GRAB, PI - 0.4], [Body.Pose.UNMASK, PI]]
	for i in range(looks.size()):
		var body := Body.new()
		root.add_child(body)
		body.position = Vector3((i - 2) * 0.72 if i != 0 else -1.44, -0.95, 0)
		body.rotation.y = looks[i][1]
		Marks.wear(body)
		body.pose = looks[i][0]
		for f in range(40):
			body.animate(0.05, 0.0)
	camera.position = Vector3(0, 0, 20)
	for f in range(4):
		await process_frame
	var full := root.get_texture().get_image()
	camera.size = 0.8
	camera.position = Vector3(-1.15, 0.5, 20)
	for f in range(4):
		await process_frame
	var close := root.get_texture().get_image()
	var out := Image.create_empty(1500, 1800, false, full.get_format())
	out.blit_rect(full, Rect2i(0, 0, 1500, 900), Vector2i.ZERO)
	out.blit_rect(close, Rect2i(0, 0, 1500, 900), Vector2i(0, 900))
	out.save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
