## Personagens PROVISÓRIOS do Caso 7. Para trocar um pelo modelo final, salve o
## GLB em assets/models/characters/vila_<id>.glb: ele é usado no lugar do
## boneco, sem mudar código. Contrato: origem nos pés, frente em -Z, 1 unidade
## = 1 metro. A altura de HEIGHTS é aplicada automaticamente.
##
## O boneco de espantalho tem os braços em "BracoE"/"BracoD" para as poses; um
## GLB final sem esses nós fica na pose dele.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")

enum Pose { HUNG, REACH, POINT, WAVE }

const HEIGHTS := {
	"espantalho_0": 2.05, "espantalho_1": 1.92, "espantalho_2": 2.1, "espantalho_3": 1.96, "davi": 2.02,
	"anibal": 1.74, "zulmira": 1.6, "nair": 1.64,
}
## O pequeno detalhe que distingue cada um dos cinco (ordem das colheitas).
const MARKS := {
	"espantalho_0": "botao", "espantalho_1": "fivela", "espantalho_2": "xadrez", "espantalho_3": "lenco", "davi": "botina",
}
## [roupa, cabelo, saia]
const LOOKS := {
	"anibal": [Color("#4c4436"), Color("#b7b2a8"), false],
	"zulmira": [Color("#8a4a3e"), Color("#8d8880"), true],
	"nair": [Color("#2e3440"), Color("#3a2c22"), true],
}

static var _cache: Dictionary = {}


static func build(id: String) -> Node3D:
	var figure := Node3D.new()
	figure.name = "Figure_" + id
	var height: float = HEIGHTS[id]
	var asset := "characters/vila_" + ("espantalho" if id.begins_with("espantalho") else id)
	var model := HeroModel.load_model(asset)
	if model != null and HeroModel.fit(model, 0.0, Vector3.AXIS_Y, height, Vector3.ZERO):
		figure.add_child(model)
		return figure
	if model != null:
		model.free()
	figure.set_meta(&"template", true)
	var body := Node3D.new()
	body.scale = Vector3.ONE * height / 2.0
	figure.add_child(body)
	if MARKS.has(id):
		_scarecrow(body, MARKS[id])
		pose(figure, Pose.HUNG)
		for arm: Node3D in [figure.find_child("BracoE", true, false), figure.find_child("BracoD", true, false)]:
			_merge(arm)
	else:
		_villager(body, LOOKS[id])
	_merge(body)
	return figure


## Junta as peças do mesmo material sob `parent`: uma chamada de desenho cada.
static func _merge(parent: Node3D) -> void:
	var groups := {}
	for child in parent.get_children():
		var piece := child as MeshInstance3D
		if piece != null:
			if not groups.has(piece.material_override):
				groups[piece.material_override] = []
			groups[piece.material_override].append(piece)
		elif child is Node3D and not String(child.name).begins_with("Braco"):
			# O chapéu: peças soltas num nó sem nome.
			_merge(child)
	for material: Material in groups:
		var surface := SurfaceTool.new()
		for piece: MeshInstance3D in groups[material]:
			surface.append_from(piece.mesh, 0, piece.transform)
		var merged := MeshInstance3D.new()
		merged.mesh = surface.commit()
		merged.material_override = material
		parent.add_child(merged)
		for piece: MeshInstance3D in groups[material]:
			parent.remove_child(piece)
			piece.free()


## Braços de um boneco de espantalho.
static func pose(figure: Node3D, which: Pose, phase := 0.0) -> void:
	var left := figure.find_child("BracoE", true, false) as Node3D
	var right := figure.find_child("BracoD", true, false) as Node3D
	if left == null or right == null:
		return
	# Braço ao longo de +X/-X; o giro em Z o levanta, em Y o traz para a frente.
	match which:
		Pose.HUNG:
			left.rotation = Vector3(0, 0, 0.12)
			right.rotation = Vector3(0, 0, -0.12)
		Pose.REACH:
			left.rotation = Vector3(0, -PI * 0.42, -0.15)
			right.rotation = Vector3(0, PI * 0.42, 0.15)
		Pose.POINT:
			left.rotation = Vector3(0, 0, -1.25)
			right.rotation = Vector3(0, PI * 0.5, 0.06)
		Pose.WAVE:
			left.rotation = Vector3(0, 0, -1.25)
			right.rotation = Vector3(0, -0.2, 0.9 + sin(phase) * 0.35)


