extends Node3D

const Terrain := preload("res://scripts/vale_da_represa_terrain.gd")
const Forest := preload("res://scripts/vale_da_represa_forest.gd")
const Atmosphere := preload("res://scripts/vale_da_represa_atmosphere.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Audio := preload("res://scripts/case_audio.gd")
const WaterShader := preload("res://shaders/represa_water.gdshader")

const CONCRETE := Color("#8b8f89")
const CONCRETE_DARK := Color("#626b67")
const METAL := Color("#252a2d")
const WET_METAL := Color("#344149")
const RUST := Color("#6f4632")
const WOOD := Color("#61554b")
const AMBER := Color("#ffbf78")
const CREST_Y := 3.6
const BASE_Y := -10.2

var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _box_meshes: Dictionary[Vector3, BoxMesh] = {}
var _cylinder_meshes: Dictionary[Vector4, CylinderMesh] = {}
var catwalk_lamps: Array[OmniLight3D] = []
var warning_lights: Array[OmniLight3D] = []


static func grounded(at: Vector3) -> Vector3:
	return at + Vector3.UP * Terrain.height_at(at.x, at.z)


static func terrain_height(x: float, z: float) -> float:
	return Terrain.height_at(x, z)


func _ready() -> void:
	Audio.ensure_buses()
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	var atmosphere := Atmosphere.new()
	atmosphere.name = "RepresaAtmosphere"
	add_child(atmosphere)
	atmosphere.build(sky)
	var downstream_fill := DirectionalLight3D.new()
	downstream_fill.rotation_degrees = Vector3(-18, 0, 0)
	downstream_fill.light_color = Color("#7f98b5")
	downstream_fill.light_energy = 0.38
	downstream_fill.shadow_enabled = false
	add_child(downstream_fill)

	var terrain := Terrain.new()
	terrain.name = "RepresaTerrain"
	add_child(terrain)
	terrain.build(_texture("res://assets/textures/forest_floor_albedo.jpg"),
		_texture("res://assets/textures/forest_floor_normal.jpg"), _texture("res://assets/textures/forest_floor_roughness.jpg"),
		_texture("res://assets/textures/mud_road_albedo.jpg"), _texture("res://assets/textures/mud_road_normal.jpg"),
		_texture("res://assets/textures/mud_road_roughness.jpg"))
	_build_water()
	_build_dam()
	_build_catwalk()
	_build_control_house()
	_build_access_details()
	_build_shoreline()
	var forest := Forest.new()
	forest.name = "RepresaForest"
	add_child(forest)
	forest.populate(_material(Color("#5f4f45"), "bark"))
	_add_ambience()


func _dam_center_z(x: float) -> float:
	var t := clampf(x / 42.0, -1.0, 1.0)
	return Terrain.DAM_Z - 2.7 * (1.0 - t * t)


func _build_water() -> void:
	var reservoir := PlaneMesh.new()
	reservoir.size = Vector2(104, 78)
	var upstream := MeshInstance3D.new()
	upstream.name = "ReservoirWater"
	upstream.mesh = reservoir
	upstream.position = Vector3(0, Terrain.RESERVOIR_LEVEL, -59)
	upstream.material_override = _water_material(Color("#0b1a1c"), 0.84, 0.12)
	add_child(upstream)

	var river := PlaneMesh.new()
	river.size = Vector2(17, 88)
	var downstream := MeshInstance3D.new()
	downstream.name = "DownstreamRiver"
	downstream.mesh = river
	downstream.position = Vector3(0, Terrain.RIVER_LEVEL, 32)
	downstream.material_override = _water_material(Color("#081314"), 0.80, 0.15)
	add_child(downstream)


func _water_material(color: Color, opacity: float, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WaterShader
	material.set_shader_parameter(&"normal_noise", _texture("res://assets/textures/mud_road_normal.jpg"))
	material.set_shader_parameter(&"water_color", Color(color.r, color.g, color.b, opacity))
	material.set_shader_parameter(&"opacity", opacity)
	material.set_shader_parameter(&"roughness", roughness)
	return material


func _build_dam() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_material(CONCRETE, "plaster"))
	const WIDTH := 42.0
	const SEGMENTS := 28
	for i in range(SEGMENTS):
		var x0 := -WIDTH + WIDTH * 2.0 * i / SEGMENTS
		var x1 := -WIDTH + WIDTH * 2.0 * (i + 1) / SEGMENTS
		var a0 := Vector3(x0, BASE_Y, _dam_center_z(x0) - 1.55)
		var b0 := Vector3(x0, CREST_Y, _dam_center_z(x0) - 1.55)
		var c0 := Vector3(x0, CREST_Y, _dam_center_z(x0) + 1.45)
		var d0 := Vector3(x0, BASE_Y, _dam_center_z(x0) + 4.85)
		var a1 := Vector3(x1, BASE_Y, _dam_center_z(x1) - 1.55)
		var b1 := Vector3(x1, CREST_Y, _dam_center_z(x1) - 1.55)
		var c1 := Vector3(x1, CREST_Y, _dam_center_z(x1) + 1.45)
		var d1 := Vector3(x1, BASE_Y, _dam_center_z(x1) + 4.85)
		_quad(surface, a0, b0, b1, a1)
		_quad(surface, d0, c0, c1, d1)
		_quad(surface, b0, c0, c1, b1)
		_quad(surface, a0, d0, d1, a1)
		if i == 0:
			_quad(surface, a0, d0, c0, b0)
		if i == SEGMENTS - 1:
			_quad(surface, a1, b1, c1, d1)
	surface.generate_normals()
	surface.generate_tangents()
	var wall := MeshInstance3D.new()
	wall.name = "CurvedConcreteDam"
	wall.mesh = surface.commit()
	add_child(wall)
	_collision(self, Vector3(0, -3.1, Terrain.DAM_Z + 0.8), Vector3(84, 13.8, 7.0))

	for i in range(SEGMENTS):
		var x0 := -WIDTH + WIDTH * 2.0 * i / SEGMENTS
		var x1 := -WIDTH + WIDTH * 2.0 * (i + 1) / SEGMENTS
		var xm := (x0 + x1) * 0.5
		var zm := (_dam_center_z(x0) + _dam_center_z(x1)) * 0.5
		var yaw := -atan2(_dam_center_z(x1) - _dam_center_z(x0), x1 - x0)
		var deck := _box(Vector3(xm, CREST_Y + 0.08, zm), Vector3(x1 - x0 + 0.08, 0.18, 3.35), CONCRETE_DARK, false, "stone")
		deck.rotation.y = yaw
		for side: float in [-1.0, 1.0]:
			var parapet := _box(Vector3(xm, CREST_Y + 0.67, zm + side * 1.48), Vector3(x1 - x0 + 0.08, 1.0, 0.24), CONCRETE, false, "stone")
			parapet.rotation.y = yaw
		if i % 4 == 1:
			var stain := _box(Vector3(xm, 0.15, zm + 2.45), Vector3(0.16, 6.2, 0.035), Color("#303a36"))
			stain.rotation.x = -0.20
			stain.rotation.y = yaw

	for gate_x in [-6.0, 0.0, 6.0]:
		_spillway_gate(gate_x)
	for pier_x in [-9.2, -3.05, 3.05, 9.2]:
		var z := _dam_center_z(pier_x)
		_box(Vector3(pier_x, 0.15, z + 2.0), Vector3(0.65, 6.7, 1.25), CONCRETE.darkened(0.08), true, "stone")
		_box(Vector3(pier_x, 3.75, z + 1.8), Vector3(0.88, 0.34, 1.52), CONCRETE_DARK, false, "stone")

	for light_x in [-15.0, 0.0, 15.0]:
		var light_z := _dam_center_z(light_x) + 8.6
		_cylinder(Vector3(light_x, -3.55, light_z), 0.055, 0.075, 6.6, METAL, 8, "metal")
		_box(Vector3(light_x, -0.15, light_z), Vector3(0.58, 0.28, 0.38), METAL, false, "metal")
		var flood := SpotLight3D.new()
		flood.position = Vector3(light_x, -0.18, light_z)
		flood.light_color = Color("#b9c7d4")
		flood.light_energy = 2.9
		flood.spot_angle = 34.0
		flood.spot_range = 24.0
		flood.shadow_enabled = false
		flood.light_volumetric_fog_energy = 0.25
		add_child(flood)
		flood.look_at(Vector3(light_x * 0.45, -2.6, _dam_center_z(light_x) + 1.7))


func _spillway_gate(x: float) -> void:
	var z := _dam_center_z(x)
	var frame := _box(Vector3(x, 2.35, z + 1.72), Vector3(4.85, 1.35, 0.28), METAL, false, "metal")
	frame.rotation.x = -0.04
	for stripe in [-1.45, 0.0, 1.45]:
		_box(Vector3(x + stripe, 0.82, z + 1.89), Vector3(0.12, 4.55, 0.14), RUST, false, "metal")
	_box(Vector3(x, 3.1, z + 1.94), Vector3(4.35, 0.22, 0.18), WET_METAL, false, "metal")
	_water_sheet(x, z)


func _water_sheet(x: float, dam_z: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 3.55
	var top_left := Vector3(x - width * 0.5, 2.9, dam_z + 2.55)
	var top_right := Vector3(x + width * 0.5, 2.9, dam_z + 2.55)
	var bottom_left := Vector3(x - width * 0.62, Terrain.RIVER_LEVEL + 0.22, dam_z + 9.25)
	var bottom_right := Vector3(x + width * 0.62, Terrain.RIVER_LEVEL + 0.22, dam_z + 9.25)
	_vertex_uv(surface, top_left, Vector2(0, 0))
	_vertex_uv(surface, bottom_right, Vector2(1, 1))
	_vertex_uv(surface, top_right, Vector2(1, 0))
	_vertex_uv(surface, top_left, Vector2(0, 0))
	_vertex_uv(surface, bottom_left, Vector2(0, 1))
	_vertex_uv(surface, bottom_right, Vector2(1, 1))
	surface.generate_normals()
	var sheet := MeshInstance3D.new()
	sheet.name = "SpillwaySheet"
	sheet.mesh = surface.commit()
	var material := _water_material(Color("#5f7880"), 0.48, 0.08)
	material.set_shader_parameter(&"highlight_color", Color("#b9cdd1"))
	material.set_shader_parameter(&"wave_scale", 0.55)
	material.set_shader_parameter(&"flow_speed", 0.19)
	material.set_shader_parameter(&"emission_strength", 0.58)
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var foam_material := _foam_material()
	for stream_index in range(7):
		var offset := lerpf(-width * 0.42, width * 0.42, stream_index / 6.0)
		var top := Vector3(x + offset, 2.72, dam_z + 2.72)
		var bottom := Vector3(x + offset * 1.16, Terrain.RIVER_LEVEL + 0.25, dam_z + 10.15)
		var stream := _beam_between(top, bottom, 0.12 + 0.035 * (stream_index % 3), Color("#a9c4c8"))
		stream.material_override = foam_material
		stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for stream_index in range(7):
		var offset := lerpf(-width * 0.43, width * 0.43, stream_index / 6.0)
		var height := 6.4 + 1.7 * sin(stream_index * 1.9 + x)
		var strip := _box(Vector3(x + offset, 2.35 - height * 0.5, dam_z + 5.08 + 0.05 * (stream_index % 2)),
			Vector3(0.11 + 0.04 * (stream_index % 3), height, 0.028), Color("#a9c4c8"))
		strip.material_override = foam_material
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for burst in [-0.9, 0.0, 0.9]:
		var puff := _mesh(SphereMesh.new(), Vector3(x + burst, Terrain.RIVER_LEVEL + 0.18, dam_z + 7.35), Color("#a9c4c8"))
		puff.scale = Vector3(0.85, 0.18, 0.55)
		puff.material_override = foam_material
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foam := _box(Vector3(x, Terrain.RIVER_LEVEL + 0.09, dam_z + 7.2), Vector3(width * 1.15, 0.035, 1.35), Color("#82999b"))
	var foam_overlay_material := foam.material_override.duplicate() as StandardMaterial3D
	foam.material_override = foam_overlay_material
	foam_overlay_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_overlay_material.albedo_color.a = 0.42
	foam_overlay_material.roughness = 0.18
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _foam_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.43, 0.60, 0.64, 0.42)
	material.emission_enabled = true
	material.emission = Color("#557b84")
	material.emission_energy_multiplier = 0.78
	return material


func _build_catwalk() -> void:
	for x in range(-33, 34, 3):
		var center_z := _dam_center_z(x) + 3.66
		var deck := _box(Vector3(x, -1.42, center_z), Vector3(2.9, 0.11, 1.18), WET_METAL, false, "metal")
		deck.rotation.y = -atan2(_dam_center_z(x + 1.5) - _dam_center_z(x - 1.5), 3.0)
		for stripe in [-0.37, 0.0, 0.37]:
			var grate := _box(Vector3(x, -1.345, center_z + stripe), Vector3(2.68, 0.025, 0.045), METAL.lightened(0.08), false, "metal")
			grate.rotation.y = deck.rotation.y
		if x % 6 == 0:
			_catwalk_railing(x, center_z)
			_catwalk_support(x, center_z)
	for lamp_x in [-27.0, -9.0, 9.0, 27.0]:
		var z := _dam_center_z(lamp_x) + 4.02
		_cylinder(Vector3(lamp_x, -0.62, z), 0.035, 0.045, 1.6, METAL, 8, "metal")
		var bulb := _mesh(SphereMesh.new(), Vector3(lamp_x, 0.20, z), AMBER)
		bulb.scale = Vector3(0.16, 0.16, 0.16)
		_glow(bulb, AMBER, 1.6)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(lamp_x, 0.16, z)
		lamp.light_color = AMBER
		lamp.light_energy = 2.2
		lamp.omni_range = 8.5
		lamp.shadow_enabled = false
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 12.0
		lamp.distance_fade_length = 6.0
		add_child(lamp)
		catwalk_lamps.append(lamp)
	for x in [-21.0, -3.0, 15.0]:
		_puddle(Vector3(x, -1.34, _dam_center_z(x) + 3.72), Vector2(0.8, 0.35), x)


func _catwalk_railing(x: float, center_z: float) -> void:
	for end_x in [x - 1.38, x + 1.38]:
		_box(Vector3(end_x, -0.82, center_z + 0.52), Vector3(0.055, 1.12, 0.055), METAL, false, "metal")
	for y in [-0.63, -1.02]:
		_box(Vector3(x, y, center_z + 0.52), Vector3(2.9, 0.045, 0.045), METAL, false, "metal")


func _catwalk_support(x: float, center_z: float) -> void:
	var top := Vector3(x, -1.48, center_z - 0.44)
	var bottom := Vector3(x, -4.15, center_z + 0.55)
	_beam_between(top, bottom, 0.07, METAL, "metal")


func _build_control_house() -> void:
	var x := 29.0
	var z := _dam_center_z(x) + 0.18
	var center := Vector3(x, CREST_Y + 1.67, z)
	_box(center, Vector3(6.2, 3.15, 4.15), CONCRETE.darkened(0.04), true, "plaster")
	_box(center + Vector3(0, 1.75, 0), Vector3(6.65, 0.34, 4.55), CONCRETE_DARK, false, "stone")
	_box(center + Vector3(-3.13, -0.20, 0.65), Vector3(0.08, 1.85, 1.05), METAL, false, "metal")
	var window := _box(center + Vector3(0.8, 0.27, 2.11), Vector3(1.45, 0.92, 0.07), Color("#3c2b1d"))
	_glow(window, AMBER, 1.1)
	_box(center + Vector3(0.8, 0.27, 2.17), Vector3(1.62, 0.10, 0.10), METAL, false, "metal")
	_box(center + Vector3(0.8, 0.27, 2.17), Vector3(0.10, 1.05, 0.10), METAL, false, "metal")
	var lamp := OmniLight3D.new()
	lamp.position = center + Vector3(0.8, 0.30, 2.55)
	lamp.light_color = AMBER
	lamp.light_energy = 2.15
	lamp.omni_range = 10.0
	lamp.shadow_enabled = false
	add_child(lamp)
	warning_lights.append(lamp)
	_cylinder(center + Vector3(-2.1, 2.25, -0.75), 0.04, 0.05, 1.6, METAL, 8, "metal")
	_box(center + Vector3(-2.1, 3.05, -0.75), Vector3(0.72, 0.38, 0.08), Color("#5f211d"), false, "metal")
	_box(center + Vector3(-2.1, 3.05, -0.70), Vector3(0.55, 0.08, 0.025), Color("#c0b49a"))


func _build_access_details() -> void:
	for i in range(7):
		var z := 12.0 - i * 3.6
		var x := 29.5 + sin(i * 1.7) * 0.45
		_puddle(grounded(Vector3(x, 0, z)) + Vector3.UP * 0.018, Vector2(0.65 + 0.18 * (i % 3), 0.34 + 0.1 * (i % 2)), i * 2.0)
	for i in range(4):
		var at := grounded(Vector3(27.5 + i * 1.05, 0, -8.6 + sin(i) * 0.6))
		var barrel := _cylinder(at + Vector3.UP * 0.47, 0.34, 0.34, 0.94, RUST.darkened(i * 0.04), 18, "metal")
		barrel.rotation.y = i * 0.7
		_cylinder(at + Vector3.UP * 0.94, 0.35, 0.35, 0.055, METAL, 18, "metal")
	for i in range(5):
		var at := grounded(Vector3(34.2 + sin(i * 2.1) * 0.8, 0, -5.5 + i * 1.1))
		var crate := _box(at + Vector3.UP * 0.32, Vector3(0.72, 0.64, 0.68), WOOD.darkened((i % 2) * 0.06), true, "wood")
		crate.rotation.y = i * 0.41
	for z in [23.0, 31.0, 39.0]:
		_warning_sign(Vector3(31.5, 0, z), -0.28)


func _warning_sign(at: Vector3, yaw: float) -> void:
	var base := grounded(at)
	_cylinder(base + Vector3.UP * 0.78, 0.025, 0.035, 1.56, METAL, 8, "metal")
	var sign := _box(base + Vector3.UP * 1.55, Vector3(0.78, 0.52, 0.035), Color("#8f2d24"), false, "metal")
	sign.rotation.y = yaw
	_box(base + Vector3.UP * 1.55 + Vector3(0, 0, 0.025), Vector3(0.58, 0.07, 0.012), Color("#c5b99f")).rotation.y = yaw


func _build_shoreline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77031
	for i in range(70):
		var upstream := i < 42
		var side := -1.0 if i % 2 else 1.0
		var x := side * rng.randf_range(17.0, 42.0)
		var z := rng.randf_range(-64.0, -22.0) if upstream else rng.randf_range(-5.0, 45.0)
		if not upstream:
			x = side * rng.randf_range(9.0, 28.0)
		var at := grounded(Vector3(x, 0, z))
		if at.y < Terrain.RESERVOIR_LEVEL - 0.25 or (not upstream and at.y < Terrain.RIVER_LEVEL - 0.15):
			continue
		var rock := _mesh(SphereMesh.new(), at + Vector3.UP * rng.randf_range(0.02, 0.18), Color("#686b64"), "granite")
		rock.scale = Vector3(rng.randf_range(0.35, 1.25), rng.randf_range(0.16, 0.52), rng.randf_range(0.32, 1.0))
		rock.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0, TAU), rng.randf_range(-0.12, 0.12))
	for i in range(12):
		var side := -1.0 if i % 2 else 1.0
		var root := grounded(Vector3(side * rng.randf_range(18.0, 34.0), 0.18, rng.randf_range(-42.0, 18.0)))
		var end := root + Vector3(side * rng.randf_range(-1.8, 1.2), rng.randf_range(-0.08, 0.12), rng.randf_range(1.5, 3.8))
		_beam_between(root, end, rng.randf_range(0.11, 0.22), WOOD.darkened(0.12), "bark")


