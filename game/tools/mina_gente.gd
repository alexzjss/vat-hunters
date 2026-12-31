## A gente da Mina do Corvo, em corpo inteiro e de perto.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/mina_gente.gd -- saida.jpg
extends SceneTree

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/mina/miner_rig.gd")
const CAST := {"davi": 1.78, "baltazar": 1.76, "zulmira": 1.58, "inacio": 1.74, "beto": 1.68, "nora": 1.62, "lauro": 1.76}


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
	for who: String in CAST:
		for near in range(2):
			var holder := Node3D.new()
			root.add_child(holder)
			var big := 1.0 if near == 0 else 2.9
			holder.scale = Vector3.ONE * big
			holder.position = Vector3(-4.0 + i * 1.34, 0.75 if near == 0 else -2.75 - (CAST[who] - 0.95) * big, -6.0 * near)
			holder.rotation.y = PI + 0.35 * (near * 2 - 1)
			var model := HeroModel.load_model("townsfolk/c2_" + who)
			if HeroModel.fit(model, PI, Vector3.AXIS_Y, CAST[who], Vector3.ZERO):
				holder.add_child(model)
				var rig := Rig.new()
				rig.who = who
				if rig.bind(model, holder, i):
					rig.animate(0.5, 0.0)
		i += 1
	# A fileira de baixo é só rosto: uma faixa esconde o corpo ampliado.
	var strip := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(20, 0.0, 0.1)
	strip.mesh = mesh
	root.add_child(strip)
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
