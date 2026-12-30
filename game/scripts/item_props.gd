extends RefCounted

const HeroItems := preload("res://scripts/hero_items.gd")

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
	return HeroItems.dress(_build_simple(asset), asset)


static func _build_simple(asset: String) -> Node3D:
	match asset:
		"uv_flashlight": return uv_flashlight()
		"ritual_chalk": return ritual_chalk()
		"flare_gun": return flare_gun()
		"molotov": return molotov()
		"stun_gun": return stun_gun()
		"power_cable": return power_cable()
		"fuses": return fuses()
		"silver_blade": return silver_blade()
		"instant_camera": return instant_camera()
		"sickle": return sickle()
		"thermometer": return thermometer()
		"sample_kit": return sample_kit()
		"vigil_kit": return vigil_kit()
		"lighter": return lighter()
	return null


## Peças provisórias da investigação nova, em blocos: os modelos finais entram
## depois de aprovada a versão simples. Todas apontam para -Z.
static func thermometer() -> Node3D:
	var root := Node3D.new()
	root.name = "thermometer"
	var shell := _paint("#4a4034", 0.1, 0.6)
	var body := BoxMesh.new()
	body.size = Vector3(0.05, 0.055, 0.13)
	_mesh(root, "Body", body, shell, Vector3(0, 0.02, -0.04))
	var grip := BoxMesh.new()
	grip.size = Vector3(0.036, 0.11, 0.045)
	_mesh(root, "Grip", grip, shell, Vector3(0, -0.055, 0.01), Vector3(-14, 0, 0))
	var nose := CylinderMesh.new()
	nose.top_radius = 0.012
	nose.bottom_radius = 0.018
	nose.height = 0.03
	_mesh(root, "Nose", nose, _paint("#17181a", 0.4, 0.4), Vector3(0, 0.025, -0.118), Vector3(-90, 0, 0))
	# Mostrador virado para quem segura.
	var dial := CylinderMesh.new()
	dial.top_radius = 0.036
	dial.bottom_radius = 0.036
	dial.height = 0.006
	_mesh(root, "Dial", dial, _paint("#8f8772", 0.0, 0.9), Vector3(0, 0.055, 0.028), Vector3(65, 0, 0))
	var face := Node3D.new()
	face.position = Vector3(0, 0.057, 0.032)
	face.rotation_degrees.x = -25.0
	root.add_child(face)
	for i in range(7):
		var tick := BoxMesh.new()
		tick.size = Vector3(0.0018, 0.007, 0.001)
		var angle := lerpf(1.15, -1.15, i / 6.0)
		_mesh(face, "Tick%d" % i, tick, _paint("#241c13"), Vector3(-sin(angle) * 0.030, cos(angle) * 0.030, 0.001), Vector3(0, 0, rad_to_deg(angle)))
	var needle := Node3D.new()
	needle.name = "Needle"
	face.add_child(needle)
	var hand := BoxMesh.new()
	hand.size = Vector3(0.0025, 0.028, 0.0015)
	_mesh(needle, "Hand", hand, _paint("#8f2d2d", 0.0, 0.4), Vector3(0, 0.013, 0.003))
	return root


## Estojo com quatro reagentes.
static func sample_kit() -> Node3D:
	var root := Node3D.new()
	root.name = "sample_kit"
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.035, 0.09)
	_mesh(root, "Box", box, _paint("#5a452c", 0.0, 0.85), Vector3.ZERO)
	var vial := CylinderMesh.new()
	vial.top_radius = 0.012
	vial.bottom_radius = 0.012
	vial.height = 0.05
	for i in range(4):
		_mesh(root, "Vial%d" % i, vial, _paint(["#d8d4c8", "#b9c4d0", "#5a4a40", "#c8792a"][i], 0.2, 0.25), Vector3(-0.06 + i * 0.04, 0.035, 0))
	return root


## Saco de farinha, sino e carretel de fio.
static func vigil_kit() -> Node3D:
	var root := Node3D.new()
	root.name = "vigil_kit"
	var sack := SphereMesh.new()
	sack.radius = 0.045
	sack.height = 0.10
	_mesh(root, "Sack", sack, _paint("#8f8872", 0.0, 0.95), Vector3(-0.055, 0.02, 0))
	var bell := CylinderMesh.new()
	bell.top_radius = 0.010
	bell.bottom_radius = 0.030
	bell.height = 0.045
	_mesh(root, "Bell", bell, _paint("#b98a3c", 0.9, 0.3), Vector3(0.02, 0.0, 0))
	var spool := CylinderMesh.new()
	spool.top_radius = 0.022
	spool.bottom_radius = 0.022
	spool.height = 0.05
	_mesh(root, "Spool", spool, _paint("#8f2d2d", 0.0, 0.8), Vector3(0.075, 0.0, 0))
	return root


