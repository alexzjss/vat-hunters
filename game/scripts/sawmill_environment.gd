extends "res://scripts/farm.gd"

const YARD_CENTER := Vector2(24.0, 14.0)
const SHED_CENTER := Vector2(28.0, -14.0)
const SAWN_WOOD := Color("#6f5f52")
const RUST := Color("#765341")
const OLD_METAL := Color("#464a50")
const SAWDUST := Color("#88745b")
const PALE_WOOD := Color("#a78d70")
const DARK_WOOD := Color("#4f443d")
const CLEAR_AREAS: Array[Rect2] = [
	Rect2(-2, 4, 12, 7), Rect2(8, 8, 13, 8), Rect2(18, 8, 12, 9), Rect2(24, -8, 8, 20),
]


func _ready() -> void:
	var atmosphere := Atmosphere.new()
	atmosphere.name = "SawmillAtmosphere"
	add_child(atmosphere)
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	atmosphere.build(sky)
	_sawmill_fog(atmosphere)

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
	_wet_mud_road()

	var forest := Forest.new()
	forest.name = "Forest"
	forest.extra_clear_areas = CLEAR_AREAS
	add_child(forest)
	forest.populate(_material(Color("#675750"), "bark"))
	var landscape := Landscape.new()
	landscape.name = "MountainLandscape"
	add_child(landscape)
	landscape.build(_texture("res://assets/textures/granite_albedo.jpg"),
		_texture("res://assets/textures/granite_normal.jpg"), _texture("res://assets/textures/ground_albedo.jpg"))

	_timber_yard()
	_saw_shed(atmosphere)
	_power_and_sign()
	_reused_props()
	_add_sawmill_ambience()

	var detail := Detail.new()
	detail.name = "TerrainDetail"
	detail.extra_clear_areas = CLEAR_AREAS
	add_child(detail)
	detail.populate()


static func spawn_point(index := 0) -> Vector3:
	return grounded(Vector3(3.0 + index * 1.3, 0.05, 6.2))


func _sawmill_fog(atmosphere: Atmosphere) -> void:
	for mist: Array in [
		[Vector3(24, 0.42, 14), Vector3(6.8, 0.28, 5.4), 30, Vector2(8.8, 1.8)],
		[Vector3(28, 0.48, -14), Vector3(7.2, 0.34, 5.8), 32, Vector2(8.4, 1.7)],
		[Vector3(12, 0.52, 3), Vector3(5.8, 0.28, 4.8), 26, Vector2(6.7, 1.5)],
		[Vector3(34, 0.74, 1), Vector3(6.2, 0.42, 7.2), 24, Vector2(9.2, 2.1)],
	]:
		atmosphere._mist(mist[0], mist[1], mist[2], mist[3])
	atmosphere.add_shaft(Vector3(25.0, 5.9, -10.4), Vector3(27.5, 0.25, -14.5),
		Color("#ffc58d"), 1.65, 20.0, 7.2, 0.20).light_volumetric_fog_energy = 2.4
	atmosphere.add_shaft(Vector3(31.0, 6.4, -18.6), Vector3(27.0, 0.10, -13.8),
		Color("#9fbde0"), 0.90, 10.0, 10.5, 0.14).light_volumetric_fog_energy = 2.7


func _wet_mud_road() -> void:
	var spur: Array[Vector2] = [Vector2(-0.8, 5.8), Vector2(5.8, 8.4), Vector2(12.8, 11.4), Vector2(19.2, 13.0), Vector2(25.8, 10.0), Vector2(28.8, 2.0), Vector2(28.0, -7.0)]
	for i in range(1, spur.size()):
		_mud_segment(spur[i - 1], spur[i], 3.35, Color("#4c423a"))
		for side: float in [-0.82, 0.82]:
			_rut_segment(spur[i - 1], spur[i], side)
	for puddle: Array in [
		[Vector2(4.4, 7.6), Vector2(1.15, 0.52), 41.0], [Vector2(11.9, 10.6), Vector2(0.88, 0.48), 42.0],
		[Vector2(18.4, 13.2), Vector2(1.18, 0.64), 43.0], [Vector2(23.6, 11.4), Vector2(0.92, 0.50), 44.0],
		[Vector2(28.5, 2.8), Vector2(0.72, 1.26), 45.0], [Vector2(27.7, -6.2), Vector2(0.86, 1.18), 46.0],
		[Vector2(23.8, 15.6), Vector2(1.28, 0.54), 47.0], [Vector2(30.4, -11.4), Vector2(0.95, 0.50), 48.0],
	]:
		_road_puddle(puddle[0], puddle[1], puddle[2])
	for patch: Array in [
		[Vector3(22.0, 0.018, 12.2), Vector2(4.8, 3.5), Color("#6e5b45"), 2.0],
		[Vector3(27.7, 0.020, -12.7), Vector2(6.4, 4.2), Color("#62503f"), 3.0],
		[Vector3(21.4, 0.022, 16.7), Vector2(4.2, 2.6), Color("#75644e"), 4.0],
	]:
		wear.stain(grounded(patch[0]) + Vector3.UP * patch[0].y, patch[1], Vector3(-PI * 0.5, 0, 0), patch[2], patch[3])


