## Os moradores de Porto Amaro e a marca que cada um traz de um lado só. A cópia é a pessoa
## espelhada: quem aprendeu um rosto pelo espelho põe tudo do lado trocado. Os rostos são
## emprestados do que o jogo já tem até a versão final.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/hospital/ward_rig.gd")

## Pessoa -> [modelo, altura, postura emprestada].
const FACES := {
	"lurdes": ["lurdes", 1.62, "dalva"], "moraes": ["moraes", 1.72, "ivone"], "otavio": ["sales", 1.74, "rubens"],
	"evaristo": ["baltazar", 1.7, "norberto"], "irene": ["irene", 1.68, "neide"], "nico": ["nico", 1.76, "prates"],
	"rosalia": ["zefa", 1.56, "simao"], "vilma": ["cida", 1.62, "olivia"], "graca": ["c2_zulmira", 1.66, "ivone"],
	"donato": ["amaro", 1.73, "caio"], "celso": ["bento", 1.78, "norberto"], "zeca": ["c2_beto", 1.74, "simao"],
	"jonas": ["c3_couto", 1.79, "caio"], "portraitist": ["c2_inacio", 1.72, "olivia"],
}
## Marca -> lado verdadeiro, no corpo da pessoa (-1 esquerda, 1 direita).
const MARKS := {"lurdes": [["mole", 1.0]], "moraes": [["badge", -1.0], ["scar", 1.0]], "otavio": [["watch", -1.0], ["part", 1.0]], "jonas": [["scar", -1.0]]}


## Origem nos pés, frente em -Z. `mirrored`: a cópia.
static func figure(who: String, mirrored := false) -> Node3D:
	var look: Array = FACES[who]
	var root := Node3D.new()
	var model := HeroModel.load_model("townsfolk/" + look[0])
	if model == null or not HeroModel.fit(model, PI, Vector3.AXIS_Y, look[1], Vector3.ZERO):
		push_warning("Sem o modelo de " + who)
		return root
	root.add_child(model)
	var rig := Rig.new()
	if rig.bind(model, root, hash(who) % 7):
		for mark: Array in MARKS.get(who, []):
			_wear(model, rig, mark[0], mark[1], look[1])
		rig.who = look[2]
		rig.animate(1.0, 0.0)
		root.set_meta(&"rig", rig)
	if mirrored:
		# O Godot vira o sentido das faces sozinho quando a escala é negativa.
		root.scale.x = -1.0
	return root


static func _chain(node: Node3D, top: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	while node != top:
		out = node.transform * out
		node = node.get_parent_node_3d()
	return out


## Ponto mais à frente (ou mais alto) da malha perto de (x, y), no espaço da figura.
static func _skin_at(model: Node3D, top: Node3D, x: float, y: float, near: float) -> Vector3:
	var best := Vector3(x, y, 0.0)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var pose := _chain(piece, top)
		for surface in range(piece.mesh.get_surface_count()):
			for vertex: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var p := pose * vertex
				if absf(p.x - x) < near and absf(p.y - y) < near and p.z < best.z:
					best = Vector3(x, y, p.z)
	return best


static func _wear(model: Node3D, rig: Rig, mark: String, side: float, tall: float) -> void:
	var skeleton: Skeleton3D = rig.skeleton
	var top := model.get_parent_node_3d()
	var chain := _chain(skeleton, top)
	# A frente é -Z: a direita da pessoa fica em +X.
	match mark:
		"mole":
			var at := _skin_at(model, top, side * 0.034, tall * 0.915, 0.012)
			_pin(skeleton, chain, "Head", Transform3D(Basis.IDENTITY, at), _ball(0.0075), Color("#2a1710"))
		"scar":
			for i in range(9):
				var at := _skin_at(model, top, side * (0.02 + i * 0.0032), tall * 0.925 - i * 0.0052, 0.007)
				_pin(skeleton, chain, "Head", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 0.0022)), _ball(0.0038), Color("#8f5f50"))
		"badge":
			var at := _skin_at(model, top, side * 0.095, tall * 0.745, 0.03)
			_pin(skeleton, chain, "Spine2", Transform3D(Basis.IDENTITY, at + Vector3(0, 0, -0.006)), _plate(Vector3(0.05, 0.062, 0.01)), Color("#d4ab3c"))
		"part":
			for i in range(12):
				var at := Vector3(side * 0.034, 0, -0.055 + i * 0.011)
				_pin(skeleton, chain, "Head", Transform3D(Basis.IDENTITY, _crown(model, top, at)), _ball(0.0065), Color("#8a5f4c"))
		"watch":
			var limb := "Left" if side < 0.0 else "Right"
			var wrist := chain * skeleton.get_bone_global_rest(rig._bones[limb + "Hand"]).origin
			var elbow := chain * skeleton.get_bone_global_rest(rig._bones[limb + "ForeArm"]).origin
			var up := (elbow - wrist).normalized()
			var across := up.cross(Vector3.FORWARD).normalized()
			var band := CylinderMesh.new()
			band.top_radius = 0.056
			band.bottom_radius = 0.056
			band.height = 0.034
			_pin(skeleton, chain, limb + "ForeArm", Transform3D(Basis(across, up, across.cross(up)), wrist + up * 0.012), band, Color("#d8d4c8"))


static func _crown(model: Node3D, top: Node3D, at: Vector3) -> Vector3:
	var best := Vector3(at.x, 0, at.z)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var pose := _chain(piece, top)
		for surface in range(piece.mesh.get_surface_count()):
			for vertex: Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var p := pose * vertex
				if absf(p.x - at.x) < 0.012 and absf(p.z - at.z) < 0.014 and p.y > best.y:
					best.y = p.y
	return best


## Prende a peça ao osso de modo que, em repouso, ela fique onde `pose` diz.
static func _pin(skeleton: Skeleton3D, chain: Transform3D, bone: String, pose: Transform3D, mesh: Mesh, color: Color) -> void:
	var id := skeleton.find_bone(Rig.PREFIX + bone)
	if id < 0:
		return
	var mount := BoneAttachment3D.new()
	mount.bone_name = Rig.PREFIX + bone
	skeleton.add_child(mount)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.5
	node.material_override = paint
	node.transform = (chain * skeleton.get_bone_global_rest(id)).affine_inverse() * pose
	mount.add_child(node)


static func _ball(radius: float) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 5
	return mesh


static func _plate(size: Vector3) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh
