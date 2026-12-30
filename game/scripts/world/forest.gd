## A mata em células de 100 m em volta da câmera, montada em segundo plano. A posição
## de cada árvore sai da célula, então é igual nos dois computadores.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const CELL := 100.0
const SPACING := 6.4
const VIEW := 430.0
const TRUNK_WITHIN := 50.0
const TRUNK_RADIUS := 0.26

var _cells: Dictionary = {}
var _jobs: Dictionary = {}
var _bodies: Dictionary = {}
var _mesh: ArrayMesh
var _trunk := CylinderShape3D.new()


func build() -> void:
	_trunk.radius = TRUNK_RADIUS
	_trunk.height = 5.0
	_mesh = _pine()


## Pinheiro em blocos: tronco e três saias de galhos.
func _pine() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for part: Array in [[[[0.09, 0.2, 9.0, 4.5]], Color("#33261b")], [[[0.35, 2.0, 3.6, 3.6], [0.2, 1.55, 3.4, 6.2], [0.0, 1.05, 3.6, 8.9]], Color("#1a2a1f")]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ring: Array in part[0]:
			var cone := CylinderMesh.new()
			cone.top_radius = ring[0]
			cone.bottom_radius = ring[1]
			cone.height = ring[2]
			cone.radial_segments = 7
			cone.rings = 1
			tool.append_from(cone, 0, Transform3D(Basis.IDENTITY, Vector3(0, ring[3], 0)))
		tool.commit(mesh)
		var skin := StandardMaterial3D.new()
		skin.albedo_color = part[1]
		skin.roughness = 1.0
		mesh.surface_set_material(mesh.get_surface_count() - 1, skin)
	return mesh


## Transformações da célula, em 12 números por árvore (formato do MultiMesh).
static func plant(cell: Vector2i) -> PackedFloat32Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell) + 7717
	var out := PackedFloat32Array()
	var origin := Vector2(cell) * CELL
	var count := int(CELL / SPACING)
	for z in range(count):
		for x in range(count):
			var at := origin + (Vector2(x, z) + Vector2(dice.randf(), dice.randf())) * SPACING
			var luck := dice.randf()
			var size := dice.randf_range(0.75, 1.45)
			var turn := dice.randf() * TAU
			if absf(at.x) > World.HALF - 4.0 or absf(at.y) > World.HALF - 4.0 or World.forest_at(at.x, at.y) < 0.12 + luck * 0.88:
				continue
			var c := cos(turn) * size
			var s := sin(turn) * size
			out.append_array([c, 0.0, s, at.x, 0.0, size, 0.0, World.height_at(at.x, at.y) - 0.15, -s, 0.0, c, at.y])
	return out


func look_from(eye: Vector3, all := false) -> void:
	var middle := Vector2(eye.x, eye.z)
	var low := ((middle - Vector2(VIEW, VIEW)) / CELL).floor()
	var high := ((middle + Vector2(VIEW, VIEW)) / CELL).floor()
	for z in range(int(low.y), int(high.y) + 1):
		for x in range(int(low.x), int(high.x) + 1):
			var cell := Vector2i(x, z)
			if _cells.has(cell) or _jobs.has(cell) or _gap(cell, middle) > VIEW:
				continue
			if all:
				_show(cell, plant(cell))
			elif _jobs.size() < 6:
				var box := []
				_jobs[cell] = [WorkerThreadPool.add_task(func() -> void: box.append(plant(cell))), box]
	# Uma célula pronta por quadro, para não engasgar.
	for cell: Vector2i in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[cell][0]):
			WorkerThreadPool.wait_for_task_completion(_jobs[cell][0])
			_show(cell, _jobs[cell][1][0])
			_jobs.erase(cell)
			break
	for cell: Vector2i in _cells.keys():
		if _gap(cell, middle) > VIEW + CELL:
			if _cells[cell].node != null:
				_cells[cell].node.queue_free()
			_cells.erase(cell)


static func _gap(cell: Vector2i, point: Vector2) -> float:
	var corner := Vector2(cell) * CELL
	return (point - point.clamp(corner, corner + Vector2(CELL, CELL))).length()


func _show(cell: Vector2i, buffer: PackedFloat32Array) -> void:
	var node: MultiMeshInstance3D = null
	if not buffer.is_empty():
		var trees := MultiMesh.new()
		trees.transform_format = MultiMesh.TRANSFORM_3D
		trees.mesh = _mesh
		trees.instance_count = buffer.size() / 12
		trees.buffer = buffer
		node = MultiMeshInstance3D.new()
		node.multimesh = trees
		add_child(node)
	_cells[cell] = {"node": node, "buffer": buffer}


## Troncos sólidos em volta do carro e dos caçadores.
func collide_around(points: Array[Vector3]) -> void:
	for point in points:
		var middle := Vector2(point.x, point.z)
		var low := ((middle - Vector2.ONE * TRUNK_WITHIN) / CELL).floor()
		var high := ((middle + Vector2.ONE * TRUNK_WITHIN) / CELL).floor()
		for z in range(int(low.y), int(high.y) + 1):
			for x in range(int(low.x), int(high.x) + 1):
				var cell := Vector2i(x, z)
				if not _bodies.has(cell):
					_bodies[cell] = _trunks(cell)
	for cell: Vector2i in _bodies.keys():
		if points.all(func(p: Vector3) -> bool: return _gap(cell, Vector2(p.x, p.z)) > TRUNK_WITHIN * 2.0):
			(_bodies[cell] as Node).queue_free()
			_bodies.erase(cell)


func _trunks(cell: Vector2i) -> StaticBody3D:
	var buffer: PackedFloat32Array = _cells[cell].buffer if _cells.has(cell) else plant(cell)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for i in range(0, buffer.size(), 12):
		PhysicsServer3D.body_add_shape(body.get_rid(), _trunk.get_rid(),
			Transform3D(Basis.IDENTITY, Vector3(buffer[i + 3], buffer[i + 7] + 2.3, buffer[i + 11])))
	return body


func _exit_tree() -> void:
	for cell: Vector2i in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[cell][0])
	_jobs.clear()
