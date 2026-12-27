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
	var linen := Art.cloth("#898275", "#4b4b48", 0.0, 0.25)
	var wool := Art.cloth("#484e51", "#2c2d32", 0.0, 0.36)
	var boot := Art.paint("#312d2b")
	var skin := Art.paint("#a3a8a0")
	var shade := Art.paint("#505452")
	var sockets := Art.paint("#1b2022")
	var eyes := Art.paint("#67797a")
	Art.loft(figure, Vector3.ZERO, [
		Vector4(0.63, 0.244, 0.133, 0.019), Vector4(0.83, 0.211, 0.124, 0.023),
		Vector4(1.08, 0.171, 0.109, 0.009), Vector4(1.37, 0.225, 0.138, 0.004),
		Vector4(1.48, 0.226, 0.109, 0.009), Vector4(1.54, 0.075, 0.060, 0.017)
	], coat, 20, 0.053)
	Art.loft(figure, Vector3(0, 0, -0.071), [
		Vector4(0.96, 0.071, 0.045, 0), Vector4(1.16, 0.083, 0.061, 0),
		Vector4(1.40, 0.117, 0.077, 0), Vector4(1.52, 0.062, 0.035, 0.01)
	], linen, 12, 0.018)
	Art.rod(figure, Vector3(0, 1.47, 0), Vector3(0, 1.66, -0.033), 0.062, 0.044, skin)
	Art.face(figure, Vector3(0, 1.69, -0.040), skin, shade, sockets, eyes, true)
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
		Art.seam(figure, PackedVector3Array([leg + Vector3(0.04, 0.20, -0.058),
			leg + Vector3(0.02, 0.47, -0.096), leg + Vector3(0.04, 0.68, -0.065)]), 0.006, fold)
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
			Vector3(side * 0.060, 0.78, -0.112), Vector3(side * 0.085, 0.63, -0.102)]), 0.014, fold)
	for i in range(5):
		Art.oval(figure, Vector3(0.022, 1.38 - i * 0.070, -0.145), Vector3(0.018, 0.018, 0.011), boot)
	_add_mist()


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
