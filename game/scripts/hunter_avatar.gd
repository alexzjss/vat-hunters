extends Node3D

const Art := preload("res://scripts/art_mesh.gd")

var variant: int = 0


func _ready() -> void:
	var parka := variant == 1
	var jacket := Art.cloth("#394553" if parka else "#9d8c63", "#33362f", 0.0, 0.0, 0.31)
	var hem := Art.cloth("#3e4855" if parka else "#645b43", "#282b31")
	var inner := Art.cloth("#acafb0" if parka else "#783d35", "#51585f" if parka else "#252d36", 0.0 if parka else 1.0)
	var pants := Art.cloth("#3b4545" if parka else "#373b3b", "#252c35" if parka else "#302a25",
		0.0, 0.0, 0.0 if parka else 0.53)
	var boot := Art.textured_paint("#292a29" if parka else "#5b4837", "weathered", 0.92, 0.61)
	var sole := Art.paint("#242628")
	var leather := Art.textured_paint("#554537" if parka else "#473c30", "weathered", 0.93, 0.43)
	var steel := Art.paint("#b2a98d", 0.49, 0.55)
	var skin := Art.textured_paint("#a48573" if parka else "#c4987f", "skin", 0.91, 0.37)
	var hair := Art.cloth("#444853" if parka else "#3c2b23", "#282528")
	var lower := 0.61 if parka else 0.88
	var chest := 0.010 if parka else 0.0
	Art.loft(self, Vector3.ZERO, [
		Vector4(lower, 0.211 if parka else 0.164, 0.151 if parka else 0.118, 0.019),
		Vector4(0.79 if parka else 0.91, 0.222 if parka else 0.168, 0.162 if parka else 0.117, 0.019),
		Vector4(0.93, 0.204 if parka else 0.169, 0.145 if parka else 0.117, 0.015),
		Vector4(1.04, 0.174 if parka else 0.160, 0.126 if parka else 0.113, 0.009),
		Vector4(1.32, 0.206, 0.131 + chest, 0.003), Vector4(1.46, 0.208, 0.103 + chest, 0.007),
		Vector4(1.53, 0.069, 0.065, 0.009)
	], jacket, 64, 0.006, Callable(), [Vector4(0.72, 0.013, 0.039, 3.9),
		Vector4(0.93, 0.011, 0.032, 4.5), Vector4(1.01, 0.018, 0.039, 0.3),
		Vector4(1.12, 0.013, 0.044, 3.5), Vector4(1.27, 0.010, 0.038, 1.3),
		Vector4(1.39, 0.012, 0.059, 5.0)])
	Art.loft(self, Vector3(0, 0, -0.082), [
		Vector4(0.90, 0.048, 0.035, 0.003), Vector4(1.02, 0.068, 0.047, 0),
		Vector4(1.30, 0.093, 0.068, 0), Vector4(1.47, 0.078, 0.060, 0.009)
	], inner, 36, 0.0, Callable(), [Vector4(1.08, 0.008, 0.033, 1.1), Vector4(1.25, 0.011, 0.021, 2.4)])
	Art.rod(self, Vector3(0, 1.45, 0), Vector3(0, 1.63, 0.005), 0.058, 0.049, skin)
	Art.face(self, Vector3(0.006, 1.672, -0.004), skin, false, 1.04 if parka else 0.98)
	Art.loft(self, Vector3(0.006, 1.672, 0.004), [
		Vector4(0.036 if parka else 0.046, 0.081, 0.081, 0.004),
		Vector4(0.073, 0.086, 0.083, 0.002), Vector4(0.115, 0.072, 0.068, 0.004),
		Vector4(0.143 if parka else 0.124, 0.028, 0.036, 0.022),
		Vector4(0.151 if parka else 0.129, 0.001, 0.001, 0.026)
	], hair, 80, 0.0, Callable() if parka else Art.hair_vertex)
	if not parka:
		Art.loft(self, Vector3(0.006, 1.672, 0.041), [
			Vector4(-0.059, 0.064, 0.037, 0.022), Vector4(-0.012, 0.074, 0.050, 0.013),
			Vector4(0.064, 0.076, 0.057, 0.002), Vector4(0.100, 0.042, 0.030, -0.013)
		], hair, 48, 0.004, Art.hair_vertex)
	if parka:
		Art.ribbon(self, [Vector3(-0.030, 1.40, -0.135), Vector3(0.010, 1.40, -0.136),
			Vector3(-0.027, 1.21, -0.153), Vector3(0.013, 1.21, -0.154),
			Vector3(-0.026, 0.99, -0.132), Vector3(0.016, 0.99, -0.134),
			Vector3(-0.026, 0.64, -0.140), Vector3(0.016, 0.64, -0.140)], hem)
		Art.loft(self, Vector3(0.006, 1.672, 0.006), [
			Vector4(0.035, 0.084, 0.084, 0), Vector4(0.065, 0.091, 0.088, 0),
			Vector4(0.080, 0.086, 0.084, 0)
		], hem, 64, 0.0, Callable(), [Vector4(0.053, 0.003, 0.008, 3.2)])
		Art.loft(self, Vector3.ZERO, [
			Vector4(1.445, 0.101, 0.085, -0.013), Vector4(1.489, 0.095, 0.088, -0.012),
			Vector4(1.551, 0.073, 0.072, 0.001)
		], inner, 64, 0.006, Callable(), [Vector4(1.468, 0.011, 0.014, 1.7), Vector4(1.511, 0.010, 0.014, 2.1)])
		Art.ribbon(self, [Vector3(0.005, 1.486, -0.111), Vector3(0.080, 1.479, -0.101),
			Vector3(0.019, 1.407, -0.137), Vector3(0.088, 1.415, -0.124),
			Vector3(0.035, 1.305, -0.160), Vector3(0.095, 1.318, -0.139),
			Vector3(0.035, 1.210, -0.156), Vector3(0.111, 1.226, -0.143)], inner)
	else:
		var fringe := Art.oval(self, Vector3(-0.035, 1.749, -0.068), Vector3(0.089, 0.037, 0.040), hair)
		fringe.rotation.z = 0.30
	for side: float in [-1.0, 1.0]:
		Art.rod(self, Vector3(side * 0.047, 1.511, -0.033), Vector3(side * 0.020, 1.599, -0.047), 0.0066, 0.004, skin, 12)
		var leg := Vector3(side * 0.104, 0, side * 0.040)
		Art.loft(self, leg, [
			Vector4(0.14, 0.063, 0.062, 0), Vector4(0.32, 0.069, 0.071, 0.015),
			Vector4(0.51, 0.078, 0.085, -0.009), Vector4(0.67, 0.087, 0.091, 0),
			Vector4(0.92, 0.107, 0.105, 0.016)
		], pants, 52, 0.008, Callable(), [Vector4(0.22, 0.009, 0.025, 1.3),
			Vector4(0.32, 0.006, 0.021, 4.9), Vector4(0.46, 0.009, 0.026, 1.5),
			Vector4(0.52, 0.010, 0.034, 4.6), Vector4(0.60, 0.010, 0.027, 3.7),
			Vector4(0.72, 0.009, 0.054, 0.4)])
		Art.boot(self, leg, boot, sole, Art.paint("#726455" if not parka else "#565653"), parka)
		if parka:
			Art.box(self, leg + Vector3(side * 0.075, 0.52, -0.025), Vector3(0.043, 0.15, 0.116), hem)
		_sleeve(side, jacket, hem, leather, skin, steel)
		Art.ribbon(self, [Vector3(side * 0.047, 1.535, -0.050), Vector3(side * 0.095, 1.49, -0.059),
			Vector3(side * 0.056, 1.45, -0.115), Vector3(side * 0.139, 1.409, -0.108),
			Vector3(side * 0.050, 1.347, -0.151), Vector3(side * 0.092, 1.341, -0.140),
			Vector3(side * 0.058, 1.20, -0.142), Vector3(side * 0.068, 1.20, -0.143)], hem)
		var pocket := Art.box(self, Vector3(side * 0.125, 1.09 if parka else 1.24, -0.098), Vector3(0.080, 0.090, 0.028), hem)
		pocket.rotation.y = side * -0.53
		var flap := Art.box(self, pocket.position + Vector3(0, 0.041, -0.013), Vector3(0.084, 0.021, 0.021), jacket)
		flap.rotation.y = pocket.rotation.y
		for edge: float in [-1.0, 1.0]:
			for stitch in range(5):
				var at := Vector3(edge * 0.034, -0.033 + stitch * 0.016, -0.015)
				Art.rod(pocket, at, at + Vector3(0, 0.007, 0), 0.0014, 0.0014, jacket, 6)
	_gear(parka, leather, steel, hem)


