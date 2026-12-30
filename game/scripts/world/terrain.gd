## O chão em blocos de 200 m. A malha existe para o mapa todo, com menos detalhe ao
## longe; a colisão só existe em volta de quem precisa dela.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Art := preload("res://scripts/world/art.gd")
const TILE := 200.0
const TILES := 20
const CELLS := 100
## [distância até a borda do bloco, divisões da malha]
const DETAIL := [[60.0, 100], [320.0, 50], [900.0, 25], [INF, 10]]
const COLLIDE_WITHIN := 70.0

var _tiles: Array[MeshInstance3D] = []
var _detail := PackedInt32Array()
var _meshes: Dictionary = {}
var _bodies: Dictionary = {}


func build() -> void:
	var image := Image.create_from_data(World.SIDE, World.SIDE, false, Image.FORMAT_RF, World.heights.to_byte_array())
	var soil := Image.create_from_data(World.SIDE, World.SIDE, false, Image.FORMAT_RGBA8, World.ground)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/world_ground.gdshader")
	skin.set_shader_parameter("height_map", ImageTexture.create_from_image(image))
	skin.set_shader_parameter("ground_map", ImageTexture.create_from_image(soil))
	for entry: Array in [["grass", "world_grass"], ["woods", "world_woods"], ["cliff", "world_cliff"], ["dirt", "ground"]]:
		skin.set_shader_parameter(entry[0] + "_tex", Art.map(entry[1]))
		skin.set_shader_parameter(entry[0] + "_nor", Art.map(entry[1], "normal"))
	skin.set_shader_parameter("snow_nor", Art.map("world_snow", "normal"))
	var marks := PackedVector4Array()
	for trap: Dictionary in World.traps:
		marks.append(Vector4(trap.at.x, trap.at.z, 1.0 if trap.kind == World.Surface.MUD else 2.0, 0))
	marks.resize(9)
	skin.set_shader_parameter("traps", marks)
	for step: Array in DETAIL:
		_meshes[step[1]] = _grid(step[1])
	for tz in range(TILES):
		for tx in range(TILES):
			var tile := MeshInstance3D.new()
			tile.position = Vector3(tx * TILE - World.HALF, 0, tz * TILE - World.HALF)
			tile.mesh = _meshes[10]
			tile.material_override = skin
			var low := INF
			var high := -INF
			for z in range(0, CELLS + 1, 5):
				for x in range(0, CELLS + 1, 5):
					var h := World.heights[(tz * CELLS + z) * World.SIDE + tx * CELLS + x]
					low = minf(low, h)
					high = maxf(high, h)
			tile.custom_aabb = AABB(Vector3(0, low - 25.0, 0), Vector3(TILE, high - low + 40.0, TILE))
			add_child(tile)
			_tiles.append(tile)
			_detail.append(10)


## Grade plana com saia; o shader dá a altura.
func _grid(cells: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	var side := cells + 1
	var gap := TILE / cells
	for z in range(side):
		for x in range(side):
			points.append(Vector3(x * gap, 0, z * gap))
	for z in range(cells):
		for x in range(cells):
			var a := z * side + x
			indices.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var drop := minf(gap * 0.6, 9.0)
	for edge: Array in [[0, 1], [cells * side, 1], [0, side], [cells, side]]:
		var first := points.size()
		for i in range(side):
			points.append(points[edge[0] + i * edge[1]] + Vector3(0, -drop, 0))
		for i in range(cells):
			var a: int = edge[0] + i * edge[1]
			var b: int = a + edge[1]
			# Dos dois lados: a saia é vista por qualquer vizinho.
			indices.append_array([a, b, first + i, b, first + i + 1, first + i, b, a, first + i, b, first + i, first + i + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _gap(tile: Vector2, point: Vector3) -> float:
	var corner := tile * TILE - Vector2(World.HALF, World.HALF)
	var p := Vector2(point.x, point.z)
	return (p - p.clamp(corner, corner + Vector2(TILE, TILE))).length()


## Detalhe conforme a câmera.
func look_from(eye: Vector3) -> void:
	for i in range(_tiles.size()):
		var gap := _gap(Vector2(i % TILES, i / TILES), eye)
		for step: Array in DETAIL:
			if gap <= step[0]:
				if _detail[i] != step[1]:
					_detail[i] = step[1]
					_tiles[i].mesh = _meshes[step[1]]
				break


## Garante colisão em volta de cada ponto. `all` monta tudo já; senão, um bloco por vez.
func collide_around(points: Array[Vector3], all := false) -> void:
	var wanted := {}
	for point in points:
		var middle := Vector2i(((Vector2(point.x, point.z) + Vector2(World.HALF, World.HALF)) / TILE).floor())
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var tile := middle + Vector2i(dx, dz)
				if tile.x >= 0 and tile.y >= 0 and tile.x < TILES and tile.y < TILES and _gap(Vector2(tile), point) < COLLIDE_WITHIN:
					wanted[tile] = _gap(Vector2(tile), point)
	var order := wanted.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return wanted[a] < wanted[b])
	for tile: Vector2i in order:
		if not _bodies.has(tile):
			_bodies[tile] = _body(tile)
			if not all:
				break
	for tile: Vector2i in _bodies.keys():
		if not wanted.has(tile) and points.all(func(p: Vector3) -> bool: return _gap(Vector2(tile), p) > COLLIDE_WITHIN * 2.0):
			(_bodies[tile] as Node).queue_free()
			_bodies.erase(tile)


func has_ground(point: Vector3) -> bool:
	return _bodies.has(Vector2i(((Vector2(point.x, point.z) + Vector2(World.HALF, World.HALF)) / TILE).floor()))


func _body(tile: Vector2i) -> StaticBody3D:
	var data := PackedFloat32Array()
	for z in range(CELLS + 1):
		var first := (tile.y * CELLS + z) * World.SIDE + tile.x * CELLS
		data.append_array(World.heights.slice(first, first + CELLS + 1))
	# A forma usa 1 m por ponto; a escala uniforme de 2 pede a altura pela metade.
	for i in range(data.size()):
		data[i] *= 0.5
	var shape := HeightMapShape3D.new()
	shape.map_width = CELLS + 1
	shape.map_depth = CELLS + 1
	shape.map_data = data
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.scale = Vector3.ONE * World.STEP
	body.add_child(holder)
	body.position = Vector3((tile.x + 0.5) * TILE - World.HALF, 0, (tile.y + 0.5) * TILE - World.HALF)
	add_child(body)
	return body
