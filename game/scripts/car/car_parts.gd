## Recorta da malha única do Maverick o volante e a tampa do porta-malas, para girarem.
extends RefCounted

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const TRUNK_HINGE := Vector3(0, 1.15, 1.24)
const TRUNK_OPEN := 1.05


## O volante com o eixo no centro do aro; gire em torno de `axis()`.
static func steering_wheel(car: Node3D, model: Node3D) -> Node3D:
	var normal := axis()
	return _cut(car, model, Seated.WHEEL, func(p: Vector3) -> bool:
		var q := p - Seated.WHEEL
		var off := absf(q.dot(normal))
		return off < 0.055 and (q - normal * q.dot(normal)).length() < 0.2)


## Aponta para quem dirige.
static func axis() -> Vector3:
	return Vector3.RIGHT.cross(Seated.WHEEL_UP).normalized()


## A tampa, com a dobradiça junto ao vidro, e o vão escuro por baixo.
static func trunk(car: Node3D, model: Node3D) -> Node3D:
	var lid := _cut(car, model, TRUNK_HINGE, func(p: Vector3) -> bool:
		return p.z > 1.3 and p.z < 2.13 and absf(p.x) < 0.64 and p.y > 1.04)
	if lid == null:
		return null
	var carpet := StandardMaterial3D.new()
	carpet.albedo_color = Color("#17130f")
	carpet.roughness = 1.0
	for part: Array in [[Vector3(1.24, 0.03, 0.9), Vector3(0, 0.62, 1.71)], [Vector3(1.24, 0.5, 0.03), Vector3(0, 0.86, 1.27)],
			[Vector3(1.24, 0.42, 0.03), Vector3(0, 0.82, 2.14)], [Vector3(0.03, 0.5, 0.9), Vector3(-0.63, 0.86, 1.71)], [Vector3(0.03, 0.5, 0.9), Vector3(0.63, 0.86, 1.71)]]:
		_box(car, part[0], part[1], carpet)
	# Por baixo da chapa: reforço e forro, onde a B3 prende o quadro.
	_box(lid, Vector3(1.16, 0.012, 0.78), Vector3(0, -0.03, 0.48), carpet)
	return lid


static func _box(parent: Node3D, size: Vector3, at: Vector3, skin: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = skin
	node.position = at
	parent.add_child(node)
	return node


static func _cut(car: Node3D, model: Node3D, pivot_at: Vector3, inside: Callable) -> Node3D:
	var found := model.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		return null
	var body := found[0] as MeshInstance3D
	var to_car := Seated.relative(body, car)
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var cut := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var middle := to_car * ((points[indices[i]] + points[indices[i + 1]] + points[indices[i + 2]]) / 3.0)
		(cut if inside.call(middle) else keep).append_array(indices.slice(i, i + 3))
	if cut.is_empty():
		return null
	var material := body.mesh.surface_get_material(0)
	body.mesh = _mesh(arrays, keep, material)
	var pivot := Node3D.new()
	pivot.position = pivot_at
	car.add_child(pivot)
	var piece := MeshInstance3D.new()
	piece.mesh = _mesh(arrays, cut, material)
	piece.material_override = body.material_override
	piece.transform = pivot.transform.affine_inverse() * to_car
	pivot.add_child(piece)
	return pivot


static func _mesh(arrays: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var copy := arrays.duplicate()
	copy[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, copy)
	mesh.surface_set_material(0, material)
	return mesh
