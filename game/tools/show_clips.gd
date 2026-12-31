extends SceneTree
## Grava os clipes de uma criatura em quadros PNG, de frente e de lado.
## Uso: xvfb-run -a godot --path game --rendering-method gl_compatibility \
##   --script res://tools/show_clips.gd -- <pasta de saída> <passo> [clipe...]

const HeroModel := preload("res://scripts/hero_model.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
const TRAVEL := {"walk": 0.566, "run": 3.176, "bluff": 2.6}
const SIZE := Vector2i(1280, 720)

var clips := Animator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := Node3D.new()
	root.add_child(stage)
	root.size = SIZE
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1b2128")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fa3b8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	stage.add_child(world)
	for light: Array in [[Vector3(-35, 35, 0), Color("#c9d8ea"), 1.5], [Vector3(-20, -130, 0), Color("#e0a35c"), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		sun.shadow_enabled = light == null or light[2] > 1.0
		stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(40, 40)
	var ground := StandardMaterial3D.new()
	var grid := Image.create(64, 64, false, Image.FORMAT_RGB8)
	grid.fill(Color("#3a3d3e"))
	for i in range(64):
		grid.set_pixel(i, 0, Color("#565b5e"))
		grid.set_pixel(0, i, Color("#565b5e"))
	ground.albedo_texture = ImageTexture.create_from_image(grid)
	ground.uv1_scale = Vector3(80, 80, 1)
	floor_mesh.material_override = ground
	stage.add_child(floor_mesh)
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	(wall.mesh as BoxMesh).size = Vector3(1.4, 2.3, 0.1)
	stage.add_child(wall)
	var body := Node3D.new()
	stage.add_child(body)
	var model := HeroModel.load_model("characters/vengeful_ghost")
	HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.ZERO)
	body.add_child(model)
	clips.bind(model, "ghost", [&"idle_guard", &"walk", &"run"])
	clips.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var camera := Camera3D.new()
	camera.fov = 32
	stage.add_child(camera)
	var step := float(args[1])
	clips.play(&"idle_guard", 0.0)
	clips.player.seek(0.1, true)
	await process_frame
	for clip in args.slice(2):
		clips.play(StringName(clip), 0.0, 1.0, true)
		wall.visible = clip == "peek_corner"
		wall.position = Vector3(-0.40, 1.15, -0.37)
		var seconds := clips.length(StringName(clip)) * (2.0 if clip == "walk" else (4.0 if clip == "run" else 1.0))
		var at := 0.0
		var index := 0
		while at < seconds:
			clips.player.seek(fmod(at, clips.length(StringName(clip))), true)
			var gone := 0.0
			if clip == "walk":
				gone = at * TRAVEL.walk
			elif clip == "run":
				gone = at * TRAVEL.run
			elif clip == "bluff":
				gone = TRAVEL.bluff * smoothstep(0.32, 1.45, at) - 1.6
			body.position = Vector3(0, 0, -gone)
			var middle := Vector3(0, 0.96, 0 if clip == "bluff" else -gone)
			for view: Array in [["f", Vector3(1.6, 0.35, -4.6)], ["s", Vector3(-4.9, 0.2, -0.3)]]:
				# De costas para a câmera, que é de onde se vê a cabeça girar.
				var from: Vector3 = view[1] * (Vector3(-0.6, 1, -1) if clip == "stare_back" and view[0] == "f" else Vector3.ONE)
				camera.position = middle + from
				camera.look_at(middle)
				await process_frame
				RenderingServer.force_draw()
				root.get_texture().get_image().save_png("%s/%s_%s_%04d.png" % [args[0], clip, view[0], index])
			index += 1
			at += step
		print(clip, " ", index)
	quit()
