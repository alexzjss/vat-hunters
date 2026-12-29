## Personagens PROVISÓRIOS do Caso 6. Para trocar um pelo modelo final, salve o
## GLB em assets/models/characters/curtume_<id>.glb (a fera é curtume_lobo.glb):
## ele é usado no lugar do boneco, sem mudar código. Contrato: origem nos pés,
## frente em -Z, 1 unidade = 1 metro; a altura de HEIGHTS é aplicada sozinha.
## A marca do morador (xale, boné...) é posta pelo jogo sobre qualquer modelo.
## Os moradores são do MakeHuman (CC0), feitos por tools/gerar_moradores.py; o
## esqueleto "mixamo" deles sai em pose de A e os braços são baixados aqui.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Story := preload("res://scripts/cases/lobo_story.gd")
const Rig := preload("res://scripts/creatures/townsfolk_rig.gd")

const HEIGHTS := {
	"benta": 1.6, "davi": 1.74, "rosa": 1.64, "tiao": 1.78, "celia": 1.68, "otto": 1.8, "inacio": 1.74, "nena": 1.58,
	"jonas": 1.86, "zulmira": 1.52, "pedrinho": 1.15, "cecilia": 1.05, "nicanor": 1.68, "lobo": 2.05,
}
## [roupa, cabelo, saia]
const LOOKS := {
	"benta": [Color("#5d4c56"), Color("#9c968e"), true],
	"davi": [Color("#46525a"), Color("#2e2118"), false],
	"rosa": [Color("#76604c"), Color("#1f1612"), true],
	"tiao": [Color("#6e6258"), Color("#181210"), false],
	"celia": [Color("#4a5560"), Color("#6a3a20"), true],
	"otto": [Color("#57503f"), Color("#b08a58"), false],
	"inacio": [Color("#17171a"), Color("#8c8880"), true],
	"nena": [Color("#5a6a5c"), Color("#201814"), true],
	"jonas": [Color("#3c4234"), Color("#4c4034"), false],
	"zulmira": [Color("#4a3f52"), Color("#d8d4cc"), true],
	"pedrinho": [Color("#7a5a3a"), Color("#3a2a1a"), false],
	"cecilia": [Color("#8a4a52"), Color("#5a3a20"), true],
	"nicanor": [Color("#2c2a28"), Color("#c4c0b8"), false],
}
const FUR := Color("#3b332c")


