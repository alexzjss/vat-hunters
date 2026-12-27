extends Node3D

const Art := preload("res://scripts/art_mesh.gd")
const Wisp := preload("res://shaders/ghost_wisp.gdshader")

var figure := Node3D.new()
var ghost_mist: CPUParticles3D
var phase := 0.0


func _ready() -> void:
	figure.name = "CorporealFigure"
	figure.position.y = -1.08
	add_child(figure)
	var coat := Art.cloth("#4b4b43", "#211e20", 0.0, 0.58)
	var fold := Art.cloth("#313337", "#20232a", 0.0, 0.48)
	var linen := Art.cloth("#525b5e", "#252b2d", 0.0, 0.11, 0.65)
	var wool := Art.cloth("#484e51", "#2c2d32", 0.0, 0.36)
	var boot := Art.paint("#312d2b")
	var skin := Art.paint("#687277", 0.94)
	Art.loft(figure, Vector3.ZERO, [
		Vector4(0.63, 0.258, 0.196, -0.015), Vector4(0.83, 0.245, 0.190, -0.012),
		Vector4(1.03, 0.192, 0.153, -0.008), Vector4(1.37, 0.225, 0.138, 0.004),
		Vector4(1.48, 0.226, 0.109, 0.009), Vector4(1.54, 0.075, 0.060, 0.017)
	], coat, 20, 0.053)
	Art.loft(figure, Vector3(0, 0, -0.071), [
		Vector4(0.96, 0.071, 0.045, 0), Vector4(1.16, 0.083, 0.061, 0),
		Vector4(1.40, 0.117, 0.077, 0), Vector4(1.52, 0.062, 0.035, 0.01)
	], linen, 12, 0.018)
	Art.rod(figure, Vector3(0, 1.47, 0), Vector3(0, 1.66, -0.033), 0.062, 0.044, skin)
	_head(Vector3(0, 1.69, -0.040), skin)
	Art.loft(figure, Vector3(0, 1.69, -0.026), [
		Vector4(0.031, 0.078, 0.065, 0.021), Vector4(0.075, 0.081, 0.078, 0.007),
		Vector4(0.114, 0.057, 0.060, 0.007), Vector4(0.131, 0.010, 0.012, 0.017)
	], Art.cloth("#393734", "#231f1d", 0.0, 0.28), 16, 0.013)
	for side: float in [-1.0, 1.0]:
		var leg := Vector3(side * 0.108, 0, side * 0.042)
		Art.loft(figure, leg, [
			Vector4(0.15, 0.064, 0.059, 0), Vector4(0.26, 0.069, 0.070, 0.017),
			Vector4(0.49, 0.076, 0.086, -0.016), Vector4(0.70, 0.093, 0.092, 0.014),
			Vector4(0.91, 0.110, 0.113, 0)
		], wool, 14, 0.021)
		Art.oval(figure, leg + Vector3(0, 0.12, -0.056), Vector3(0.143, 0.123, 0.25), boot)
		var sleeve := Node3D.new()
		sleeve.position = Vector3(side * 0.212, 1.43, 0.023)
		sleeve.rotation = Vector3(0.10 + side * 0.09, 0.0, side * 0.18)
		figure.add_child(sleeve)
		Art.loft(sleeve, Vector3.ZERO, [
			Vector4(-0.55, 0.058, 0.054, -0.057), Vector4(-0.43, 0.068, 0.067, -0.015),
			Vector4(-0.24, 0.076, 0.079, 0.008), Vector4(-0.08, 0.091, 0.093, 0),
			Vector4(0.02, 0.066, 0.074, 0), Vector4(0.06, 0.006, 0.01, 0)
		], coat, 14, 0.027)
		Art.oval(sleeve, Vector3(0, -0.56, -0.053), Vector3(0.065, 0.086, 0.061), skin)
		for digit in range(4):
			var start := Vector3((digit - 1.5) * 0.015, -0.584, -0.062)
			Art.rod(sleeve, start, start + Vector3(side * 0.006, -0.043 + absf(digit - 1.4) * 0.009, -0.019), 0.008, 0.004, skin, 8)
		Art.seam(figure, PackedVector3Array([Vector3(side * 0.061, 1.51, -0.073),
			Vector3(side * 0.118, 1.43, -0.138), Vector3(side * 0.074, 1.24, -0.147),
			Vector3(side * 0.060, 1.02, -0.148)]), 0.014, fold)
	for i in range(5):
		Art.oval(figure, Vector3(0.022, 1.38 - i * 0.070, -0.145), Vector3(0.018, 0.018, 0.011), boot)
	_add_mist()