func _road_puddle(center: Vector2, half_size: Vector2, seed: float) -> void:
	var highest := -INF
	for z in range(5):
		for x in range(5):
			var point := center + (Vector2(x, z) / 4.0 * 2.0 - Vector2.ONE) * half_size
			highest = maxf(highest, Terrain.height_at(point.x, point.y))
	wear.puddle(center, half_size, seed, highest + 0.04)


func _mud_segment(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	_ground_strip(from, to, width, color, 0.0, 0.018)


func _rut_segment(from: Vector2, to: Vector2, lateral: float) -> void:
	_ground_strip(from, to, 0.34, Color("#3a332e"), lateral, 0.026)


func _ground_strip(from: Vector2, to: Vector2, width: float, color: Color, lateral: float, lift: float) -> void:
	var direction := (to - from).normalized()
	var across := Vector2(-direction.y, direction.x)
	var center_from := from + across * lateral
	var center_to := to + across * lateral
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 7
	const LANES := 3
	for step in range(STEPS + 1):
		var centerline := center_from.lerp(center_to, float(step) / STEPS)
		for lane in range(LANES):
			var side_t := float(lane) / (LANES - 1) - 0.5
			var point := centerline + across * side_t * width
			surface.set_uv(point * 0.54)
			surface.add_vertex(Vector3(point.x, Terrain.height_at(point.x, point.y) + lift, point.y))
	for step in range(STEPS):
		for lane in range(LANES - 1):
			var a := step * LANES + lane
			for index in [a, a + LANES, a + LANES + 1, a, a + LANES + 1, a + 1]:
				surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	var strip := MeshInstance3D.new()
	strip.mesh = surface.commit()
	strip.material_override = _material(color, "ground")
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)


func _timber_yard() -> void:
	var center := grounded(Vector3(YARD_CENTER.x, 0, YARD_CENTER.y))
	for row in range(3):
		_log_stack(center + Vector3(-3.8 + row * 3.4, 0, 1.7 + row * 0.35), 0.12 * row)
	for stack in range(2):
		_lumber_stack(center + Vector3(2.7 + stack * 2.0, 0, -1.0 + stack * 1.1), -0.18 + stack * 0.25)
	_log_deck(center + Vector3(-0.8, 0, -3.25))
	_sawdust_pile(center + Vector3(4.55, 0, 3.45))
	for x: float in [-5.2, 5.2]:
		_box(center + Vector3(x, 0.44, -4.2), Vector3(0.18, 0.88, 0.20), DARK_WOOD, true, "wood")
	_box(center + Vector3(0, 0.76, -4.2), Vector3(10.7, 0.12, 0.15), DARK_WOOD, false, "wood")


