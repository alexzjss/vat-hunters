extends Node3D

const ItemFx := preload("res://scripts/item_fx.gd")
const Terrain := preload("res://scripts/farm_terrain.gd")
const Forest := preload("res://scripts/farm_forest.gd")
const Landscape := preload("res://scripts/farm_landscape.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Wear := preload("res://scripts/farm_wear.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Evidence := preload("res://scripts/farm_evidence.gd")
const HOUSE_CLUE := Vector3(-7, 1.25 + Terrain.HOUSE_PAD, -1.4)
const BARN_CLUE := Vector3(10, 1.25 + Terrain.BARN_PAD, -9)
const GRAVE := Vector3(13, 0.4 + Terrain.GRAVE_FLOOR, -21)
const TRUNK := Vector3(-3, 1, 14.3)
const DRAG_FROM := Vector2(10.6, -11.6)
const DRAG_TO := Vector2(12.3, -18.2)

const WOOD := Color("#786b61")
const ROOF := Color("#464952")
const PATH := Color("#94816f")
const METAL := Color("#282b2f")
const CLUE := Color("#a79e81")
const TRIM := Color("#534943")
const STONE := Color("#8a8580")
const BARN_WOOD := Color("#996254")
const PORCH_ENERGY := 4.1
const PORCH_SHAFT_ENERGY := 1.9
const PORCH_SHAFT_OPACITY := 0.17
const PORCH_SHAFT_FOG_ENERGY := 1.6
const FLOOR_TOP := 0.009
const WAINSCOT := Color("#65554a")
const PLASTER := Color("#a79d89")
const Audio := preload("res://scripts/case_audio.gd")
const Detail := preload("res://scripts/farm_detail.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CAR_ORIGIN := Vector3(-3, 0, 16.5)

var case_seed := 0
var house_clue_at := HOUSE_CLUE
var barn_clue_at := BARN_CLUE
var grave_at: Vector3 = GRAVE
var headlights: Array[SpotLight3D] = []
var headlight_energy := 6.2
var grave_cover: MeshInstance3D
var bones: Node3D
var flame: OmniLight3D
var ember: MeshInstance3D
var fire_sound: AudioStreamPlayer3D
var _ritual_stage := 0
var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _box_meshes: Dictionary[Vector3, BoxMesh] = {}
var _cylinder_meshes: Dictionary[Vector4, CylinderMesh] = {}
var wear: Wear
var porch_lamp: OmniLight3D
var porch_shaft: SpotLight3D
var porch_beam: ShaderMaterial
var porch_glass: StandardMaterial3D
var drone: AudioStreamPlayer
var radio_sound: AudioStreamPlayer3D
var creak_clock: Timer
var creak_sources: Array[AudioStreamPlayer3D] = []
var micro_points: Dictionary = {}


const HOUSE_CLUE_VARIANTS := [
	Vector3(-7, 1.25 + Terrain.HOUSE_PAD, -1.4),
	Vector3(-11.1, 1.58 + Terrain.HOUSE_PAD, 1.6),
	Vector3(-7.32, 1.30 + Terrain.HOUSE_PAD, -1.95),
]
const BARN_CLUE_VARIANTS := [
	Vector3(10, 1.25 + Terrain.BARN_PAD, -9),
	Vector3(12.83, 1.10 + Terrain.BARN_PAD, -6.72),
	Vector3(7.1, 1.16 + Terrain.BARN_PAD, -10.5),
]
const GRAVE_VARIANTS := [
	Vector3.ZERO,
	Vector3(1.55, 0, -1.15),
	Vector3(-1.45, 0, -1.55),
]

func _ready() -> void:
	var variants := RandomNumberGenerator.new()
	variants.seed = case_seed * 7919 + 17 if case_seed != 0 else 23
	house_clue_at = HOUSE_CLUE_VARIANTS[variants.randi() % HOUSE_CLUE_VARIANTS.size()]
	barn_clue_at = BARN_CLUE_VARIANTS[variants.randi() % BARN_CLUE_VARIANTS.size()]
	grave_at = GRAVE + GRAVE_VARIANTS[variants.randi() % GRAVE_VARIANTS.size()]
	var atmosphere := Atmosphere.new()
	add_child(atmosphere)
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	atmosphere.build(sky)
	var porch_light := grounded(Vector3(-6.59, 2.02, 5.55))
	porch_shaft = atmosphere.add_shaft(porch_light, Vector3(-5.0, 0.06, 9.25), Color("#ffc58d"),
		PORCH_SHAFT_ENERGY, 23.0, 5.5, PORCH_SHAFT_OPACITY)
	porch_shaft.light_volumetric_fog_energy = PORCH_SHAFT_FOG_ENERGY
	porch_beam = (porch_shaft.get_child(0) as MeshInstance3D).material_override as ShaderMaterial

	var terrain := Terrain.new()
	terrain.name = "SculptedGround"
	add_child(terrain)
	terrain.build(_texture("res://assets/textures/forest_floor_albedo.jpg"),
		_texture("res://assets/textures/forest_floor_normal.jpg"), _texture("res://assets/textures/forest_floor_roughness.jpg"),
		_texture("res://assets/textures/mud_road_albedo.jpg"), _texture("res://assets/textures/mud_road_normal.jpg"),
		_texture("res://assets/textures/mud_road_roughness.jpg"))
	wear = Wear.new()
	wear.sky_reflection = sky
	add_child(wear)
	_wet_road()

	var house := grounded(Vector3(-8, 0, 1))
	var house_size := Vector2(9, 8)
	var house_height := 3.4
	_building(house, house_size, house_height, false)
	atmosphere.clear_indoor_fog(house + Vector3.UP * (house_height * 0.5),
		Vector3(house_size.x - 0.24, house_height - 0.14, house_size.y - 0.24))
	_building(grounded(Vector3(10, 0, -8)), Vector2(9, 7), 4.3, true)
	var furnishings := Detail.new()
	furnishings.name = "InteriorProps"
	add_child(furnishings)
	var table_at := Vector3(-7, 0, -1.74)
	if furnishings._place("wooden_table_02", table_at, 1.19, 1, 0.0) == null:
		_table(grounded(table_at))
	add_child(Evidence.ledger(house_clue_at, false))
	var receipt_at := Vector3(house_clue_at.x + 0.46, house_clue_at.y + 0.001, house_clue_at.z + 0.22)
	add_child(Evidence.torn_receipt(receipt_at))
	micro_points[&"receipt"] = receipt_at
	_house_furniture(grounded(Vector3(-11.1, 0, 1.6)), furnishings)
	_table(grounded(Vector3(10, 0, -9.6)))
	add_child(Evidence.ledger(barn_clue_at, true))
	_place_micro_clues()
	_dress_interiors(furnishings)
	furnishings.release_models()
	_creek_bridge()
	_generator_shed(atmosphere)
	_stable_and_silo()
	_family_graveyard(atmosphere)
	for at: Vector3 in [Vector3(12.75, 0.35, -10.25), Vector3(12.60, 0.35, -9.2), Vector3(12.70, 0.98, -9.55)]:
		var offset := grounded(at)
		_box(offset, Vector3(1.04, 0.63, 0.94), Color("#8c7947"), false, "ground")
		for x in [-0.3, 0.3]:
			_box(offset + Vector3(x, 0.01, 0.48), Vector3(0.025, 0.63, 0.02), TRIM)

	_car()
	_entrance_sign()
	_power_line()
	_box(grave_at + Vector3(0, -0.29, -1.25), Vector3(0.92, 0.22, 0.55), STONE, true, "granite")
	var headstone := _box(grave_at + Vector3(0, 0.12, -1.25), Vector3(0.63, 0.83, 0.24), STONE, true, "granite")
	headstone.rotation_degrees.z = -7
	_grave_markers()
	_box(grave_at + Vector3(0, 0.24, -1.11), Vector3(0.31, 0.17, 0.02), Color("#4b4d50"), false, "granite")
	grave_cover = _grave_mound()
	_box(grave_at + Vector3(0, -0.38, 0), Vector3(1.05, 0.04, 1.85), Color("#201a1a"))
	bones = Node3D.new()
	bones.name = "Bones"
	add_child(bones)
	Evidence.scatter_bones(bones, grave_at + Vector3.DOWN * 0.32)
	for side in [-1.0, 1.0]:
		for i in range(4):
			_mesh(SphereMesh.new(), grave_at + Vector3(side * 0.63, -0.38, i * 0.55 - 0.8), STONE, "stone").scale = Vector3(0.28, 0.14, 0.36)
	bones.hide()
	ember = _box(grave_at + Vector3(0, -0.24, 0), Vector3(0.85, 0.12, 1.3), Color("#f38738"))
	ember.material_override = _material(Color("#f38738")).duplicate()
	var ember_material := ember.material_override as StandardMaterial3D
	ember_material.emission_enabled = true
	ember_material.emission = Color("#f96f18")
	ember.hide()
	flame = OmniLight3D.new()
	flame.position = grave_at + Vector3.UP * 0.45
	flame.light_color = Color("#ff742d")
	flame.omni_range = 8
	flame.light_energy = 2.6
	flame.hide()
	add_child(flame)

	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.populate(_material(Color("#675750"), "bark"))
	var landscape := Landscape.new()
	landscape.name = "MountainLandscape"
	add_child(landscape)
	landscape.build(_texture("res://assets/textures/granite_albedo.jpg"),
		_texture("res://assets/textures/granite_normal.jpg"), _texture("res://assets/textures/ground_albedo.jpg"))
	_fallen_timber()
	var valley := Terrain.VALLEY
	for x: float in [valley.position.x, valley.end.x]:
		_fence(Vector3(x, 0, valley.position.y), Vector3(x, 0, valley.end.y))
	for z: float in [valley.position.y, valley.end.y]:
		_fence(Vector3(valley.position.x, 0, z), Vector3(valley.end.x, 0, z))
	_add_ambience(forest.perimeter_perches)
	var detail := Detail.new()
	detail.name = "TerrainDetail"
	add_child(detail)
	detail.populate()


func _grave_mound() -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 26
	for ring in range(8):
		var t := ring / 7.0
		for i in range(SIDES):
			var angle := TAU * i / float(SIDES)
			var edge := 1.0 + 0.10 * cos(angle * 3.0) + 0.072 * sin(angle * 7.0)
			var x := sin(angle) * 0.68 * t * edge
			var z := cos(angle) * 1.10 * t * edge
			var y := 0.225 * (1.0 - t * t) - 0.022 + t * (1.0 - t) * 0.185 * sin(angle * 6.0)
			surface.add_vertex(grave_at + Vector3(x, y - 0.4, z))
	for ring in range(7):
		for i in range(SIDES):
			var a := ring * SIDES + i
			var b := ring * SIDES + ((i + 1) % SIDES)
			for index in [a, b + SIDES, a + SIDES]:
				surface.add_index(index)
			if ring > 0:
				for index in [a, b, b + SIDES]:
					surface.add_index(index)
	surface.generate_normals()
	var mound := MeshInstance3D.new()
	mound.mesh = surface.commit()
	mound.material_override = _material(Color("#766250"), "ground")
	add_child(mound)
	return mound


func _place_micro_clues() -> void:
	var drag_from := grounded(Vector3(DRAG_FROM.x, 0, DRAG_FROM.y))
	var drag_to := grounded(Vector3(DRAG_TO.x, 0, DRAG_TO.y))
	Evidence.drag_marks(self, drag_from, drag_to)
	var drag_mid := drag_from.lerp(drag_to, 0.35)
	micro_points[&"drag"] = grounded(Vector3(drag_mid.x, 0, drag_mid.z)) + Vector3.UP * 0.12
	var watch_at := grounded(Vector3(12.55, 0, -18.9)) + Vector3.UP * 0.01
	add_child(Evidence.stopped_watch(watch_at))
	micro_points[&"watch"] = watch_at + Vector3.UP * 0.06


static func terrain_height(x: float, z: float) -> float:
	return Terrain.height_at(x, z)


static func grounded(at: Vector3) -> Vector3:
	return at + Vector3.UP * terrain_height(at.x, at.z)


func _fence(from: Vector3, to: Vector3) -> void:
	var last := grounded(from)
	var spans := ceili(from.distance_to(to) / 4.5)
	for i in range(1, spans + 1):
		var at := grounded(from.lerp(to, float(i) / spans))
		_box(last + Vector3.UP * 0.68, Vector3(0.22, 1.36, 0.22), TRIM, false, "wood")
		for y: float in [0.40, 0.91]:
			var a := last + Vector3.UP * y
			var b := at + Vector3.UP * (y + sin(i * 3.6) * 0.045)
			var rail := _box(a.lerp(b, 0.5), Vector3(0.13, 0.13, a.distance_to(b) + 0.10), WOOD, false, "wood")
			rail.look_at(b)
		var span := (at - last).abs()
		_collision(self, at.lerp(last, 0.5) + Vector3.UP * 0.58, Vector3(span.x + 0.22, 1.65 + span.y, span.z + 0.22))
		last = at


func show_grave(stage: int) -> void:
	grave_cover.visible = stage == 0
	bones.visible = stage == 1 or stage == 2
	ember.visible = stage == 3
	flame.visible = stage == 3
	_ritual_stage = ItemFx.show_ritual(self, _ritual_stage, stage, ember, flame)
	if stage == 3 and fire_sound.stream != null and not fire_sound.playing:
		fire_sound.play()


func _add_ambience(owl_perches: Array[Vector3]) -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.bus = &"Ambience"
	wind.volume_db = -20.0
	add_child(wind)
	if wind.stream != null:
		wind.play()
	drone = AudioStreamPlayer.new()
	drone.stream = Audio.drone()
	drone.bus = &"Ambience"
	drone.volume_db = -26.0
	add_child(drone)
	drone.play()
	fire_sound = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/fire.ogg")), -8.0, 13.0, grave_at, &"Ambience")
	radio_sound = _ambience_loop("radio_am", -10.0, 16.0, Vector3(-3.0, 1.15, 15.6), 3.0)
	_ambience_loop("power_hum", -16.0, 14.0, Vector3(3.3, 3.8, 10.9), 2.5)
	_ambience_loop("power_hum", -16.0, 14.0, Vector3(16.8, 3.8, -0.9), 2.5)
	if not owl_perches.is_empty():
		var owl := Audio.spatial(self, Audio.clip("res://assets/audio/owl.ogg"), -12.0, 45.0, owl_perches[0], &"Ambience")
		_repeat_sound(owl, 18.0, 38.0, _position_owl.bind(owl, owl_perches))
	var tick := Audio.spatial(self, Audio.clip("res://assets/audio/car_tick.ogg"), -14.0, 10.0,
		grounded(Vector3(-3.0, 0.85, 17.8)), &"Ambience")
	_repeat_sound(tick, 4.0, 11.0)
	var creak := Audio.clip("res://assets/audio/creak.ogg")
	if creak == null:
		return
	for at: Vector3 in [Vector3(-8.5, 1.4, 4.0), Vector3(-11.4, 2.6, -1.3),
			Vector3(10.0, 2.6, -5.3), Vector3(13.7, 3.65, -9.9)]:
		creak_sources.append(Audio.spatial(self, creak, -10.0, 14.0, at, &"Ambience"))
	creak_clock = Timer.new()
	creak_clock.one_shot = true
	creak_clock.timeout.connect(_play_creak)
	add_child(creak_clock)
	creak_clock.start(randf_range(8.0, 19.0))


func _ambience_loop(clip_name: String, volume: float, reach: float, at: Vector3, unit_size: float) -> AudioStreamPlayer3D:
	var stream := Audio.loop(Audio.clip("res://assets/audio/%s.ogg" % clip_name))
	var source := Audio.spatial(self, stream, volume, reach, grounded(at), &"Ambience", 0.0, unit_size)
	if stream != null:
		source.play()
	return source


func _position_owl(source: AudioStreamPlayer3D, perches: Array[Vector3]) -> void:
	source.position = perches.pick_random()


func _repeat_sound(source: AudioStreamPlayer3D, minimum: float, maximum: float, prepare := Callable()) -> void:
	if source.stream == null:
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.timeout.connect(func() -> void:
		if prepare.is_valid():
			prepare.call()
		source.play()
		timer.start(randf_range(minimum, maximum)))
	source.add_child(timer)
	timer.start(randf_range(minimum, maximum))


func _play_creak() -> void:
	var source: AudioStreamPlayer3D = creak_sources.pick_random()
	source.pitch_scale = randf_range(0.84, 1.14)
	source.play()
	creak_clock.start(randf_range(8.0, 19.0))


func flicker_porch(phase: float, ghost_at: Vector3, manifested: bool) -> void:
	var power := Atmosphere.flicker(phase, porch_lamp.global_position.distance_to(ghost_at), manifested)
	porch_lamp.light_energy = PORCH_ENERGY * power
	porch_shaft.light_energy = PORCH_SHAFT_ENERGY * power
	porch_shaft.light_volumetric_fog_energy = PORCH_SHAFT_FOG_ENERGY * power
	porch_beam.set_shader_parameter(&"strength", PORCH_SHAFT_OPACITY * power)
	porch_glass.emission_energy_multiplier = 1.7 * power


func _building(center: Vector3, size: Vector2, height: float, barn: bool) -> void:
	var wall := 0.24
	var door := 3.25 if barn else 2.2
	var door_height := 3.05 if barn else 2.2
	var color := BARN_WOOD if barn else WOOD
	var rise := 2.0 if barn else 1.6
	var floor_size := Vector3(size.x, 0.1, size.y)
	_box(center - Vector3.UP * 0.041, floor_size, TRIM if barn else Color("#938375"),
		false, "wood" if barn else "wood_floor")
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
		wear.stain(center + Vector3(wing_x, 0.12, facade + 0.167), Vector2(wing * 0.93, 0.23),
			Vector3.ZERO, Color("#465036"), side * 2.0)
		if barn:
			wear.stain(center + Vector3(wing_x, 0.88, facade + 0.127), Vector2(wing * 0.93, 1.52),
				Vector3.ZERO, Color("#392c23"), side * 5.0)
			for i in range(8):
				var slat_x := side * (door / 2 + 0.25 + i * 0.33)
				_box(center + Vector3(slat_x, height * 0.53, facade + 0.14), Vector3(0.047, height * 0.91, 0.055), TRIM, false, "wood")
		else:
			_siding(center + Vector3(wing_x, 0, facade + 0.14), wing, height, 0.0, true)
			_siding(center + Vector3(x + side * 0.14, 0, 0), size.y, height, side * PI * 0.5)
			_foundation(center + Vector3(wing_x, 0, facade + 0.16), wing, 0.0)
			_foundation(center + Vector3(x + side * 0.15, 0, 0), size.y, side * PI * 0.5)
		_box(center + Vector3(x, height / 2, facade + 0.06), Vector3(0.23, height, 0.34), TRIM, false, "wood")
		_box(center + Vector3(side * (door / 2 + 0.08), door_height / 2, facade + 0.11), Vector3(0.16, door_height, 0.28), TRIM, false, "wood")
		var slope_length := Vector2(roof_span, rise).length()
		var panel := _box(center + Vector3(side * roof_span / 2, height + rise / 2, 0), Vector3(slope_length, 0.18, size.y + 0.9), ROOF, false, "metal" if barn else "roof")
		panel.rotation.z = -side * tilt
		if not barn:
			_shingle_roof(panel.transform, slope_length, size.y + 0.9)
		for z in [-facade - 0.45, facade + 0.45]:
			var fascia := _box(center + Vector3(side * roof_span / 2, height + rise / 2, z), Vector3(slope_length, 0.22, 0.12), TRIM, false, "wood")
			fascia.rotation.z = -side * tilt
		if barn:
			var leaf := _box(center + Vector3(side * 0.58 * door, door_height / 2, facade + 0.22), Vector3(1.25, door_height, 0.16), BARN_WOOD.darkened(0.26), false, "wood")
			leaf.rotation.y = side * 0.30
			_box(leaf.position + Vector3(0, 0.75, 0.11), Vector3(1.14, 0.13, 0.12), TRIM, false, "wood")
			_box(leaf.position + Vector3(0, -0.75, 0.11), Vector3(1.14, 0.13, 0.12), TRIM, false, "wood")
			for slope in [-1.0, 1.0]:
				var brace := _box(leaf.position + Vector3(0, 0, 0.16), Vector3(0.115, 2.78, 0.09), TRIM, false, "wood")
				brace.rotation.z = slope * 0.39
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
	if not barn:
		for i in range(20):
			var x := (i - 9.5) * 0.42
			var y := rise * (1.0 - absf(x) / (size.x * 0.50)) - 0.06
			_box(center + Vector3(x, height + y * 0.5, size.y / 2 + 0.123), Vector3(0.023, y, 0.046),
				TRIM.darkened((i % 4) * 0.028), false, "wood")
		_box(center + Vector3(0, height + 0.57, size.y / 2 + 0.17), Vector3(0.92, 0.49, 0.11), TRIM, false, "wood")
		for i in range(5):
			_box(center + Vector3(0, height + 0.39 + i * 0.08, size.y / 2 + 0.245), Vector3(0.79, 0.033, 0.05), WOOD, false, "wood")
	_box(center + Vector3(0, door_height + 0.08, size.y / 2 + 0.13), Vector3(door + 0.35, 0.15, 0.3), TRIM, false, "wood")
	_box(center + Vector3(0, (height + door_height) / 2, size.y / 2), Vector3(door, height - door_height, wall), color, true, "wood")
	if barn:
		_box(center + Vector3(0, height - 0.06, -1.48), Vector3(size.x, 0.17, 3.9), TRIM, true, "wood")
		for x in [-3.65, -1.8, 1.8, 3.65]:
			_box(center + Vector3(x, height - 0.21, -1.38), Vector3(0.19, 0.22, 4.1), TRIM, false, "wood")
		for z in [-0.85, 2.75]:
			_box(center + Vector3(0, height - 0.30, z), Vector3(size.x, 0.25, 0.22), WOOD, false, "wood")
			_box(center + Vector3(0, height + rise * 0.36, z), Vector3(0.18, rise * 0.93, 0.18), TRIM, false, "wood")
			for side in [-1.0, 1.0]:
				var rafter := _box(center + Vector3(side * roof_span / 2, height + rise / 2 - 0.20, z),
					Vector3(Vector2(roof_span, rise).length(), 0.20, 0.18), TRIM, false, "wood")
				rafter.rotation.z = -side * tilt
		var loft := center + Vector3(0, height + 0.53, size.y / 2 + 0.14)
		_box(loft, Vector3(1.72, 0.93, 0.09), Color("#17171a"))
		for x in [-0.88, 0.88]:
			_box(loft + Vector3(x, 0, 0.11), Vector3(0.16, 1.02, 0.12), TRIM, false, "wood")
		for y in [-0.51, 0.51]:
			_box(loft + Vector3(0, y, 0.12), Vector3(1.94, 0.17, 0.22), WOOD, false, "wood")
		_lantern(center + Vector3(-2.28, 2.8, size.y / 2 + 0.29), 2.4)
	else:
		_box(center + Vector3(0, height - 0.08, 0), Vector3(size.x, 0.15, size.y), ROOF, true, "wood")
		_house_lining(center, size, height, wall, door, door_height)
		var porch_z := size.y / 2 + 0.79
		_box(center + Vector3(0, 0.034, porch_z), Vector3(7.8, 0.067, 1.66), TRIM, false, "wood")
		for i in range(21):
			_box(center + Vector3((i - 10) * 0.355, 0.070, porch_z), Vector3(0.344, 0.028, 1.64),
				WOOD.darkened((i % 5) * 0.033), false, "wood")
		for i in range(2):
			var edge := 5.68 + i * 0.24
			var y := 0.05 - i * 0.048
			_box(center + Vector3(0, y, edge), Vector3(2.35 + i * 0.15, 0.095, 0.30), WOOD, false, "wood")
			wear.stain(center + Vector3(-0.26 + i * 0.57, y + 0.049, edge), Vector2(1.46, 0.28),
				Vector3(-PI / 2, 0, 0), Color("#424a34"), i * 0.7)
		var porch_roof := _box(center + Vector3(0, 2.59, porch_z), Vector3(8.0, 0.17, 1.85), ROOF, false, "metal")
		porch_roof.rotation_degrees.x = 7
		for i in range(15):
			var rafter := _box(center + Vector3((i - 7) * 0.52, 2.465, porch_z),
				Vector3(0.075, 0.11, 1.89), TRIM, false, "wood")
			rafter.rotation.x = porch_roof.rotation.x
		_box(center + Vector3(0, 2.43, porch_z + 0.91), Vector3(8.08, 0.18, 0.13), TRIM, false, "wood")
		porch_lamp = _lantern(center + Vector3(1.41, 2.02, size.y / 2 + 0.32), PORCH_ENERGY, true)
		_lantern(center + Vector3(-1.5, 2.14, size.y / 2 - 1.2), 1.8)
		var chimney := center + Vector3(-2.7, height + 1.34, 0.9)
		_box(chimney, Vector3(0.61, 2.5, 0.67), Color("#7e6056"), false, "brick")
		_box(chimney + Vector3.UP * 1.28, Vector3(0.73, 0.16, 0.81), STONE, false, "stone")
		_box(chimney + Vector3.UP * 1.42, Vector3(0.51, 0.12, 0.57), Color("#443a37"), false, "brick")
		_siding(center + Vector3(0, 0, -size.y / 2 - 0.14), size.x, height, PI)
		_foundation(center + Vector3(0, 0, -size.y / 2 - 0.14), size.x, PI)


func _siding(base: Vector3, width: float, height: float, yaw: float, window := false) -> void:
	var direction := Basis(Vector3.UP, yaw)
	for row in range(15):
		var y := 0.43 + row * (height - 0.43) / 15.0
		var plank_height := 0.188
		var color := WOOD.lightened((row % 5) * 0.023).darkened(0.04)
		var split := sin(row * 2.36) * width * 0.18
		var spans := [Vector2(-width * 0.5, split - 0.012), Vector2(split + 0.012, width * 0.5)]
		if window and y > 1.20 and y < 2.62:
			spans = [Vector2(-width * 0.5, -0.61), Vector2(0.61, width * 0.5)]
		for span: Vector2 in spans:
			var plank := _box(base + direction * Vector3((span.x + span.y) * 0.5, y, 0.012),
				Vector3(span.y - span.x, plank_height, 0.065), color, false, "wood")
			plank.rotation = Vector3(-0.11, yaw, 0)


func _foundation(base: Vector3, width: float, yaw: float) -> void:
	var direction := Basis(Vector3.UP, yaw)
	var stone := SphereMesh.new()
	stone.radial_segments = 7
	stone.rings = 3
	for row in range(2):
		var cursor := -width * 0.5 + row * 0.12
		var index := 0
		while cursor < width * 0.5 - 0.13:
			var length := minf(width * 0.5 - cursor, 0.37 + 0.20 * absf(sin(index * 2.39 + row * 1.40)))
			var at := base + direction * Vector3(cursor + length * 0.5, 0.085 + row * 0.16, 0.016)
			var piece := _mesh(stone, at, STONE.darkened((index % 4) * 0.045), "stone")
			piece.scale = Vector3(length + 0.012, 0.205, 0.16 + 0.05 * sin(index * 2.13))
			piece.rotation = Vector3(0, yaw, 0.09 * cos(index * 1.9))
			cursor += length
			index += 1


func _shingle_roof(panel: Transform3D, width: float, depth: float) -> void:
	var batches: Array[Array] = [[], [], []]
	var tiles := RandomNumberGenerator.new()
	tiles.seed = 11120 if panel.origin.x > -8.0 else 98765
	var courses := 14
	var pitch := width / courses
	for row in range(courses):
		var start := -depth * 0.5 + (row % 2) * 0.21
		var z := start - (0.42 if row % 2 else 0.0)
		while z < depth * 0.5 - 0.02:
			var length := tiles.randf_range(0.30, 0.52)
			var left := maxf(-depth * 0.5, z)
			var right := minf(depth * 0.5, z + length)
			if right - left > 0.025:
				var scale := Vector3(pitch + 0.035, tiles.randf_range(0.026, 0.071), right - left - 0.012)
				var x := (row + 0.5) * pitch - width * 0.5
				var offset := Vector3(x, 0.10, (left + right) * 0.5)
				batches[tiles.randi_range(0, 2)].append(panel * Transform3D(Basis.from_scale(scale), offset))
			z += length
	for variant in range(batches.size()):
		var shingle := BoxMesh.new()
		shingle.size = Vector3.ONE
		shingle.material = _material(ROOF.lightened(variant * 0.038), "roof")
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = shingle
		instances.instance_count = batches[variant].size()
		for i in range(instances.instance_count):
			instances.set_instance_transform(i, batches[variant][i])
		var course := MultiMeshInstance3D.new()
		course.name = "RoofShingles_%d_%d" % [int(panel.origin.x), variant]
		course.multimesh = instances
		add_child(course)


func _house_lining(center: Vector3, size: Vector2, height: float, wall: float, door: float, door_height: float) -> void:
	var interior := size - Vector2.ONE * wall
	var wing := (interior.x - door) * 0.5
	var front := center + Vector3.BACK * interior.y * 0.5
	_house_wall(center + Vector3.FORWARD * interior.y * 0.5, interior.x, height, 0.0)
	for side: float in [-1.0, 1.0]:
		_house_wall(center + Vector3.RIGHT * side * interior.x * 0.5, interior.y, height, -side * PI * 0.5)
		_house_wall(front + Vector3.RIGHT * side * (door + wing) * 0.5, wing, height, PI)
	_box(front + Vector3(0, (height + door_height) * 0.5, -0.012),
		Vector3(door, height - door_height, 0.024), PLASTER, false, "plaster")
	for x in [-door * 0.5 - 0.055, door * 0.5 + 0.055]:
		_box(front + Vector3(x, door_height * 0.5, -0.036), Vector3(0.11, door_height, 0.08), TRIM, false, "wood_floor")
	for z in [-2.64, -0.95, 0.80, 2.59]:
		_box(center + Vector3(0, height - 0.24, z), Vector3(interior.x, 0.24, 0.18), WAINSCOT, false, "wood")


func _house_wall(at: Vector3, width: float, height: float, yaw: float) -> void:
	const BAND := 1.1
	var inward := Vector3.BACK.rotated(Vector3.UP, yaw)
	var plaster := _box(at + inward * 0.012 + Vector3.UP * ((height + BAND) * 0.5),
		Vector3(width, height - BAND, 0.024), PLASTER, false, "plaster")
	plaster.rotation.y = yaw
	var panels := _box(at + inward * 0.02 + Vector3.UP * (BAND * 0.5), Vector3(width, BAND, 0.04),
		WAINSCOT, false, "wood_floor")
	panels.rotation.y = yaw
	for y: float in [0.069, BAND, height - 0.20]:
		var trim := _box(at + inward * 0.044 + Vector3.UP * y, Vector3(width, 0.11 if y < 0.1 else 0.075, 0.05),
			TRIM, false, "wood")
		trim.rotation.y = yaw


func _lantern(at: Vector3, energy: float, porch := false) -> OmniLight3D:
	for y in [-0.13, 0.13]:
		_box(at + Vector3.UP * y, Vector3(0.22, 0.06, 0.21), METAL, false, "metal")
	for x in [-0.09, 0.09]:
		for z in [-0.08, 0.08]:
			_box(at + Vector3(x, 0, z), Vector3(0.025, 0.26, 0.024), METAL)
	var pane := _box(at, Vector3(0.15, 0.23, 0.15), Color("#efa866"))
	_glow(pane, Color("#ffae61"), 1.7)
	if porch:
		porch_glass = pane.material_override as StandardMaterial3D
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, -0.08, 0.19)
	light.light_color = Color("#ffab65")
	light.light_energy = energy
	light.light_volumetric_fog_energy = 0.42 if porch else 0.08
	light.omni_range = 5.8
	Atmosphere.fade_light(light, 13.0)
	add_child(light)
	return light


func _window(at: Vector3) -> void:
	_box(at, Vector3(1.33, 1.40, 0.11), Color("#342c29"), false, "wood")
	for x in range(3):
		for y in range(3):
			var pane := _box(at + Vector3((x - 1) * 0.38, (y - 1) * 0.40, 0.071),
				Vector3(0.33, 0.35, 0.03), Color("#966c44").darkened(((x + y * 2) % 4) * 0.105))
			_glow(pane, Color("#cf905e").darkened((y % 3) * 0.12), 0.73)
	for x in [-0.59, -0.19, 0.19, 0.59]:
		_box(at + Vector3(x, 0, 0.08), Vector3(0.07, 1.33, 0.13), TRIM, false, "wood")
	for y in [-0.62, -0.20, 0.20, 0.62]:
		_box(at + Vector3(0, y, 0.08), Vector3(1.23, 0.07, 0.13), TRIM, false, "wood")
	_box(at + Vector3(0, 0.70, 0.10), Vector3(1.48, 0.11, 0.23), WOOD, false, "wood")
	_box(at + Vector3(0, -0.66, 0.10), Vector3(1.36, 0.11, 0.25), WOOD, false, "wood")
	var light := OmniLight3D.new()
	light.position = at + Vector3.FORWARD * -0.19
	light.light_color = Color("#b18a61")
	light.light_energy = 0.43
	light.light_volumetric_fog_energy = 0.22
	light.omni_range = 3.2
	Atmosphere.fade_light(light, 10.0)
	add_child(light)


func _house_furniture(at: Vector3, props: Detail) -> void:
	_box(at + Vector3.UP * 0.78, Vector3(0.44, 1.54, 1.24), WOOD.darkened(0.12), true, "wood")
	for z in [-0.30, 0.30]:
		_box(at + Vector3(0.23, 0.78, z), Vector3(0.05, 1.32, 0.54), TRIM, false, "wood")
		_cylinder(at + Vector3(0.27, 0.83, z * 0.44), 0.026, 0.033, 0.06, METAL, 8).rotation.z = PI / 2.0
	props._place("rockingchair_01", Vector3(-10.16, FLOOR_TOP, 2.35), 1.07, 1, PI * 0.66)
	props._place("wooden_bookshelf_worn", Vector3(-11.93, FLOOR_TOP, -0.47), 1.83, 1, PI * 0.5)


func _dress_interiors(props: Detail) -> void:
	props._place("painted_wooden_chair_01", Vector3(-8.15, 0.02, -1.38), 1.03, 1, 1.2)
	props._place("painted_wooden_chair_01", Vector3(-5.9, 0.02, -1.64), 1.03, 1, -1.25)
	var lower_crate := props._place("wooden_crate_02", Vector3(-10.8, 0.02, -2.18), 0.85, 0, 0.25)
	var upper_crate := props._place("wooden_crate_02", Vector3(-10.87, 0.68, -2.19), 0.66, 0, -0.18)
	props.seat_crate_stack(lower_crate, upper_crate, FLOOR_TOP - 0.02)
	props._place("wooden_lantern_01", Vector3(-7.32, 1.19, -1.95), 0.32, 1, 0.3)
	props._place("jug_01", Vector3(-7.79, 1.19, -1.84), 0.22, 1, -0.42)
	_interior_light(grounded(Vector3(-7.30, 1.49, -1.84)), 3.1, 5.3)
	for index in range(3):
		var at := Vector3(-9.12 + index * 1.08, 1.44 + sin(index * 1.8) * 0.23, -2.822)
		var portrait := props._place("fancy_picture_frame_01", at, [0.52, 0.63, 0.48][index], 1, 0.0)
		if portrait != null:
			portrait.rotation.z = [0.055, -0.032, 0.025][index]
	_corner_web(grounded(Vector3(-12.29, 2.96, -2.81)), 1.0)
	wear.stain(grounded(Vector3(-11.95, 0.54, -2.873)), Vector2(0.84, 0.94), Vector3.ZERO, Color("#342f27"), 7.0)

	lower_crate = props._place("wooden_crate_02", Vector3(7.0, 0.02, -10.55), 1.08, 0, -0.19)
	upper_crate = props._place("wooden_crate_02", Vector3(7.1, 0.86, -10.51), 0.68, 0, 0.37)
	props.seat_crate_stack(lower_crate, upper_crate, FLOOR_TOP - 0.02)
	props._place("wine_barrel_01", Vector3(12.83, 0.02, -6.72), 1.06, 1, 0.3)
	props._place("wine_barrel_01", Vector3(13.53, 0.02, -7.58), 0.89, 1, 1.6)
	props._place("wooden_bucket_01", Vector3(11.92, FLOOR_TOP, -8.79), 0.44, 1, 0.55)
	props._place("wooden_lantern_01", Vector3(9.18, 2.37, -8.42), 0.43, 1, -0.2)
	_timber(grounded(Vector3(9.18, 2.77, -8.42)), grounded(Vector3(9.18, 4.31, -8.42)), 0.013, 1.0, METAL, "metal")
	_interior_light(grounded(Vector3(9.18, 2.44, -8.36)), 3.6, 6.7)
	for i in range(3):
		var tool := grounded(Vector3(13.46 + i * 0.30, 0.02, -10.57))
		var handle := tool + Vector3(0.12 - i * 0.1, 1.66 - i * 0.12, -0.58)
		_timber(tool, handle, 0.031, 0.9, WOOD, "wood")
		var blade := _box(handle + Vector3.UP * 0.14, Vector3(0.26, 0.31, 0.04), METAL, false, "metal")
		blade.rotation.x = -0.28
	_corner_web(grounded(Vector3(5.72, 3.72, -11.32)), 1.38)
	wear.stain(grounded(Vector3(13.24, 0.85, -11.372)), Vector2(1.76, 1.49), Vector3.ZERO, Color("#3b3328"), 5.0)


func _interior_light(at: Vector3, energy: float, reach: float) -> void:
	var lamp := _cylinder(at, 0.055, 0.058, 0.10, Color("#e89b52"), 10)
	_glow(lamp, Color("#ffbc64"), 1.9)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0.08, 0.08, 0.16)
	light.light_color = Color("#ffad65")
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = true
	light.light_size = 0.12
	light.shadow_blur = 1.6
	Atmosphere.fade_light(light, 13.0)
	add_child(light)


