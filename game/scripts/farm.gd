extends Node3D

const HOUSE_CLUE := Vector3(-7, 1.25, -1.4)
const BARN_CLUE := Vector3(10, 1.25, -9)
const GRAVE := Vector3(13, 0.4, -21)
const TRUNK := Vector3(-3, 1, 14.3)

const SOIL := Color("#81766a")
const WOOD := Color("#82746a")
const ROOF := Color("#464952")
const PATH := Color("#94816f")
const METAL := Color("#282b2f")
const FOLIAGE := Color("#23352d")
const CLUE := Color("#a79e81")
const TRIM := Color("#534943")
const STONE := Color("#8a8580")
const BARN_WOOD := Color("#a26558")
const Audio := preload("res://scripts/case_audio.gd")
const Detail := preload("res://scripts/farm_detail.gd")

var grave_cover: MeshInstance3D
var bones: Node3D
var flame: OmniLight3D
var ember: MeshInstance3D
var fire_sound: AudioStreamPlayer3D
var _materials: Dictionary = {}
var _textures: Dictionary = {}


func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var atmosphere := world.environment
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#29343c")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#a2b4bd")
	atmosphere.ambient_light_energy = 0.31
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("#5e707a")
	atmosphere.fog_density = 0.045
	atmosphere.fog_height = 1.4
	atmosphere.fog_height_density = 0.11
	atmosphere.fog_sky_affect = 0.42
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		atmosphere.volumetric_fog_enabled = true
		atmosphere.volumetric_fog_density = 0.018
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, -32, 0)
	moon.light_color = Color("#a6c4ec")
	moon.light_energy = 0.65
	moon.shadow_enabled = true
	add_child(moon)

	_box(Vector3(0, -0.3, 0), Vector3(66, 0.6, 70), SOIL, true, "ground")
	_box(Vector3(0, 0.013, 2), Vector3(3.5, 0.025, 35), PATH, false, "ground")
	_box(Vector3(-4, 0.014, 5.5), Vector3(9, 0.025, 2.5), PATH, false, "ground")
	_box(Vector3(5, 0.013, -4.5), Vector3(10, 0.025, 2), PATH, false, "ground")

	_building(Vector3(-8, 0, 1), Vector2(9, 8), 3.4, false)
	_building(Vector3(10, 0, -8), Vector2(9, 7), 4.3, true)
	_table(Vector3(-7, 0, -2))
	_box(HOUSE_CLUE, Vector3(0.55, 0.08, 0.35), CLUE)
	_table(Vector3(10, 0, -9.6))
	_box(BARN_CLUE, Vector3(0.42, 0.13, 0.34), CLUE)
	_crate(Vector3(7, 0, -10), Vector3(1.1, 0.84, 0.9))
	_crate(Vector3(-10, 0, 0), Vector3(1, 1, 1.2))
	for offset in [Vector3(12.75, 0.35, -10.25), Vector3(12.60, 0.35, -9.2), Vector3(12.70, 0.98, -9.55)]:
		_box(offset, Vector3(1.04, 0.63, 0.94), Color("#8c7947"), false, "ground")
		for x in [-0.3, 0.3]:
			_box(offset + Vector3(x, 0.01, 0.48), Vector3(0.025, 0.63, 0.02), TRIM)

	_car()
	_power_line()
	_box(GRAVE + Vector3(0, -0.29, -1.25), Vector3(0.92, 0.22, 0.55), STONE, true, "stone")
	var headstone := _box(GRAVE + Vector3(0, 0.12, -1.25), Vector3(0.63, 0.83, 0.24), STONE, true, "stone")
	headstone.rotation_degrees.z = -7
	_grave_markers()
	_box(GRAVE + Vector3(0, 0.24, -1.11), Vector3(0.31, 0.17, 0.02), Color("#4b4d50"), false, "stone")
	grave_cover = _mesh(SphereMesh.new(), GRAVE + Vector3(0, -0.32, 0), PATH, "ground")
	grave_cover.scale = Vector3(1.32, 0.32, 2.15)
	_box(GRAVE + Vector3(0, -0.38, 0), Vector3(1.05, 0.04, 1.85), Color("#201a1a"))
	bones = Node3D.new()
	add_child(bones)
	for i in range(5):
		var bone_shape := CapsuleMesh.new()
		bone_shape.radius = 0.045
		bone_shape.height = 0.35 + (i % 3) * 0.09
		var bone := _mesh(bone_shape, Vector3.ZERO, CLUE)
		bone.reparent(bones, false)
		bone.position = GRAVE + Vector3((i - 2) * 0.15, -0.29, 0.11 * (i % 2))
		bone.rotation = Vector3(PI / 2.0, 0.24 * i, 0)
	for side in [-1.0, 1.0]:
		for i in range(4):
			_mesh(SphereMesh.new(), GRAVE + Vector3(side * 0.63, -0.38, i * 0.55 - 0.8), STONE, "stone").scale = Vector3(0.28, 0.14, 0.36)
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
	for i in range(172):
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-30, 26)
		if absf(x) < 17 and z > -15 and z < 18:
			continue
		if Vector2(x, z).distance_to(Vector2(GRAVE.x, GRAVE.z)) < 2.5:
			continue
		var height := rng.randf_range(4.6, 9.3)
		var width := rng.randf_range(0.7, 1.14)
		var at := Vector3(x, 0, z)
		if i % 6 == 0:
			_bare_tree(at, height, x + z)
		else:
			_tree(at, height, width)
	for x in [-30.0, 30.0]:
		_collision(self, Vector3(x, 0.65, -4), Vector3(0.24, 1.3, 60))
		for y in [0.42, 0.94]:
			_box(Vector3(x, y, -4), Vector3(0.12, 0.17, 60), WOOD, false, "wood")
		for z in range(-32, 27, 4):
			_box(Vector3(x, 0.72, z), Vector3(0.27, 1.44, 0.27), TRIM, false, "wood")
	for z in [-34.0, 26.0]:
		_collision(self, Vector3(0, 0.65, z), Vector3(60, 1.3, 0.24))
		for y in [0.42, 0.94]:
			_box(Vector3(0, y, z), Vector3(60, 0.17, 0.12), WOOD, false, "wood")
		for x in range(-28, 29, 4):
			_box(Vector3(x, 0.72, z), Vector3(0.27, 1.44, 0.27), TRIM, false, "wood")
	_add_ambience()
	var detail := Detail.new()
	detail.name = "TerrainDetail"
	add_child(detail)
	detail.populate()