func _log_stack(origin: Vector3, yaw: float) -> void:
	var direction := Vector3(sin(yaw), 0, cos(yaw))
	var side := direction.cross(Vector3.UP).normalized()
	var length := 6.8
	var spacing := 0.48
	for layer in range(4):
		var count := 5 - layer
		for row in range(count):
			var middle := origin + side * ((row - (count - 1) * 0.5) * spacing) + Vector3.UP * (0.28 + layer * 0.42)
			var jitter := sin((layer + 1.0) * (row + 2.0) * 3.7) * 0.055
			var a := middle - direction * (length * 0.5) + Vector3.UP * jitter
			var b := middle + direction * (length * 0.5) + Vector3.UP * jitter * 0.4
			_timber(a, b, 0.205 - layer * 0.008, 0.96, Color("#6a5140"), "bark")
			for end_sign: float in [-1.0, 1.0]:
				var cap_center := middle + direction * end_sign * (length * 0.505) + Vector3.UP * jitter * 0.7
				var cap := _cylinder(cap_center, 0.176 - layer * 0.007, 0.176 - layer * 0.007, 0.026,
					Color("#b69a78"), 12, "wood")
				cap.quaternion = Quaternion(Vector3.UP, direction)
	var collider := _collision(self, origin + Vector3.UP * 0.85, Vector3(3.1, 1.72, length + 0.35))
	collider.rotation.y = yaw
	for end_side: float in [-1.0, 1.0]:
		var stop := origin + direction * end_side * (length * 0.52) + Vector3.UP * 0.42
		_box(stop, Vector3(0.20, 0.84, 0.34), DARK_WOOD, false, "wood").rotation.y = yaw


func _lumber_stack(origin: Vector3, yaw: float) -> void:
	for layer in range(6):
		for row in range(4):
			var plank := _box(origin + Vector3((row - 1.5) * 0.28, 0.11 + layer * 0.13, 0),
				Vector3(0.22, 0.095, 4.6), PALE_WOOD.darkened(0.025 * ((layer + row) % 4)), false, "wood")
			plank.rotation.y = yaw + 0.012 * ((row + layer) % 3 - 1)
	for z: float in [-1.65, 1.65]:
		_box(origin + Vector3(0, 0.30, z), Vector3(1.35, 0.12, 0.16), DARK_WOOD, false, "wood").rotation.y = yaw
	_collision(self, origin + Vector3.UP * 0.48, Vector3(1.55, 0.95, 4.8))


func _log_deck(origin: Vector3) -> void:
	for x in [-1.4, 1.4]:
		_box(origin + Vector3(x, 0.42, 0), Vector3(0.24, 0.84, 4.8), DARK_WOOD, true, "wood")
	for z: float in [-2.1, -0.7, 0.7, 2.1]:
		_box(origin + Vector3(0, 0.83, z), Vector3(3.25, 0.18, 0.26), SAWN_WOOD, false, "wood")
	for z: float in [-1.2, 0.05, 1.25]:
		_timber(origin + Vector3(-1.35, 1.08, z), origin + Vector3(1.35, 1.05, z + 0.08), 0.23, 0.95, Color("#66503f"), "bark")


func _sawdust_pile(origin: Vector3) -> void:
	for i in range(4):
		var mound := _mesh(SphereMesh.new(), origin + Vector3(0.18 * i - 0.28, 0.08 + i * 0.03, -0.15 * i), SAWDUST, "ground")
		mound.scale = Vector3(1.35 - i * 0.16, 0.28 + i * 0.04, 0.95 - i * 0.08)


func _saw_shed(atmosphere: Atmosphere) -> void:
	var center := grounded(Vector3(SHED_CENTER.x, 0, SHED_CENTER.y))
	var width := 11.0
	var depth := 8.0
	var height := 4.8
	_box(center + Vector3.UP * 0.035, Vector3(width, 0.10, depth), Color("#51463d"), false, "wood_floor")
	for x: float in [-width * 0.5, width * 0.5]:
		for z: float in [-depth * 0.5, depth * 0.5]:
			_box(center + Vector3(x, height * 0.5, z), Vector3(0.30, height, 0.30), DARK_WOOD, true, "wood")
	for z: float in [-depth * 0.5, depth * 0.5]:
		_box(center + Vector3(0, height - 0.20, z), Vector3(width + 0.4, 0.28, 0.28), DARK_WOOD, false, "wood")
	# Paredes do fundo e laterais: chapas de metal envelhecido sobre estrutura pesada de madeira.
	_box(center + Vector3(0, 2.24, -depth * 0.5), Vector3(width, 4.15, 0.16), OLD_METAL, true, "metal")
	for x: float in [-width * 0.5, width * 0.5]:
		_box(center + Vector3(x, 2.16, 0), Vector3(0.16, 4.0, depth), OLD_METAL, true, "metal")
	for i in range(13):
		var x := -width * 0.5 + 0.45 + i * 0.84
		_box(center + Vector3(x, 2.23, -depth * 0.5 - 0.09), Vector3(0.055, 4.05, 0.055), RUST.darkened(0.04 * (i % 3)), false, "metal")
	for side: float in [-1.0, 1.0]:
		for i in range(9):
			var z := -depth * 0.5 + 0.48 + i * 0.84
			_box(center + Vector3(side * (width * 0.5 + 0.09), 2.15, z), Vector3(0.052, 3.82, 0.052), RUST.darkened(0.035 * (i % 3)), false, "metal")
	# Telhado baixo enferrujado com pequeno balanço.
	for side: float in [-1.0, 1.0]:
		var roof := _box(center + Vector3(side * width * 0.245, height + 0.32, 0), Vector3(width * 0.54, 0.15, depth + 1.05), RUST, false, "metal")
		roof.rotation.z = -side * 0.11
	for stain_index in range(8):
		var x := center.x - 4.3 + stain_index * 1.22
		wear.stain(Vector3(x, center.y + 1.35 + 0.18 * (stain_index % 2), center.z - depth * 0.5 - 0.18),
			Vector2(0.52, 1.7 + 0.24 * (stain_index % 3)), Vector3.ZERO, Color("#4a3028"), stain_index * 3.0)
	_saw_machine(center)
	_work_lights(center, atmosphere)
	_office_clutter(center)