func _add_ambience() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.bus = &"Ambience"
	wind.volume_db = -21.0
	add_child(wind)
	if wind.stream != null:
		wind.play()
	var water := Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/rain.ogg")), -15.5, 52.0,
		Vector3(0, Terrain.RESERVOIR_LEVEL + 0.2, -42.0), &"Ambience", 0.0, 10.0)
	if water.stream != null:
		water.pitch_scale = 0.58
		water.play()
	var spill := Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/rain.ogg")), -12.0, 30.0,
		Vector3(0, Terrain.RIVER_LEVEL + 0.8, -10.0), &"Ambience", 0.0, 5.5)
	if spill.stream != null:
		spill.pitch_scale = 0.82
		spill.play()


func _puddle(at: Vector3, size: Vector2, seed: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 0.03
	var puddle := MeshInstance3D.new()
	puddle.mesh = mesh
	puddle.position = at + Vector3.UP * 0.006
	puddle.scale = Vector3(size.x, 1.0, size.y)
	puddle.rotation.y = seed * 0.37
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#11191a")
	material.roughness = 0.07
	material.metallic = 0.0
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	puddle.material_override = material
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puddle)


func _beam_between(a: Vector3, b: Vector3, thickness: float, color: Color, texture := "") -> MeshInstance3D:
	var beam := _box(a.lerp(b, 0.5), Vector3(thickness, thickness, a.distance_to(b)), color, false, texture)
	beam.look_at(b)
	return beam


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_vertex_uv(surface, a, Vector2(0, 0))
	_vertex_uv(surface, c, Vector2(1, 1))
	_vertex_uv(surface, b, Vector2(1, 0))
	_vertex_uv(surface, a, Vector2(0, 0))
	_vertex_uv(surface, d, Vector2(0, 1))
	_vertex_uv(surface, c, Vector2(1, 1))


func _vertex_uv(surface: SurfaceTool, at: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(at)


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


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var key := texture + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if not texture.is_empty():
			var path := "res://assets/textures/" + texture
			material.albedo_texture = _texture(path + "_albedo.jpg")
			material.normal_texture = _texture(path + "_normal.jpg")
			var roughness_map := _texture(path + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.68
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match texture:
				"wood", "bark":
					Surface.set_roughness(material, roughness_map, 0.82, 0.92)
				"stone", "granite":
					Surface.set_roughness(material, roughness_map, 0.76, 0.90)
				"plaster":
					Surface.set_roughness(material, roughness_map, 0.78, 0.91)
				"metal":
					material.metallic = 0.82
					Surface.set_roughness(material, roughness_map, 0.32, 0.47)
				_:
					if roughness_map != null:
						material.roughness_texture = roughness_map
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * 0.72
		_materials[key] = material
	return _materials[key]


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
	var mesh := _mesh(_box_meshes[size], at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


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


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.add_child(collider)
