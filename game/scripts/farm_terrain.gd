extends Node3D

const HOUSE_PAD := 0.42
const BARN_PAD := 0.09
const GRAVE_FLOOR := -0.48
const STEP := 1.0
const GRID_ORIGIN := Vector2i(-88, -106)
const GRID_SIZE := Vector2i(177, 201)
const VALLEY := Rect2(-78, -96, 156, 180)
const BRIDGE_CENTER := Vector2(6.6, 48)
const GENERATOR_CENTER := Vector2(24, 14)
const STABLE_CENTER := Vector2(28, -14)
const GRAVEYARD_CENTER := Vector2(-36, -38)
const LANDMARK_CLEARINGS: Array[Rect2] = [
	Rect2(-4, 43, 23, 10),
	Rect2(19, 9, 10, 10),
	Rect2(20, -20, 16, 12),
	Rect2(-43, -44, 14, 12),
]
const ROAD: Array[Vector2] = [
	Vector2(-12, 78), Vector2(-9, 68), Vector2(-3.4, 60), Vector2(3.4, 56),
	Vector2(BRIDGE_CENTER.x, 53), Vector2(BRIDGE_CENTER.x, 43), Vector2(5.1, 36),
	Vector2(1.2, 30), Vector2(0.65, 20), Vector2(-0.2, 12), Vector2(-0.9, 6),
	Vector2(-0.55, 0), Vector2(0.8, -4), Vector2(2.0, -10), Vector2(1.0, -16),
	Vector2(2.2, -24), Vector2(5.6, -35), Vector2(4.8, -43), Vector2(-1.0, -51),
	Vector2(-8.5, -60), Vector2(-12.8, -69), Vector2(-10.8, -77), Vector2(-6, -84),
]
const HOUSE_TURN: Array[Vector2] = [Vector2(-0.85, 6.6), Vector2(-4.4, 6.8), Vector2(-8.0, 7.0)]
const BARN_TURN: Array[Vector2] = [Vector2(0.8, -4), Vector2(5.1, -3.75), Vector2(9.9, -4.2)]
const SHORTCUT_PATH: Array[Vector2] = [
	Vector2(-13, 2), Vector2(-22, -6), Vector2(-26, -20), Vector2(-18, -32),
	Vector2(-4, -30), Vector2(2.4, -25.0), Vector2(8, -24),
]

## Planta do Vale Frio (Caso 1). A Serraria continua usando a planta antiga acima.
const VALE_BARN := Vector2(8, -30)
const VALE_STABLE := Vector2(-20, -30)
const VALE_SHED := Vector2(26, -30)
const VALE_BUNKHOUSE := Vector2(-27, 2)
const VALE_GARDEN := Vector2(17, 3)
const VALE_CEMETERY := Vector2(6, -69)
const VALE_CHAPEL := Vector2(20, -64)
## Porteiras que separam as três etapas; x acompanha a estrada.
const GATE_ONE := Vector2(1.1, -15)
const GATE_TWO := Vector2(1.9, -47)
const VALE_CLEARINGS: Array[Rect2] = [
	Rect2(-4, 43, 23, 10),
	Rect2(-33, -4, 15, 19),
	Rect2(12, -2, 11, 10),
	Rect2(2, -36, 13, 12),
	Rect2(-29, -36, 17, 11),
	Rect2(22, -34, 9, 9),
	Rect2(-1, -76, 14, 14),
	Rect2(9, -69, 16, 17),
]
const VALE_PATHS: Array = [
	[Vector2(-0.6, 9), Vector2(-13, 10.5), Vector2(-22, 9), Vector2(-27, 6.5)],
	[Vector2(-0.3, 4), Vector2(8, 4.5), Vector2(14.5, 5)],
	[Vector2(1.6, -19), Vector2(5, -23), Vector2(8, -25.5)],
	[Vector2(1.6, -19), Vector2(-8, -22.5), Vector2(-20, -23.5)],
	[Vector2(1.6, -19), Vector2(14, -21.5), Vector2(26, -25)],
	[Vector2(2.2, -49), Vector2(5.5, -57), Vector2(6, -63.5)],
	[Vector2(5.5, -59), Vector2(13, -58.5), Vector2(20, -59.5)],
]

static var vale_frio := false
static var _grid_heights := PackedFloat32Array()


static func use_layout(new_farm: bool) -> void:
	if vale_frio != new_farm:
		vale_frio = new_farm
		_grid_heights.clear()


static func clearings() -> Array[Rect2]:
	return VALE_CLEARINGS if vale_frio else LANDMARK_CLEARINGS


## Onde a floresta não pode plantar, além de estradas e clareiras.
static func forest_blocked(point: Vector2) -> bool:
	if not vale_frio:
		return (absf(point.x) < 18.0 and point.y > -16.0 and point.y < 24.0) or point.distance_to(Vector2(13, -21)) < 4.4
	if absf(point.x) < 18.0 and point.y > -13.0 and point.y < 24.0:
		return true
	if absf(point.x) < 14.0 and point.y > -44.0 and point.y < -17.0:
		return true
	return absf(point.y - GATE_ONE.y) < 1.6 or absf(point.y - GATE_TWO.y) < 1.6


static func _lane_distance(point: Vector2, lane: Array[Vector2]) -> float:
	var squared := INF
	for i in range(1, lane.size()):
		squared = minf(squared, point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, lane[i - 1], lane[i])))
	return sqrt(squared)


