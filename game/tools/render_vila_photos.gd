## Renderiza os cinco retratos da Festa da Colheita (Caso 7) com os bonecos e o
## milho do próprio jogo. No ano N há N vultos de saco no rosto ao fundo.
## Uso (precisa de vídeo): godot4 --path game --script res://tools/render_vila_photos.gd
extends SceneTree

const Figures := preload("res://scripts/creatures/vila_figures.gd")
const VilaMap := preload("res://scripts/cases/vila_map.gd")

const SIZE := Vector2i(852, 600)
## Onde cada vulto aparece no fundo, na ordem das colheitas.
const HIDDEN_SPOTS: Array[Vector3] = [
	Vector3(4.6, 0, -8.6), Vector3(-5.3, 0, -10.2), Vector3(1.4, 0, -11.4), Vector3(-2.2, 0, -8.0), Vector3(7.4, 0, -10.8),
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for year in range(1, 6):
		await _shoot(year)
	quit(0)


func _shoot(year: int) -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("#d9d2c2")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#d8d0c0")
	air.ambient_light_energy = 0.75
	world.environment = air
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 24, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	view.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color("#93846a")
	dirt.roughness = 0.95
	ground.material_override = dirt
	view.add_child(ground)
	# Milharal atrás do povo.
	var shader := Shader.new()
	shader.code = VilaMap.CORN_SHADER
	var leaves := ShaderMaterial.new()
	leaves.shader = shader
	leaves.set_shader_parameter(&"veins", VilaMap.vein_texture())
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + year
	var corn := VilaMap.corn_mesh(91)
	var x := -14.0
	while x < 14.0:
		var z := -5.0
		while z > -14.0:
			var stalk := MeshInstance3D.new()
			stalk.mesh = corn
			stalk.material_override = leaves
			stalk.position = Vector3(x + rng.randf_range(-0.2, 0.2), 0, z + rng.randf_range(-0.2, 0.2))
			stalk.rotation.y = rng.randf() * TAU
			stalk.scale = Vector3.ONE * rng.randf_range(0.75, 0.92)
			view.add_child(stalk)
			z -= 0.9
		x += 0.8
	var cast := ["zulmira", "anibal", "nair", "anibal", "zulmira", "nair", "zulmira"]
	for i in range(cast.size()):
		var person := Figures.build(cast[i])
		person.position = Vector3((i - 3) * 0.95 + rng.randf_range(-0.2, 0.2), 0, -1.2 - 0.9 * ((i + year) % 2))
		person.rotation.y = PI + rng.randf_range(-0.3, 0.3)
		person.scale = Vector3.ONE * rng.randf_range(0.88, 1.02)
		view.add_child(person)
	var names := ["espantalho_0", "espantalho_1", "espantalho_2", "espantalho_3", "davi"]
	for i in range(year):
		var hidden := Figures.build(names[i])
		hidden.position = HIDDEN_SPOTS[i] + Vector3.UP * (0.38 + 0.08 * (i % 3))
		hidden.rotation.y = PI + rng.randf_range(-0.35, 0.35)
		view.add_child(hidden)
	var camera := Camera3D.new()
	camera.fov = 52.0
	camera.position = Vector3(rng.randf_range(-0.3, 0.3), 2.3, 6.2)
	view.add_child(camera)
	camera.look_at(Vector3(0, 1.55, -3.0))
	camera.current = true
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	# Retrato velho: sépia, grão e bordas gastas.
	for py in range(SIZE.y):
		for px in range(SIZE.x):
			var color := image.get_pixel(px, py)
			var gray := color.r * 0.3 + color.g * 0.59 + color.b * 0.11
			var edge := Vector2(float(px) / SIZE.x - 0.5, float(py) / SIZE.y - 0.5).length()
			gray = gray * (1.08 - edge * edge * 0.9) + rng.randf_range(-0.035, 0.035)
			var tone := Color(gray * 1.06 + 0.035, gray * 0.95 + 0.02, gray * 0.76)
			if px < 14 or py < 14 or px >= SIZE.x - 14 or py >= SIZE.y - 14:
				tone = Color("#e6dcc4")
			image.set_pixel(px, py, tone.clamp())
	image.save_jpg("res://assets/ui/vila_foto_%d.jpg" % year, 0.9)
	view.queue_free()
	await process_frame
