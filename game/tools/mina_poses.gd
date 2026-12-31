## Uma folha de poses do Wendigo: cada clipe em três instantes, de três quartos.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/mina_poses.gd -- saida.jpg
extends SceneTree

const HeroModel := preload("res://scripts/hero_model.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
const CLIPS := {"idle_guard": [0, 3, 4], "walk": [0.3, 0.9, 1.5], "run": [0.1, 0.3, 0.5], "creep": [0.5, 1.3, 2.1], "perch": [0, 3, 6.5], "leap": [0.3, 0.75, 1.3],
	"drop": [0.2, 0.6, 1.4], "sniff": [0.8, 1.6, 3.0], "tall": [0.2, 2.0, 5.0], "drag": [0.2, 0.5, 0.9], "hands": [0.4, 2.0, 4.0], "cower": [0.1, 0.5, 2.0],
	"call": [0.5, 1.1, 2.2], "grab": [0.5, 1.2, 2.2], "strike_arm": [0.8, 1.3, 1.8], "banish_dissolve": [1.0, 2.6, 4.8]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1800, 1000)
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
	camera.size = 12.6
	root.add_child(camera)
	camera.position = Vector3(0, 1.0, 30)
	var i := 0
	for clip: String in CLIPS:
		for k in range(3):
			var holder := Node3D.new()
			root.add_child(holder)
			var column := i % 16
			holder.position = Vector3(-10.3 + column * 1.37, 4.0 - (i / 16) * 3.1, 0)
			holder.rotation.y = PI + 0.9
			var model := HeroModel.load_model("creatures/wendigo")
			HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 2.3, Vector3.ZERO)
			holder.add_child(model)
			var clips := Animator.new()
			if clips.bind(model, "wendigo", []):
				clips.play(clip, 0.0)
				clips.player.seek(CLIPS[clip][k], true)
				clips.player.pause()
			if k == 0:
				var label := Label3D.new()
				label.text = clip
				label.font_size = 40
				label.position = holder.position + Vector3(0.3, -0.3, 0.6)
				root.add_child(label)
			i += 1
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