static func road_distance(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var turns := minf(_lane_distance(point, HOUSE_TURN) + 0.37, _lane_distance(point, BARN_TURN) + 0.34)
	if not vale_frio:
		return minf(minf(_lane_distance(point, ROAD), turns), _lane_distance(point, SHORTCUT_PATH) + 1.12)
	var distance := minf(_lane_distance(point, ROAD), _lane_distance(point, HOUSE_TURN) + 0.37)
	for path: Array in VALE_PATHS:
		var lane: Array[Vector2] = []
		lane.assign(path)
		distance = minf(distance, _lane_distance(point, lane) + 0.6)
	return distance


static func road_grade(z: float) -> float:
	return -0.11 + 0.055 * sin(z * 0.23)


static func creek_center_z(x: float) -> float:
	return BRIDGE_CENTER.y + sin((x - BRIDGE_CENTER.x) * 0.12) * 0.75


static func _pad_weight(point: Vector2, center: Vector2, half_size: Vector2, blend: float) -> float:
	var outside := (point - center).abs() - half_size
	return 1.0 - smoothstep(0.0, blend, outside.maxf(0.0).length())


static func _sample(x: float, z: float, distance := INF) -> float:
	var point := Vector2(x, z)
	var height := 0.29 * sin(x * 0.22 + z * 0.16) + 0.25 * cos(z * 0.33 - x * 0.19)
	height += 0.11 * sin(x * 0.83 - z * 0.56) + 0.09 * cos(x * 0.61 + z * 0.73)
	height += 0.48 * exp(-point.distance_squared_to(Vector2(-11, 0)) / 112.0)
	height += 0.8 * exp(-point.distance_squared_to(Vector2(23, -10)) / 85.0)
	height += 0.48 * exp(-point.distance_squared_to(Vector2(-22, 14)) / 80.0)
	var outer := smoothstep(23.0, 55.0, maxf(absf(x), absf(z)))
	height += outer * (1.6 * sin(x * 0.073 + z * 0.092) + 1.15 * cos(z * 0.12 - x * 0.047))
	if is_inf(distance):
		distance = road_distance(x, z)
	var road := 1.0 - smoothstep(1.05, 3.2, distance)
	height = lerpf(height, road_grade(z), road * 0.88)
	var crossing := 1.0 - smoothstep(5.5, 9.0, absf(z - BRIDGE_CENTER.y))
	height = lerpf(height, road_grade(z), road * crossing)
	var along_creek := 1.0 - smoothstep(12.0, 21.0, absf(x - BRIDGE_CENTER.x))
	var creek := (1.0 - smoothstep(0.9, 4.0, absf(z - creek_center_z(x)))) * along_creek
	height = lerpf(height, road_grade(BRIDGE_CENTER.y) - 0.85, creek)
	height = lerpf(height, 0.0, _pad_weight(point, Vector2(-2.6, 15.7), Vector2(4.25, 3.7), 2.0))
	height = lerpf(height, HOUSE_PAD, _pad_weight(point, Vector2(-8, 1.7), Vector2(4.8, 5.45), 2.5))
	if vale_frio:
		return _vale_pads(point, height)
	height = lerpf(height, BARN_PAD, _pad_weight(point, Vector2(10, -8), Vector2(4.8, 3.8), 2.0))
	height = lerpf(height, 0.15, _pad_weight(point, GENERATOR_CENTER, Vector2(3.0, 2.8), 3.0))
	height = lerpf(height, 0.22, _pad_weight(point, STABLE_CENTER, Vector2(7.0, 4.65), 3.4))
	var cemetery := 0.65 - minf(point.distance_to(GRAVEYARD_CENTER), 8.0) * 0.043
	height = lerpf(height, cemetery, _pad_weight(point, GRAVEYARD_CENTER, Vector2(5.8, 5.4), 4.4))
	var hollow := 1.0 - smoothstep(2.5, 6.2, point.distance_to(Vector2(13, -21.4)))
	return lerpf(height, GRAVE_FLOOR, hollow)


static func _vale_pads(point: Vector2, height: float) -> float:
	height = lerpf(height, BARN_PAD, _pad_weight(point, VALE_BARN, Vector2(4.8, 3.8), 2.0))
	height = lerpf(height, 0.15, _pad_weight(point, VALE_SHED, Vector2(3.0, 2.8), 3.0))
	height = lerpf(height, 0.22, _pad_weight(point, VALE_STABLE, Vector2(7.0, 4.65), 3.4))
	height = lerpf(height, 0.2, _pad_weight(point, VALE_BUNKHOUSE, Vector2(4.2, 3.4), 2.5))
	height = lerpf(height, 0.1, _pad_weight(point, VALE_GARDEN, Vector2(4.5, 3.5), 2.5))
	height = lerpf(height, 0.45, _pad_weight(point, VALE_CEMETERY, Vector2(5.8, 5.4), 3.5))
	return lerpf(height, 0.4, _pad_weight(point, VALE_CHAPEL, Vector2(3.4, 4.0), 2.0))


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
			var edge := sin(px * 2.7 + pz * 2.3) * 0.15 + sin(pz * 1.31 - px * 1.5) * 0.24
			var distance := road_distance(px, pz)
			var dirt := 1.0 - smoothstep(0.94, 1.95, distance + edge)
			var moss := 0.5 + 0.25 * sin(px * 0.42 + pz * 0.56) + 0.22 * sin(px * 0.93 - pz * 0.61)
			surface.set_color(Color(dirt, moss, clampf(distance * 0.5, 0.0, 1.0), 1))
			surface.set_uv(Vector2(px, pz) * 0.54)
			var height := _sample(px, pz, distance)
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