func _sleeve(side: float, jacket: Material, hem: Material, gloves: Material, skin: Material, steel: Material) -> void:
	var arm := Node3D.new()
	arm.position = Vector3(side * 0.193, 1.415, 0.001)
	arm.rotation = Vector3(-0.06 if side > 0 else 0.30, 0, 0.20 * side)
	add_child(arm)
	Art.loft(arm, Vector3.ZERO, [
		Vector4(-0.477, 0.044, 0.051, -0.033), Vector4(-0.37, 0.052, 0.061, -0.018),
		Vector4(-0.196, 0.066, 0.065, 0.012), Vector4(-0.055, 0.083, 0.080, 0.001),
		Vector4(0.045, 0.058, 0.061, 0.003), Vector4(0.066, 0.006, 0.006, 0.003)
	], jacket, 48, 0.0, Callable(), [Vector4(-0.440, 0.009, 0.021, 1.1),
		Vector4(-0.380, 0.006, 0.021, 4.1), Vector4(-0.290, 0.009, 0.026, 1.6),
		Vector4(-0.250, 0.010, 0.022, 4.7), Vector4(-0.182, 0.009, 0.026, 1.2),
		Vector4(-0.090, 0.010, 0.034, 3.9)])
	Art.rod(arm, Vector3(0, -0.494, -0.037), Vector3(0, -0.442, -0.033), 0.045, 0.047, hem)
	Art.hand(arm, Vector3(0, -0.519, -0.047), side, gloves, skin)
	if side < 0:
		Art.rod(arm, Vector3(-0.009, -0.529, 0.012), Vector3(-0.009, -0.529, -0.168), 0.026, 0.035, gloves)
		Art.rod(arm, Vector3(-0.009, -0.529, -0.167), Vector3(-0.009, -0.529, -0.181), 0.033, 0.033, steel)


