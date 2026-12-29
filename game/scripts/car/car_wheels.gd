extends RefCounted

## Recorta as quatro rodas da malha única do Maverick para que girem na partida.

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")

const RADIUS := 0.374
const HEIGHT := 0.38
## Onde ficam os eixos ao longo do carro (dianteiro e traseiro).
const AXLES: Array[float] = [-1.4, 1.24]


static func split(car: Node3D, model: Node3D) -> Array[Node3D]:
	var wheels: Array[Node3D] = []
	var found := model.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		return wheels
	var body := found[0] as MeshInstance3D
	var to_car := Seated.relative(body, car)
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var cut: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in range(0, indices.size(), 3):
		var middle := to_car * ((points[indices[i]] + points[indices[i + 1]] + points[indices[i + 2]]) / 3.0)
		var wheel := -1
		if absf(middle.x) > 0.56:
			for axle in range(2):
				if Vector2(middle.z - AXLES[axle], middle.y - HEIGHT).length() < RADIUS:
					wheel = axle * 2 + (0 if middle.x < 0.0 else 1)
		if wheel < 0:
			keep.append_array(indices.slice(i, i + 3))
		else:
			cut[wheel].append_array(indices.slice(i, i + 3))
	var material := body.mesh.surface_get_material(0)
	var skin := body.material_override
	body.mesh = _mesh(arrays, keep, material)
	for wheel in range(4):
		if cut[wheel].is_empty():
			continue
		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, HEIGHT, AXLES[wheel / 2])
		car.add_child(pivot)
		var tyre := MeshInstance3D.new()
		tyre.mesh = _mesh(arrays, cut[wheel], material)
		tyre.material_override = skin
		tyre.transform = pivot.transform.affine_inverse() * to_car
		pivot.add_child(tyre)
		wheels.append(pivot)
	return wheels


static func _mesh(arrays: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var copy := arrays.duplicate()
	copy[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, copy)
	mesh.surface_set_material(0, material)
	return mesh
