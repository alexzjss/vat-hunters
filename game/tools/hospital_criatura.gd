## O Cabeça-Crua de perto, em cada pose e de vários lados:
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/hospital_criatura.gd -- saida.jpg [MODO…]
extends SceneTree

const Body := preload("res://scripts/creatures/rawhead_body.gd")
const Marks := preload("res://scripts/cases/hospital/rawhead_marks.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var names: Array = args.slice(1) if args.size() > 1 else Body.Mode.keys()
	var turns := [PI, PI + 0.8, PI - 0.8, 0.4] if args.size() > 1 else [PI + 0.5]
	var total := names.size() * turns.size()
	var wide := mini(total, 6)
	var tall := ceili(total / float(wide))
	root.size = Vector2i(wide * 320, tall * 360)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2b333c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb3c8")
	env.ambient_light_energy = 1.1
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.7
	root.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = tall * 2.1
	root.add_child(camera)
	camera.position = Vector3(0, 0, 30)
	for i in range(total):
		var body := Body.new()
		root.add_child(body)
		body.position = Vector3((i % wide - (wide - 1) * 0.5) * 1.87, (tall * 0.5 - i / wide - 0.92) * 2.1, 0)
		body.rotation.y = turns[i % turns.size()]
		Marks.wear(body)
		for f in range(40):
			body.animate(0.05, 0.0, Body.Mode[names[i / turns.size()]])
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(args[0], 0.92)
	quit()
