extends Node3D

const HOUSE_CLUE := Vector3(-7, 1.25, -1.4)
const BARN_CLUE := Vector3(10, 1.25, -9)
const GRAVE := Vector3(13, 0.4, -21)
const TRUNK := Vector3(-3, 1, 14.3)

const SOIL := Color("#373d33")
const WOOD := Color("#59504c")
const ROOF := Color("#272b36")
const PATH := Color("#554940")
const METAL := Color("#495564")
const FOLIAGE := Color("#253b37")
const CLUE := Color("#a79e81")

var grave_cover: MeshInstance3D
var bones: Node3D
var flame: OmniLight3D
var ember: MeshInstance3D
var _materials: Dictionary = {}


func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var atmosphere := world.environment
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#263244")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#a1b4d0")
	atmosphere.ambient_light_energy = 0.26
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("#3e4d61")
	atmosphere.fog_density = 0.038
	atmosphere.fog_sky_affect = 0.25
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -32, 0)
	moon.light_color = Color("#a6c4ec")
	moon.light_energy = 0.65
	moon.shadow_enabled = true
	add_child(moon)

	_box(Vector3(0, -0.3, 0), Vector3(66, 0.6, 70), SOIL, true)
	_box(Vector3(0, 0.013, 2), Vector3(3.5, 0.025, 35), PATH)
	_box(Vector3(-4, 0.013, 5.5), Vector3(9, 0.025, 2.5), PATH)
	_box(Vector3(5, 0.013, -4.5), Vector3(10, 0.025, 2), PATH)

	_building(Vector3(-8, 0, 1), Vector2(9, 8), 3.4, WOOD)
	_building(Vector3(10, 0, -8), Vector2(9, 7), 4.3, Color("#563f3a"))
	_table(Vector3(-7, 0, -2))
	_box(HOUSE_CLUE, Vector3(0.55, 0.08, 0.35), CLUE)
	_table(Vector3(10, 0, -9.6))
	_box(BARN_CLUE, Vector3(0.42, 0.13, 0.34), CLUE)
	_box(Vector3(7, 0.42, -10), Vector3(1.1, 0.84, 0.9), PATH, true)
	_box(Vector3(-10, 0.5, 0), Vector3(1, 1, 1.2), PATH, true)

	_car()
	_box(GRAVE + Vector3(0, -0.02, -1.2), Vector3(0.6, 0.76, 0.25), METAL, true)
	grave_cover = _box(GRAVE + Vector3(0, -0.27, 0), Vector3(1.1, 0.26, 2), PATH)
	_box(GRAVE + Vector3(0, -0.38, 0), Vector3(1.05, 0.04, 1.85), Color("#201a1a"))
	bones = Node3D.new()
	add_child(bones)
	for i in range(5):
		var bone := _box(Vector3.ZERO, Vector3(0.09, 0.07, 0.45), CLUE)
		bone.reparent(bones, false)
		bone.position = GRAVE + Vector3((i - 2) * 0.15, -0.29, 0.11 * (i % 2))
		bone.rotation.y = 0.27 * i
	bones.hide()
	ember = _box(GRAVE + Vector3(0, -0.24, 0), Vector3(0.85, 0.12, 1.3), Color("#f38738"))
	ember.material_override = _material(Color("#f38738")).duplicate()
	var ember_material := ember.material_override as StandardMaterial3D
	ember_material.emission_enabled = true
	ember_material.emission = Color("#f96f18")
	ember.hide()
	flame = OmniLight3D.new()
	flame.position = GRAVE + Vector3.UP * 0.45
	flame.light_color = Color("#ff742d")
	flame.omni_range = 8
	flame.light_energy = 2.6
	flame.hide()
	add_child(flame)

	var rng := RandomNumberGenerator.new()
	rng.seed = 714
	for i in range(200):
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-30, 26)
		if absf(x) < 17 and z > -15 and z < 18:
			continue
		if Vector2(x, z).distance_to(Vector2(GRAVE.x, GRAVE.z)) < 2.5:
			continue
		var height := rng.randf_range(3.2, 6.7)
		_box(Vector3(x, height * 0.35, z), Vector3(0.35, height * 0.7, 0.35), WOOD, true)
		_crown(Vector3(x, height * 0.78, z), height * 0.7)
	for x in [-30.0, 30.0]:
		_box(Vector3(x, 0.65, -4), Vector3(0.24, 1.3, 60), WOOD, true)
		for z in range(-32, 27, 4):
			_box(Vector3(x, 0.8, z), Vector3(0.38, 1.6, 0.38), WOOD)
	for z in [-34.0, 26.0]:
		_box(Vector3(0, 0.65, z), Vector3(60, 1.3, 0.24), WOOD, true)
		for x in range(-28, 29, 4):
			_box(Vector3(x, 0.8, z), Vector3(0.38, 1.6, 0.38), WOOD)


