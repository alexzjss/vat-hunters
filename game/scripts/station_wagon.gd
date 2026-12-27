extends Node3D

const Art := preload("res://scripts/art_mesh.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Finish := preload("res://shaders/wagon_finish.gdshader")
const Glass := preload("res://shaders/wagon_glass.gdshader")

var wood_texture: Texture2D
var trunk_hatch: Node3D
var struts: Array[Array] = []
var steel := Art.paint("#777b77", 0.44, 0.72)
var trim := Art.paint("#353735", 0.72, 0.13)
var black := Art.paint("#242725", 0.89)
var vinyl := Art.paint("#625948", 0.76)
var glass := ShaderMaterial.new()


func _ready() -> void:
	var paint := _finish("#56716e")
	var wood := _finish("#a57649", 1.0 if wood_texture != null else 0.0)
	glass.shader = Glass
	var swept_glass := glass.duplicate() as ShaderMaterial
	swept_glass.set_shader_parameter(&"swept", true)
	var tire := Art.textured_paint("#302d28", "weathered", 0.94, 0.23)
	var rubber := Art.paint("#252624", 0.85)
	var red := _lens("#8e3430", 0.78)
	var amber := _lens("#c58e48", 0.74)
	var white := _lens("#f0cf9e", 1.65)
	Art.box(self, Vector3(0, 0.57, 2.19), Vector3(1.52, 0.30, 4.28), black)
	Art.box(self, Vector3(0, 0.79, 0.25), Vector3(1.80, 0.30, 0.45), paint)
	Art.box(self, Vector3(0, 0.911, 0.97), Vector3(1.56, 0.032, 1.72), vinyl)
	Art.box(self, Vector3(0, 0.970, 3.77), Vector3(1.82, 0.17, 1.24), paint).rotation.x = -0.031
	Art.box(self, Vector3(0, 0.865, 4.39), Vector3(1.75, 0.23, 0.17), paint)
	Art.box(self, Vector3(0, 0.50, -0.055), Vector3(1.98, 0.15, 0.19), steel)
	Art.box(self, Vector3(0, 0.51, 4.49), Vector3(1.96, 0.15, 0.19), steel)
	Art.box(self, Vector3(0, 0.515, -0.156), Vector3(1.73, 0.069, 0.029), trim)
	Art.box(self, Vector3(0, 0.515, 4.59), Vector3(1.74, 0.069, 0.027), trim)
	Art.box(self, Vector3(0, 0.804, 4.49), Vector3(0.95, 0.145, 0.06), black)
	for i in range(7):
		Art.box(self, Vector3((i - 3) * 0.131, 0.805, 4.527), Vector3(0.025, 0.136, 0.022), steel)
	Art.box(self, Vector3(0, 0.734, -0.016), Vector3(0.33, 0.153, 0.036), trim)
	Art.box(self, Vector3(0, 0.738, -0.040), Vector3(0.278, 0.115, 0.018), Art.paint("#a29977"))
	Art.box(self, Vector3(0, 1.670, 1.62), Vector3(1.63, 0.090, 3.17), paint)
	_pane(self, Vector3(-0.755, 1.055, 3.18), Vector3(0.755, 1.055, 3.18),
		Vector3(0.730, 1.63, 2.85), Vector3(-0.730, 1.63, 2.85), swept_glass)
	Art.box(self, Vector3(0, 1.075, 2.99), Vector3(1.45, 0.12, 0.32), black)
	for side: float in [-1.0, 1.0]:
		_side(side, paint, wood, steel)
		for z: float in [0.86, 3.48]:
			_wheel(side, z, tire, rubber)
		var x := side * 0.688
		Art.box(self, Vector3(x, 0.867, 4.48), Vector3(0.376, 0.166, 0.092), steel)
		Art.box(self, Vector3(x, 0.874, 4.538), Vector3(0.315, 0.113, 0.032), white)
		for i in range(6):
			Art.box(self, Vector3(x + (i - 2.5) * 0.048, 0.874, 4.559), Vector3(0.007, 0.104, 0.004), amber)
		Art.box(self, Vector3(x, 0.865, -0.014), Vector3(0.318, 0.227, 0.060), trim)
		Art.box(self, Vector3(x, 0.890, -0.052), Vector3(0.281, 0.134, 0.018), red)
		Art.box(self, Vector3(x, 0.804, -0.052), Vector3(0.281, 0.037, 0.016), amber)
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 0.85, 4.59)
		spot.rotation_degrees = Vector3(-6, 180, 0)
		spot.light_color = Color("#ffe2bc")
		spot.light_energy = 6.2
		spot.light_volumetric_fog_energy = 2.2
		spot.spot_range = 19
		spot.spot_angle = 16
		add_child(spot)
		Atmosphere.add_beam(spot, 11.8, 0.08)
		Art.box(self, Vector3(side * 0.36, 1.044, 2.47), Vector3(0.49, 0.21, 0.50), vinyl)
		Art.oval(self, Vector3(side * 0.36, 1.255, 2.28), Vector3(0.49, 0.66, 0.22), vinyl)
		Art.oval(self, Vector3(side * 0.36, 1.576, 2.255), Vector3(0.21, 0.17, 0.15), vinyl)
	var steering := TorusMesh.new()
	steering.inner_radius = 0.104
	steering.outer_radius = 0.130
	Art.mesh(self, Vector3(0.37, 1.242, 2.86), steering, black).rotation.x = PI * 0.30
	Art.box(self, Vector3(0, 1.13, 1.58), Vector3(1.48, 0.39, 0.23), vinyl)
	_rack()
	_hatch(paint, white)
	_cargo()
	_collision(self, Vector3(0, 0.58, 2.20), Vector3(1.89, 0.73, 4.38))
	_collision(self, Vector3(0, 1.30, 2.43), Vector3(1.56, 0.71, 1.31))
	for side: float in [-1.0, 1.0]:
		_collision(self, Vector3(side * 0.82, 1.30, 0.89), Vector3(0.18, 0.71, 1.70))