func show_grave(stage: int) -> void:
	grave_cover.visible = stage == 0
	bones.visible = stage == 1 or stage == 2
	ember.visible = stage == 3
	flame.visible = stage == 3
	if stage == 3 and fire_sound.stream != null and not fire_sound.playing:
		fire_sound.play()


func _add_ambience() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.volume_db = -22.0
	add_child(wind)
	if wind.stream != null:
		wind.play()
	fire_sound = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/fire.ogg")), -10.0, 13.0, GRAVE)
	var creak := Audio.clip("res://assets/audio/creak.ogg")
	if creak == null:
		return
	var house := Audio.spatial(self, creak, -14.0, 12.0, Vector3(-8.5, 1.4, 4.0))
	var barn := Audio.spatial(self, creak, -14.0, 11.0, Vector3(10.0, 2.6, -5.3))
	barn.pitch_scale = 0.86
	var clock := Timer.new()
	clock.wait_time = 13.0
	clock.timeout.connect(func() -> void:
		house.play()
		barn.play())
	add_child(clock)
	clock.start()


func _building(center: Vector3, size: Vector2, height: float, barn: bool) -> void:
	var wall := 0.24
	var door := 3.25 if barn else 2.2
	var door_height := 3.05 if barn else 2.2
	var color := BARN_WOOD if barn else WOOD
	var rise := 2.0 if barn else 1.6
	var floor_size := Vector3(size.x, 0.1, size.y)
	_box(center - Vector3.UP * 0.041, floor_size, TRIM, false, "wood")
	_box(center + Vector3(0, height / 2, -size.y / 2), Vector3(size.x, height, wall), color, true, "wood")
	var wing := (size.x - door) / 2
	var roof_span := size.x / 2 + 0.4
	var tilt := atan2(rise, roof_span)
	for side: float in [-1.0, 1.0]:
		var x := side * size.x / 2
		var wing_x := side * (door + wing) / 2
		var facade := size.y / 2
		_box(center + Vector3(x, height / 2, 0), Vector3(wall, height, size.y), color, true, "wood")
		_box(center + Vector3(wing_x, height / 2, facade), Vector3(wing, height, wall), color, true, "wood")
		_box(center + Vector3(x, 0.17, 0), Vector3(0.31, 0.34, size.y + 0.22), STONE, false, "stone")
		_box(center + Vector3(wing_x, 0.17, facade), Vector3(wing, 0.34, 0.33), STONE, false, "stone")
		_box(center + Vector3(x, height / 2, facade + 0.06), Vector3(0.23, height, 0.34), TRIM, false, "wood")
		_box(center + Vector3(side * (door / 2 + 0.08), door_height / 2, facade + 0.11), Vector3(0.16, door_height, 0.28), TRIM, false, "wood")
		var slope_length := Vector2(roof_span, rise).length()
		var panel := _box(center + Vector3(side * roof_span / 2, height + rise / 2, 0), Vector3(slope_length, 0.18, size.y + 0.9), ROOF, false, "metal" if barn else "roof")
		panel.rotation.z = -side * tilt
		for z in [-facade - 0.45, facade + 0.45]:
			var fascia := _box(center + Vector3(side * roof_span / 2, height + rise / 2, z), Vector3(slope_length, 0.22, 0.12), TRIM, false, "wood")
			fascia.rotation.z = -side * tilt
		if barn:
			var leaf := _box(center + Vector3(side * 0.58 * door, door_height / 2, facade + 0.22), Vector3(1.25, door_height, 0.16), BARN_WOOD.darkened(0.26), false, "wood")
			leaf.rotation.y = side * 0.30
			_box(leaf.position + Vector3(0, 0.75, 0.11), Vector3(1.14, 0.13, 0.12), TRIM, false, "wood")
			_box(leaf.position + Vector3(0, -0.75, 0.11), Vector3(1.14, 0.13, 0.12), TRIM, false, "wood")
			var brace := _box(leaf.position + Vector3(0, 0, 0.12), Vector3(0.13, 2.55, 0.10), TRIM, false, "wood")
			brace.rotation.z = side * 0.35
			for z in [-2.2, 0.0, 2.2]:
				_box(center + Vector3(side * (size.x / 2 - 0.17), height / 2, z), Vector3(0.26, height, 0.21), TRIM, false, "wood")
		else:
			_window(center + Vector3(wing_x, 1.88, facade + 0.13))
			var post_z := facade + 1.47
			for post_x in [side * 1.6, side * 3.7]:
				_box(center + Vector3(post_x, 1.24, post_z), Vector3(0.17, 2.38, 0.17), WOOD, false, "wood")
				_box(center + Vector3(post_x, 0.15, post_z), Vector3(0.25, 0.25, 0.25), STONE, false, "stone")
			_box(center + Vector3(side * 2.65, 0.83, post_z), Vector3(2.13, 0.12, 0.14), TRIM, false, "wood")
			for j in range(5):
				_box(center + Vector3(side * (1.8 + j * 0.41), 0.48, post_z), Vector3(0.07, 0.65, 0.07), WOOD, false, "wood")
			_collision(self, center + Vector3(side * 2.65, 0.45, post_z), Vector3(2.13, 0.9, 0.14))
	for z in [-size.y / 2, size.y / 2]:
		var gable := PrismMesh.new()
		gable.size = Vector3(size.x, rise, 0.22)
		_mesh(gable, center + Vector3(0, height + rise / 2, z), color, "wood")
	_box(center + Vector3(0, door_height + 0.08, size.y / 2 + 0.13), Vector3(door + 0.35, 0.15, 0.3), TRIM, false, "wood")
	_box(center + Vector3(0, (height + door_height) / 2, size.y / 2), Vector3(door, height - door_height, wall), color, true, "wood")
	_box(center + Vector3(0, height - 0.08, 0), Vector3(size.x, 0.15, size.y), ROOF, true, "wood")
	if not barn:
		var porch_z := size.y / 2 + 0.79
		_box(center + Vector3(0, 0.034, porch_z), Vector3(7.8, 0.067, 1.66), TRIM, false, "wood")
		var porch_roof := _box(center + Vector3(0, 2.59, porch_z), Vector3(8.0, 0.17, 1.85), ROOF, false, "metal")
		porch_roof.rotation_degrees.x = 7
		var lantern_at := center + Vector3(1.32, 2.02, size.y / 2 + 0.26)
		_box(lantern_at + Vector3.UP * 0.12, Vector3(0.17, 0.05, 0.18), METAL)
		_glow(_box(lantern_at, Vector3(0.12, 0.18, 0.12), Color("#e9b074")), Color("#fbad62"), 1.1)
		var porch_light := OmniLight3D.new()
		porch_light.position = lantern_at + Vector3(0, -0.12, 0.2)
		porch_light.light_color = Color("#edac69")
		porch_light.light_energy = 1.1
		porch_light.omni_range = 5.0
		add_child(porch_light)
		_box(center + Vector3(-2.9, height + 0.81, -1.8), Vector3(0.65, 1.85, 0.67), STONE, false, "stone")


