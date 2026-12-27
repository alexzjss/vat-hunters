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
	var vest := Art.cloth("#4a5050", "#252b2d", 0.0, 0.13, 0.63)
	var linen := Art.cloth("#62645e", "#2e3535", 0.0, 0.09, 0.62)
	var wool := Art.cloth("#484e51", "#2c2d32", 0.0, 0.36)
	var boot := Art.textured_paint("#483c33", "weathered", 0.92, 0.42)
	var skin := Art.textured_paint("#768285", "skin", 0.94, 0.31)
	Art.loft(figure, Vector3.ZERO, [
		Vector4(0.63, 0.258, 0.196, -0.015), Vector4(0.83, 0.245, 0.190, -0.012),
		Vector4(1.03, 0.192, 0.153, -0.008), Vector4(1.37, 0.225, 0.138, 0.004),
		Vector4(1.48, 0.226, 0.109, 0.009), Vector4(1.54, 0.075, 0.060, 0.017)
	], coat, 64, 0.040, Callable(), [Vector4(0.71, 0.012, 0.032, 2.5), Vector4(0.80, 0.015, 0.074, 4.2),
		Vector4(0.94, 0.022, 0.063, 3.8), Vector4(1.06, 0.015, 0.036, 1.0), Vector4(1.28, 0.015, 0.056, 0.32)])
	Art.ribbon(figure, [Vector3(-0.052, 1.435, -0.129), Vector3(0.052, 1.435, -0.129),
		Vector3(-0.081, 1.34, -0.148), Vector3(0.081, 1.34, -0.148),
		Vector3(-0.066, 1.17, -0.164), Vector3(0.067, 1.17, -0.164),
		Vector3(-0.054, 1.00, -0.171), Vector3(0.058, 1.00, -0.171)], vest)
	Art.ribbon(figure, [Vector3(-0.042, 1.536, -0.064), Vector3(0.042, 1.536, -0.064),
		Vector3(-0.049, 1.455, -0.137), Vector3(0.049, 1.455, -0.137),
		Vector3(-0.012, 1.354, -0.153), Vector3(0.012, 1.354, -0.153)], linen)
	Art.rod(figure, Vector3(0, 1.47, 0), Vector3(0, 1.66, -0.033), 0.062, 0.044, skin)
	Art.face(figure, Vector3(0, 1.69, -0.040), skin, true, 0.96)
	Art.loft(figure, Vector3(0, 1.69, -0.026), [
		Vector4(0.031, 0.078, 0.065, 0.021), Vector4(0.075, 0.081, 0.078, 0.007),
		Vector4(0.114, 0.057, 0.060, 0.007), Vector4(0.131, 0.010, 0.012, 0.017)
	], Art.paint("#302d28", 0.95), 80, 0.011, Art.hair_vertex)
	for side: float in [-1.0, 1.0]:
		Art.rod(figure, Vector3(side * 0.048, 1.54, -0.038), Vector3(side * 0.024, 1.619, -0.072),
			0.007, 0.005, skin, 12)
		var leg := Vector3(side * 0.108, 0, side * 0.042)
		Art.loft(figure, leg, [
			Vector4(0.15, 0.064, 0.059, 0), Vector4(0.26, 0.069, 0.070, 0.017),
			Vector4(0.49, 0.076, 0.086, -0.016), Vector4(0.70, 0.093, 0.092, 0.014),
			Vector4(0.91, 0.110, 0.113, 0)
		], wool, 48, 0.019, Callable(), [Vector4(0.22, 0.009, 0.022, 1.4), Vector4(0.31, 0.008, 0.026, 3.0),
			Vector4(0.45, 0.011, 0.023, 1.3), Vector4(0.53, 0.012, 0.036, 1.8), Vector4(0.65, 0.008, 0.027, 4.2)])
		Art.boot(figure, leg, boot, Art.paint("#222228"), Art.paint("#544b40"))
		var sleeve := Node3D.new()
		sleeve.position = Vector3(side * 0.212, 1.43, 0.023)
		sleeve.rotation = Vector3(0.10 + side * 0.09, 0.0, side * 0.18)
		figure.add_child(sleeve)
		Art.loft(sleeve, Vector3.ZERO, [
			Vector4(-0.55, 0.058, 0.054, -0.057), Vector4(-0.43, 0.068, 0.067, -0.015),
			Vector4(-0.24, 0.076, 0.079, 0.008), Vector4(-0.08, 0.091, 0.093, 0),
			Vector4(0.02, 0.066, 0.074, 0), Vector4(0.06, 0.006, 0.01, 0)
		], coat, 44, 0.023, Callable(), [Vector4(-0.48, 0.007, 0.019, 1.4), Vector4(-0.35, 0.010, 0.030, 1.1),
			Vector4(-0.29, 0.013, 0.029, 4.3), Vector4(-0.18, 0.009, 0.026, 2.7), Vector4(-0.09, 0.006, 0.032, 0.6)])
		Art.hand(sleeve, Vector3(0, -0.56, -0.052), side, skin, skin)
		Art.ribbon(figure, [Vector3(side * 0.039, 1.53, -0.077), Vector3(side * 0.086, 1.48, -0.090),
			Vector3(side * 0.051, 1.455, -0.130), Vector3(side * 0.133, 1.419, -0.123),
			Vector3(side * 0.055, 1.31, -0.149), Vector3(side * 0.104, 1.34, -0.143),
			Vector3(side * 0.059, 1.08, -0.151), Vector3(side * 0.073, 1.08, -0.151)], fold)
	for i in range(5):
		Art.oval(figure, Vector3(0.022, 1.34 - i * 0.060, -0.151 - i * 0.004), Vector3(0.016, 0.016, 0.010), boot)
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