func _side(side: float, paint: Material, wood: Material, metal: Material) -> void:
	var x := side * 0.93
	Art.box(self, Vector3(x, 0.916, 2.19), Vector3(0.084, 0.25, 4.26), paint)
	Art.box(self, Vector3(x, 0.604, 2.17), Vector3(0.081, 0.33, 1.76), paint)
	Art.box(self, Vector3(x, 0.602, 0.19), Vector3(0.081, 0.33, 0.40), paint)
	Art.box(self, Vector3(x, 0.602, 4.17), Vector3(0.081, 0.33, 0.43), paint)
	Art.box(self, Vector3(x + side * 0.044, 0.871, 2.18), Vector3(0.018, 0.155, 4.18), wood)
	for height: float in [0.791, 0.952]:
		Art.box(self, Vector3(x + side * 0.055, height, 2.18), Vector3(0.026, 0.019, 4.20), metal)
	for z: float in [0.11, 1.40, 2.21]:
		Art.rod(self, Vector3(side * 0.848, 1.017, z), Vector3(side * 0.789, 1.66, z + 0.015), 0.034, 0.033, paint, 8)
	var sills := [0.13, 1.40, 2.21, 3.20]
	var tops := [0.13, 1.415, 2.225, 2.86]
	for i in range(sills.size() - 1):
		_pane(self, Vector3(side * 0.842, 1.034, sills[i]), Vector3(side * 0.842, 1.034, sills[i + 1]),
			Vector3(side * 0.792, 1.63, tops[i + 1]), Vector3(side * 0.792, 1.63, tops[i]), glass)
	Art.rod(self, Vector3(side * 0.847, 1.029, 3.21), Vector3(side * 0.791, 1.661, 2.86), 0.036, 0.034, paint, 8)
	Art.box(self, Vector3(side * 0.848, 1.033, 1.66), Vector3(0.040, 0.030, 3.10), metal)
	for z: float in [1.41, 2.22, 3.19]:
		Art.box(self, Vector3(x + side * 0.056, 0.872, z), Vector3(0.009, 0.230, 0.013), trim)
	for z: float in [1.59, 2.42]:
		Art.box(self, Vector3(x + side * 0.067, 0.984, z), Vector3(0.036, 0.034, 0.152), trim)
		Art.box(self, Vector3(x + side * 0.082, 0.993, z), Vector3(0.027, 0.017, 0.112), metal)
	Art.rod(self, Vector3(side * 0.85, 1.105, 2.94), Vector3(side * 1.05, 1.153, 2.94), 0.023, 0.021, trim, 8)
	Art.box(self, Vector3(side * 1.08, 1.16, 2.94), Vector3(0.24, 0.105, 0.126), paint)
	Art.box(self, Vector3(side * 1.08, 1.16, 2.87), Vector3(0.192, 0.075, 0.028), metal)


