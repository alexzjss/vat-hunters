## Os moradores de Porto Amaro e a marca que cada um traz de um lado só. A cópia é a pessoa
## espelhada: quem aprendeu um rosto pelo espelho põe tudo do lado trocado. Os rostos
## vêm de tools/gerar_moradores.py (elenco porto).
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/cases/hospital/ward_rig.gd")

## Pessoa -> [modelo, altura, postura emprestada].
const FACES := {
	"lurdes": ["c4_lurdes", 1.62, "dalva"], "moraes": ["c4_moraes", 1.72, "ivone"], "otavio": ["c4_otavio", 1.74, "rubens"],
	"evaristo": ["c4_evaristo", 1.7, "norberto"], "irene": ["c4_irene", 1.68, "neide"], "nico": ["c4_nico", 1.76, "prates"],
	"rosalia": ["c4_rosalia", 1.56, "simao"], "vilma": ["c4_vilma", 1.62, "olivia"], "graca": ["c4_graca", 1.66, "ivone"],
	"donato": ["c4_donato", 1.73, "caio"], "celso": ["c4_celso", 1.78, "norberto"], "zeca": ["c4_zeca", 1.74, "simao"],
	"jonas": ["c4_jonas", 1.79, "caio"], "portraitist": ["c4_retratista", 1.72, "olivia"],
}
## Marca -> lado verdadeiro, no corpo da pessoa (-1 esquerda, 1 direita). Pinta, cicatriz e risca do
## cabelo são pintadas na pele por tools/porto_sinais.py; aqui só o que se veste.
const MARKS := {"moraes": [["badge", -1.0]], "otavio": [["watch", -1.0]], "nico": [["gauze", -1.0], ["gauze", 1.0]]}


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
		light_right(root)
	return root


static var _turned: Dictionary = {}


## Num corpo espelhado, os materiais de duas faces recebem a luz pelo avesso: a cópia ficaria escura
## onde a pessoa é clara, e se entregaria de longe. Inverte a ordem dos vértices só dessas peças.
static func light_right(root: Node3D) -> void:
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := piece.mesh as ArrayMesh
		if mesh == null:
			continue
		var skins := []
		var any := false
		for i in range(mesh.get_surface_count()):
			var skin := piece.get_active_material(i)
			skins.append(skin)
			any = any or skin is BaseMaterial3D and (skin as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED
		if not any:
			continue
		if not _turned.has(mesh):
			var made := ArrayMesh.new()
			for i in range(mesh.get_surface_count()):
				var arrays := mesh.surface_get_arrays(i)
				if skins[i] is BaseMaterial3D and (skins[i] as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED and arrays[Mesh.ARRAY_INDEX] != null:
					var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
					for k in range(0, order.size() - 2, 3):
						var keep := order[k + 1]
						order[k + 1] = order[k + 2]
						order[k + 2] = keep
					arrays[Mesh.ARRAY_INDEX] = order
				made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			_turned[mesh] = made
		piece.mesh = _turned[mesh]
		for i in range(skins.size()):
			piece.set_surface_override_material(i, skins[i])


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
		"badge":
			var at := _skin_at(model, top, side * 0.095, tall * 0.745, 0.03)
			# Distintivo de seis pontas, com o miolo escuro.
			for ring: Array in [[0.028, 0.008, "#9c7a30"], [0.019, 0.011, "#3a3020"], [0.011, 0.013, "#b08a38"]]:
				var disc := CylinderMesh.new()
				disc.top_radius = ring[0]
				disc.bottom_radius = ring[0]
				disc.height = ring[1]
				disc.radial_segments = 6
				_pin(skeleton, chain, "Spine2", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0, -0.005)), disc, Color(ring[2]))
		"gauze":
			# As mãos queimadas de Nico, enfaixadas até o pulso.
			var limb := "Left" if side < 0.0 else "Right"
			var wrist := chain * skeleton.get_bone_global_rest(rig._bones[limb + "Hand"]).origin
			var knuckle := chain * skeleton.get_bone_global_rest(rig._bones[limb + "HandMiddle1"]).origin
			var long := (knuckle - wrist).normalized()
			var wide := (chain * skeleton.get_bone_global_rest(rig._bones[limb + "HandIndex1"]).origin - chain * skeleton.get_bone_global_rest(rig._bones[limb + "HandPinky1"]).origin)
			wide = (wide - long * wide.dot(long)).normalized()
			for i in range(5):
				var wrap := CylinderMesh.new()
				wrap.top_radius = 0.5
				wrap.bottom_radius = 0.5
				wrap.height = 0.024
				wrap.radial_segments = 14
				wrap.rings = 1
				var share := -0.25 + i * 0.29
				var size := Vector3(lerpf(0.066, 0.1, clampf(share, 0.0, 1.0)), 1.0, lerpf(0.06, 0.048, clampf(share, 0.0, 1.0)))
				var frame := Basis(wide, long, wide.cross(long)) * Basis(Vector3.BACK, 0.12 * (1 if i % 2 == 0 else -1))
				_pin(skeleton, chain, limb + ("Hand" if i > 0 else "ForeArm"), Transform3D(frame * Basis.from_scale(size), wrist.lerp(knuckle, share)), wrap, Color("#a89f8c") if i % 2 == 0 else Color("#9a907c"))
		"watch":
			var limb := "Left" if side < 0.0 else "Right"
			var wrist := chain * skeleton.get_bone_global_rest(rig._bones[limb + "Hand"]).origin
			var elbow := chain * skeleton.get_bone_global_rest(rig._bones[limb + "ForeArm"]).origin
			var up := (elbow - wrist).normalized()
			var across := up.cross(Vector3.FORWARD).normalized()
			var band := CylinderMesh.new()
			band.top_radius = 0.056
			band.bottom_radius = 0.056
			band.height = 0.022
			_pin(skeleton, chain, limb + "ForeArm", Transform3D(Basis(across, up, across.cross(up)), wrist + up * 0.012), band, Color("#231812"))
			# O mostrador dourado, por cima da manga.
			var face := CylinderMesh.new()
			face.top_radius = 0.021
			face.bottom_radius = 0.021
			face.height = 0.014
			var away := across.cross(up) * (1.0 if across.cross(up).y > 0.0 else -1.0)
			_pin(skeleton, chain, limb + "ForeArm", Transform3D(Basis(up, away, up.cross(away)), wrist + up * 0.012 + away * 0.056), face, Color("#c9a24a"))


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