func _corner_web(at: Vector3, size: float) -> void:
	var color := Color("#858479")
	for i in range(5):
		var angle := i * PI / 8.0
		var ray := Vector3(cos(angle), -sin(angle), cos(angle) * 0.28) * size
		_timber(at, at + ray, 0.0025, 0.88, color)
		if i == 4:
			break
		var next := Vector3(cos(angle + PI / 8.0), -sin(angle + PI / 8.0), cos(angle + PI / 8.0) * 0.28) * size
		for reach: float in [0.24, 0.47, 0.73]:
			_timber(at + ray * reach, at + next * reach, 0.0022, 1.0, color)


func _table(at: Vector3) -> void:
	_box(at + Vector3(0, 1.06, 0), Vector3(1.45, 0.18, 0.8), WOOD, true, "wood")
	for x in [-0.58, 0.58]:
		for z in [-0.28, 0.28]:
			_box(at + Vector3(x, 0.48, z), Vector3(0.12, 0.96, 0.12), TRIM, false, "wood")


func _car() -> void:
	_collision(self, Vector3(-3, 0.65, 16.43), Vector3(1.94, 0.63, 4.40))
	_collision(self, Vector3(-3, 1.25, 16.38), Vector3(1.49, 0.59, 1.23))
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(-3 + side * 0.68, 0.75, 18.78)
		beam.rotation_degrees = Vector3(-6, 180, 0)
		beam.light_color = Color("#ffe2bc")
		beam.light_energy = 6.2
		beam.light_volumetric_fog_energy = 2.2
		beam.spot_range = 19
		beam.spot_angle = 16
		Atmosphere.fade_light(beam, 26.0)
		add_child(beam)
		headlights.append(beam)
		Atmosphere.add_beam(beam, 11.8, 0.08)

	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, -PI / 2.0, Vector3.AXIS_Z, 4.6, CAR_ORIGIN):
			model.name = "maverick_v8_gt"
			add_child(model)
			_add_pentagram(model)
			return
		model.free()
	_sedan_fallback()


