extends Node3D

## Vale do Motel terrain: flat roadside valley pad with a two-lane highway
## corridor, an asphalt parking lot and a flat building pad. Self-contained so
## the farm, sawmill and dam variants can evolve independently.

const STEP := 1.0
const GRID_ORIGIN := Vector2i(-72, -84)
const GRID_SIZE := Vector2i(145, 161)
const VALLEY := Rect2(-62, -74, 124, 140)
const HIGHWAY_X := -20.0
const HIGHWAY_HALF_WIDTH := 3.6
const LOT_CENTER := Vector2(0, 3)
const LOT_HALF := Vector2(13.5, 8.5)
const LOT_HEIGHT := 0.22
const PAD_CENTER := Vector2(1, -9)
const PAD_HALF := Vector2(16.5, 5.6)
const PAD_HEIGHT := 0.34
const SIGN_CENTER := Vector2(-11.5, 6.5)

static var _grid_heights := PackedFloat32Array()


static func highway_distance(x: float, z: float) -> float:
	return absf(x - HIGHWAY_X)


static func _rect_distance(point: Vector2, center: Vector2, half: Vector2) -> float:
	var outside := (point - center).abs() - half
	return outside.maxf(0.0).length()


static func lot_distance(x: float, z: float) -> float:
	return _rect_distance(Vector2(x, z), LOT_CENTER, LOT_HALF)


static func pad_distance(x: float, z: float) -> float:
	return _rect_distance(Vector2(x, z), PAD_CENTER, PAD_HALF)


static func road_distance(x: float, z: float) -> float:
	return minf(highway_distance(x, z) - HIGHWAY_HALF_WIDTH,
		minf(lot_distance(x, z), pad_distance(x, z)))


static func _rect_weight(point: Vector2, center: Vector2, half: Vector2, blend: float) -> float:
	return 1.0 - smoothstep(0.0, blend, _rect_distance(point, center, half))


static func _sample(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var height := 0.24 * sin(x * 0.19 + z * 0.14) + 0.21 * cos(z * 0.29 - x * 0.16)
	height += 0.09 * sin(x * 0.71 - z * 0.49) + 0.07 * cos(x * 0.53 + z * 0.66)
	var outer := smoothstep(26.0, 58.0, maxf(absf(x + 4.0), absf(z)))
	height += outer * (1.45 * sin(x * 0.068 + z * 0.087) + 1.05 * cos(z * 0.11 - x * 0.043))
	height += outer * 0.9
	# Highway corridor: long shallow grade along z, flat across the lanes.
	var corridor := 1.0 - smoothstep(HIGHWAY_HALF_WIDTH + 1.6, HIGHWAY_HALF_WIDTH + 6.5, highway_distance(x, z))
	var grade := -0.06 + z * 0.0045
	height = lerpf(height, grade + 0.35, corridor * 0.92)
	# Building pad first, then the lot, so the overlap settles at lot level
	# (a low step up to the walkway) instead of dirt burying the asphalt.
	height = lerpf(height, PAD_HEIGHT, _rect_weight(point, PAD_CENTER, PAD_HALF, 2.6) * 0.97)
	height = lerpf(height, LOT_HEIGHT, _rect_weight(point, LOT_CENTER, LOT_HALF, 3.2) * 0.97)
	height = lerpf(height, LOT_HEIGHT + 0.05, _rect_weight(point, SIGN_CENTER, Vector2(2.2, 2.2), 2.4) * 0.9)
	return height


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
			var dirt := 1.0 - smoothstep(0.35, 1.6, distance + edge)
			var moss := 0.5 + 0.25 * sin(px * 0.42 + pz * 0.56) + 0.22 * sin(px * 0.93 - pz * 0.61)
			var lane := clampf(1.0 - absf(px - HIGHWAY_X) / (HIGHWAY_HALF_WIDTH + 0.5), 0.0, 1.0)
			surface.set_color(Color(dirt * lane, moss, clampf(distance * 0.5 + lane * 0.34, 0.0, 1.0), 1))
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