func show_grave(stage: int) -> void:
	grave_cover.visible = stage == 0
	bones.visible = stage == 1 or stage == 2
	ember.visible = stage == 3
	flame.visible = stage == 3


func _building(center: Vector3, size: Vector2, height: float, color: Color) -> void:
	var wall := 0.24
	var door := 2.2
	var floor_size := Vector3(size.x, 0.1, size.y)
	_box(center - Vector3.UP * 0.041, floor_size, PATH)
	_box(center + Vector3(0, height / 2, -size.y / 2), Vector3(size.x, height, wall), color, true)
	for side in [-1.0, 1.0]:
		_box(center + Vector3(side * size.x / 2, height / 2, 0), Vector3(wall, height, size.y), color, true)
		var wing := (size.x - door) / 2
		_box(center + Vector3(side * (door + wing) / 2, height / 2, size.y / 2), Vector3(wing, height, wall), color, true)
		for z in range(-3, 4):
			_box(center + Vector3(side * (size.x / 2 + 0.15), height / 2, z), Vector3(0.17, height, 0.12), ROOF)
		var panel := _box(center + Vector3(side * size.x / 4, height + 0.55, 0), Vector3(size.x * 0.55, 0.2, size.y + 0.65), ROOF)
		panel.rotation_degrees.z = -side * 15
	_box(center + Vector3(0, (height + 2.2) / 2, size.y / 2), Vector3(door, height - 2.2, wall), color, true)
	_box(center + Vector3(0, height - 0.08, 0), Vector3(size.x, 0.15, size.y), ROOF, true)


func _table(at: Vector3) -> void:
	_box(at + Vector3(0, 1.06, 0), Vector3(1.45, 0.18, 0.8), WOOD, true)
	for x in [-0.58, 0.58]:
		for z in [-0.28, 0.28]:
			_box(at + Vector3(x, 0.48, z), Vector3(0.12, 0.96, 0.12), WOOD)


func _car() -> void:
	_box(Vector3(-3, 0.65, 16.5), Vector3(2.05, 0.85, 4.3), METAL, true)
	_box(Vector3(-3, 1.25, 16.5), Vector3(1.8, 0.58, 1.85), ROOF, true)
	for x in [-4.0, -2.0]:
		for z in [15.25, 17.65]:
			_box(Vector3(x, 0.35, z), Vector3(0.36, 0.7, 0.75), ROOF)
		var lamp := _box(Vector3(x, 0.72, 18.68), Vector3(0.33, 0.18, 0.1), CLUE)
		var light := SpotLight3D.new()
		lamp.add_child(light)
		light.position.z = 0.08
		light.rotation_degrees = Vector3(-8, 180, 0)
		light.light_color = Color("#ffd7a7")
		light.light_energy = 2.5
		light.spot_range = 16
		light.spot_angle = 25
	_box(TRUNK + Vector3(0, 0.03, 0.15), Vector3(1.65, 0.15, 0.72), ROOF)


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		_materials[color] = material
	return _materials[color]


func _box(at: Vector3, size: Vector3, color: Color, solid := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = _material(color)
	mesh.position = at
	add_child(mesh)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		collider.shape = box
		body.add_child(collider)
	return mesh


func _crown(at: Vector3, height: float) -> void:
	var mesh := MeshInstance3D.new()
	var crown := CylinderMesh.new()
	crown.top_radius = 0.06
	crown.bottom_radius = height * 0.33
	crown.height = height
	crown.radial_segments = 7
	crown.rings = 1
	mesh.mesh = crown
	mesh.material_override = _material(FOLIAGE)
	mesh.position = at
	add_child(mesh)
