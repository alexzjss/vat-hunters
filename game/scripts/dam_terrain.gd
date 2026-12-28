## Terreno do Vale da Represa (Caso 3). Função de altura analítica, sem grade:
## bacia do reservatório ao centro-norte, canal de saída abaixo da barragem e
## encostas fechando o vale. Reutiliza o shader de solo da fazenda.
extends Node3D

const STEP := 1.0
const GRID_ORIGIN := Vector2i(-88, -106)
const GRID_SIZE := Vector2i(177, 201)
const VALLEY := Rect2(-78, -96, 156, 180)
const WATER_LEVEL := -0.72
const BASIN_CENTER := Vector2(0, -8)
const BASIN_RADIi := Vector2(30.0, 26.0)
const DAM_Z := -34.0
const DAM_SPAN := 20.0
const OUTLET := Vector2(0, -44)
const INTAKE := Vector2(6, -27)
const SPAWN := Vector2(2, 72)
const ROAD: Array[Vector2] = [
	Vector2(2, 78), Vector2(5, 68), Vector2(9, 58), Vector2(13, 48),
	Vector2(17, 38), Vector2(21, 28), Vector2(24, 18), Vector2(26, 8),
	Vector2(26, -2), Vector2(25, -12), Vector2(24, -22), Vector2(23, -30),
	Vector2(22, -34),
]
const STATION_CENTER := Vector2(-26, 14)
const SHACK_CENTER := Vector2(25, -2)
const CONTROL_CENTER := Vector2(24, -36)


static func _lane_distance(point: Vector2, lane: Array[Vector2]) -> float:
	var squared := INF
	for i in range(1, lane.size()):
		squared = minf(squared, point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, lane[i - 1], lane[i])))
	return sqrt(squared)


static func road_distance(x: float, z: float) -> float:
	return _lane_distance(Vector2(x, z), ROAD)


static func _pad_weight(point: Vector2, center: Vector2, half_size: Vector2, blend: float) -> float:
	var outside := (point - center).abs() - half_size
	return 1.0 - smoothstep(0.0, blend, outside.maxf(0.0).length())


static func _basin_depth(x: float, z: float) -> float:
	var dx := (x - BASIN_CENTER.x) / BASIN_RADIi.x
	var dz := (z - BASIN_CENTER.y) / BASIN_RADIi.y
	return sqrt(dx * dx + dz * dz)


static func height_at(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var height := 0.29 * sin(x * 0.22 + z * 0.16) + 0.25 * cos(z * 0.33 - x * 0.19)
	height += 0.11 * sin(x * 0.83 - z * 0.56) + 0.09 * cos(x * 0.61 + z * 0.73)
	var outer := smoothstep(26.0, 58.0, maxf(absf(x) * 0.9, absf(z + 6.0)))
	height += outer * (1.6 * sin(x * 0.073 + z * 0.092) + 1.15 * cos(z * 0.12 - x * 0.047))
	height += outer * outer * 5.2
	# Bacia do reservatório: fundo plano e profundo, bordas suaves.
	var basin := 1.0 - smoothstep(0.72, 1.02, _basin_depth(x, z))
	height = lerpf(height, -2.7, basin)
	# Canal de saída abaixo da barragem.
	var channel := (1.0 - smoothstep(2.2, 6.5, absf(x))) * smoothstep(DAM_Z - 2.0, DAM_Z - 9.0, z) * -1.0
	var outlet := 1.0 - smoothstep(3.0, 9.0, point.distance_to(OUTLET))
	height = lerpf(height, -1.35, maxf(outlet, maxf(0.0, -channel)))
	# Platô da estrada de acesso no lado leste.
	var road := 1.0 - smoothstep(1.3, 3.4, road_distance(x, z))
	height = lerpf(height, maxf(height, 0.15 + 0.02 * sin(z * 0.2)), road * 0.72)
	# Crista da barragem: encostas sobem nas duas pontas.
	var end_lift := (1.0 - smoothstep(4.0, 12.0, absf(z - DAM_Z))) * smoothstep(DAM_SPAN - 4.0, DAM_SPAN + 8.0, absf(x))
	height += end_lift * 1.7
	# Plataformas das construções: niveladas por último, acima de qualquer encosta.
	height = lerpf(height, 0.55, _pad_weight(point, STATION_CENTER, Vector2(4.4, 4.0), 2.4))
	height = lerpf(height, 0.34, _pad_weight(point, SHACK_CENTER, Vector2(3.0, 2.6), 2.0))
	height = lerpf(height, 1.05, _pad_weight(point, CONTROL_CENTER, Vector2(4.6, 4.0), 3.0))
	return height


static func grounded(at: Vector3) -> Vector3:
	at.y = height_at(at.x, at.z)
	return at


func build(earth: Texture2D, earth_normal: Texture2D, earth_roughness: Texture2D,
		mud: Texture2D, mud_normal: Texture2D, mud_roughness: Texture2D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := GRID_SIZE.x
	var depth := GRID_SIZE.y
	for z in range(depth):
		for x in range(width):
			var px := x * STEP + GRID_ORIGIN.x
			var pz := z * STEP + GRID_ORIGIN.y
			var edge := sin(px * 2.7 + pz * 2.3) * 0.15 + sin(pz * 1.31 - px * 1.5) * 0.24
			var distance := road_distance(px, pz)
			var dirt := 1.0 - smoothstep(0.94, 1.95, distance + edge)
			var wet := clampf(1.0 - absf(height_at(px, pz) - WATER_LEVEL) * 0.8, 0.0, 1.0)
			var moss := 0.5 + 0.25 * sin(px * 0.42 + pz * 0.56) + 0.22 * sin(px * 0.93 - pz * 0.61)
			moss = clampf(moss + wet * 0.3, 0.0, 1.0)
			surface.set_color(Color(dirt, moss, clampf(distance * 0.5, 0.0, 1.0), 1))
			surface.set_uv(Vector2(px, pz) * 0.54)
			surface.add_vertex(Vector3(px, height_at(px, pz), pz))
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
