## A gente do Hospital São Lázaro, em corpo inteiro e de perto.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/hospital_gente.gd -- saida.jpg [nome…]
## Com nomes, só os pedidos, à distância da conversa, de frente, de lado e de costas.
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
	var asked := OS.get_cmdline_user_args().slice(1)
	if asked.is_empty():
		_line_up()
	else:
		_closer(asked)
	for f in range(4):
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()


func _person(who: String, holder: Node3D, n: int) -> void:
	var model := HeroModel.load_model("townsfolk/c3_" + who)
	if HeroModel.fit(model, PI, Vector3.AXIS_Y, CAST[who], Vector3.ZERO):
		holder.add_child(model)
		var rig := Rig.new()
		rig.who = {"osorio": "couto"}.get(who, who)
		if rig.bind(model, holder, n):
			for f in range(3):
				rig.animate(0.5, 0.0)


func _closer(names: Array) -> void:
	var total := names.size() * 3
	for k in range(total):
		var who: String = names[k / 3]
		var holder := Node3D.new()
		root.add_child(holder)
		var big: float = 3.9 * 1.62 / lerpf(CAST[who], 1.62, 0.35)
		holder.scale = Vector3.ONE * big
		var step := 10.0 / total
		holder.position = Vector3(-5.0 + step * (k + 0.5), 1.0 + 2.55 - CAST[who] * big, -3.0 * (k % 3))
		holder.rotation.y = PI + [0.0, 0.75, PI][k % 3]
		_person(who, holder, k)


func _line_up() -> void:
	var i := 0
	for who: String in CAST:
		for near in range(2):
			var holder := Node3D.new()
			root.add_child(holder)
			var big := 1.0 if near == 0 else 2.7
			holder.scale = Vector3.ONE * big
			holder.position = Vector3(-4.6 + i * 1.03, 1.0 if near == 0 else -2.35 - (CAST[who] - 0.95) * big, -6.0 * near)
			holder.rotation.y = PI + 0.35 * (near * 2 - 1)
			_person(who, holder, i)
		i += 1