func _add_pentagram(model: Node3D) -> void:
	var pendant := Node3D.new()
	pendant.name = "RearviewPentagram"
	pendant.position = Vector3(0.087, 0.266, 0)
	pendant.rotation.y = PI / 2.0
	model.add_child(pendant)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#ad9a78")
	metal.metallic = 0.67
	metal.roughness = 0.32
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0091
	ring.outer_radius = 0.010
	ring.rings = 24
	ring.ring_segments = 8
	var rim := MeshInstance3D.new()
	rim.mesh = ring
	rim.material_override = metal
	rim.rotation.x = PI / 2.0
	pendant.add_child(rim)
	for i in 5:
		var start := Vector3.UP.rotated(Vector3.BACK, TAU * i / 5.0) * ring.inner_radius
		var end := Vector3.UP.rotated(Vector3.BACK, TAU * (i + 2) / 5.0) * ring.inner_radius
		_pentagram_link(pendant, start, end, 0.00057, metal)
	_pentagram_link(pendant, Vector3.UP * ring.outer_radius, Vector3.UP * 0.028, 0.00039, metal)


func _pentagram_link(pendant: Node3D, start: Vector3, end: Vector3, radius: float, metal: StandardMaterial3D) -> void:
	var wire := CylinderMesh.new()
	wire.height = start.distance_to(end)
	wire.bottom_radius = radius
	wire.top_radius = radius
	wire.radial_segments = 8
	wire.rings = 0
	var link := MeshInstance3D.new()
	link.mesh = wire
	link.material_override = metal
	link.position = (start + end) / 2.0
	link.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
	pendant.add_child(link)