func _wheel(side: float, z: float, tire: Material, rubber: Material) -> void:
	var center := Vector3(side * 0.88, 0.374, z)
	Art.rod(self, center + Vector3.LEFT * 0.123, center + Vector3.RIGHT * 0.123, 0.368, 0.368, tire, 32)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.279
	ring.outer_radius = 0.370
	Art.mesh(self, center + Vector3.RIGHT * side * 0.112, ring, rubber).rotation.z = PI * 0.5
	for i in range(36):
		for lane in range(3):
			var angle := TAU * (float(i) + 0.23 * lane) / 36.0
			var pad := Art.box(self, center + Vector3(0, sin(angle), cos(angle)) * 0.366
				+ Vector3.RIGHT * (lane - 1) * 0.072, Vector3(0.064, 0.008, 0.037), rubber)
			pad.rotation.x = -angle
			pad.rotate_object_local(Vector3.UP, 0.31 * (lane - 1))
	var outer := center + Vector3.RIGHT * side * 0.118
	Art.rod(self, outer, outer + Vector3.RIGHT * side * 0.019, 0.250, 0.246, steel, 32)
	Art.rod(self, outer, outer + Vector3.RIGHT * side * 0.029, 0.196, 0.196, trim, 32)
	for i in range(10):
		var angle := TAU * float(i) / 10.0
		var spoke := Art.box(self, outer + Vector3(side * 0.035, sin(angle) * 0.157, cos(angle) * 0.157),
			Vector3(0.027, 0.038, 0.116), steel)
		spoke.rotation.x = -angle
	Art.rod(self, outer, outer + Vector3.RIGHT * side * 0.059, 0.095, 0.080, steel)
	var arch := PackedVector3Array()
	for i in range(13):
		var angle := lerpf(0.52, PI - 0.52, float(i) / 12.0)
		arch.append(Vector3(side * 0.983, 0.375 + sin(angle) * 0.418, z + cos(angle) * 0.423))
	Art.seam(self, arch, 0.018, trim)


func _rack() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [0.48, 1.61, 2.65]:
			Art.box(self, Vector3(side * 0.602, 1.742, z), Vector3(0.086, 0.102, 0.129), trim)
		Art.rod(self, Vector3(side * 0.602, 1.806, 0.43), Vector3(side * 0.602, 1.806, 2.71), 0.026, 0.026, steel)
	for z: float in [0.59, 1.28, 1.95, 2.57]:
		Art.box(self, Vector3(0, 1.802, z), Vector3(1.28, 0.038, 0.053), trim)


