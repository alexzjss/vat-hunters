## Personagens do Caso 5: o GLB em assets/models/characters/remanso_<id>.glb é
## usado; sem ele entra um boneco provisório. Contrato: origem nos pés, frente em -Z, 1 unidade
## = 1 metro. A altura de HEIGHTS é aplicada automaticamente.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/creatures/townsfolk_rig.gd")

## Moradores: MakeHuman (CC0) em models/townsfolk, com o rig dos de Porto Amaro.
const NEIGHBOURS := ["cida", "amaro", "bento", "sales", "zefa"]


## Respiração e giro de cabeça de quem está parado.
class Idle extends Node:
	var rig: Rig

	func _process(delta: float) -> void:
		rig.animate(delta, 0.0)

const HEIGHTS := {
	"mulher": 1.72, "mulher_afogada": 1.72, "clara": 1.22, "ines": 1.05,
	"cida": 1.62, "amaro": 1.76, "bento": 1.74, "sales": 1.7, "zefa": 1.58,
}
## As duas filhas usam o mesmo modelo: mudam a altura e o tom da camisola.
const SHARED := {"clara": ["filha", Color.WHITE], "ines": ["filha", Color("#e6d9cc")]}
## [roupa, cabelo, saia/vestido]
const LOOKS := {
	"mulher": [Color("#b9b6ac"), Color("#14100e"), true],
	"mulher_afogada": [Color("#6f7466"), Color("#0c0a08"), true],
	"clara": [Color("#b9c2c8"), Color("#3a2618"), true],
	"ines": [Color("#c8b4b4"), Color("#5a3a20"), true],
	"cida": [Color("#6f5a6a"), Color("#a8a29a"), true],
	"amaro": [Color("#3f4a52"), Color("#4a4038"), false],
	"bento": [Color("#17171a"), Color("#c4c0b8"), true],
	"sales": [Color("#7a756a"), Color("#d0ccc4"), false],
	"zefa": [Color("#56604a"), Color("#2a2420"), true],
}


static func build(id: String) -> Node3D:
	var figure := Node3D.new()
	figure.name = "Figure_" + id
	var height: float = HEIGHTS[id]
	if id in NEIGHBOURS and _neighbour(figure, id, height):
		return figure
	var shared: Array = SHARED.get(id, [id, Color.WHITE])
	var model := HeroModel.load_model("characters/remanso_" + String(shared[0]))
	if model != null and HeroModel.fit(model, 0.0, Vector3.AXIS_Y, height, Vector3.ZERO):
		if shared[1] != Color.WHITE:
			_tint(model, shared[1])
		figure.add_child(model)
		return figure
	if model != null:
		model.free()
	figure.set_meta(&"template", true)
	var look: Array = LOOKS[id]
	var cloth := _paint(look[0], 0.9, 0.07 if id == "mulher" else 0.0)
	var hair := _paint(look[1], 0.75)
	var skin := _paint(Color("#c9c2bc") if id == "mulher" else Color("#b48a72"), 0.65)
	var body := Node3D.new()
	body.scale = Vector3.ONE * height / 1.8
	figure.add_child(body)
	if look[2]:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.15
		skirt.bottom_radius = 0.4 if id == "mulher" else 0.3
		skirt.height = 1.05
		_node(body, skirt, Vector3(0, 0.55, 0), cloth)
	else:
		for side: float in [-1.0, 1.0]:
			_capsule(body, Vector3(side * 0.11, 0.48, 0), 0.09, 0.96, _paint(Color("#2b2c30"), 0.9))
	_capsule(body, Vector3(0, 1.28, 0), 0.19, 0.64, cloth)
	for side: float in [-1.0, 1.0]:
		_capsule(body, Vector3(side * 0.27, 1.2, 0), 0.055, 0.68, cloth).rotation.z = side * 0.1
		_capsule(body, Vector3(side * 0.31, 0.83, 0), 0.04, 0.13, skin)
		_ball(body, Vector3(side * 0.045, 1.69, -0.12), 0.015, _paint(Color("#0c0a0a"), 0.3))
	_ball(body, Vector3(0, 1.67, 0), 0.13, skin)
	_ball(body, Vector3(0, 1.72, 0.035), 0.14, hair)
	if id == "mulher" or id == "clara" or id == "ines":
		_capsule(body, Vector3(0, 1.48, 0.09), 0.12, 0.55, hair)
	return figure


static func _neighbour(figure: Node3D, id: String, height: float) -> bool:
	var model := HeroModel.load_model("townsfolk/" + id)
	if model == null or not HeroModel.fit(model, PI, Vector3.AXIS_Y, height, Vector3.ZERO):
		if model != null:
			model.free()
		return false
	figure.add_child(model)
	var rig := Rig.new()
	if rig.bind(model, figure, NEIGHBOURS.find(id)):
		rig.animate(1.0, 0.0)
		var idle := Idle.new()
		idle.rig = rig
		figure.add_child(idle)
	return true


static func _tint(model: Node3D, tone: Color) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(i).duplicate() as BaseMaterial3D
			material.albedo_color *= tone
			mesh.set_surface_override_material(i, material)


## Helena nas duas formas: a noiva (estrada e carro) e a afogada (caça e quarto).
static func helena() -> Node3D:
	var figure := Node3D.new()
	figure.add_child(build("mulher"))
	figure.add_child(build("mulher_afogada"))
	set_drowned(figure, false)
	return figure


static func set_drowned(figure: Node3D, drowned: bool) -> void:
	(figure.get_child(0) as Node3D).visible = not drowned
	(figure.get_child(1) as Node3D).visible = drowned


static func is_drowned(figure: Node3D) -> bool:
	return (figure.get_child(1) as Node3D).visible


static func _paint(color: Color, roughness: float, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return _node(parent, mesh, at, material)


static func _ball(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _node(parent, mesh, at, material)


static func _node(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
