## Peças simples da versão em blocos: caixa com cor, cilindro e letreiro.
extends RefCounted

static var _skins: Dictionary = {}


static func skin(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [color, glow]
	if not _skins.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = 0.9
		if glow > 0.0:
			made.emission_enabled = true
			made.emission = color
			made.emission_energy_multiplier = glow
		_skins[key] = made
	return _skins[key]


static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color, solid := true, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape: Shape3D = null
	if solid:
		shape = BoxShape3D.new()
		(shape as BoxShape3D).size = size
	return _piece(parent, mesh, shape, at, color, glow)


static func tube(parent: Node3D, radius: float, height: float, at: Vector3, color: Color, solid := true, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = 14
	var shape: Shape3D = null
	if solid:
		shape = CylinderShape3D.new()
		(shape as CylinderShape3D).radius = radius
		(shape as CylinderShape3D).height = height
	return _piece(parent, mesh, shape, at, color, 0.0)


static func _piece(parent: Node3D, mesh: Mesh, shape: Shape3D, at: Vector3, color: Color, glow: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin(color, glow)
	node.position = at
	node.visibility_range_end = 900.0
	parent.add_child(node)
	if shape != null:
		var body := StaticBody3D.new()
		body.collision_mask = 0
		var holder := CollisionShape3D.new()
		holder.shape = shape
		body.add_child(holder)
		node.add_child(body)
	return node


static func text(parent: Node3D, value: String, at: Vector3, size := 48, color := Color("#ece7d6"), pixel := 0.005) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.position = at
	label.visibility_range_end = 160.0
	parent.add_child(label)
	return label