func _hatch(paint: Material, white: Material) -> void:
	trunk_hatch = Node3D.new()
	trunk_hatch.name = "TrunkHatch"
	trunk_hatch.position = Vector3(0, 1.657, 0.062)
	add_child(trunk_hatch)
	Art.box(trunk_hatch, Vector3(0, -0.081, 0), Vector3(1.59, 0.165, 0.082), paint)
	Art.box(trunk_hatch, Vector3(0, -0.629, 0), Vector3(1.63, 0.153, 0.083), paint)
	Art.box(trunk_hatch, Vector3(0, -0.571, 0.045), Vector3(1.38, 0.045, 0.026), trim)
	Art.box(trunk_hatch, Vector3(0, -0.661, -0.053), Vector3(0.19, 0.035, 0.025), steel)
	var rear_glass := glass.duplicate() as ShaderMaterial
	rear_glass.set_shader_parameter(&"swept", true)
	_pane(trunk_hatch, Vector3(-0.755, -0.589, 0), Vector3(0.755, -0.589, 0),
		Vector3(0.755, -0.137, 0), Vector3(-0.755, -0.137, 0), rear_glass)
	for side: float in [-1.0, 1.0]:
		Art.box(trunk_hatch, Vector3(side * 0.769, -0.353, 0), Vector3(0.075, 0.632, 0.076), paint)
		var start := Vector3(side * 0.772, 1.28, 0.22)
		var barrel := Art.rod(self, Vector3.ZERO, Vector3.UP, 0.023, 0.023, trim)
		var piston := Art.rod(self, Vector3.ZERO, Vector3.UP, 0.013, 0.013, steel)
		struts.append([start, Vector3(side * 0.743, -0.515, 0.019), barrel, piston])
	_collision(trunk_hatch, Vector3(0, -0.35, 0), Vector3(1.61, 0.71, 0.08))
	set_hatch_open(true)
	Art.box(self, Vector3(0, 1.613, 0.31), Vector3(0.197, 0.028, 0.112), white)
	var dome := OmniLight3D.new()
	dome.position = Vector3(0, 1.51, 0.32)
	dome.light_color = Color("#ffbf74")
	dome.light_energy = 2.05
	dome.omni_range = 2.45
	dome.light_volumetric_fog_energy = 0.13
	add_child(dome)


func set_hatch_open(open: bool) -> void:
	trunk_hatch.rotation.x = deg_to_rad(111.0) if open else 0.0
	for strut in struts:
		var start: Vector3 = strut[0]
		var end: Vector3 = trunk_hatch.transform * strut[1]
		var middle := start.lerp(end, 0.55)
		_aim_strut(strut[2], start, middle)
		_aim_strut(strut[3], middle, end)


func _aim_strut(strut: MeshInstance3D, start: Vector3, end: Vector3) -> void:
	strut.position = start.lerp(end, 0.5)
	strut.quaternion = Quaternion(Vector3.UP, start.direction_to(end))
	strut.scale.y = start.distance_to(end)