func _gear(parka: bool, leather: Material, steel: Material, hem: Material) -> void:
	var side := -1.0 if parka else 1.0
	var strap := Art.box(self, Vector3(side * 0.010, 1.227, -0.155), Vector3(0.033, 0.535, 0.017), leather)
	strap.rotation.z = side * -0.57
	Art.box(self, Vector3(side * 0.034, 1.181, -0.167), Vector3(0.049, 0.030, 0.018), steel).rotation.z = strap.rotation.z
	var pack := Art.box(self, Vector3(side * 0.139, 0.99 if parka else 0.88, 0.106), Vector3(0.191, 0.206 if parka else 0.135, 0.115), leather)
	pack.rotation.y = side * 0.27
	Art.box(self, pack.position + Vector3(0, 0.039, 0.057), Vector3(0.163, 0.074, 0.024), hem).rotation.y = pack.rotation.y
	Art.seam(self, PackedVector3Array([Vector3(-side * 0.135, 1.482, -0.056), Vector3(-side * 0.14, 1.489, 0.048),
		Vector3(-side * 0.092, 1.392, 0.125), Vector3(side * 0.072, 1.104, 0.136),
		pack.position + Vector3(0, 0.058, 0.038)]), 0.015, leather)
	if not parka:
		Art.loft(self, Vector3.ZERO, [Vector4(0.889, 0.164, 0.117, 0.01), Vector4(0.929, 0.166, 0.121, 0.01)], leather)
		Art.box(self, Vector3(0.026, 0.906, -0.117), Vector3(0.055, 0.043, 0.020), steel)
		Art.loft(self, Vector3(-0.151, 0, -0.039), [
			Vector4(0.754, 0.026, 0.032, 0.015), Vector4(0.792, 0.042, 0.038, 0.009),
			Vector4(0.884, 0.044, 0.042, 0.004), Vector4(0.916, 0.041, 0.040, 0)
		], leather)