func _saw_machine(center: Vector3) -> void:
	var table := center + Vector3(0, 0, 0.65)
	_box(table + Vector3.UP * 0.55, Vector3(5.8, 0.24, 2.1), SAWN_WOOD, true, "wood")
	for x: float in [-2.45, 2.45]:
		for z: float in [-0.75, 0.75]:
			_box(table + Vector3(x, 0.25, z), Vector3(0.24, 0.55, 0.24), DARK_WOOD, true, "wood")
	for x: float in [-0.42, 0.42]:
		_box(table + Vector3(x, 0.72, 0), Vector3(0.10, 0.10, 2.35), OLD_METAL, false, "metal")
	var blade := _cylinder(table + Vector3.UP * 1.38, 1.02, 1.02, 0.075, Color("#9b9a91"), 48, "metal")
	blade.rotation.x = PI * 0.5
	for i in range(24):
		var angle := i * TAU / 24.0
		var tooth := _box(table + Vector3(cos(angle) * 1.03, 1.38 + sin(angle) * 1.03, 0.0),
			Vector3(0.15, 0.07, 0.075), Color("#77766f"), false, "metal")
		tooth.rotation.z = angle
		tooth.rotation.x = PI * 0.5
	_cylinder(table + Vector3.UP * 1.38, 0.14, 0.14, 0.20, OLD_METAL, 20, "metal").rotation.x = PI * 0.5
	_box(table + Vector3(0, 1.38, 0.23), Vector3(0.28, 0.22, 0.18), RUST, false, "metal")
	for i in range(4):
		_timber(table + Vector3(-2.4 + i * 0.52, 0.86, -1.1), table + Vector3(-2.1 + i * 0.52, 0.82, 1.0), 0.16, 0.93, Color("#6b5140"), "bark")


func _work_lights(center: Vector3, atmosphere: Atmosphere) -> void:
	for x: float in [-3.4, 3.4]:
		var lamp_at := center + Vector3(x, 3.55, 2.65)
		_cylinder(lamp_at, 0.18, 0.27, 0.24, OLD_METAL, 14, "metal")
		var bulb := _mesh(SphereMesh.new(), lamp_at + Vector3.DOWN * 0.16, Color("#ffc58d"))
		bulb.scale = Vector3.ONE * 0.12
		_glow(bulb, Color("#ff9f58"), 2.3)
		var light := OmniLight3D.new()
		light.position = lamp_at + Vector3.DOWN * 0.2
		light.light_color = Color("#ffad69")
		light.light_energy = 3.4
		light.omni_range = 10.5
		light.shadow_enabled = false
		light.light_volumetric_fog_energy = 0.75
		Atmosphere.fade_light(light, 10.0)
		add_child(light)
	atmosphere.add_shaft(center + Vector3(-3.4, 3.35, 2.65), center + Vector3(-1.1, 0.15, 1.0),
		Color("#ffc58d"), 1.65, 18.0, 4.4, 0.19)


