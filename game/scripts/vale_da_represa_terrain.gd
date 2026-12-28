extends Node3D

const STEP := 1.0
const GRID_ORIGIN := Vector2i(-86, -102)
const GRID_SIZE := Vector2i(173, 193)
const DAM_Z := -18.0
const RESERVOIR_LEVEL := 0.95
const RIVER_LEVEL := -8.75
const ACCESS_ROAD: Array[Vector2] = [
	Vector2(58, 78), Vector2(49, 65), Vector2(41, 51), Vector2(36, 38),
	Vector2(32, 25), Vector2(30, 12), Vector2(29, -1), Vector2(28.5, -13),
]
const SERVICE_PATH: Array[Vector2] = [
	Vector2(-42, -14), Vector2(-28, -15), Vector2(-12, -16), Vector2(0, -16),
	Vector2(12, -16), Vector2(28, -15), Vector2(42, -14),
]

static var _grid_heights := PackedFloat32Array()


static func _lane_distance(point: Vector2, lane: Array[Vector2]) -> float:
	var squared := INF
	for i in range(1, lane.size()):
		squared = minf(squared, point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, lane[i - 1], lane[i])))
	return sqrt(squared)


static func road_distance(x: float, z: float) -> float:
	var point := Vector2(x, z)
	return _lane_distance(point, ACCESS_ROAD)


static func dam_clearing(point: Vector2) -> bool:
	return point.y > -29.0 and point.y < -6.0 and absf(point.x) < 46.0


static func water_corridor_weight(x: float, z: float) -> float:
	var reservoir := (1.0 - smoothstep(-29.0, -15.0, z)) * (1.0 - smoothstep(24.0, 45.0, absf(x)))
	var gorge := smoothstep(-14.0, -2.0, z) * (1.0 - smoothstep(11.0, 29.0, absf(x)))
	return maxf(reservoir, gorge)


static func road_grade(z: float) -> float:
	return 2.15 + clampf((18.0 - z) * 0.012, -0.65, 0.85)


static func _sample(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var height := 0.34 * sin(x * 0.19 + z * 0.14) + 0.28 * cos(z * 0.29 - x * 0.16)
	height += 0.12 * sin(x * 0.77 - z * 0.49) + 0.09 * cos(x * 0.54 + z * 0.71)
	var outer := smoothstep(26.0, 62.0, maxf(absf(x), absf(z)))
	height += outer * (1.9 * sin(x * 0.071 + z * 0.087) + 1.35 * cos(z * 0.108 - x * 0.049) + 1.6)
	height += 1.35 * exp(-point.distance_squared_to(Vector2(-52, -24)) / 310.0)
	height += 1.15 * exp(-point.distance_squared_to(Vector2(50, 21)) / 280.0)

	var reservoir := (1.0 - smoothstep(-29.0, -15.0, z)) * (1.0 - smoothstep(24.0, 45.0, absf(x)))
	var basin_target := -5.8 + 4.85 * smoothstep(14.0, 39.0, absf(x))
	basin_target += 0.35 * sin(x * 0.28 + z * 0.18)
	height = lerpf(height, basin_target, reservoir * 0.94)

	var gorge := smoothstep(-14.0, -2.0, z) * (1.0 - smoothstep(11.0, 30.0, absf(x)))
	var gorge_target := RIVER_LEVEL - 0.65 + 6.2 * smoothstep(7.0, 27.0, absf(x))
	gorge_target += 0.22 * sin(x * 0.39 + z * 0.22)
	height = lerpf(height, gorge_target, gorge * 0.96)

	var shelf := (1.0 - smoothstep(3.5, 9.0, absf(z - DAM_Z))) * (1.0 - smoothstep(39.0, 49.0, absf(x)))
	height = lerpf(height, -4.7 + 4.6 * smoothstep(18.0, 42.0, absf(x)), shelf * 0.34)

	var plunge := smoothstep(-20.0, -15.0, z) * (1.0 - smoothstep(-7.0, 3.0, z)) * (1.0 - smoothstep(8.0, 15.0, absf(x)))
	height = lerpf(height, RIVER_LEVEL - 1.10, plunge * 0.97)

	var distance := road_distance(x, z)
	var road := 1.0 - smoothstep(1.05, 3.1, distance)
	return lerpf(height, road_grade(z), road * 0.88)


static func _grid_height(x: float, z: float) -> float:
	var cell := Vector2i(x, z) - GRID_ORIGIN
	if not _grid_heights.is_empty() and cell.x >= 0 and cell.x < GRID_SIZE.x and cell.y >= 0 and cell.y < GRID_SIZE.y:
		return _grid_heights[cell.y * GRID_SIZE.x + cell.x]
	return _sample(x, z)


static func height_at(x: float, z: float) -> float:
	var x0 := floorf(x / STEP) * STEP
	var z0 := floorf(z / STEP) * STEP
	var u := (x - x0) / STEP
	var v := (z - z0) / STEP
	var a := _grid_height(x0, z0)
	if u == 0.0 and v == 0.0:
		return a
	var d := _grid_height(x0 + STEP, z0 + STEP)
	if u >= v:
		var b := _grid_height(x0 + STEP, z0)
		return a * (1.0 - u) + b * (u - v) + d * v
	var c := _grid_height(x0, z0 + STEP)
	return a * (1.0 - v) + c * (v - u) + d * u


func build(earth: Texture2D, earth_normal: Texture2D, earth_roughness: Texture2D,
		mud: Texture2D, mud_normal: Texture2D, mud_roughness: Texture2D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := GRID_SIZE.x
	var depth := GRID_SIZE.y
	_grid_heights.resize(width * depth)
	for z in range(depth):
		for x in range(width):
			var px := x * STEP + GRID_ORIGIN.x
			var pz := z * STEP + GRID_ORIGIN.y
			var edge := sin(px * 2.4 + pz * 2.1) * 0.13 + sin(pz * 1.37 - px * 1.44) * 0.21
			var distance := road_distance(px, pz)
			var dirt := 1.0 - smoothstep(0.90, 1.85, distance + edge)
			var moss := 0.54 + 0.24 * sin(px * 0.39 + pz * 0.51) + 0.21 * sin(px * 0.88 - pz * 0.66)
			moss *= 1.0 - water_corridor_weight(px, pz) * 0.34
			surface.set_color(Color(dirt, clampf(moss, 0.0, 1.0), clampf(distance * 0.48, 0.0, 1.0), 1))
			surface.set_uv(Vector2(px, pz) * 0.54)
			var height := _sample(px, pz)
			_grid_heights[z * width + x] = height
			surface.add_vertex(Vector3(px, height, pz))
	for z in range(depth - 1):
		for x in range(width - 1):
			var a := z * width + x
			for i in [a, a + 1, a + width + 1, a, a + width + 1, a + width]:
				surface.add_index(i)
	surface.generate_normals()
	surface.generate_tangents()
	var terrain := MeshInstance3D.new()
	terrain.mesh = surface.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/farm_ground.gdshader")
	material.set_shader_parameter("earth", earth)
	material.set_shader_parameter("earth_normal", earth_normal)
	material.set_shader_parameter("earth_roughness", earth_roughness)
	material.set_shader_parameter("mud", mud)
	material.set_shader_parameter("mud_normal", mud_normal)
	material.set_shader_parameter("mud_roughness", mud_roughness)
	terrain.material_override = material
	add_child(terrain)
	terrain.create_trimesh_collision()
