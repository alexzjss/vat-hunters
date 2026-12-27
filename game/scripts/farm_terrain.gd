extends Node3D

const HOUSE_PAD := 0.42
const BARN_PAD := 0.09
const GRAVE_FLOOR := -0.48
const STEP := 0.5
const ROAD: Array[Vector2] = [Vector2(1.2, 30), Vector2(0.65, 20), Vector2(-0.2, 12), Vector2(-0.9, 6), Vector2(-0.55, 0), Vector2(0.8, -4), Vector2(2.0, -10), Vector2(1.0, -16)]
const HOUSE_TURN: Array[Vector2] = [Vector2(-0.85, 6.6), Vector2(-4.4, 6.8), Vector2(-8.0, 7.0)]
const BARN_TURN: Array[Vector2] = [Vector2(0.8, -4), Vector2(5.1, -3.75), Vector2(9.9, -4.2)]


static func _lane_distance(point: Vector2, lane: Array[Vector2]) -> float:
	var distance := INF
	for i in range(1, lane.size()):
		distance = minf(distance, point.distance_to(Geometry2D.get_closest_point_to_segment(point, lane[i - 1], lane[i])))
	return distance


static func road_distance(x: float, z: float) -> float:
	var point := Vector2(x, z)
	return minf(_lane_distance(point, ROAD), minf(_lane_distance(point, HOUSE_TURN) + 0.37, _lane_distance(point, BARN_TURN) + 0.34))


static func _pad_weight(point: Vector2, center: Vector2, half_size: Vector2, blend: float) -> float:
	var outside := (point - center).abs() - half_size
	return 1.0 - smoothstep(0.0, blend, outside.maxf(0.0).length())


static func _sample(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var height := 0.29 * sin(x * 0.22 + z * 0.16) + 0.25 * cos(z * 0.33 - x * 0.19)
	height += 0.11 * sin(x * 0.83 - z * 0.56) + 0.09 * cos(x * 0.61 + z * 0.73)
	height += 0.48 * exp(-point.distance_squared_to(Vector2(-11, 0)) / 112.0)
	height += 0.8 * exp(-point.distance_squared_to(Vector2(23, -10)) / 85.0)
	height += 0.48 * exp(-point.distance_squared_to(Vector2(-22, 14)) / 80.0)
	var road := 1.0 - smoothstep(1.05, 3.2, road_distance(x, z))
	height = lerpf(height, -0.11 + 0.055 * sin(z * 0.23), road * 0.88)
	height = lerpf(height, 0.0, _pad_weight(point, Vector2(-2.6, 15.7), Vector2(4.25, 3.7), 2.0))
	height = lerpf(height, HOUSE_PAD, _pad_weight(point, Vector2(-8, 1.7), Vector2(4.8, 5.45), 2.5))
	height = lerpf(height, BARN_PAD, _pad_weight(point, Vector2(10, -8), Vector2(4.8, 3.8), 2.0))
	var hollow := 1.0 - smoothstep(2.5, 6.2, point.distance_to(Vector2(13, -21.4)))
	return lerpf(height, GRAVE_FLOOR, hollow)


static func height_at(x: float, z: float) -> float:
	var x0 := floorf(x / STEP) * STEP
	var z0 := floorf(z / STEP) * STEP
	var u := (x - x0) / STEP
	var v := (z - z0) / STEP
	var a := _sample(x0, z0)
	var d := _sample(x0 + STEP, z0 + STEP)
	if u >= v:
		var b := _sample(x0 + STEP, z0)
		return a * (1.0 - u) + b * (u - v) + d * v
	var c := _sample(x0, z0 + STEP)
	return a * (1.0 - v) + c * (v - u) + d * u


func build(earth: Texture2D, earth_normal: Texture2D, earth_roughness: Texture2D,
		mud: Texture2D, mud_normal: Texture2D, mud_roughness: Texture2D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 153
	var depth := 153
	for z in range(depth):
		for x in range(width):
			var px := x * STEP - 38.0
			var pz := z * STEP - 42.0
			var edge := sin(px * 2.7 + pz * 2.3) * 0.15 + sin(pz * 1.31 - px * 1.5) * 0.24
			var distance := road_distance(px, pz)
			var dirt := 1.0 - smoothstep(0.94, 1.95, distance + edge)
			var moss := 0.5 + 0.25 * sin(px * 0.42 + pz * 0.56) + 0.22 * sin(px * 0.93 - pz * 0.61)
			surface.set_color(Color(dirt, moss, clampf(distance * 0.5, 0.0, 1.0), 1))
			surface.set_uv(Vector2(px, pz) * 0.54)
			surface.add_vertex(Vector3(px, _sample(px, pz), pz))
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