static func _villager(body: Node3D, look: Array) -> void:
	var cloth := _cloth(look[0])
	var skin := _flat(Color("#b48a72"), 0.65)
	var hair := _flat(look[1], 0.75)
	if look[2]:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.17
		skirt.bottom_radius = 0.36
		skirt.height = 1.1
		_node(body, skirt, Vector3(0, 0.58, 0), cloth)
	else:
		for side: float in [-1.0, 1.0]:
			_capsule(body, Vector3(side * 0.13, 0.52, 0), 0.1, 1.05, _cloth(Color("#2b2c30")))
	_capsule(body, Vector3(0, 1.4, 0), 0.22, 0.72, cloth)
	for side: float in [-1.0, 1.0]:
		_capsule(body, Vector3(side * 0.31, 1.32, 0), 0.065, 0.76, cloth).rotation.z = side * 0.1
		_ball(body, Vector3(side * 0.35, 0.92, 0), 0.05, skin)
		_ball(body, Vector3(side * 0.05, 1.89, -0.13), 0.016, _flat(Color("#0c0a0a"), 0.3))
	_ball(body, Vector3(0, 1.86, 0), 0.145, skin)
	_ball(body, Vector3(0, 1.91, 0.04), 0.155, hair)
	# O sorriso que não sai do rosto.
	var mouth := TorusMesh.new()
	mouth.inner_radius = 0.045
	mouth.outer_radius = 0.053
	var smile := _node(body, mouth, Vector3(0, 1.82, -0.132), _flat(Color("#5a2a26"), 0.6))
	smile.rotation.x = PI * 0.5
	smile.scale = Vector3(1.0, 1.0, 0.5)


static func _scarecrow(body: Node3D, mark: String) -> void:
	var sack := _textured("vila_burlap", Color("#6e5c42"), 3.0)
	var straw := _textured("vila_thatch", Color("#9a7c3e"), 2.0)
	var coat := _cloth(Color("#1f1812"))
	var trousers := _cloth(Color("#121317"))
	var boot := _flat(Color("#4a2e1c") if mark == "botina" else Color("#1c1512"), 0.55 if mark == "botina" else 0.8)
	var black := _flat(Color("#08060a"), 0.25)
	for side: float in [-1.0, 1.0]:
		_capsule(body, Vector3(side * 0.13, 0.58, 0), 0.1, 0.95, trousers)
		_box(body, Vector3(side * 0.13, 0.08, -0.05), Vector3(0.15, 0.16, 0.3), boot)
		if mark == "botina":
			_box(body, Vector3(side * 0.13, 0.012, -0.05), Vector3(0.17, 0.028, 0.32), _flat(Color("#b98a52"), 0.6))
		_tuft(body, Vector3(side * 0.13, 0.19, 0), straw, Vector3.DOWN, int(side) + 7)
	# Casaco aberto, mais largo nos ombros e rasgado na barra.
	var torso := CylinderMesh.new()
	torso.top_radius = 0.28
	torso.bottom_radius = 0.24
	torso.height = 0.72
	torso.radial_segments = 14
	_node(body, torso, Vector3(0, 1.36, 0), coat).scale.z = 0.66
	for i in range(9):
		var angle := i * TAU / 9.0
		var flap := _box(body, Vector3(cos(angle) * 0.22, 0.95 - 0.04 * (i % 3), sin(angle) * 0.14), Vector3(0.14, 0.24 + 0.05 * (i % 2), 0.02), coat)
		flap.rotation.y = -angle + PI * 0.5
	_tuft(body, Vector3(0, 1.66, -0.08), straw, Vector3(0, 0.3, -1), 3)
	_tuft(body, Vector3(0, 0.98, -0.12), straw, Vector3(0, -1, -0.4), 4)
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "BracoE" if side < 0.0 else "BracoD"
		arm.position = Vector3(side * 0.25, 1.62, 0)
		body.add_child(arm)
		var sleeve := _capsule(arm, Vector3(side * 0.34, 0, 0), 0.08, 0.72, coat)
		sleeve.rotation.z = PI * 0.5
		_tuft(arm, Vector3(side * 0.69, 0, 0), straw, Vector3(side, -0.25, 0), int(side) + 2)
		var twig := _flat(Color("#2a1c10"), 0.9)
		for finger in range(3):
			var claw := _box(arm, Vector3(side * 0.83, -0.05 - 0.012 * finger, -0.05 + 0.05 * finger), Vector3(0.26, 0.014, 0.014), twig)
			claw.rotation = Vector3(0, side * (finger - 1) * 0.3, side * (-0.45 - 0.12 * finger))
	# Saco na cabeça, amarrado no pescoço.
	var head := _ball(body, Vector3(0, 1.88, 0), 0.19, sack)
	head.scale = Vector3(0.92, 1.12, 0.92)
	_ball(body, Vector3(0.04, 2.07, 0.02), 0.08, sack)
	var tie := TorusMesh.new()
	tie.inner_radius = 0.1
	tie.outer_radius = 0.13
	_node(body, tie, Vector3(0, 1.69, 0), _flat(Color("#4a3a24"), 0.95))
	for side: float in [-1.0, 1.0]:
		var eye := _ball(body, Vector3(side * 0.068, 1.915 + side * 0.012, -0.162), 0.044 if side < 0.0 else 0.036, black)
		eye.scale = Vector3(1.0, 1.25, 0.45)
		var cross := _box(body, Vector3(side * 0.068, 1.975, -0.178), Vector3(0.1, 0.012, 0.008), black)
		cross.rotation.z = 0.7 * side
	for i in range(7):
		var stitch := _box(body, Vector3(-0.1 + i * 0.033, 1.8 + 0.012 * absf(i - 3), -0.178), Vector3(0.009, 0.075, 0.008), black)
		stitch.rotation.z = 0.3 if i % 2 == 0 else -0.3
	# Chapéu de palha amassado.
	var mouth_line := _box(body, Vector3(0, 1.81, -0.176), Vector3(0.21, 0.012, 0.008), black)
	mouth_line.rotation.z = -0.08
	var brim := CylinderMesh.new()
	brim.top_radius = 0.34
	brim.bottom_radius = 0.37
	brim.height = 0.025
	var crown := CylinderMesh.new()
	crown.top_radius = 0.12
	crown.bottom_radius = 0.17
	crown.height = 0.14
	var hat := Node3D.new()
	hat.position = Vector3(0, 2.05, -0.02)
	hat.rotation = Vector3(-0.3, 0, 0.2)
	body.add_child(hat)
	_node(hat, brim, Vector3.ZERO, straw)
	_node(hat, crown, Vector3(0, 0.07, 0), straw)
	match mark:
		"botao":
			_ball(body, Vector3(0.08, 1.45, -0.19), 0.035, _flat(Color("#b3241c"), 0.35))
		"fivela":
			for side: float in [-1.0, 1.0]:
				_box(body, Vector3(side * 0.13, 0.13, -0.202), Vector3(0.09, 0.06, 0.012), _flat(Color("#c9c4b4"), 0.3, 0.8))
		"xadrez":
			for i in range(9):
				_box(body, Vector3(-0.14 + 0.05 * (i % 3), 1.18 + 0.05 * (i / 3), -0.175), Vector3(0.05, 0.05, 0.012),
					_flat(Color("#8a3a30") if i % 2 == 0 else Color("#c9bb9a"), 0.95))
		"lenco":
			var scarf := _box(body, Vector3(0.02, 1.6, -0.17), Vector3(0.22, 0.16, 0.02), _flat(Color("#c9a024"), 0.85))
			scarf.rotation.z = 0.75


