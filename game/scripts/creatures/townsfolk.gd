## Moradores de Porto Amaro (MakeHuman, CC0). Origem nos pés, frente em -Z. A
## cópia ganha olhos brancos numa camada que só a câmera instantânea enxerga.
## Sem o modelo, um boneco de cápsulas ocupa o lugar.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Eyes := preload("res://scripts/creatures/metamorfo_eyes.gd")
const Rig := preload("res://scripts/creatures/townsfolk_rig.gd")
const MODELS := ["lurdes", "baltazar", "nico", "moraes", "irene"]
const HEIGHT := 1.75
## Camada visual 19: fora da câmera dos caçadores, dentro da instantânea.
const PHOTO_LAYER := 1 << 18
## [casaco, cabelo, calça, altura, detalhe]
const LOOKS := [
	[Color("#a8545c"), Color("#b9b2a8"), Color("#3d3a44"), 0.95, Color("#e7ded0")],
	[Color("#4f6a55"), Color("#6a5a48"), Color("#4a3f33"), 1.04, Color("#2e2a22")],
	[Color("#b5752e"), Color("#1f1a17"), Color("#2f3a4a"), 1.0, Color("#c9b45a")],
	[Color("#2f4263"), Color("#3a241a"), Color("#20242c"), 1.02, Color("#c9a24a")],
	[Color("#70707a"), Color("#8a3f26"), Color("#353a33"), 0.97, Color("#d8d2c0")],
]


static func build(index: int, copy: bool) -> Node3D:
	var model := HeroModel.load_model("townsfolk/" + MODELS[index])
	if model != null and HeroModel.fit(model, PI, Vector3.AXIS_Y, HEIGHT, Vector3.ZERO):
		var person := Node3D.new()
		person.add_child(model)
		var rig := Rig.new()
		if rig.bind(model, person, index):
			rig.animate(1.0, 0.0)
			person.set_meta(&"rig", rig)
		if copy:
			Eyes.apply(person, MODELS[index])
		person.scale = Vector3.ONE * float(LOOKS[index][3])
		return person
	if model != null:
		model.free()
	return doll(index, copy)


static func doll(index: int, copy: bool) -> Node3D:
	var look: Array = LOOKS[index]
	var figure := Node3D.new()
	var coat := _paint(look[0], 0.85)
	var hair := _paint(look[1], 0.7)
	var trousers := _paint(look[2], 0.9)
	var skin := _paint(Color("#b48a72").darkened(0.08 * (index % 3)), 0.6)
	var trim := _paint(look[4], 0.6)
	for side: float in [-1.0, 1.0]:
		_capsule(figure, Vector3(side * 0.11, 0.44, 0), 0.09, 0.9, trousers)
		_capsule(figure, Vector3(side * 0.29, 1.14, 0), 0.062, 0.66, coat).rotation.z = side * 0.09
		_capsule(figure, Vector3(side * 0.32, 0.8, 0), 0.045, 0.13, skin)
		_capsule(figure, Vector3(side * 0.11, 0.05, -0.06), 0.07, 0.22, hair).rotation.x = PI / 2.0
	_capsule(figure, Vector3(0, 1.16, 0), 0.21, 0.72, coat)
	_capsule(figure, Vector3(0, 1.3, -0.19), 0.028, 0.3, trim)
	_ball(figure, Vector3(0, 1.67, 0), 0.135, skin).scale = Vector3(0.95, 1.1, 1.0)
	_ball(figure, Vector3(0, 1.73, 0.03), 0.14, hair).scale = Vector3(1.05, 0.9, 1.05)
	for side: float in [-1.0, 1.0]:
		_ball(figure, Vector3(side * 0.045, 1.69, -0.126), 0.014, _paint(Color("#15110f"), 0.3))
	if copy:
		add_white_eyes(figure, 1.69, -0.14, 0.045)
	figure.scale = Vector3.ONE * float(look[3])
	return figure


## O corpo do próprio parceiro, usado quando a criatura o copia.
static func hunter_copy(number: int) -> Node3D:
	var figure := Node3D.new()
	var model := HeroModel.load_model("characters/hunter_%d" % number)
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.82, Vector3.ZERO):
		figure.add_child(model)
		var animator := CharacterAnimator.new()
		figure.set_meta(&"animator", animator)
		figure.tree_entered.connect(func() -> void:
			animator.bind(model)
			animator.update_hunter(1.0, 0.0, 0.0, false, false), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
	else:
		if model != null:
			model.free()
		figure.add_child(doll((number + 1) % LOOKS.size(), false))
		add_white_eyes(figure, 1.69, -0.14, 0.045)
		return figure
	if not Eyes.apply(figure, "hunter_%d" % number):
		add_white_eyes(figure, 1.66, -0.16, 0.035)
	return figure


static func add_white_eyes(figure: Node3D, height: float, forward: float, spread: float) -> void:
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color.WHITE
	white.emission_enabled = true
	white.emission = Color.WHITE
	white.emission_energy_multiplier = 4.0
	white.disable_fog = true
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("#100a0a")
	for side: float in [-1.0, 1.0]:
		# Órbita escura atrás: sem ela o branco some no rosto iluminado pelo flash.
		var socket := _ball(figure, Vector3(side * spread, height, forward + 0.012), 0.038, dark)
		socket.layers = PHOTO_LAYER
		socket.scale = Vector3(0.62, 0.34, 0.3)
		var eye := _ball(figure, Vector3(side * spread, height, forward - 0.004), 0.025, white)
		eye.layers = PHOTO_LAYER
		# Achatado em amêndoa: bola inteira saltava do rosto.
		eye.scale = Vector3(0.75, 0.4, 0.3)
		eye.name = "WhiteEye%d" % int(side + 2)


static func _paint(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


static func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	mesh.rings = 4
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