func _cargo() -> void:
	var plywood := _finish("#b08b52", 1.0 if wood_texture != null else 0.0)
	var salt := Art.cloth("#c7bb9c", "#5d594e")
	var tarp := Art.cloth("#5d6650", "#262d2d")
	var rope := Art.cloth("#ad8a53", "#574938")
	var red := Art.paint("#a1392c", 0.59, 0.08)
	Art.box(self, Vector3(-0.42, 1.057, 0.71), Vector3(0.48, 0.26, 0.46), plywood)
	for x: float in [-0.62, -0.23]:
		Art.box(self, Vector3(x, 1.068, 0.476), Vector3(0.055, 0.27, 0.028), steel)
	for y: float in [0.981, 1.074, 1.169]:
		Art.box(self, Vector3(-0.42, y, 0.46), Vector3(0.49, 0.015, 0.020), trim)
	Art.box(self, Vector3(0.44, 1.106, 0.82), Vector3(0.262, 0.354, 0.247), red)
	Art.box(self, Vector3(0.44, 1.302, 0.85), Vector3(0.194, 0.047, 0.058), red)
	for x: float in [0.358, 0.517]:
		Art.box(self, Vector3(x, 1.265, 0.85), Vector3(0.040, 0.064, 0.059), red)
	Art.rod(self, Vector3(0.44, 1.274, 0.726), Vector3(0.44, 1.312, 0.726), 0.036, 0.033, black)
	for angle: float in [-0.65, 0.65]:
		Art.box(self, Vector3(0.44, 1.116, 0.690), Vector3(0.026, 0.275, 0.023), red).rotation.z = angle
	for i in range(3):
		var bag := Art.oval(self, Vector3(0.145, 0.961 + i * 0.063, 0.39 + i * 0.018), Vector3(0.31, 0.092, 0.207), salt)
		bag.rotation.y = (i - 1) * 0.20
	var label := Label3D.new()
	label.text = "ROCK SALT"
	label.pixel_size = 0.0017
	label.font_size = 26
	label.outline_size = 0
	label.modulate = Color("#544537")
	label.position = Vector3(0.13, 1.084, 0.329)
	label.rotation.y = PI
	add_child(label)
	var bar := PackedVector3Array([Vector3(-0.66, 0.965, 0.19), Vector3(-0.62, 0.964, 0.15),
		Vector3(-0.54, 0.963, 0.157), Vector3(-0.10, 0.963, 0.228), Vector3(-0.067, 0.967, 0.249)])
	Art.seam(self, bar, 0.015, black)
	var coil := TorusMesh.new()
	coil.inner_radius = 0.091
	coil.outer_radius = 0.121
	for i in range(3):
		Art.mesh(self, Vector3(0.488, 0.947 + i * 0.018, 0.37 + i * 0.006), coil, rope)
	for i in range(4):
		var fold := Art.oval(self, Vector3(-0.02, 0.948 + i * 0.025, 1.12 + i * 0.008), Vector3(0.58 - i * 0.035, 0.049, 0.36), tarp)
		fold.rotation.y = -0.17
	Art.rod(self, Vector3(-0.48, 1.214, 0.77), Vector3(-0.50, 1.214, 0.54), 0.027, 0.034, trim)
	Art.rod(self, Vector3(-0.50, 1.214, 0.545), Vector3(-0.502, 1.214, 0.526), 0.034, 0.033, _lens("#b2ab89", 0.29))
	Art.box(self, Vector3(-0.31, 1.212, 0.71), Vector3(0.105, 0.052, 0.186), trim).rotation.y = 0.13
	Art.box(self, Vector3(-0.311, 1.240, 0.746), Vector3(0.086, 0.009, 0.061), Art.paint("#d1ccab"))
	for i in range(4):
		Art.oval(self, Vector3(-0.343 + 0.022 * i, 1.245, 0.709), Vector3(0.010, 0.008, 0.011),
			_lens("#a7be63" if i < 2 else "#754137", 0.37 if i < 2 else 0.02))


func _finish(tint: String, grain := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = Finish
	material.set_shader_parameter(&"paint", Color(tint))
	material.set_shader_parameter(&"grain", grain)
	Art.surface_maps(material, "weathered")
	if wood_texture != null:
		material.set_shader_parameter(&"wood_albedo", wood_texture)
		material.set_shader_parameter(&"wood_normal", Art.texture("res://assets/textures/wood_normal.jpg"))
		material.set_shader_parameter(&"wood_roughness", Art.texture("res://assets/textures/wood_roughness.jpg"))
	return material


func _lens(tint: String, energy: float) -> StandardMaterial3D:
	var material := Art.paint(tint, 0.44)
	material.emission_enabled = true
	material.emission = Color(tint)
	material.emission_energy_multiplier = energy
	return material


func _pane(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [a, b, c, d]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		surface.set_uv(uvs[i])
		surface.add_vertex(corners[i])
	surface.generate_normals()
	surface.generate_tangents()
	Art.mesh(parent, Vector3.ZERO, surface.commit(), material)


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