func _sedan_fallback() -> void:
	var chrome := Color("#938f8d")
	var glass := Color("#32424e")
	var paint := _material(Color("#25262b")).duplicate() as StandardMaterial3D
	paint.roughness = 0.28
	paint.metallic = 0.20
	paint.clearcoat_enabled = true
	paint.clearcoat = 0.28
	paint.clearcoat_roughness = 0.19
	var glazing := _material(glass).duplicate() as StandardMaterial3D
	glazing.roughness = 0.18
	glazing.metallic_specular = 0.84
	_sedan_shell([
		Vector4(14.36, 0.83, 0.94, 0.40), Vector4(14.55, 0.94, 0.99, 0.37),
		Vector4(15.18, 0.98, 0.96, 0.36), Vector4(16.20, 0.92, 0.97, 0.34),
		Vector4(17.30, 0.95, 0.99, 0.35), Vector4(18.44, 0.92, 0.94, 0.41),
		Vector4(18.67, 0.87, 0.90, 0.43)
	], paint)
	_sedan_shell([
		Vector4(15.29, 0.79, 1.01, 0.9), Vector4(15.78, 0.74, 1.52, 0.91),
		Vector4(16.96, 0.78, 1.50, 0.91), Vector4(17.56, 0.80, 0.99, 0.90)
	], glazing, true)
	_sedan_shell([
		Vector4(15.73, 0.67, 1.54, 1.49), Vector4(15.88, 0.72, 1.63, 1.52),
		Vector4(16.83, 0.72, 1.61, 1.50), Vector4(17.01, 0.67, 1.53, 1.49)
	], paint)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(-3, 0.46, 16.5 + side * 2.17), Vector3(1.95, 0.12, 0.19), chrome)
		var x := -3.0 + side * 0.97
		_box(Vector3(x, 0.77, 16.5), Vector3(0.045, 0.048, 3.92), chrome)
		_box(Vector3(x, 0.52, 16.5), Vector3(0.044, 0.03, 3.88), chrome)
		_box(Vector3(-3 + side * 0.774, 1.23, 16.37), Vector3(0.042, 0.55, 0.068), METAL)
		_box(Vector3(-3 + side * 0.79, 0.96, 16.38), Vector3(0.032, 0.033, 2.22), chrome)
		_box(Vector3(x, 0.87, 16.13), Vector3(0.052, 0.03, 0.18), chrome)
		_box(Vector3(x + side * 0.10, 1.06, 17.0), Vector3(0.28, 0.10, 0.13), METAL)
		for z in [15.25, 17.65]:
			_cylinder(Vector3(x, 0.37, z), 0.37, 0.37, 0.25, Color("#24252a"), 32).rotation.z = PI / 2.0
			_cylinder(Vector3(x + side * 0.131, 0.37, z), 0.225, 0.225, 0.030, Color("#6c6960"), 28).rotation.z = PI / 2.0
			_cylinder(Vector3(x + side * 0.148, 0.37, z), 0.193, 0.193, 0.034, chrome, 24).rotation.z = PI / 2.0
			_cylinder(Vector3(x + side * 0.17, 0.37, z), 0.105, 0.105, 0.045, METAL, 18).rotation.z = PI / 2.0
		var axle_x := -3.0 + side * 0.68
		for shift in [-0.11, 0.11]:
			var trim := _cylinder(Vector3(axle_x + shift, 0.75, 18.68), 0.108, 0.108, 0.095, chrome, 24)
			trim.rotation.x = PI / 2.0
			var lamp := _cylinder(Vector3(axle_x + shift, 0.75, 18.72), 0.087, 0.087, 0.095, CLUE, 24)
			lamp.rotation.x = PI / 2.0
			_glow(lamp, Color("#ffd8a5"), 2.1)
		_glow(_box(Vector3(axle_x, 0.75, 14.345), Vector3(0.35, 0.13, 0.07), Color("#571d22")), Color("#a42826"), 0.8)
	_box(Vector3(-3, 0.73, 18.68), Vector3(0.83, 0.17, 0.1), glass)
	for i in range(6):
		_box(Vector3(-3.35 + i * 0.14, 0.73, 18.74), Vector3(0.023, 0.16, 0.035), chrome)
	_box(TRUNK + Vector3(0, -0.10, 0.065), Vector3(0.18, 0.045, 0.065), chrome)


