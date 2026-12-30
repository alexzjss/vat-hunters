extends SceneTree
## Fotografa modelos de perto. Uso: xvfb-run ... --script res://tools/show_model.gd -- <saida.png> <modelo> \
##   [cx cy cz distância giro]...  (alvo em fração da altura; giro em graus, 0 = frente)

const HeroModel := preload("res://scripts/hero_model.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(640, 640)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#2a3138")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 40, 0)
	root.add_child(sun)
	var model := HeroModel.load_model(args[1])
	root.add_child(model)
	var camera := Camera3D.new()
	camera.fov = 30
	camera.near = 0.01
	root.add_child(camera)
	var sheet := Image.create(640 * ((args.size() - 2) / 5), 640, false, Image.FORMAT_RGB8)
	for i in range((args.size() - 2) / 5):
		var n := func(k: int) -> float: return float(args[2 + i * 5 + k])
		var at := Vector3(n.call(0), n.call(1), n.call(2))
		camera.position = at + Vector3(n.call(3), 0, 0).rotated(Vector3.UP, deg_to_rad(n.call(4)))
		camera.look_at(at)
		await process_frame
		RenderingServer.force_draw()
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(0, 0, 640, 640), Vector2i(640 * i, 0))
	sheet.save_png(args[0])
	quit()
