## O que cresce e cai no chão perto da câmera: capim, samambaia, arbusto, pedra, galho
## e tronco. Células de 16 m, montadas aos poucos e iguais nos dois computadores.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Art := preload("res://scripts/world/art.gd")
const CELL := 16.0
const VIEW := 46.0
const FAR_VIEW := 95.0

## [modelo, chance por célula na mata, chance no campo, na neve, menor, maior, sombra, longe, afunda]
const THINGS := [
	["fern_02", 7.0, 0.6, 0.0, 0.6, 1.25, false, false, 0.03],
	["shrub_02", 0.9, 0.5, 0.0, 0.4, 0.85, true, true, 0.05],
	["rock_moss_set_01", 0.35, 0.16, 0.12, 0.25, 0.8, true, true, 0.25],
	["dead_tree_trunk_02", 0.12, 0.02, 0.05, 0.7, 1.2, true, true, 0.12],
	["dry_branches_medium_01", 1.3, 0.1, 0.25, 0.9, 1.9, false, false, 0.02],
	["world/namaqualand_boulder_02", 0.1, 0.1, 0.12, 0.7, 1.7, true, true, 0.3],
]

const BLADES := 22

var _parts: Array = []
var _tuft: ArrayMesh
var _grass: ShaderMaterial
var _cells: Dictionary = {}
var _queue: Array[Vector2i] = []


func build() -> void:
	for thing: Array in THINGS:
		_parts.append(Art.parts(thing[0]))
	_grass = ShaderMaterial.new()
	_grass.shader = preload("res://shaders/world_grass.gdshader")
	_tuft = _blade_tuft()


## Uma touceira: lâminas de verdade, abertas para fora e curvadas. UV.x: sorte da lâmina;
## UV.y: 0 na raiz, 1 na ponta.
func _blade_tuft() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(BLADES):
		var out := Vector3.RIGHT.rotated(Vector3.UP, k * 2.399)
		var spread := sqrt((k + 0.5) / BLADES)
		var root := out * 0.2 * spread
		var tall := dice.randf_range(0.2, 0.46) * (1.15 - 0.35 * spread)
		var reach := tall * (0.12 + 0.55 * spread * dice.randf_range(0.5, 1.2))
		var side := out.rotated(Vector3.UP, dice.randf_range(0.6, 2.5)) * 0.011
		var luck := dice.randf()
		var middle := root + out * reach * 0.32 + Vector3.UP * tall * 0.58
		var tip := root + out * reach + Vector3.UP * tall
		for corner: Array in [[root - side, 0.0], [middle - side * 0.75, 0.58], [middle + side * 0.75, 0.58],
			[root - side, 0.0], [middle + side * 0.75, 0.58], [root + side, 0.0],
			[middle - side * 0.75, 0.58], [tip, 1.0], [middle + side * 0.75, 0.58]]:
			tool.set_uv(Vector2(luck, corner[1]))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	return tool.commit()


func look_from(eye: Vector3, all := false) -> void:
	var middle := Vector2(eye.x, eye.z)
	var low := ((middle - Vector2.ONE * FAR_VIEW) / CELL).floor()
	var high := ((middle + Vector2.ONE * FAR_VIEW) / CELL).floor()
	var nearest := Vector2i.MAX
	var best := INF
	for z in range(int(low.y), int(high.y) + 1):
		for x in range(int(low.x), int(high.x) + 1):
			var cell := Vector2i(x, z)
			var gap := (Vector2(cell) * CELL + Vector2.ONE * CELL * 0.5).distance_to(middle)
			if gap > FAR_VIEW or _cells.has(cell):
				continue
			if all:
				_grow(cell)
			elif gap < best:
				best = gap
				nearest = cell
	# Uma célula por quadro, a mais próxima primeiro.
	if best < INF:
		_grow(nearest)
	for cell: Vector2i in _cells.keys():
		if (Vector2(cell) * CELL + Vector2.ONE * CELL * 0.5).distance_to(middle) > FAR_VIEW + CELL * 1.5:
			if _cells[cell] != null:
				(_cells[cell] as Node).queue_free()
			_cells.erase(cell)


func _grow(cell: Vector2i) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(cell) + 991
	var origin := Vector2(cell) * CELL
	var holder: Node3D = null
	var blades := PackedFloat32Array()
	for i in range(104):
		var at := origin + Vector2(dice.randf(), dice.randf()) * CELL
		var size := dice.randf_range(0.75, 1.6)
		var turn := dice.randf() * TAU
		var luck := dice.randf()
		var road := World.road_distance(at.x, at.y)
		if road < 4.0 or World.on_floor(at.x, at.y) or World.in_hole(at.x, at.y) or luck < World.forest_at(at.x, at.y) * 0.85 or World.snow_at(at.x, at.y) > 0.35:
			continue
		var h := World.height_at(at.x, at.y)
		if h < 0.8 or World.pond_level_at(at.x, at.y) > h or World.normal_at(at.x, at.y).y < 0.82:
			continue
		# Mais alto na beira da estrada.
		size *= 1.25 if road < 9.0 else 1.0
		var c := cos(turn) * size
		var s := sin(turn) * size
		blades.append_array([c, 0.0, s, at.x, 0.0, size, 0.0, h - 0.03, -s, 0.0, c, at.y])
	if not blades.is_empty():
		holder = Node3D.new()
		_batch(holder, _tuft, blades, false, VIEW, _grass)
	for t in range(THINGS.size()):
		var thing: Array = THINGS[t]
		var kinds: Array = _parts[t]
		if kinds.is_empty():
			continue
		var lots := {}
		for i in range(12):
			if i >= int(ceilf(maxf(thing[1], thing[2]))):
				break
			var at := origin + Vector2(dice.randf(), dice.randf()) * CELL
			var luck := dice.randf()
			var pick := dice.randi() % kinds.size()
			var size := dice.randf_range(thing[4], thing[5])
			var turn := dice.randf() * TAU
			var woods := World.forest_at(at.x, at.y)
			var chance := lerpf(thing[2], thing[1], woods)
			if World.snow_at(at.x, at.y) > 0.4:
				chance = thing[3]
			if luck > chance / ceilf(maxf(thing[1], thing[2])) or World.road_distance(at.x, at.y) < (4.6 if size < 1.3 else 6.5):
				continue
			if World.surface_at(at.x, at.y) == World.Surface.WATER or World.cleared(at.x, at.y) or World.in_hole(at.x, at.y):
				continue
			var mesh: Mesh = kinds[pick][0]
			var tall: float = mesh.get_aabb().size.y * size
			var pose: Transform3D = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size),
				Vector3(at.x, World.height_at(at.x, at.y) - tall * thing[8], at.y)) * (kinds[pick][1] as Transform3D)
			if not lots.has(pick):
				lots[pick] = PackedFloat32Array()
			var b := pose.basis
			lots[pick].append_array([b.x.x, b.y.x, b.z.x, pose.origin.x, b.x.y, b.y.y, b.z.y, pose.origin.y, b.x.z, b.y.z, b.z.z, pose.origin.z])
		for pick: int in lots:
			if holder == null:
				holder = Node3D.new()
			_batch(holder, kinds[pick][0], lots[pick], thing[6], FAR_VIEW if thing[7] else VIEW)
	if holder != null:
		add_child(holder)
	_cells[cell] = holder


func _batch(holder: Node3D, mesh: Mesh, lot: PackedFloat32Array, shadow: bool, reach: float, skin: Material = null) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = lot.size() / 12
	many.buffer = lot
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = skin
	node.visibility_range_end = reach
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)
