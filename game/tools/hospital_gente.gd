## A gente do Hospital São Lázaro, em corpo inteiro e de perto.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/hospital_gente.gd -- saida.jpg
extends SceneTree

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/hospital/ward_rig.gd")
const CAST := {"dalva": 1.62, "prates": 1.74, "ivone": 1.68, "rubens": 1.76, "amadeu": 1.72, "neide": 1.6, "lia": 1.3, "tino": 1.08, "couto": 1.76, "osorio": 1.7}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(2000, 1080)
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
	sun.light_energy = 1.5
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
			var big := 1.0 if near == 0 else 2.7
			holder.scale = Vector3.ONE * big
			holder.position = Vector3(-4.6 + i * 1.03, 1.0 if near == 0 else -2.35 - (CAST[who] - 0.95) * big, -6.0 * near)
			holder.rotation.y = PI + 0.35 * (near * 2 - 1)
			var model := HeroModel.load_model("townsfolk/c3_" + who)
			if HeroModel.fit(model, PI, Vector3.AXIS_Y, CAST[who], Vector3.ZERO):
				holder.add_child(model)
				var rig := Rig.new()
				rig.who = {"osorio": "couto"}.get(who, who)
				if rig.bind(model, holder, i):
					for f in range(3):
						rig.animate(0.5, 0.0)
		i += 1
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
