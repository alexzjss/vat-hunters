extends SubViewportContainer

## Cena viva atrás do menu: o Maverick parado na estrada de lama, faróis na névoa.

const Farm := preload("res://scripts/farm.gd")
const Forest := preload("res://scripts/farm_forest.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const PineNeedles := preload("res://shaders/pine_needles.gdshader")

const CAR_AT := Vector3(1.2, 0.0, -7.0)
const EYE := Vector3(-1.6, 1.75, 2.6)
const LOOK := Vector3(-3.5, 1.15, -8.0)

var _camera: Camera3D
var _lantern: OmniLight3D
var _clock := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	_build_air(world)
	_build_ground(world)
	_build_pines(world)
	_build_car(world)
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.far = 160.0
	world.add_child(_camera)
	_camera.look_at_from_position(EYE, LOOK)
	_camera.make_current()


func _process(delta: float) -> void:
	_clock += delta
	# Respiração lenta de quem espera dentro da névoa.
	var drift := Vector3(sin(_clock * 0.11) * 0.45, sin(_clock * 0.23) * 0.06, sin(_clock * 0.07) * 0.3)
	_camera.look_at_from_position(EYE + drift, LOOK)
	_lantern.light_energy = 1.5 + 0.18 * sin(_clock * 7.3) * sin(_clock * 2.9)


func _build_air(world: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#0b131d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#4b607a")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_light_color = Color("#243444")
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 0.93
	environment.fog_depth_begin = 7.0
	environment.fog_depth_end = 58.0
	if Atmosphere.forward_effects():
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.022
		environment.volumetric_fog_albedo = Color("#74889d")
		environment.volumetric_fog_length = 48.0
		environment.glow_enabled = true
		environment.glow_intensity = 0.3
	var air := WorldEnvironment.new()
	air.environment = environment
	world.add_child(air)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#7d97b8")
	moon.light_energy = 0.55
	moon.rotation_degrees = Vector3(-38, 146, 0)
	moon.shadow_enabled = true
	world.add_child(moon)


func _build_ground(world: Node3D) -> void:
	var source := Farm.new()
	var soil: StandardMaterial3D = source._material(Color("#5c5a52"), "forest_floor")
	var mud: StandardMaterial3D = source._material(Color("#6a5c4e"), "mud_road")
	source.free()
	var wet := mud.duplicate() as StandardMaterial3D
	wet.roughness_texture = null
	wet.roughness = 0.36
	for part: Array in [[Vector2(120, 140), Vector3(0, -0.02, -40), soil], [Vector2(6.4, 140), Vector3(1.2, 0, -40), wet]]:
		var plane := PlaneMesh.new()
		plane.size = part[0]
		var strip := MeshInstance3D.new()
		strip.mesh = plane
		strip.position = part[1]
		strip.material_override = part[2]
		world.add_child(strip)


func _build_pines(world: Node3D) -> void:
	var source := Farm.new()
	var bark: StandardMaterial3D = source._material(Color("#675750"), "bark")
	source.free()
	var needles := ShaderMaterial.new()
	needles.shader = PineNeedles
	var forest := Forest.new()
	forest.rng.seed = 4113
	var rng := RandomNumberGenerator.new()
	rng.seed = 1747
	var kinds := 4
	var batches: Array[Array] = [[], [], [], []]
	for side: float in [-1.0, 1.0]:
		var z := 0.0
		while z > -68.0:
			for row in range(3):
				var x := CAR_AT.x + side * (5.2 + row * 4.6 + rng.randf_range(0.0, 3.0))
				var height := rng.randf_range(7.5, 14.0)
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * height)
				batches[rng.randi() % kinds].append(Transform3D(basis, Vector3(x, -0.05, z + rng.randf_range(-1.8, 1.8))))
			z -= rng.randf_range(3.2, 4.8)
	# Fundo da estrada fechado pela mata.
	for i in range(26):
		var height := rng.randf_range(9.0, 15.0)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * height)
		batches[i % kinds].append(Transform3D(basis, Vector3(rng.randf_range(-22, 24), -0.05, rng.randf_range(-68, -48))))
	for kind in range(kinds):
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = forest._tree(bark, needles, kind)
		instances.instance_count = batches[kind].size()
		for i in range(batches[kind].size()):
			instances.set_instance_transform(i, batches[kind][i])
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = instances
		world.add_child(trees)
	forest.free()


func _build_car(world: Node3D) -> void:
	var car := Node3D.new()
	car.position = CAR_AT
	car.rotation.y = -0.34
	world.add_child(car)
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
			car.add_child(model)
		else:
			model.free()
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.78, -2.3)
		beam.rotation_degrees = Vector3(-4, 0, 0)
		beam.light_color = Color("#ffdfae")
		beam.light_energy = 5.0
		beam.light_volumetric_fog_energy = 3.0
		beam.spot_range = 30.0
		beam.spot_angle = 20.0
		car.add_child(beam)
	var tail := OmniLight3D.new()
	tail.light_color = Color("#c2231b")
	tail.light_energy = 0.9
	tail.omni_range = 4.0
	tail.position = Vector3(0, 0.9, 2.6)
	car.add_child(tail)
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color("#ffb769")
	_lantern.light_energy = 1.5
	_lantern.omni_range = 9.0
	_lantern.position = CAR_AT + Vector3(-2.3, 1.3, 2.4)
	_lantern.shadow_enabled = true
	world.add_child(_lantern)