func _window(at: Vector3) -> void:
	_glow(_box(at, Vector3(1.15, 1.23, 0.07), Color("#77604d")), Color("#675041"), 0.38)
	for x in [-0.59, 0.0, 0.59]:
		_box(at + Vector3(x, 0, 0.05), Vector3(0.07, 1.33, 0.08), TRIM, false, "wood")
	for y in [-0.62, 0.0, 0.62]:
		_box(at + Vector3(0, y, 0.05), Vector3(1.23, 0.07, 0.10), TRIM, false, "wood")
	_box(at + Vector3(0, -0.66, 0.10), Vector3(1.36, 0.11, 0.25), WOOD, false, "wood")
	var light := OmniLight3D.new()
	light.position = at + Vector3.FORWARD * -0.19
	light.light_color = Color("#b18a61")
	light.light_energy = 0.43
	light.omni_range = 3.2
	add_child(light)


func _crate(at: Vector3, size: Vector3) -> void:
	_box(at + Vector3.UP * size.y / 2, size, TRIM, true, "wood")
	for side in [-1.0, 1.0]:
		_box(at + Vector3(side * size.x * 0.37, size.y / 2, size.z / 2 + 0.02), Vector3(0.12, size.y, 0.09), WOOD, false, "wood")
	_box(at + Vector3(0, size.y - 0.07, size.z / 2 + 0.035), Vector3(size.x, 0.12, 0.08), WOOD, false, "wood")


