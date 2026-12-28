extends RefCounted

## Procedural first-person and world props for case-specific equipment. These are
## intentionally small local meshes: no generated-model credits are spent on simple props.

static func uv_flashlight() -> Node3D:
	var root := Node3D.new()
	root.name = "uv_flashlight"
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color("#17191f")
	body_material.metallic = 0.72
	body_material.roughness = 0.34
	var grip_material := StandardMaterial3D.new()
	grip_material.albedo_color = Color("#252a31")
	grip_material.roughness = 0.72
	var lens_material := StandardMaterial3D.new()
	lens_material.resource_name = "UVLensMaterial"
	lens_material.albedo_color = Color("#39235f")
	lens_material.emission_enabled = true
	lens_material.emission = Color("#8258ff")
	lens_material.emission_energy_multiplier = 0.35
	lens_material.metallic = 0.08
	lens_material.roughness = 0.18

	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.035
	barrel.bottom_radius = 0.035
	barrel.height = 0.19
	barrel.radial_segments = 24
	var barrel_mesh := _mesh(root, "Barrel", barrel, body_material, Vector3(0, 0, -0.02), Vector3(90, 0, 0))
	barrel_mesh.scale = Vector3(1.0, 1.0, 1.0)

	var head := CylinderMesh.new()
	head.top_radius = 0.054
	head.bottom_radius = 0.043
	head.height = 0.072
	head.radial_segments = 24
	_mesh(root, "Head", head, body_material, Vector3(0, 0, -0.135), Vector3(90, 0, 0))

	var lens := CylinderMesh.new()
	lens.top_radius = 0.043
	lens.bottom_radius = 0.043
	lens.height = 0.009
	lens.radial_segments = 24
	_mesh(root, "Lens", lens, lens_material, Vector3(0, 0, -0.176), Vector3(90, 0, 0))

	var handle := BoxMesh.new()
	handle.size = Vector3(0.052, 0.102, 0.052)
	_mesh(root, "Handle", handle, grip_material, Vector3(0, -0.066, 0.038), Vector3(-10, 0, 0))

	var button := BoxMesh.new()
	button.size = Vector3(0.021, 0.012, 0.032)
	_mesh(root, "Button", button, lens_material, Vector3(0, 0.038, -0.015))
	return root


static func ritual_chalk() -> Node3D:
	var root := Node3D.new()
	root.name = "ritual_chalk"
	var chalk_material := StandardMaterial3D.new()
	chalk_material.albedo_color = Color("#dbe7f2")
	chalk_material.roughness = 0.96
	var pigment_material := StandardMaterial3D.new()
	pigment_material.albedo_color = Color("#8cc8ff")
	pigment_material.emission_enabled = true
	pigment_material.emission = Color("#5d96d6")
	pigment_material.emission_energy_multiplier = 0.12
	var stick := CylinderMesh.new()
	stick.top_radius = 0.012
	stick.bottom_radius = 0.014
	stick.height = 0.145
	stick.radial_segments = 18
	_mesh(root, "ChalkStick", stick, chalk_material, Vector3.ZERO, Vector3(0, 0, 72))
	var band := CylinderMesh.new()
	band.top_radius = 0.0126
	band.bottom_radius = 0.0126
	band.height = 0.018
	band.radial_segments = 18
	_mesh(root, "BindingPigment", band, pigment_material, Vector3(0.025, 0.011, 0), Vector3(0, 0, 72))
	return root


static func chalk_mark(radius: float, material: Material) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.025
	torus.outer_radius = radius + 0.025
	torus.ring_segments = 96
	torus.rings = 8
	var mark := MeshInstance3D.new()
	mark.name = "BindingCircleMark"
	mark.mesh = torus
	mark.material_override = material
	return mark


static func _mesh(parent: Node3D, node_name: String, mesh: Mesh, material: Material, at: Vector3, rotation_degrees := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation_degrees = rotation_degrees
	parent.add_child(instance)
	return instance


## Item procedural pelo nome do asset, ou null se não houver.
static func build(asset: String) -> Node3D:
	match asset:
		"uv_flashlight": return uv_flashlight()
		"ritual_chalk": return ritual_chalk()
		"flare_gun": return flare_gun()
		"molotov": return molotov()
	return null


## Pistola sinalizadora de cano grosso; aponta para -Z.
static func flare_gun() -> Node3D:
	var root := Node3D.new()
	root.name = "flare_gun"
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#9a3a1f")
	paint.roughness = 0.45
	paint.metallic = 0.35
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#2a2b2e")
	steel.metallic = 0.85
	steel.roughness = 0.38
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.03
	barrel.bottom_radius = 0.03
	barrel.height = 0.17
	_mesh(root, "Barrel", barrel, paint, Vector3(0, 0.035, -0.07), Vector3(90, 0, 0))
	var mouth := CylinderMesh.new()
	mouth.top_radius = 0.035
	mouth.bottom_radius = 0.035
	mouth.height = 0.022
	_mesh(root, "Mouth", mouth, steel, Vector3(0, 0.035, -0.155), Vector3(90, 0, 0))
	var frame := BoxMesh.new()
	frame.size = Vector3(0.04, 0.045, 0.11)
	_mesh(root, "Frame", frame, paint, Vector3(0, 0.012, 0.02))
	var grip := BoxMesh.new()
	grip.size = Vector3(0.036, 0.115, 0.048)
	_mesh(root, "Grip", grip, steel, Vector3(0, -0.055, 0.058), Vector3(-16, 0, 0))
	var hammer := BoxMesh.new()
	hammer.size = Vector3(0.012, 0.03, 0.018)
	_mesh(root, "Hammer", hammer, steel, Vector3(0, 0.045, 0.072), Vector3(25, 0, 0))
	return root


## Garrafa com pano no gargalo.
static func molotov() -> Node3D:
	var root := Node3D.new()
	root.name = "molotov"
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.28, 0.36, 0.2, 0.78)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.08
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#b8a98c")
	cloth.roughness = 0.95
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = Color("#8a5a16")
	liquid.roughness = 0.2
	var body := CylinderMesh.new()
	body.top_radius = 0.04
	body.bottom_radius = 0.042
	body.height = 0.15
	_mesh(root, "Bottle", body, glass, Vector3.ZERO)
	var fill := CylinderMesh.new()
	fill.top_radius = 0.035
	fill.bottom_radius = 0.036
	fill.height = 0.095
	_mesh(root, "Fuel", fill, liquid, Vector3(0, -0.022, 0))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.015
	neck.bottom_radius = 0.032
	neck.height = 0.065
	_mesh(root, "Neck", neck, glass, Vector3(0, 0.107, 0))
	var rag := BoxMesh.new()
	rag.size = Vector3(0.03, 0.075, 0.012)
	_mesh(root, "Rag", rag, cloth, Vector3(0.008, 0.17, 0), Vector3(0, 0, -18))
	return root