static func lighter() -> Node3D:
	var root := Node3D.new()
	root.name = "lighter"
	var body := BoxMesh.new()
	body.size = Vector3(0.04, 0.055, 0.013)
	_mesh(root, "Body", body, _paint("#b9b6aa", 0.9, 0.35), Vector3.ZERO)
	return root


## Foice de roça: cabo curto de madeira e lâmina curva; aponta para -Z.
static func sickle() -> Node3D:
	var root := Node3D.new()
	root.name = "sickle"
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6b4a2e")
	wood.roughness = 0.78
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#8d8a84")
	steel.metallic = 0.9
	steel.roughness = 0.34
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var handle := CylinderMesh.new()
	handle.top_radius = 0.017
	handle.bottom_radius = 0.02
	handle.height = 0.16
	_mesh(root, "Handle", handle, wood, Vector3(0, 0, 0.01), Vector3(90, 0, 0))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.021
	collar.bottom_radius = 0.021
	collar.height = 0.022
	_mesh(root, "Collar", collar, steel, Vector3(0, 0, -0.078), Vector3(90, 0, 0))
	# A lâmina é uma meia-lua que afina até a ponta.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 16
	var center := Vector3(0, 0.12, -0.09)
	for i in range(steps):
		var points: Array[Vector3] = []
		for k in [i, i + 1]:
			var t := float(k) / steps
			var angle := -PI * 0.5 - t * PI * 1.15
			var out := Vector3(0, sin(angle), cos(angle))
			points.append(center + out * 0.12)
			points.append(center + out * (0.12 - 0.036 * (1.0 - t) - 0.002))
		for index: int in [0, 1, 2, 1, 3, 2]:
			surface.set_normal(Vector3.RIGHT)
			surface.add_vertex(points[index])
	_mesh(root, "Blade", surface.commit(), steel, Vector3.ZERO)
	return root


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


static func _paint(color: String, metal := 0.0, rough := 0.5) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color)
	material.metallic = metal
	material.roughness = rough
	return material


## Arma de choque de dois eletrodos; aponta para -Z.
static func stun_gun() -> Node3D:
	var root := Node3D.new()
	root.name = "stun_gun"
	var shell := _paint("#c79a1c", 0.1, 0.45)
	var black := _paint("#17181a", 0.3, 0.6)
	var body := BoxMesh.new()
	body.size = Vector3(0.05, 0.065, 0.14)
	_mesh(root, "Body", body, shell, Vector3(0, 0.025, -0.03))
	var grip := BoxMesh.new()
	grip.size = Vector3(0.04, 0.11, 0.052)
	_mesh(root, "Grip", grip, black, Vector3(0, -0.05, 0.03), Vector3(-14, 0, 0))
	var pin := CylinderMesh.new()
	pin.top_radius = 0.006
	pin.bottom_radius = 0.008
	pin.height = 0.045
	for side in [-1.0, 1.0]:
		_mesh(root, "Pin%d" % int(side + 2), pin, _paint("#c9ccd1", 0.9, 0.25), Vector3(side * 0.015, 0.035, -0.12), Vector3(90, 0, 0))
	return root


## Cabo grosso enrolado, com a garra exposta.
static func power_cable() -> Node3D:
	var root := Node3D.new()
	root.name = "power_cable"
	var rubber := _paint("#141414", 0.0, 0.55)
	for i in range(4):
		var coil := TorusMesh.new()
		coil.inner_radius = 0.075 + i * 0.004
		coil.outer_radius = 0.095 + i * 0.004
		_mesh(root, "Coil%d" % i, coil, rubber, Vector3(0, 0, i * 0.018 - 0.027), Vector3(90, i * 5, 0))
	var clamp := BoxMesh.new()
	clamp.size = Vector3(0.028, 0.075, 0.022)
	_mesh(root, "Clamp", clamp, _paint("#a5231b", 0.4, 0.4), Vector3(0, -0.12, 0.0))
	var copper := CylinderMesh.new()
	copper.top_radius = 0.007
	copper.bottom_radius = 0.004
	copper.height = 0.05
	_mesh(root, "Copper", copper, _paint("#b56a35", 0.9, 0.3), Vector3(0, -0.175, 0.0))
	return root