func _office_clutter(center: Vector3) -> void:
	for i in range(3):
		_box(center + Vector3(-4.25 + i * 0.42, 0.44 + i * 0.22, -2.95), Vector3(0.72, 0.72, 0.72), Color("#7d684f"), true, "wood").rotation.y = i * 0.18
	for i in range(5):
		_box(center + Vector3(4.35, 0.16 + i * 0.18, -2.65 + 0.08 * (i % 2)), Vector3(1.35, 0.14, 0.28), PALE_WOOD.darkened(0.04 * i), false, "wood")
	_cylinder(center + Vector3(4.1, 0.48, 2.55), 0.38, 0.34, 0.92, RUST, 18, "metal")
	_box(center + Vector3(-4.15, 1.05, 0.65), Vector3(0.12, 1.6, 0.12), DARK_WOOD, false, "wood")
	_box(center + Vector3(-4.15, 1.83, 0.65), Vector3(0.95, 0.10, 0.12), DARK_WOOD, false, "wood")


func _power_and_sign() -> void:
	var sign_at := grounded(Vector3(8.2, 0, 9.6))
	for x: float in [-0.72, 0.72]:
		_box(sign_at + Vector3(x, 0.76, 0), Vector3(0.16, 1.52, 0.16), DARK_WOOD, true, "wood")
	_box(sign_at + Vector3.UP * 1.18, Vector3(1.88, 0.62, 0.10), Color("#765f4c"), true, "wood")
	var lettering := Label3D.new()
	lettering.text = "SERRARIA VF-17"
	lettering.font_size = 42
	lettering.pixel_size = 0.0020
	lettering.outline_size = 0
	lettering.modulate = Color("#c0b091")
	lettering.position = sign_at + Vector3(0, 1.18, 0.065)
	add_child(lettering)
	for at2 in [Vector2(14, 10), Vector2(23, 7), Vector2(28, -3)]:
		var at := grounded(Vector3(at2.x, 0, at2.y))
		_timber(at, at + Vector3.UP * 5.6, 0.14, 0.72, DARK_WOOD, "wood")
		_box(at + Vector3.UP * 5.35, Vector3(1.05, 0.12, 0.12), DARK_WOOD, false, "wood")
		var bulb_at := at + Vector3(0.36, 5.13, 0)
		_cylinder(bulb_at, 0.12, 0.19, 0.17, OLD_METAL, 12, "metal")
		var lamp := OmniLight3D.new()
		lamp.position = bulb_at + Vector3.DOWN * 0.15
		lamp.light_color = Color("#ffad69")
		lamp.light_energy = 2.45
		lamp.omni_range = 10.0
		lamp.light_volumetric_fog_energy = 0.55
		Atmosphere.fade_light(lamp, 7.5)
		add_child(lamp)


func _reused_props() -> void:
	var props := Detail.new()
	props.name = "SawmillCC0Props"
	add_child(props)
	props.rng.seed = 8841
	for item: Array in [
		["wooden_crate_02", Vector3(20.1, 0, 17.2), 0.88, 0, 0.35],
		["wooden_crate_02", Vector3(21.0, 0, 17.0), 0.73, 0, -0.22],
		["wine_barrel_01", Vector3(31.7, 0, -10.7), 0.88, 0, 0.15],
		["wine_barrel_01", Vector3(32.6, 0, -11.8), 0.82, 0, -0.55],
		["tree_stump_01", Vector3(17.5, 0, 17.8), 1.15, 0, 0.0],
		["rock_moss_set_01", Vector3(31.3, 0, 15.8), 1.0, 0, 0.0],
		["dead_tree_trunk_02", Vector3(33.8, -0.05, 6.1), 2.8, 0, 1.25],
		["dry_branches_medium_01", Vector3(20.0, 0, 6.2), 1.1, 0, 0.0],
	]:
		props._place(item[0], item[1], item[2], item[3], item[4])
	props.release_models()


func _add_sawmill_ambience() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.bus = &"Ambience"
	wind.volume_db = -20.0
	add_child(wind)
	if wind.stream != null:
		wind.play()
	var hum := Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/power_hum.ogg")), -16.0, 16.0,
		grounded(Vector3(28, 3.5, -12)), &"Ambience", 0.0, 3.0)
	if hum.stream != null:
		hum.play()