func _sedan_shell(profile: Array, material: StandardMaterial3D, cabin := false) -> void:
	var rings: Array[PackedVector3Array] = []
	for station: Vector4 in profile:
		var z := station.x
		var w := station.y
		var y := station.z
		var base := station.w
		var section := PackedVector3Array()
		var shoulder := 0.07 if cabin else 0.046
		for point: Vector2 in [
			Vector2(-w * 0.84, base), Vector2(-w, base + 0.055), Vector2(-w, y - shoulder),
			Vector2(-w * 0.86, y), Vector2(w * 0.86, y), Vector2(w, y - shoulder),
			Vector2(w, base + 0.055), Vector2(w * 0.84, base)
		]:
			section.append(Vector3(-3 + point.x, point.y, z))
		rings.append(section)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size() - 1):
		for j in range(8):
			var next := (j + 1) % 8
			for point: Vector3 in [rings[i][j], rings[i][next], rings[i + 1][j], rings[i][next], rings[i + 1][next], rings[i + 1][j]]:
				surface.add_vertex(point)
	for j in range(1, 7):
		for point: Vector3 in [rings[0][0], rings[0][j + 1], rings[0][j], rings[-1][0], rings[-1][j], rings[-1][j + 1]]:
			surface.add_vertex(point)
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.material_override = material
	add_child(mesh)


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
			var roughness_map := _texture(path + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.68
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match texture:
				"wood", "bark", "wood_floor":
					Surface.set_roughness(material, roughness_map, 0.82, 0.92)
				"plaster":
					Surface.set_roughness(material, roughness_map, 0.75, 0.93)
				"stone", "granite":
					Surface.set_roughness(material, roughness_map, 0.78, 0.90)
				"metal":
					material.metallic = 0.82
					Surface.set_roughness(material, roughness_map, 0.36, 0.48)
				_:
					if roughness_map != null:
						material.roughness = 1.0
						material.roughness_texture = roughness_map
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * (0.52 if texture == "ground" else 0.78)
			if texture == "wood_floor":
				material.uv1_scale = Vector3(0.58, 0.66, 0.86)
		_materials[key] = material
	return _materials[key]


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var texture: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			texture = ResourceLoader.load(path) as Texture2D
		if texture == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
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
	if not _box_meshes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_box_meshes[size] = box
	var shape := _box_meshes[size]
	var mesh := _mesh(shape, at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	return _shape_collision(parent, at, box)


func _shape_collision(parent: Node3D, at: Vector3, shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body


func _cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, sides: int, texture := "") -> MeshInstance3D:
	var key := Vector4(top, bottom, height, float(sides))
	if not _cylinder_meshes.has(key):
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = top
		cylinder.bottom_radius = bottom
		cylinder.height = height
		cylinder.radial_segments = sides
		cylinder.rings = 1
		_cylinder_meshes[key] = cylinder
	return _mesh(_cylinder_meshes[key], at, color, texture)


func _timber(from: Vector3, to: Vector3, radius: float, taper: float, color: Color, texture := "") -> void:
	var beam := _cylinder((from + to) / 2.0, radius * taper, radius, from.distance_to(to), color, 7, texture)
	beam.quaternion = Quaternion(Vector3.UP, from.direction_to(to))


func _creek_bridge() -> void:
	var center := Terrain.BRIDGE_CENTER
	var deck_top := Terrain.road_grade(center.y) + 0.10
	var at := Vector3(center.x, deck_top, center.y)
	for end: float in [-3.75, 3.75]:
		for row in range(3):
			for block in range(7):
				var offset := Vector3((block - 3) * 0.55 + (row % 2) * 0.12, -0.41 - row * 0.21, end)
				_box(at + offset, Vector3(0.53, 0.20, 0.72), STONE.darkened(0.08 * ((block + row) % 3)), false, "stone")
		_box(at + Vector3(0, -0.30, end), Vector3(4.06, 0.18, 0.87), TRIM, false, "wood")
	for x: float in [-1.39, 0.0, 1.39]:
		_box(at + Vector3(x, -0.22, 0), Vector3(0.24, 0.23, 9.30), TRIM, false, "wood")
	for plank in range(36):
		var z := (plank - 17.5) * 0.26
		var offset := sin(plank * 5.39) * 0.024
		_box(at + Vector3(offset, -0.072, z), Vector3(3.75, 0.144, 0.25),
			WOOD.darkened(0.095 * (plank % 4)), false, "wood")
		if plank % 2 == 0:
			for x: float in [-1.39, 1.39]:
				_cylinder(at + Vector3(x, 0.005, z), 0.026, 0.028, 0.011, METAL, 6, "metal")
	var deck := BoxShape3D.new()
	deck.size = Vector3(3.75, 0.15, 9.35)
	_shape_collision(self, at + Vector3.DOWN * 0.075, deck).name = "CreekBridgeDeck"
	for side: float in [-1.0, 1.0]:
		var x := side * 1.82
		for z: float in [-4.38, -2.19, 0, 2.19, 4.38]:
			_box(at + Vector3(x, 0.31, z), Vector3(0.16, 0.95, 0.16), TRIM, false, "wood")
			_box(at + Vector3(x, 0.80, z), Vector3(0.21, 0.075, 0.22), WOOD, false, "wood")
		for y: float in [0.33, 0.73]:
			_box(at + Vector3(x, y, 0), Vector3(0.12, 0.13, 9.01), WOOD, false, "wood")
		_collision(self, at + Vector3(x, 0.40, 0), Vector3(0.16, 0.82, 8.94))
	for i in range(26):
		var x := center.x + (i - 12.5) * 0.96
		var z := Terrain.creek_center_z(x) + (1.16 + 0.38 * sin(i * 6.18)) * (-1.0 if i % 2 == 0 else 1.0)
		var rock := _mesh(SphereMesh.new(), grounded(Vector3(x, 0.03, z)), STONE.darkened(0.22), "granite")
		rock.scale = Vector3(0.30 + (i % 4) * 0.10, 0.16 + (i % 3) * 0.10, 0.32)
	_moon_bounce(at + Vector3(-4.2, 4.9, 3.1), 16.0, 1.5)


func _gable(at: Vector3, half_width: float, depth: float, eave: float, rise: float, roof_color: Color) -> void:
	var span := Vector2(half_width, rise).length()
	var pitch := atan2(rise, half_width)
	for side: float in [-1.0, 1.0]:
		var roof := _box(at + Vector3(side * half_width * 0.5, eave + rise * 0.5, 0),
			Vector3(span, 0.11, depth), roof_color, true, "metal")
		roof.rotation.z = -side * pitch
		for rib in range(1, ceili(span / 0.16)):
			var t := rib * 0.16 / span
			var seam := _box(at + Vector3(side * half_width * t, eave + rise * (1.0 - t) + 0.058, 0),
				Vector3(0.028, 0.043, depth), roof_color.lightened(0.10), false, "metal")
			seam.rotation.z = -side * pitch
	_box(at + Vector3(0, eave + rise + 0.04, 0), Vector3(0.25, 0.11, depth + 0.08), ROOF, false, "metal")


func _generator_shed(atmosphere: Atmosphere) -> void:
	var center := Terrain.GENERATOR_CENTER
	var at := grounded(Vector3(center.x, 0, center.y))
	var floor_size := Vector3(4.7, 0.16, 3.9)
	_box(at + Vector3.UP * (FLOOR_TOP - floor_size.y * 0.5), floor_size,
		STONE.darkened(0.30), true, "granite").name = "GeneratorShedFloor"
	for x: float in [-2.22, 2.22]:
		_box(at + Vector3(x, 1.20, 0), Vector3(0.18, 2.39, 3.80), TRIM, true, "wood")
		for i in range(22):
			_box(at + Vector3(x + signf(x) * 0.10, 1.135, (i - 10.5) * 0.17), Vector3(0.052, 2.25, 0.13),
				ROOF.lightened(0.025 * (i % 5)), false, "metal")
		for z: float in [-1.83, 1.83]:
			_box(at + Vector3(x, 1.29, z), Vector3(0.23, 2.57, 0.23), WOOD, false, "wood")
	_box(at + Vector3(0, 1.195, -1.83), Vector3(4.4, 2.37, 0.16), TRIM, true, "wood")
	_box(at + Vector3(0, 2.18, 1.83), Vector3(4.42, 0.45, 0.18), WOOD, true, "wood")
	for i in range(22):
		var x := (i - 10.5) * 0.197
		if absf(x) < 0.99:
			continue
		_box(at + Vector3(x, 1.01, 1.84), Vector3(0.188, 2.01, 0.16),
			WOOD.darkened(0.08 * (i % 4)), true, "wood")
	for row in range(6):
		for z: float in [-1.83, 1.83]:
			_box(at + Vector3(0, 2.41 + row * 0.14, z), Vector3(3.97 - row * 0.65, 0.14, 0.14), TRIM, false, "wood")
	_gable(at, 2.55, 4.46, 2.40, 0.90, Color("#626265"))
	var door := _box(at + Vector3(1.37, 0.985, 2.02), Vector3(1.23, 1.92, 0.12), Color("#746956"), true, "wood")
	for y: float in [-0.65, 0.64]:
		_box(door.position + Vector3(0, y, 0.075), Vector3(1.16, 0.13, 0.064), TRIM, false, "wood").reparent(door)
	var handle := _box(door.position + Vector3(-0.44, 0, 0.12), Vector3(0.06, 0.16, 0.07), METAL, false, "metal")
	handle.reparent(door)
	door.rotation.y = -0.23
	var unit := at + Vector3(-0.54, FLOOR_TOP, -0.66)
	_box(unit + Vector3(0, 0.10, 0), Vector3(2.03, 0.20, 0.99), TRIM, true, "wood")
	_box(unit + Vector3(0, 0.53, 0), Vector3(1.64, 0.70, 0.86), Color("#687267"), true, "metal")
	_box(unit + Vector3(-0.28, 0.94, 0), Vector3(0.92, 0.16, 0.69), METAL, false, "metal")
	for i in range(9):
		_box(unit + Vector3(-0.72 + i * 0.106, 0.56, 0.44), Vector3(0.059, 0.32, 0.026), METAL, false, "metal")
	var flywheel := _cylinder(unit + Vector3(0.54, 0.54, 0.49), 0.27, 0.27, 0.13, METAL, 18, "metal")
	flywheel.rotation.x = PI / 2.0
	var hub := _cylinder(unit + Vector3(0.54, 0.54, 0.57), 0.096, 0.12, 0.065, STONE, 10, "metal")
	hub.rotation.x = PI / 2.0
	var pipe := unit + Vector3(0.61, 0.86, -0.26)
	_timber(pipe, pipe + Vector3(0, 0.75, 0), 0.061, 1.0, METAL, "metal")
	_timber(pipe + Vector3(0, 0.75, 0), pipe + Vector3(0, 0.75, -0.36), 0.061, 1.0, METAL, "metal")
	var drum := _cylinder(at + Vector3(1.35, FLOOR_TOP + 0.41, -0.76), 0.31, 0.31, 0.82, Color("#795141"), 20, "metal")
	_collision(drum, Vector3.ZERO, Vector3(0.58, 0.82, 0.58))
	for y: float in [-0.27, 0.26]:
		_cylinder(drum.position + Vector3.UP * y, 0.327, 0.327, 0.055, METAL, 20, "metal")
	var lamp := at + Vector3(-0.71, 2.16, 1.99)
	_lantern(lamp, 2.9)
	var shaft := atmosphere.add_shaft(lamp - Vector3.UP * 0.10, at + Vector3(-0.74, 0.07, 4.02),
		Color("#ffc482"), 0.74, 23.0, 3.4, 0.085)
	shaft.light_volumetric_fog_energy = 0.37
	var bounce := OmniLight3D.new()
	bounce.position = at + Vector3(0.18, 1.92, 0.49)
	bounce.omni_range = 4.5
	bounce.light_color = Color("#ffd397")
	bounce.light_energy = 0.85
	Atmosphere.fade_light(bounce, 12.0)
	add_child(bounce)
	_ambience_loop("power_hum", -14.0, 12.0, Vector3(center.x - 0.54, 0.72, center.y - 0.66), 1.6)


func _stable_and_silo() -> void:
	var center := Terrain.STABLE_CENTER
	var at := grounded(Vector3(center.x, 0, center.y))
	var stable := at + Vector3(-2.38, 0, 0)
	var floor_size := Vector3(8.12, 0.15, 6.65)
	_box(stable + Vector3.UP * (FLOOR_TOP - floor_size.y * 0.5), floor_size,
		TRIM, true, "wood_floor").name = "StableFloor"
	for x: float in [-3.97, 3.97]:
		_box(stable + Vector3(x, 1.335, 0), Vector3(0.20, 2.66, 6.42), TRIM, true, "wood")
		for board in range(22):
			_box(stable + Vector3(x + signf(x) * 0.12, 1.28, (board - 10.5) * 0.29),
				Vector3(0.052, 2.55, 0.27), WOOD.darkened(0.075 * (board % 5)), false, "wood")
	_box(stable + Vector3(0, 1.335, -3.20), Vector3(8.02, 2.65, 0.17), WOOD, true, "wood")
	for x: float in [-3.90, -1.32, 1.32, 3.90]:
		_box(stable + Vector3(x, 1.40, 3.15), Vector3(0.27, 2.81, 0.27), TRIM, true, "wood")
	_box(stable + Vector3(0, 2.64, 3.16), Vector3(8.22, 0.27, 0.30), TRIM, true, "wood")
	for row in range(8):
		for z: float in [-3.20, 3.20]:
			_box(stable + Vector3(0, 2.76 + row * 0.14, z), Vector3(7.96 - row * 1.01, 0.15, 0.18),
				WOOD.darkened(0.055 * (row % 4)), false, "wood")
	for x: float in [-1.32, 1.32]:
		for y: float in [0.37, 0.70, 1.04]:
			_box(stable + Vector3(x, y, -0.56), Vector3(0.13, 0.23, 5.23), WOOD, true, "wood")
		for z: float in [-2.2, 2.09]:
			_box(stable + Vector3(x, 0.685, z), Vector3(0.22, 1.35, 0.22), TRIM, true, "wood")
	_gable(stable, 4.35, 7.16, 2.74, 1.23, Color("#595456"))
	for offset: Vector3 in [Vector3(-2.80, 0.315, -2.35), Vector3(-2.77, 0.945, -2.31), Vector3(-2.80, 0.315, -1.3)]:
		var bale := stable + offset + Vector3.UP * FLOOR_TOP
		_box(bale, Vector3(1.12, 0.63, 0.91), Color("#9c854e"), true, "ground")
		for x: float in [-0.34, 0.34]:
			_box(bale + Vector3(x, 0, 0), Vector3(0.023, 0.642, 0.921), Color("#544739"))
	var props := Detail.new()
	props.name = "StableProps"
	add_child(props)
	for prop: Vector3 in [stable + Vector3(2.82, 0, -2.37), stable + Vector3(2.83, 0, 1.36)]:
		var barrel := prop.z > stable.z
		props._place("wine_barrel_01" if barrel else "wooden_crate_02",
			Vector3(prop.x, FLOOR_TOP, prop.z), 0.89, 1 if barrel else 0, 0.28)
	props.release_models()
	var silo := at + Vector3(4.73, 0, -0.77)
	_cylinder(silo + Vector3.UP * 0.16, 2.31, 2.38, 0.38, STONE, 24, "stone")
	var silo_wall := _cylinder(silo + Vector3.UP * 4.12, 2.16, 2.17, 7.85, TRIM, 24, "wood")
	silo_wall.name = "TimberSilo"
	var shape := CylinderShape3D.new()
	shape.radius = 2.29
	shape.height = 8.20
	_shape_collision(silo_wall, Vector3.DOWN * 0.03, shape)
	for i in range(48):
		var angle := (i + 0.5) * TAU / 48.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		var stave := _box(silo + radial * 2.15 + Vector3.UP * 4.13, Vector3(0.262, 7.59, 0.083),
			WOOD.darkened(0.058 * (i % 6)), false, "wood")
		stave.rotation.y = angle
	for y: float in [0.51, 1.58, 2.91, 4.26, 5.64, 6.96, 7.94]:
		_cylinder(silo + Vector3.UP * y, 2.214, 2.214, 0.094, Color("#545653"), 48, "metal")
	_cylinder(silo + Vector3.UP * 8.69, 0.29, 2.43, 1.32, Color("#5a5551"), 24, "metal")
	_cylinder(silo + Vector3.UP * 9.45, 0.13, 0.33, 0.24, ROOF, 14, "metal")
	for x: float in [-0.29, 0.29]:
		_box(silo + Vector3(x, 4.46, 2.34), Vector3(0.062, 7.52, 0.063), METAL, false, "metal")
		for y: float in [1.1, 3.55, 6.1, 8.01]:
			_box(silo + Vector3(x, y, 2.24), Vector3(0.10, 0.11, 0.27), METAL, false, "metal")
	for i in range(25):
		_box(silo + Vector3(0, 0.90 + 0.30 * i, 2.34), Vector3(0.63, 0.047, 0.051), ROOF, false, "metal")
	_moon_bounce(at + Vector3(1.3, 7.0, 6.5), 18.0, 1.85)


func _family_graveyard(atmosphere: Atmosphere) -> void:
	var center := Terrain.GRAVEYARD_CENTER
	var at := grounded(Vector3(center.x, 0, center.y))
	var corners: Array[Vector3] = [Vector3(-1.28, 0, 4.71), Vector3(-5.35, 0, 4.71),
		Vector3(-5.35, 0, -4.58), Vector3(5.35, 0, -4.58), Vector3(5.35, 0, 4.71), Vector3(1.28, 0, 4.71)]
	for i in range(1, corners.size()):
		_graveyard_fence(Vector3(at.x, 0, at.z) + corners[i - 1], Vector3(at.x, 0, at.z) + corners[i])
	var gate := grounded(Vector3(at.x, 0, at.z + 4.71))
	for x: float in [-1.24, 1.24]:
		_box(gate + Vector3(x, 0.12, 0), Vector3(0.64, 0.35, 0.65), STONE.darkened(0.20), true, "stone")
		for course in range(6):
			_box(gate + Vector3(x, 0.39 + course * 0.25, 0), Vector3(0.49, 0.241, 0.52),
				STONE.darkened(0.07 * (course % 3)), true, "granite")
		_box(gate + Vector3(x, 1.82, 0), Vector3(0.64, 0.12, 0.64), STONE, true, "granite")
		for i in range(6):
			var z := -(i + 0.35) * 0.17
			_box(gate + Vector3(x, 0.59, z), Vector3(0.044, 1.02, 0.034), METAL, false, "metal")
		for y: float in [0.25, 1.04]:
			_box(gate + Vector3(x, y, -0.45), Vector3(0.055, 0.055, 1.03), METAL, true, "metal")
	for i in range(13):
		var angle := (i + 0.5) * PI / 13.0
		var stone := _box(gate + Vector3(1.235 * cos(angle), 1.79 + 0.63 * sin(angle), 0),
			Vector3(0.29, 0.25, 0.36), STONE.darkened(0.08 * (i % 3)), true, "granite")
		stone.rotation.z = atan2(0.63 * cos(angle), -1.235 * sin(angle))
	var names: Array[String] = ["E. ALMEIDA", "M. ALMEIDA", "R. ALMEIDA", "J. ALMEIDA", "C. ALMEIDA", "L. ALMEIDA"]
	for i in range(names.size()):
		var marker := grounded(Vector3(at.x + (i % 3 - 1) * 2.80, 0, at.z + (0.72 if i < 3 else -2.47)))
		_family_marker(marker, i, names[i])
	var bench := grounded(Vector3(at.x + 3.91, 0, at.z + 2.68))
	for x: float in [-0.49, 0.49]:
		_box(bench + Vector3(x, 0.19, 0), Vector3(0.22, 0.42, 0.39), STONE, true, "granite")
	_box(bench + Vector3.UP * 0.46, Vector3(1.37, 0.13, 0.45), STONE.darkened(0.13), true, "granite")
	var urn := grounded(Vector3(at.x - 4.27, 0, at.z - 1.07))
	_cylinder(urn + Vector3.UP * 0.105, 0.18, 0.24, 0.23, STONE, 10, "granite")
	_cylinder(urn + Vector3.UP * 0.36, 0.25, 0.13, 0.29, STONE, 12, "granite")
	_cylinder(urn + Vector3.UP * 0.52, 0.29, 0.23, 0.087, STONE.darkened(0.16), 12, "granite")
	_moon_bounce(at + Vector3(-1.9, 4.9, 5.25), 16.0, 1.65)
	atmosphere.add_shaft(at + Vector3(-3.8, 6.6, -4.5), at + Vector3(0, 0.35, -0.5),
		Color("#adbfde"), 0.62, 19.0, 9.0, 0.072)


func _moon_bounce(at: Vector3, reach: float, energy: float) -> void:
	var moon := OmniLight3D.new()
	moon.position = at
	moon.omni_range = reach
	moon.light_color = Color("#a7bddf")
	moon.light_energy = energy
	moon.light_volumetric_fog_energy = 0.05
	Atmosphere.fade_light(moon, reach + 6.0)
	add_child(moon)


func _graveyard_fence(from: Vector3, to: Vector3) -> void:
	var span := from.distance_to(to)
	var pieces := ceili(span / 0.53)
	var along_x := absf(from.x - to.x) > 0.001
	var width := span / pieces
	for i in range(pieces):
		var base := grounded(from.lerp(to, (i + 0.5) / pieces))
		for course in range(2):
			var size := Vector3(width - 0.015, 0.21, 0.44) if along_x else Vector3(0.44, 0.21, width - 0.015)
			_box(base + Vector3.UP * (0.075 + course * 0.21), size,
				STONE.darkened(0.10 * ((i + course * 2) % 3)), false, "stone")
		for y: float in [0.48, 0.80]:
			var size := Vector3(width + 0.005, 0.055, 0.055) if along_x else Vector3(0.055, 0.055, width + 0.005)
			_box(base + Vector3.UP * y, size, METAL, false, "metal")
		for side: float in [-1.0, 1.0]:
			var rod := base + (Vector3.RIGHT if along_x else Vector3.BACK) * (0.24 * width * side)
			_box(rod + Vector3.UP * 0.63, Vector3(0.037, 0.59, 0.037), METAL, false, "metal")
			_cylinder(rod + Vector3.UP * 0.96, 0.0, 0.038, 0.10, METAL, 4)
		_collision(self, base + Vector3.UP * 0.50,
			Vector3(width, 1.12, 0.44) if along_x else Vector3(0.44, 1.12, width))


func _family_marker(at: Vector3, index: int, inscription: String) -> void:
	var granite := STONE.lightened(0.075 * (index % 3))
	var width := 0.58 + 0.061 * index
	_box(at + Vector3.UP * 0.095, Vector3(width + 0.25, 0.24, 0.52), Color("#616553"), true, "granite")
	var marker := Node3D.new()
	marker.name = "FamilyMarker"
	marker.position = at
	add_child(marker)
	var tablet := _box(at + Vector3.UP * 0.55, Vector3(width, 0.79, 0.20), granite, true, "granite")
	tablet.reparent(marker)
	match index:
		0:
			_box(at + Vector3.UP * 1.13, Vector3(0.20, 0.54, 0.19), granite, true, "granite").reparent(marker)
			_box(at + Vector3.UP * 1.16, Vector3(0.64, 0.17, 0.19), granite, true, "granite").reparent(marker)
		1:
			var taper := _cylinder(at + Vector3.UP * 1.27, 0.11, 0.27, 0.67, granite, 4, "granite")
			taper.rotation.y = PI / 4.0
			_collision(taper, Vector3.ZERO, Vector3(0.28, 0.67, 0.28))
			taper.reparent(marker)
			var crown := _cylinder(at + Vector3.UP * 1.68, 0.0, 0.11, 0.17, granite, 4, "granite")
			crown.rotation.y = PI / 4.0
			crown.reparent(marker)
		_:
			var rounded := _cylinder(at + Vector3.UP * 0.939, width * 0.5, width * 0.5,
				0.199, granite, 16, "granite")
			rounded.rotation.x = PI / 2.0
			var shape := CylinderShape3D.new()
			shape.radius = width * 0.5
			shape.height = 0.199
			_shape_collision(rounded, Vector3.ZERO, shape)
			rounded.reparent(marker)
			_box(at + Vector3(0, 0.26, 0.105), Vector3(width * 0.79, 0.075, 0.018),
				granite.darkened(0.24), false, "granite").reparent(marker)
	var label := Label3D.new()
	label.text = inscription
	label.font_size = 35
	label.pixel_size = 0.0022
	label.outline_size = 0
	label.shaded = true
	label.modulate = Color("#504e48")
	label.position = Vector3(0, 0.59 + 0.031 * (index % 3), 0.101)
	marker.add_child(label)
	_box(at + Vector3(0, 0.45, 0.104), Vector3(width * 0.46, 0.019, 0.009),
		granite.darkened(0.36), false, "granite").reparent(marker)
	marker.rotation = Vector3(0.026 * (index % 3 - 1), 0.052 * (index % 3 - 1), 0.028 * (index - 2))


func _power_line() -> void:
	var poles: Array[Vector3] = [
		Vector3(-15, 0, 73), Vector3(-5, 0, 59), Vector3(10.5, 0, 54.6),
		Vector3(10.5, 0, 38.5), Vector3(5.2, 0, 25.8), Vector3(3.3, 0, 10.9),
		Vector3(16.8, 0, -0.9), Vector3(27.7, 0, 13.5),
	]
	for i in range(poles.size()):
		poles[i] = grounded(poles[i])
	for at in poles:
		var height := 6.8
		var radius := 0.17
		_timber(at, at + Vector3.UP * height, radius, 0.68, TRIM, "wood")
		_collision(self, at + Vector3.UP * (height * 0.5), Vector3(radius * 2.0, height, radius * 2.0))
		_box(at + Vector3.UP * 6.56, Vector3(1.34, 0.15, 0.15), WOOD, false, "wood")
		for x in [-0.49, 0.49]:
			_cylinder(at + Vector3(x, 6.7, 0), 0.052, 0.07, 0.15, STONE, 8)
	for span in range(1, poles.size()):
		var near := poles[span - 1]
		var far := poles[span]
		for x in [-0.49, 0.49]:
			var last := near + Vector3(x, 6.77, 0)
			for i in range(1, 13):
				var t := i / 12.0
				var point := near.lerp(far, t) + Vector3(x, 6.77 - 1.05 * sin(t * PI), 0)
				_timber(last, point, 0.015, 1.0, METAL)
				last = point


func _entrance_sign() -> void:
	var at := grounded(Vector3(3.45, 0, 16.45))
	for x in [-0.68, 0.68]:
		var base := grounded(Vector3(at.x + x, -0.04, at.z))
		_box(base + Vector3.UP * 0.77, Vector3(0.16, 1.54, 0.17), TRIM, true, "wood")
	for i in range(3):
		var plank := _box(at + Vector3(0.015 * i, 0.94 + i * 0.17, 0.10),
			Vector3(1.72 - 0.044 * i, 0.16, 0.10), Color("#8d7867"), true, "wood")
		plank.rotation_degrees.z = -1.8 + i * 1.35
		for x in [-0.69, 0.69]:
			_cylinder(at + Vector3(x, 0.94 + i * 0.17, 0.153), 0.020, 0.020, 0.018, METAL, 6).rotation.x = PI / 2.0
	var lettering := Label3D.new()
	lettering.text = "PROPRIEDADE PRIVADA"
	lettering.font_size = 48
	lettering.pixel_size = 0.00158
	lettering.outline_size = 0
	lettering.modulate = Color("#b9ad91")
	lettering.position = at + Vector3(0.025, 1.10, 0.155)
	add_child(lettering)


func _grave_markers() -> void:
	var at := grounded(Vector3(grave_at.x - 2.2, -0.03, grave_at.z - 2.1))
	var upright := _box(at + Vector3.UP * 0.34, Vector3(0.16, 0.68, 0.17), STONE, false, "stone")
	upright.rotation_degrees.z = -9
	var arm := _box(at + Vector3(-0.035, 0.48, 0), Vector3(0.51, 0.13, 0.14), STONE, false, "stone")
	arm.rotation_degrees.z = -9
	var iron := Color("#534540")
	for i in range(13):
		if i in [2, 8]:
			continue
		var picket := grounded(Vector3(grave_at.x + (i - 5) * 0.35, 0.0, grave_at.z - 2.53))
		_box(picket + Vector3.UP * 0.43, Vector3(0.047, 0.86, 0.047), iron, false, "metal")
		_cylinder(picket + Vector3.UP * 0.92, 0.006, 0.06, 0.13, iron, 4, "metal")
	for y in [0.27, 0.65]:
		var fence := _box(grounded(Vector3(grave_at.x + 0.35, y, grave_at.z - 2.53)), Vector3(4.26, 0.047, 0.058), iron, false, "metal")
		fence.rotation.z = 0.028
	for offset: Vector2 in [Vector2(-2.25, 0.72), Vector2(2.45, -0.27), Vector2(2.92, -1.59)]:
		var base := grounded(Vector3(grave_at.x + offset.x, 0.0, grave_at.z + offset.y))
		var stone := _box(base + Vector3.UP * 0.32, Vector3(0.51, 0.66, 0.20), STONE.darkened(0.13), false, "granite")
		stone.rotation.z = offset.x * 0.051
		wear.stain(stone.position + Vector3(0.0, -0.15, 0.103), Vector2(0.41, 0.32),
			stone.rotation, Color("#596243"), offset.x)
		var cap := _cylinder(base + Vector3(-offset.x * 0.016, 0.65, 0), 0.25, 0.25, 0.21, STONE.darkened(0.13), 14, "granite")
		cap.rotation.x = PI / 2.0
	var obelisk := grounded(Vector3(grave_at.x + 1.93, 0, grave_at.z - 1.66))
	_box(obelisk + Vector3.UP * 0.15, Vector3(0.67, 0.28, 0.59), STONE, false, "stone")
	_cylinder(obelisk + Vector3.UP * 0.85, 0.11, 0.25, 1.19, STONE.darkened(0.2), 4, "granite")
	_cylinder(obelisk + Vector3.UP * 1.53, 0.008, 0.13, 0.17, STONE.darkened(0.2), 4, "granite")


func _wet_road() -> void:
	wear.puddle(Vector2(-2.24, 20.75), Vector2(1.38, 2.55), 1.0)
	wear.puddle(Vector2(-3.25, 22.45), Vector2(0.74, 1.28), 4.5)
	wear.puddle(Vector2(0.43, 22.85), Vector2(0.78, 1.62), 4.0)
	wear.puddle(Vector2(0.47, 16.75), Vector2(0.68, 1.87), 3.0)
	wear.puddle(Vector2(-0.86, 10.4), Vector2(0.68, 1.64), 6.0)
	wear.puddle(Vector2(-7.15, 6.94), Vector2(0.78, 0.45), 8.0)
	wear.puddle(Vector2(6.9, -3.93), Vector2(1.13, 0.57), 12.0)
	wear.puddle(Vector2(1.44, -6.42), Vector2(0.56, 1.34), 14.0)
	wear.puddle(Vector2(-9.3, 70.0), Vector2(0.87, 1.86), 16.0)
	wear.puddle(Vector2(-1.5, 58.3), Vector2(1.17, 0.65), 17.0)
	wear.puddle(Vector2(6.55, 54.1), Vector2(0.89, 1.04), 18.0)
	wear.puddle(Vector2(5.65, 41.3), Vector2(0.68, 1.68), 19.0)
	wear.puddle(Vector2(22.3, 17.8), Vector2(1.31, 0.63), 20.0)
	wear.puddle(Vector2(4.9, -33.6), Vector2(1.04, 1.61), 21.0)
	wear.puddle(Vector2(-5.2, -56.3), Vector2(1.10, 1.42), 22.0)
	wear.puddle(Vector2(-11.7, -74.5), Vector2(0.52, 1.18), 23.0)
	wear.puddle(Terrain.BRIDGE_CENTER, Vector2(15.0, 1.7), 25.0, Terrain.road_grade(Terrain.BRIDGE_CENTER.y) - 0.65)


func _fallen_timber() -> void:
	for pair: Vector4 in [Vector4(5.4, 8.6, 8.2, 6.9), Vector4(-15.2, 8.3, -17.6, 6.5),
			Vector4(10.9, -17.5, 7.8, -16.6), Vector4(17.4, -24.2, 19.5, -22.3),
			Vector4(-19.1, -49.7, -21.7, -53.1)]:
		var root := grounded(Vector3(pair.x, 0.23, pair.y))
		var end := grounded(Vector3(pair.z, 0.12, pair.w))
		var axis := root.direction_to(end)
		var side := axis.cross(Vector3.UP)
		var segment := root.lerp(end, 0.45) + Vector3.UP * 0.065
		_timber(root, segment, 0.23, 0.82, TRIM, "bark")
		_timber(segment, end, 0.189, 0.54, TRIM, "bark")
		for i in range(3):
			var joint := root.lerp(end, 0.25 + i * 0.23)
			var stump := joint + side * (-1.0 if i % 2 else 1.0) * (0.29 + i * 0.07) + Vector3.UP * 0.23 + axis * 0.23
			_timber(joint, stump, 0.077 - i * 0.014, 0.30, TRIM, "bark")
		for i in range(5):
			var bark_edge := root - axis * (0.006 + i * 0.0029) + side * i * 0.003
			var ring := Color("#a1876d") if i % 2 else Color("#705b4b")
			_timber(bark_edge, bark_edge - axis * 0.004, 0.193 - i * 0.033, 0.99, ring, "wood")


func set_headlight_power(power: float) -> void:
	for beam in headlights:
		beam.light_energy = headlight_energy * power
		beam.light_volumetric_fog_energy = 2.2 * power
		beam.visible = power > 0.02


func flicker_radio(volume: float, pitch := 1.0) -> void:
	if radio_sound != null:
		radio_sound.volume_db = volume
		radio_sound.pitch_scale = pitch