func _head(at: Vector3, skin: StandardMaterial3D) -> void:
	var face := skin.duplicate() as StandardMaterial3D
	face.vertex_color_use_as_albedo = true
	Art.loft(figure, at, [
		Vector4(-0.124, 0.013, 0.025, -0.038), Vector4(-0.110, 0.040, 0.049, -0.023),
		Vector4(-0.092, 0.055, 0.060, -0.013), Vector4(-0.077, 0.061, 0.068, -0.008),
		Vector4(-0.064, 0.064, 0.074, -0.004), Vector4(-0.048, 0.064, 0.075, -0.002),
		Vector4(-0.030, 0.068, 0.081, 0.001), Vector4(-0.012, 0.073, 0.084, 0.001),
		Vector4(0.003, 0.076, 0.086, 0.002), Vector4(0.016, 0.079, 0.087, 0.002),
		Vector4(0.029, 0.080, 0.083, 0.001), Vector4(0.044, 0.081, 0.080, 0.002),
		Vector4(0.062, 0.076, 0.072, 0.006), Vector4(0.082, 0.069, 0.064, 0.011),
		Vector4(0.107, 0.047, 0.049, 0.014), Vector4(0.124, 0.001, 0.001, 0.014)
	], face, 48, 0.0, _sculpt_face)


func _sculpt_face(surface: SurfaceTool, point: Vector3) -> void:
	var front := smoothstep(0.028, 0.065, -point.z)
	var cheek_x := absf(point.x)
	var orbit_uv := Vector2((cheek_x - 0.036) / 0.023, (point.y - 0.015 + (cheek_x - 0.036) * 0.18) / 0.022)
	var orbit := exp(-orbit_uv.length_squared()) * front
	var bridge := exp(-Vector2(point.x / 0.015, (point.y + 0.008) / 0.044).length_squared())
	var tip := exp(-Vector2(point.x / 0.020, (point.y + 0.027) / 0.014).length_squared())
	var hollow := exp(-Vector2((cheek_x - 0.051) / 0.030, (point.y + 0.048) / 0.023).length_squared()) * front
	var mouth := exp(-Vector2(point.x / 0.029, (point.y + 0.067) / 0.009).length_squared()) * front
	var mottling := 0.85 + 0.09 * sin(point.x * 201.0 + sin(point.y * 151.0)) * cos(point.y * 131.0)
	var tint := Color(0.86, 0.92, 0.94) * mottling
	tint = tint.darkened(orbit * 0.89 + mouth * 0.48 + hollow * 0.18)
	surface.set_color(tint)
	point.z += orbit * 0.020 + hollow * 0.009 + mouth * 0.004 - front * (bridge * 0.024 + tip * 0.014)
	surface.add_vertex(point)


func _process(delta: float) -> void:
	phase += delta
	figure.position.y = -1.08 + sin(phase * 1.6) * 0.034
	figure.rotation.z = sin(phase * 0.84) * 0.024
	figure.rotation.y = sin(phase * 0.65) * 0.082


func _add_mist() -> void:
	var mist := CPUParticles3D.new()
	mist.name = "ColdDrift"
	mist.position = Vector3(-0.06, -0.82, 0.05)
	mist.local_coords = true
	mist.amount = 32
	mist.lifetime = 3.4
	mist.preprocess = 3.4
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(0.39, 0.15, 0.28)
	mist.direction = Vector3(0.76, 0.37, 0.16)
	mist.spread = 33.0
	mist.gravity = Vector3(0.04, 0.035, 0.0)
	mist.initial_velocity_min = 0.08
	mist.initial_velocity_max = 0.32
	mist.scale_amount_min = 0.58
	mist.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.22, 0.60, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	mist.color_ramp = fade
	var material := ShaderMaterial.new()
	material.shader = Wisp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.76, 0.34)
	quad.material = material
	mist.mesh = quad
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	ghost_mist = mist