static func build(id: String) -> Node3D:
	var figure := Node3D.new()
	figure.name = "Figure_" + id
	var height: float = HEIGHTS[id]
	var model := HeroModel.load_model("characters/curtume_" + id)
	# Onde o pescoço e o quadril ficam, para as marcas (frente em -Z).
	var k := height / 1.8
	var neck := Vector3(0, 1.5 * k, 0)
	var hips := Vector3(0, 0.95 * k, 0)
	# O MakeHuman exporta olhando para +Z.
	if model != null and HeroModel.fit(model, PI, Vector3.AXIS_Y, height, Vector3.ZERO):
		figure.add_child(model)
		var rig := Rig.new()
		if rig.bind(model, figure, absi(hash(id)) % 17):
			figure.set_meta(&"rig", rig)
			# A pose só pega com o esqueleto já dentro da cena.
			figure.tree_entered.connect(func() -> void: rig.animate(1.0, 0.0), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
			neck = _rest(figure, rig.skeleton, "Neck")
			hips = _rest(figure, rig.skeleton, "Hips")
	else:
		if model != null:
			model.free()
		figure.set_meta(&"template", true)
		var body := Node3D.new()
		body.scale = Vector3.ONE * height / 1.8
		figure.add_child(body)
		_person(body, id)
	if Story.PEOPLE.has(id):
		figure.add_child(mark_of(id, height, false, neck, hips))
	return figure


## A fera. `owner_id` vazio: sem marca (no escuro do cerco, não dá para ver).
static func wolf(owner_id := "") -> Node3D:
	var figure := Node3D.new()
	figure.name = "Wolf"
	var model := HeroModel.load_model("characters/curtume_lobo")
	if model != null and HeroModel.fit(model, 0.0, Vector3.AXIS_Y, HEIGHTS["lobo"], Vector3.ZERO):
		figure.add_child(model)
	else:
		if model != null:
			model.free()
		figure.set_meta(&"template", true)
		_beast(figure)
	if owner_id != "":
		figure.add_child(mark_of(owner_id, 2.0, true))
	return figure


## Posição de repouso de um osso, no espaço da figura.
static func _rest(figure: Node3D, skeleton: Skeleton3D, bone: String) -> Vector3:
	var chain := Transform3D.IDENTITY
	var node: Node = skeleton
	while node != figure:
		chain = (node as Node3D).transform * chain
		node = node.get_parent()
	return chain * skeleton.get_bone_global_rest(skeleton.find_bone(Rig.PREFIX + bone)).origin


## A peça de cor que identifica o morador, no corpo dele ou no da fera. `neck` e
## `hips` dizem onde o corpo está; a fera tem a sua própria forma.
static func mark_of(id: String, height: float, on_wolf := false, neck := Vector3.ZERO, hips := Vector3.ZERO) -> Node3D:
	var mark := Node3D.new()
	mark.name = "Mark_" + id
	var cloth := _paint(Story.PEOPLE[id].color, 0.85, 0.18 if on_wolf else 0.05)
	if on_wolf:
		# Rasgada em volta do pescoço e pendurada no peito.
		var band := _node(mark, _torus(0.17, 0.27), Vector3(0, 1.56, -0.2), cloth)
		band.rotation.x = 0.45
		for side: float in [-1.0, 1.0]:
			var strip := _box(mark, Vector3(side * 0.1, 1.3, -0.45), Vector3(0.1, 0.5, 0.025), cloth)
			strip.rotation = Vector3(0.2, 0, side * 0.18)
		return mark
	var k := height / 1.8
	# Meio do tronco e o quanto o peito avança.
	var chest := neck.lerp(hips, 0.4)
	var front := Vector3(0, 0, -0.135 * k)
	match id:
		"davi":
			var crown := Vector3(neck.x, height - 0.03, neck.z - 0.01)
			_ball(mark, crown, 0.11 * k, cloth).scale.y = 0.55
			_box(mark, crown + Vector3(0, -0.02, -0.12 * k), Vector3(0.13, 0.02, 0.11) * k, cloth)
		"rosa":
			_box(mark, Vector3(0, hips.y - 0.1 * k, hips.z) + front * 1.05, Vector3(0.3, 0.6, 0.025) * k, cloth)
			_box(mark, neck.lerp(hips, 0.55) + front, Vector3(0.17, 0.24, 0.02) * k, cloth)
		"otto":
			for side: float in [-1.0, 1.0]:
				_box(mark, chest + front + Vector3(side * 0.085 * k, 0, 0), Vector3(0.035, 0.5, 0.02) * k, cloth)
		"inacio":
			for side: float in [-1.0, 1.0]:
				_box(mark, neck.lerp(hips, 0.6) + front + Vector3(side * 0.07 * k, 0, 0), Vector3(0.055, 0.68, 0.02) * k, cloth)
		"nena":
			var belt := _node(mark, _torus(0.14 * k, 0.19 * k), hips + Vector3.UP * 0.07 * k, cloth)
			belt.scale.z = 0.85
		_:
			# Xale, lenço e cachecol: um anel no pescoço com uma ponta.
			var wide := 0.15 if id == "benta" else 0.1
			_node(mark, _torus(0.055 * k, wide * k), neck + Vector3.UP * 0.01, cloth)
			_box(mark, neck + front + Vector3(0.06, -0.15, 0.02) * k, Vector3(0.085, 0.27, 0.02) * k, cloth)
	return mark


static func _person(body: Node3D, id: String) -> void:
	var look: Array = LOOKS[id]
	var cloth := _paint(look[0], 0.9)
	var hair := _paint(look[1], 0.75)
	var skin := _paint(Color("#b48a72"), 0.65)
	if look[2]:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.16
		skirt.bottom_radius = 0.32
		skirt.height = 1.05
		_node(body, skirt, Vector3(0, 0.55, 0), cloth)
	else:
		for side: float in [-1.0, 1.0]:
			_capsule(body, Vector3(side * 0.11, 0.48, 0), 0.09, 0.96, _paint(Color("#2b2a28"), 0.9))
	_capsule(body, Vector3(0, 1.28, 0), 0.19, 0.64, cloth)
	for side: float in [-1.0, 1.0]:
		_capsule(body, Vector3(side * 0.27, 1.2, 0), 0.055, 0.68, cloth).rotation.z = side * 0.1
		_capsule(body, Vector3(side * 0.31, 0.83, 0), 0.04, 0.13, skin)
		_ball(body, Vector3(side * 0.045, 1.69, -0.12), 0.015, _paint(Color("#0c0a0a"), 0.3))
	_ball(body, Vector3(0, 1.67, 0), 0.13, skin)
	_ball(body, Vector3(0, 1.72, 0.035), 0.14, hair)
	if id == "jonas":
		_ball(body, Vector3(0, 1.59, -0.08), 0.09, hair)


## Lobo em pé, curvado: pernas dobradas, corcunda, focinho, orelhas e garras.
static func _beast(root: Node3D) -> void:
	var fur := _paint(FUR, 0.96)
	var dark := _paint(FUR.darkened(0.45), 0.9)
	var claw := _paint(Color("#c9bfae"), 0.45)
	var eyes := _paint(Color("#ffb43a"), 0.3, 3.0)
	for side: float in [-1.0, 1.0]:
		var thigh := _capsule(root, Vector3(side * 0.22, 0.82, 0.14), 0.14, 0.66, fur)
		thigh.rotation.x = 0.75
		var shin := _capsule(root, Vector3(side * 0.23, 0.36, 0.16), 0.085, 0.64, fur)
		shin.rotation.x = -0.65
		_box(root, Vector3(side * 0.23, 0.05, -0.05), Vector3(0.16, 0.1, 0.34), dark)
		var upper := _capsule(root, Vector3(side * 0.47, 1.34, -0.18), 0.11, 0.62, fur)
		upper.rotation = Vector3(-0.35, 0, side * 0.3)
		var fore := _capsule(root, Vector3(side * 0.56, 0.93, -0.42), 0.08, 0.66, fur)
		fore.rotation.x = -0.55
		for i in range(3):
			var nail := _box(root, Vector3(side * 0.56 + (i - 1) * 0.05, 0.55, -0.62), Vector3(0.018, 0.14, 0.018), claw)
			nail.rotation.x = -0.6
		var ear := PrismMesh.new()
		ear.size = Vector3(0.11, 0.22, 0.05)
		_node(root, ear, Vector3(side * 0.13, 2.02, -0.38), dark).rotation.z = -side * 0.22
		_ball(root, Vector3(side * 0.075, 1.82, -0.62), 0.028, eyes)
	var trunk := _capsule(root, Vector3(0, 1.28, -0.02), 0.31, 0.98, fur)
	trunk.rotation.x = -0.55
	_ball(root, Vector3(0, 1.52, 0.02), 0.36, fur).scale = Vector3(1.15, 0.9, 1.0)
	_ball(root, Vector3(0, 1.81, -0.43), 0.21, fur)
	var snout := _capsule(root, Vector3(0, 1.74, -0.68), 0.09, 0.34, fur)
	snout.rotation.x = PI * 0.5
	_ball(root, Vector3(0, 1.77, -0.86), 0.042, dark)
	for i in range(6):
		var fang := _box(root, Vector3((i - 2.5) * 0.028, 1.665, -0.8), Vector3(0.011, 0.055, 0.011), claw)
		fang.rotation.x = 0.1
	var tail := _capsule(root, Vector3(0, 0.98, 0.52), 0.08, 0.66, fur)
	tail.rotation.x = 0.9
	# Pelo eriçado na corcunda.
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for i in range(70):
		var at := Vector3(rng.randf_range(-0.32, 0.32), rng.randf_range(1.45, 1.92), rng.randf_range(-0.12, 0.3))
		var tuft := PrismMesh.new()
		tuft.size = Vector3(0.05, rng.randf_range(0.1, 0.2), 0.02)
		_node(root, tuft, at, dark).rotation = Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(-0.6, 0.6), 0)


static func _paint(color: Color, roughness: float, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material


static func _torus(inner: float, outer: float) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	return torus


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


static func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _node(parent, mesh, at, material)


static func _node(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
