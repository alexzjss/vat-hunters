## De perto, as marcas de Tomás e o casaco de Davi, em quatro ângulos e algumas poses.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/mina_rags.gd -- saida.jpg
extends SceneTree

const HeroModel := preload("res://scripts/hero_model.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
const Rags := preload("res://scripts/cases/mina/wendigo_rags.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1800, 1080)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2b333c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb3c8")
	env.ambient_light_energy = 0.9
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.6
	root.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.6
	root.add_child(camera)
	camera.position = Vector3(0, 1.0, 30)
	var i := 0
	for asset: String in ["wendigo_tomas", "wendigo_davi"]:
		for pose: Array in [["tall", 5.0, 0.0], ["tall", 5.0, 0.9], ["tall", 5.0, 2.6], ["idle_guard", 0.0, 0.6], ["run", 0.3, 1.2], ["drag", 0.5, 0.3], ["perch", 3.0, 0.5]]:
			var holder := Node3D.new()
			root.add_child(holder)
			holder.position = Vector3(-4.1 + (i % 7) * 1.36, 1.15 - (i / 7) * 2.65, 0)
			holder.rotation.y = PI + pose[2]
			var model := HeroModel.load_model("creatures/wendigo")
			HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 2.3, Vector3.ZERO)
			holder.add_child(model)
			var clips := Animator.new()
			if clips.bind(model, "wendigo", []):
				clips.play(pose[0], 0.0)
				clips.player.seek(pose[1], true)
				clips.player.pause()
				Rags.wear(clips.skeleton, "creatures/" + asset)
			i += 1
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