## Feixe de palha saindo numa direção.
static func _tuft(parent: Node3D, at: Vector3, material: Material, toward: Vector3, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 977
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis := toward.normalized()
	for i in range(34):
		var spread := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.55
		var end := (axis + spread).normalized() * rng.randf_range(0.1, 0.24)
		var side := end.cross(Vector3(0.3, 1.0, 0.2)).normalized() * 0.006
		for vertex: Vector3 in [-side, side, end]:
			surface.set_uv(Vector2(vertex.x, vertex.y) * 4.0)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(vertex)
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	var key := "tuft%d" % material.get_instance_id()
	if not _cache.has(key):
		var two_sided := material.duplicate() as StandardMaterial3D
		two_sided.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = two_sided
	node.material_override = _cache[key]
	node.position = at
	parent.add_child(node)


static func _texture(path: String) -> Texture2D:
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		return ResourceLoader.load(path) as Texture2D
	if has_source:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.generate_mipmaps(path.ends_with("_normal.jpg"))
			return ImageTexture.create_from_image(image)
	return null


static func _textured(name: String, tint: Color, scale: float) -> StandardMaterial3D:
	var key := name + tint.to_html()
	if not _cache.has(key):
		var path := "res://assets/textures/" + name
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.albedo_texture = _texture(path + "_albedo.jpg")
		material.normal_texture = _texture(path + "_normal.jpg")
		material.normal_enabled = material.normal_texture != null
		material.roughness_texture = _texture(path + "_roughness.jpg")
		material.roughness = 0.95
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * scale
		_cache[key] = material
	return _cache[key]


## Pano de cor lisa com a trama só no relevo: a textura de jeans escurece tudo.
static func _cloth(tint: Color) -> StandardMaterial3D:
	var key := "cloth" + tint.to_html()
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.roughness = 0.96
		material.normal_texture = _texture("res://assets/textures/equipment/fabric_normal.jpg")
		material.normal_enabled = material.normal_texture != null
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 2.5
		_cache[key] = material
	return _cache[key]


static func _flat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var key := "flat%s%.2f%.2f" % [color.to_html(), roughness, metallic]
	if not _cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		_cache[key] = material
	return _cache[key]


static func _capsule(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 4
	return _node(parent, mesh, at, material)


static func _ball(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 9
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
