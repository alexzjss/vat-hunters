## A mata em células de 50 m em volta da câmera, montada em segundo plano. A posição
## de cada árvore sai da célula, então é igual nos dois computadores. De perto, galhos
## recortados com sombra; de longe, poucas cartas.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Pines := preload("res://scripts/world/pines.gd")
const CELL := 50.0
const SPACING := 6.2
const VIEW := 430.0
## Distância do centro da célula em que se troca de versão.
const NEAR := 88.0
const TRUNK_WITHIN := 50.0
const TRUNK_RADIUS := 0.24

var _cells: Dictionary = {}
var _jobs: Dictionary = {}
var _bodies: Dictionary = {}
var _full: Array[ArrayMesh] = []
var _far: Array[ArrayMesh] = []
var _trunk := CylinderShape3D.new()


func build() -> void:
	_trunk.radius = TRUNK_RADIUS
	_trunk.height = 5.0
	var wood := Pines.bark()
	var leaf := Pines.needles()
	for kind in range(Pines.KINDS):
		_full.append(Pines.full(kind, wood, leaf))
	_full.append(Pines.dead(wood))
	for kind in range(2):
		_far.append(Pines.far(kind, wood, leaf))
	_far.append(_full[Pines.KINDS])


## Lotes da célula, um por tipo de árvore, em 12 números por árvore (formato do
## MultiMesh). O último lote é o de troncos secos.
static func plant(cell: Vector2i) -> Array[PackedFloat32Array]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell) + 7717
	var out: Array[PackedFloat32Array] = []
	for kind in range(Pines.KINDS + 1):
		out.append(PackedFloat32Array())
	var origin := Vector2(cell) * CELL
	var count := int(CELL / SPACING)
	for z in range(count):
		for x in range(count):
			var at := origin + (Vector2(x, z) + Vector2(dice.randf(), dice.randf())) * SPACING
			var luck := dice.randf()
			var tall := dice.randf_range(9.0, 19.0)
			var wide := tall * dice.randf_range(0.85, 1.15)
			var turn := dice.randf() * TAU
			var kind := dice.randi() % Pines.KINDS
			if dice.randf() < 0.045:
				kind = Pines.KINDS
			var density := World.forest_at(at.x, at.y)
			if absf(at.x) > World.HALF - 4.0 or absf(at.y) > World.HALF - 4.0 or density < 0.12 + luck * 0.88:
				continue
			# Na borda da mata as árvores são mais novas.
			var young := lerpf(0.55, 1.0, smoothstep(0.15, 0.7, density))
			var c := cos(turn) * wide * young
			var s := sin(turn) * wide * young
			out[kind].append_array([c, 0.0, s, at.x, 0.0, tall * young, 0.0, World.height_at(at.x, at.y) - 0.2, -s, 0.0, c, at.y])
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
			elif _jobs.size() < 8:
				var box := []
				_jobs[cell] = [WorkerThreadPool.add_task(func() -> void: box.append(plant(cell))), box]
	# Duas células prontas por quadro, para não engasgar.
	var shown := 0
	for cell: Vector2i in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[cell][0]):
			WorkerThreadPool.wait_for_task_completion(_jobs[cell][0])
			_show(cell, _jobs[cell][1][0])
			_jobs.erase(cell)
			shown += 1
			if shown >= 2:
				break
	for cell: Vector2i in _cells.keys():
		if _gap(cell, middle) > VIEW + CELL:
			if _cells[cell].node != null:
				_cells[cell].node.queue_free()
			_cells.erase(cell)


static func _gap(cell: Vector2i, point: Vector2) -> float:
	var corner := Vector2(cell) * CELL
	return (point - point.clamp(corner, corner + Vector2(CELL, CELL))).length()


func _show(cell: Vector2i, lots: Array[PackedFloat32Array]) -> void:
	var holder: Node3D = null
	if lots.any(func(lot: PackedFloat32Array) -> bool: return not lot.is_empty()):
		holder = Node3D.new()
		add_child(holder)
		var merged: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), lots[Pines.KINDS]]
		for kind in range(Pines.KINDS + 1):
			_batch(holder, _full[kind], lots[kind], true)
			if kind < Pines.KINDS:
				merged[kind % 2].append_array(lots[kind])
		for kind in range(3):
			_batch(holder, _far[kind], merged[kind], false)
	_cells[cell] = {"node": holder, "buffer": lots}


func _batch(holder: Node3D, mesh: Mesh, lot: PackedFloat32Array, near: bool) -> void:
	if lot.is_empty():
		return
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = mesh
	trees.instance_count = lot.size() / 12
	trees.buffer = lot
	var node := MultiMeshInstance3D.new()
	node.multimesh = trees
	if near:
		node.visibility_range_end = NEAR
	else:
		node.visibility_range_begin = NEAR
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)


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
	var lots: Array[PackedFloat32Array] = _cells[cell].buffer if _cells.has(cell) else plant(cell)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for buffer in lots:
		for i in range(0, buffer.size(), 12):
			PhysicsServer3D.body_add_shape(body.get_rid(), _trunk.get_rid(),
				Transform3D(Basis.IDENTITY, Vector3(buffer[i + 3], buffer[i + 7] + 2.3, buffer[i + 11])))
	return body


func _exit_tree() -> void:
	for cell: Vector2i in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[cell][0])
	_jobs.clear()
