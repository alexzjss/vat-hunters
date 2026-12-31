extends RefCounted

## Veste os itens com os modelos do Tripo sem mexer em pegadas e animações: o
## modelo antigo continua como nó (escondido) e o novo entra como filho, no mesmo
## tamanho e centro. Os modelos do Tripo vêm com a frente em +X.

const DIR := "res://assets/models/hero_items/"
## scale: ajuste sobre o maior lado do modelo antigo. raise: sobe o modelo na mão, em metros.
const ITEMS := {
	"emf_reader": {"turn": Vector3(90, 0, 0), "spin": -90.0, "scale": 0.68, "raise": 0.04, "push": 0.025},
	"flashlight": {"turn": Vector3(0, 90, 0), "scale": 0.85},
	"iron_bar": {"along": Vector3(0, 0.87, -0.5), "scale": 1.0},
	"ritual_salt": {"turn": Vector3(0, -90, 0), "scale": 0.65},
	"gas_can": {"turn": Vector3(0, 90, 0)},
	"lighter": {"turn": Vector3(0, -90, 0), "scale": 1.0},
	"flare": {"turn": Vector3(-90, 0, 0)},
	"flare_gun": {"turn": Vector3.ZERO},
	"molotov": {"turn": Vector3(0, -90, 0)},
	"stun_gun": {"turn": Vector3.ZERO},
	"power_cable": {"turn": Vector3(90, 0, 0), "scale": 0.75},
	"fuses": {"turn": Vector3(35, 0, 0), "scale": 1.1},
	"silver_blade": {"along": Vector3(0, 0, -1), "scale": 1.0},
	"instant_camera": {"turn": Vector3(0, 90, 0)},
	"tape_recorder": {"turn": Vector3(0, -90, 0), "scale": 0.95},
	"thermometer": {"turn": Vector3(0, -90, 0), "scale": 1.2, "raise": 0.005},
	# A ponta mais fina é o fundo do cabo; a lente vai para -Z.
	"uv_flashlight": {"along": Vector3(0, 0, 1), "scale": 1.36, "raise": 0.033, "push": 0.0},
	"sample_kit": {"turn": Vector3(0, -90, 0), "scale": 1.0},
}


## Devolve o próprio `old`; sem o GLB novo, nada muda.
static func dress(old: Node3D, asset: String) -> Node3D:
	if old == null or not ITEMS.has(asset):
		return old
	var model := _load(DIR + asset + ".glb")
	if model == null:
		return old
	var info: Dictionary = ITEMS[asset]
	var target := _bounds(old, old.transform.affine_inverse())
	var turn := Basis.from_euler(info.get("turn", Vector3.ZERO) * (PI / 180.0))
	if info.has("along"):
		turn = Basis(Quaternion(_tip_axis(model), (info.along as Vector3).normalized()))
	var spin := Basis(Vector3.BACK, deg_to_rad(float(info.get("spin", 0.0))))
	turn = spin * turn
	var turned := _bounds(model, Transform3D(turn, Vector3.ZERO))
	var ratio := float(info.get("scale", 1.0)) * target.get_longest_axis_size() / turned.get_longest_axis_size()
	var center := target.get_center()
	center += Vector3(0, float(info.get("raise", 0.0)), float(info.get("push", 0.0)))
	for node in old.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).mesh = _hidden((node as MeshInstance3D).mesh)
	# Leva unidades do modelo já virado para o espaço do item, para quem pinta por cima.
	old.set_meta(&"face", Transform3D(spin.scaled(Vector3.ONE * ratio), center - ratio * turned.get_center()))
	model.name = "TripoModel"
	model.transform = Transform3D(turn.scaled(Vector3.ONE * ratio), center - ratio * turned.get_center()) * model.transform
	old.add_child(model)
	return old


## Importado no jogo exportado; arquivo fonte quando não há cache do editor.
static func _load(path: String) -> Node3D:
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			return document.generate_scene(state) as Node3D
	return null


## Some com o desenho e mantém o nó, o material e os limites que o jogo consulta.
static func _hidden(mesh: Mesh) -> Mesh:
	if mesh == null:
		return null
	var empty := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	empty.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var original := mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
	empty.surface_set_material(0, original)
	empty.custom_aabb = mesh.get_aabb()
	return empty


## Limites das malhas, vistos pelo pai do nó.
static func _bounds(node: Node3D, parent := Transform3D.IDENTITY) -> AABB:
	var transform := parent * node.transform
	var bounds := AABB()
	if node is MeshInstance3D and node.mesh != null:
		bounds = transform * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var other := _bounds(child, transform)
			if other.has_volume():
				bounds = bounds.merge(other) if bounds.has_volume() else other
	return bounds


## Eixo mais comprido do modelo (PCA), apontando para a ponta mais fina.
static func _tip_axis(model: Node3D) -> Vector3:
	var points := PackedVector3Array()
	_collect(model, Transform3D.IDENTITY, points)
	var mean := Vector3.ZERO
	for p in points:
		mean += p
	mean /= points.size()
	var axis := Vector3(1, 0.3, 0.2).normalized()
	for i in range(24):
		var next := Vector3.ZERO
		for p in points:
			next += (p - mean) * axis.dot(p - mean)
		axis = next.normalized()
	var ends := Vector2.ZERO
	var counts := Vector2.ZERO
	for p in points:
		var along := axis.dot(p - mean)
		var side := 0 if along > 0.0 else 1
		ends[side] += (p - mean - axis * along).length() * absf(along)
		counts[side] += absf(along)
	return axis if ends.x / counts.x < ends.y / counts.y else -axis


static func _collect(node: Node3D, parent: Transform3D, points: PackedVector3Array) -> void:
	var transform := parent * node.transform
	if node is MeshInstance3D and node.mesh != null:
		for p: Vector3 in node.mesh.get_faces():
			points.append(transform * p)
	for child in node.get_children():
		if child is Node3D:
			_collect(child, transform, points)
