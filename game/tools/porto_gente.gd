## A gente de Porto Amaro, em corpo inteiro e de perto.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/porto_gente.gd -- saida.jpg [nome…]
## Com nomes, só os pedidos, à distância da conversa, de frente, de lado e de costas.
extends SceneTree

const Folk := preload("res://scripts/cases/porto/port_folk.gd")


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
	camera.size = 6.3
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


func _tall(who: String) -> float:
	return Folk.FACES[who][1]


func _person(who: String, holder: Node3D, _n: int) -> void:
	var figure := Folk.figure(who)
	holder.add_child(figure)
	if figure.has_meta(&"rig"):
		for f in range(3):
			figure.get_meta(&"rig").animate(0.5, 0.0)


func _closer(names: Array) -> void:
	var total := names.size() * 3
	for k in range(total):
		var who: String = names[k / 3]
		var holder := Node3D.new()
		root.add_child(holder)
		var big: float = 3.9 * 1.62 / lerpf(_tall(who), 1.62, 0.35)
		holder.scale = Vector3.ONE * big
		var step := 10.0 / total
		holder.position = Vector3(-5.0 + step * (k + 0.5), 1.0 + 2.55 - _tall(who) * big, -3.0 * (k % 3))
		holder.rotation.y = PI + [0.0, 0.75, PI][k % 3]
		_person(who, holder, k)


func _line_up() -> void:
	var i := 0
	for who: String in Folk.FACES:
		for near in range(2):
			var holder := Node3D.new()
			root.add_child(holder)
			var big := 1.0 if near == 0 else 2.0
			holder.scale = Vector3.ONE * big
			holder.position = Vector3(-4.85 + i * 0.746, 1.0 if near == 0 else -1.9 - (_tall(who) - 0.95) * big, -6.0 * near)
			holder.rotation.y = PI + 0.35 * (near * 2 - 1)
			_person(who, holder, i)
		i += 1