func _table(at: Vector3) -> void:
	_box(at + Vector3(0, 1.06, 0), Vector3(1.45, 0.18, 0.8), WOOD, true, "wood")
	for x in [-0.58, 0.58]:
		for z in [-0.28, 0.28]:
			_box(at + Vector3(x, 0.48, z), Vector3(0.12, 0.96, 0.12), TRIM, false, "wood")


func _car() -> void:
	var chrome := Color("#767778")
	var glass := Color("#26323b")
	_box(Vector3(-3, 0.64, 16.5), Vector3(1.94, 0.56, 4.26), METAL, true, "metal")
	_box(Vector3(-3, 0.96, 18.0), Vector3(1.88, 0.14, 1.23), METAL, false, "metal")
	_box(Vector3(-3, 0.94, 14.81), Vector3(1.82, 0.13, 0.93), METAL, false, "metal")
	_box(Vector3(-3, 1.34, 16.37), Vector3(1.58, 0.42, 1.34), glass)
	_box(Vector3(-3, 1.57, 16.31), Vector3(1.63, 0.13, 1.5), METAL, false, "metal")
	for side: float in [-1.0, 1.0]:
		var pillar := _box(Vector3(-3, 1.28, 16.36 + side * 0.81), Vector3(1.56, 0.58, 0.08), glass)
		pillar.rotation_degrees.x = side * 35
		_box(Vector3(-3, 0.46, 16.5 + side * 2.17), Vector3(1.95, 0.12, 0.19), chrome)
		var x := -3.0 + side * 0.97
		_box(Vector3(x, 0.77, 16.5), Vector3(0.045, 0.048, 3.92), chrome)
		_box(Vector3(x, 0.52, 16.5), Vector3(0.044, 0.03, 3.88), chrome)
		_box(Vector3(x * 0.84 - 0.48, 1.32, 16.39), Vector3(0.055, 0.43, 0.09), METAL, false, "metal")
		_box(Vector3(x + side * 0.10, 1.06, 17.0), Vector3(0.28, 0.10, 0.13), METAL)
		for z in [15.25, 17.65]:
			_cylinder(Vector3(x, 0.36, z), 0.35, 0.35, 0.24, Color("#25272c"), 18).rotation.z = PI / 2.0
			_cylinder(Vector3(x + side * 0.13, 0.36, z), 0.19, 0.19, 0.045, chrome, 12).rotation.z = PI / 2.0
		var axle_x := -3.0 + side * 0.68
		for shift in [-0.11, 0.11]:
			var lamp := _cylinder(Vector3(axle_x + shift, 0.75, 18.65), 0.087, 0.087, 0.095, CLUE, 12)
			lamp.rotation.x = PI / 2.0
			_glow(lamp, Color("#ffd8a5"), 2.1)
		_glow(_box(Vector3(axle_x, 0.75, 14.345), Vector3(0.35, 0.13, 0.07), Color("#571d22")), Color("#a42826"), 0.8)
		var beam := SpotLight3D.new()
		beam.position = Vector3(axle_x, 0.75, 18.78)
		beam.rotation_degrees = Vector3(-6, 180, 0)
		beam.light_color = Color("#ffe2bc")
		beam.light_energy = 4.1
		beam.light_volumetric_fog_energy = 2.2
		beam.spot_range = 19
		beam.spot_angle = 20
		add_child(beam)
	_box(Vector3(-3, 0.73, 18.68), Vector3(0.83, 0.17, 0.1), glass)
	for i in range(6):
		_box(Vector3(-3.35 + i * 0.14, 0.73, 18.74), Vector3(0.023, 0.16, 0.035), chrome)
	_box(TRUNK + Vector3(0, -0.10, 0.065), Vector3(0.18, 0.045, 0.065), chrome)


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var key := texture + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if not texture.is_empty():
			var path := "res://assets/textures/" + texture
			material.albedo_texture = _texture(path + "_albedo.jpg")
			material.normal_texture = _texture(path + "_normal.jpg")
			material.roughness_texture = _texture(path + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.68
			if material.roughness_texture != null:
				material.roughness = 1.0
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * (0.52 if texture == "ground" else 0.78)
		_materials[key] = material
	return _materials[key]


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var texture: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			texture = ResourceLoader.load(path) as Texture2D
		if texture == null and has_source:
			var image := Image.new()
			if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
				image.generate_mipmaps(path.ends_with("_normal.jpg"))
				texture = ImageTexture.create_from_image(image)
		_textures[path] = texture
	return _textures[path]


func _glow(mesh: MeshInstance3D, color: Color, energy: float) -> void:
	var material := mesh.material_override.duplicate() as StandardMaterial3D
	mesh.material_override = material
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy


func _mesh(shape: PrimitiveMesh, at: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = _material(color, texture)
	mesh.position = at
	add_child(mesh)
	return mesh


func _box(at: Vector3, size: Vector3, color: Color, solid := false, texture := "") -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var mesh := _mesh(shape, at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.add_child(collider)


func _cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, sides: int, texture := "") -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 1
	return _mesh(shape, at, color, texture)


func _tree(at: Vector3, height: float, width: float) -> void:
	var radius := 0.032 * height
	_cylinder(at + Vector3.UP * height * 0.34, radius * 0.42, radius, height * 0.68, TRIM, 6, "wood")
	_collision(self, at + Vector3.UP * 1.2, Vector3(radius * 1.7, 2.4, radius * 1.7))
	for i in range(3):
		var layer := _cylinder(at + Vector3.UP * height * (0.58 + 0.13 * i), 0.025,
			height * (0.25 - 0.05 * i) * width, height * (0.44 - 0.06 * i),
			FOLIAGE.lightened(0.025 * i), 7)
		layer.rotation.y = width * 3.0 + i


func _timber(from: Vector3, to: Vector3, radius: float, taper: float, color: Color, texture := "") -> void:
	var beam := _cylinder((from + to) / 2.0, radius * taper, radius, from.distance_to(to), color, 7, texture)
	beam.quaternion = Quaternion(Vector3.UP, from.direction_to(to))


func _bare_tree(at: Vector3, height: float, yaw: float) -> void:
	var fork := at + Vector3(0.23, height * 0.62, -0.14)
	_timber(at, fork, height * 0.036, 0.42, TRIM, "wood")
	_timber(fork, at + Vector3(-0.16, height, 0.3), height * 0.016, 0.12, TRIM, "wood")
	_collision(self, at + Vector3.UP * 1.2, Vector3(height * 0.055, 2.4, height * 0.055))
	for i in range(4):
		var direction := Vector3(cos(yaw + i * 2.35), 0, sin(yaw + i * 2.35))
		var start := at.lerp(fork, 0.55 + i * 0.13)
		var bend := start + direction * height * 0.14 + Vector3.UP * height * 0.17
		_timber(start, bend, height * 0.011, 0.51, TRIM, "wood")
		_timber(bend, bend + direction * height * 0.06 + Vector3.UP * height * 0.13, height * 0.006, 0.12, TRIM, "wood")


func _power_line() -> void:
	var near := Vector3(3.3, 0, 10.9)
	var far := Vector3(16.8, 0, -0.9)
	for at: Vector3 in [near, far]:
		var height := 6.8
		var radius := 0.17
		_timber(at, at + Vector3.UP * height, radius, 0.68, TRIM, "wood")
		_collision(self, at + Vector3.UP * (height * 0.5), Vector3(radius * 2.0, height, radius * 2.0))
		_box(at + Vector3.UP * 6.56, Vector3(1.34, 0.15, 0.15), WOOD, false, "wood")
		for x in [-0.49, 0.49]:
			_cylinder(at + Vector3(x, 6.7, 0), 0.052, 0.07, 0.15, STONE, 8)
	for x in [-0.49, 0.49]:
		var last := near + Vector3(x, 6.77, 0)
		for i in range(1, 13):
			var t := i / 12.0
			var point := near.lerp(far, t) + Vector3(x, 6.77 - 1.05 * sin(t * PI), 0)
			_timber(last, point, 0.015, 1.0, METAL)
			last = point


func _grave_markers() -> void:
	var at := GRAVE + Vector3(-2.2, -0.4, -2.1)
	var upright := _box(at + Vector3.UP * 0.34, Vector3(0.16, 0.68, 0.17), STONE, false, "stone")
	upright.rotation_degrees.z = -9
	var arm := _box(at + Vector3(-0.035, 0.48, 0), Vector3(0.51, 0.13, 0.14), STONE, false, "stone")
	arm.rotation_degrees.z = -9
	for x in [-1.6, -0.57, 0.46, 1.5]:
		_box(GRAVE + Vector3(x, -0.05, -2.45), Vector3(0.095, 0.69, 0.095), TRIM, false, "wood")
	for y in [-0.17, 0.08]:
		_box(GRAVE + Vector3(0, y, -2.45), Vector3(3.2, 0.08, 0.09), TRIM, false, "wood")
