extends RefCounted

## Recorta as duas portas da malha única do Maverick para que abram de verdade. Cada
## porta vira um nó com o eixo na dobradiça, com um forro por dentro.

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Art := preload("res://scripts/world/art.gd")

## Contorno da porta visto de lado (z, y), medido no modelo.
const OUTLINE: PackedVector2Array = [Vector2(-0.76, 0.43), Vector2(0.45, 0.43), Vector2(0.455, 1.13),
	Vector2(0.415, 1.495), Vector2(-0.36, 1.495), Vector2(-0.78, 1.13)]
const HINGE := Vector3(0.9, 0.0, -0.76)
## Onde a mão pega a maçaneta, com a porta fechada (lado do motorista).
const HANDLE := Vector3(-0.93, 0.99, 0.36)
const OPEN_ANGLE := 1.12


## Devolve [porta do motorista, porta do carona].
static func split(car: Node3D, model: Node3D) -> Array[Node3D]:
	var doors: Array[Node3D] = []
	var found := model.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		return doors
	var body := found[0] as MeshInstance3D
	var to_car := Seated.relative(body, car)
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	var cut: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	for i in range(0, indices.size(), 3):
		var middle := to_car * ((points[indices[i]] + points[indices[i + 1]] + points[indices[i + 2]]) / 3.0)
		var target := keep
		var out := absf(middle.x) > (0.74 if middle.y < 1.13 else 0.56)
		var side := 0 if middle.x < 0.0 else 1
		if out and Geometry2D.is_point_in_polygon(Vector2(middle.z, middle.y), OUTLINE):
			cut[side].append_array(indices.slice(i, i + 3))
		else:
			keep.append_array(indices.slice(i, i + 3))
	var skin := body.material_override
	body.mesh = _mesh(arrays, keep, body.mesh.surface_get_material(0))
	for side in range(2):
		var mirror := -1.0 if side == 0 else 1.0
		var pivot := Node3D.new()
		pivot.position = Vector3(HINGE.x * mirror, HINGE.y, HINGE.z)
		car.add_child(pivot)
		var leaf := MeshInstance3D.new()
		leaf.mesh = _mesh(arrays, cut[side], body.mesh.surface_get_material(0))
		leaf.material_override = skin
		leaf.transform = pivot.transform.affine_inverse() * to_car
		pivot.add_child(leaf)
		_lining(pivot, mirror)
		_frame(car, mirror)
		doors.append(pivot)
	return doors


## Abre a porta de 0 (fechada) a 1 (toda aberta).
static func swing(door: Node3D, side: int, amount: float) -> void:
	door.rotation.y = (-OPEN_ANGLE if side == 0 else OPEN_ANGLE) * amount


## A maçaneta do motorista com a porta aberta em `amount`.
static func handle_at(amount: float) -> Vector3:
	var hinge := Vector3(-HINGE.x, 0.0, HINGE.z)
	return hinge + Basis(Vector3.UP, -OPEN_ANGLE * amount) * (HANDLE - hinge)


static func _mesh(arrays: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var copy := arrays.duplicate()
	copy[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, copy)
	mesh.surface_set_material(0, material)
	return mesh


## Chapas que tapam o que a malha não tinha atrás da porta: coluna da frente e soleira.
static func _frame(car: Node3D, mirror: float) -> void:
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#15110e")
	trim.roughness = 0.8
	for part: Array in [[Vector3(0.05, 0.66, 0.3), Vector3(mirror * 0.8, 0.76, -0.88)],
			[Vector3(0.22, 0.07, 1.22), Vector3(mirror * 0.72, 0.41, -0.155)]]:
		var node := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		node.mesh = box
		node.material_override = trim
		node.position = part[1]
		car.add_child(node)


## O forro de couro, o descansa-braço e o puxador que se vê com a porta aberta.
static func _lining(pivot: Node3D, mirror: float) -> void:
	var leather := StandardMaterial3D.new()
	leather.albedo_texture = Art.texture("res://assets/ui/car/h_leather.png")
	leather.albedo_color = Color(0.3, 0.17, 0.1)
	leather.roughness = 0.6
	leather.uv1_triplanar = true
	leather.uv1_scale = Vector3.ONE * 3.0
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color("#c9c4ba")
	chrome.metallic = 0.9
	chrome.roughness = 0.25
	var inner := mirror * 0.8
	for part: Array in [[Vector3(0.04, 0.52, 1.14), Vector3(inner, 0.8, -0.155), leather],
			[Vector3(0.09, 0.07, 0.62), Vector3(inner - mirror * 0.04, 0.8, -0.02), leather],
			[Vector3(0.025, 0.028, 0.15), Vector3(inner - mirror * 0.04, 0.9, -0.33), chrome],
			[Vector3(0.05, 0.035, 1.12), Vector3(inner, 1.075, -0.16), leather]]:
		var node := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		node.mesh = box
		node.material_override = part[2]
		node.position = (part[1] as Vector3) - pivot.position
		pivot.add_child(node)