## Três fusíveis de cartucho numa caixa de papelão.
static func fuses() -> Node3D:
	var root := Node3D.new()
	root.name = "fuses"
	var box := BoxMesh.new()
	box.size = Vector3(0.11, 0.045, 0.085)
	_mesh(root, "Box", box, _paint("#8a6f45", 0.0, 0.9), Vector3(0, -0.01, 0))
	var tube := CylinderMesh.new()
	tube.top_radius = 0.011
	tube.bottom_radius = 0.011
	tube.height = 0.085
	for i in range(3):
		var x := (i - 1) * 0.03
		_mesh(root, "Fuse%d" % i, tube, _paint("#d8d2c2", 0.0, 0.3), Vector3(x, 0.022, 0), Vector3(90, 0, 0))
		var cap := CylinderMesh.new()
		cap.top_radius = 0.012
		cap.bottom_radius = 0.012
		cap.height = 0.016
		for end in [-1.0, 1.0]:
			_mesh(root, "Cap%d_%d" % [i, int(end + 2)], cap, _paint("#b9a36a", 0.85, 0.35), Vector3(x, 0.022, end * 0.042), Vector3(90, 0, 0))
	return root


## Faca de caça com lâmina de prata, apontando para -Z.
static func silver_blade() -> Node3D:
	var root := Node3D.new()
	root.name = "silver_blade"
	var silver := _paint("#e8ecf2", 0.45, 0.28)
	var blade := BoxMesh.new()
	blade.size = Vector3(0.008, 0.038, 0.19)
	_mesh(root, "Blade", blade, silver, Vector3(0, 0.002, -0.15))
	var tip := PrismMesh.new()
	tip.size = Vector3(0.038, 0.06, 0.008)
	_mesh(root, "Tip", tip, silver, Vector3(0, 0.002, -0.273), Vector3(0, 90, -90))
	var guard := BoxMesh.new()
	guard.size = Vector3(0.022, 0.07, 0.016)
	_mesh(root, "Guard", guard, _paint("#6d5a34", 0.9, 0.4), Vector3(0, 0, -0.048))
	var grip := CylinderMesh.new()
	grip.top_radius = 0.018
	grip.bottom_radius = 0.02
	grip.height = 0.11
	_mesh(root, "Grip", grip, _paint("#3a2418", 0.0, 0.8), Vector3(0, 0, 0.014), Vector3(90, 0, 0))
	return root


## Câmera instantânea; a lente aponta para -Z.
static func instant_camera() -> Node3D:
	var root := Node3D.new()
	root.name = "instant_camera"
	var cream := _paint("#6b6152", 0.0, 0.7)
	var black := _paint("#141416", 0.3, 0.4)
	var body := BoxMesh.new()
	body.size = Vector3(0.135, 0.1, 0.075)
	_mesh(root, "Body", body, cream, Vector3.ZERO)
	var face := BoxMesh.new()
	face.size = Vector3(0.137, 0.045, 0.077)
	_mesh(root, "Band", face, black, Vector3(0, -0.028, 0))
	var lens := CylinderMesh.new()
	lens.top_radius = 0.03
	lens.bottom_radius = 0.034
	lens.height = 0.035
	_mesh(root, "Lens", lens, black, Vector3(0, 0.0, -0.052), Vector3(90, 0, 0))
	var flash := BoxMesh.new()
	flash.size = Vector3(0.035, 0.022, 0.01)
	_mesh(root, "Flash", flash, _paint("#eef2f6", 0.6, 0.15), Vector3(-0.042, 0.032, -0.04))
	var shutter := CylinderMesh.new()
	shutter.top_radius = 0.012
	shutter.bottom_radius = 0.012
	shutter.height = 0.012
	_mesh(root, "Button", shutter, _paint("#b12a1e", 0.2, 0.4), Vector3(0.042, 0.056, 0))
	var finder := BoxMesh.new()
	finder.size = Vector3(0.04, 0.03, 0.012)
	_mesh(root, "Finder", finder, black, Vector3(-0.03, 0.028, 0.042))
	var slit := BoxMesh.new()
	slit.size = Vector3(0.1, 0.008, 0.004)
	_mesh(root, "PhotoSlot", slit, black, Vector3(0, -0.006, 0.039))
	return root
