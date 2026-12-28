## Gravador de Fita / Isca Sonora (Caso 3). Malha procedural — sem custo de
## assets externos: corpo de baquelite, carretéis, grade do alto-falante e
## botões. Usado na vista em primeira pessoa e no prop largado no mundo.
extends RefCounted

const BODY := Color("#4a3c30")
const BODY_EDGE := Color("#37291f")
const REEL := Color("#8f8a7c")
const REEL_HUB := Color("#2c2a26")
const TAPE := Color("#241d16")
const GRILLE := Color("#1f1c18")
const BUTTON := Color("#6b655a")
const BUTTON_RED := Color("#8c3a2f")


## Monta o gravador com ~0,22 m de largura, centrado na origem, frente para -z.
static func build() -> Node3D:
	var root := Node3D.new()
	root.name = "TapeRecorder"
	var plastic := _finish(BODY, 0.62)
	var edge := _finish(BODY_EDGE, 0.7)
	var metal := _finish(REEL, 0.34, 0.7)
	var dark := _finish(GRILLE, 0.8)
	# Corpo e tampa superior.
	_slab(root, plastic, Vector3(0, 0, 0), Vector3(0.22, 0.062, 0.15))
	_slab(root, edge, Vector3(0, -0.028, 0), Vector3(0.225, 0.012, 0.155))
	_slab(root, edge, Vector3(0, 0.033, -0.068), Vector3(0.22, 0.014, 0.016))
	# Carretéis lado a lado na tampa.
	for x in [-0.052, 0.052]:
		var reel := CylinderMesh.new()
		reel.top_radius = 0.031
		reel.bottom_radius = 0.031
		reel.height = 0.006
		reel.radial_segments = 20
		var disc := MeshInstance3D.new()
		disc.mesh = reel
		disc.material_override = metal
		disc.position = Vector3(x, 0.035, 0.018)
		disc.name = "Reel%d" % (1 if x > 0.0 else 0)
		root.add_child(disc)
		_slab(disc, dark, Vector3(0, 0.004, 0), Vector3(0.056, 0.001, 0.007))
		var hub := CylinderMesh.new()
		hub.top_radius = 0.008
		hub.bottom_radius = 0.008
		hub.height = 0.009
		hub.radial_segments = 10
		var pin := MeshInstance3D.new()
		pin.mesh = hub
		pin.material_override = _finish(REEL_HUB, 0.5)
		pin.position = Vector3(x, 0.036, 0.018)
		root.add_child(pin)
	# Faixa de fita entre os carretéis.
	_slab(root, _finish(TAPE, 0.9), Vector3(0, 0.034, 0.018), Vector3(0.05, 0.002, 0.008))
	# Grade do alto-falante: fileiras de furos simulados na frente.
	for row in range(3):
		for col in range(7):
			_slab(root, dark, Vector3(-0.075 + col * 0.014, -0.008 + row * 0.014, -0.0765), Vector3(0.008, 0.008, 0.002))
	# Botões superiores: play vermelho e teclas comuns.
	_slab(root, _finish(BUTTON_RED, 0.5), Vector3(-0.07, 0.036, -0.052), Vector3(0.018, 0.008, 0.014))
	for i in range(3):
		_slab(root, _finish(BUTTON, 0.5), Vector3(-0.028 + i * 0.028, 0.036, -0.052), Vector3(0.018, 0.008, 0.014))
	# Alça de transporte dobrada na lateral.
	_slab(root, edge, Vector3(0.115, 0.01, 0), Vector3(0.012, 0.02, 0.11))
	return root


static func configure_world(node: Node3D) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).layers = 1


static func configure_viewport(node: Node3D) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.layers = 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _finish(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func _slab(parent: Node3D, material: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var slab := MeshInstance3D.new()
	slab.mesh = mesh
	slab.material_override = material
	slab.position = at
	parent.add_child(slab)
	return slab
