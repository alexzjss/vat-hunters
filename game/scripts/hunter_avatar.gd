extends Node3D

const Art := preload("res://scripts/art_mesh.gd")

var variant: int = 0


func _ready() -> void:
	var parka := variant == 1
	var jacket := Art.cloth("#303e50" if parka else "#93835c", "#242a32")
	var hem := Art.cloth("#3e4855" if parka else "#645b43", "#282b31")
	var inner := Art.cloth("#acafb0" if parka else "#783d35", "#51585f" if parka else "#252d36", 0.0 if parka else 1.0)
	var pants := Art.cloth("#3b4545" if parka else "#373b3b", "#252c35" if parka else "#302a25",
		0.0, 0.0, 0.0 if parka else 0.53)
	var boot := Art.paint("#252928" if parka else "#4d3c2e", 0.68)
	var sole := Art.paint("#242628")
	var leather := Art.paint("#47392d" if parka else "#3a352b", 0.75)
	var steel := Art.paint("#b2a98d", 0.49, 0.55)
	var skin := Art.paint("#947b6b" if parka else "#bd947c")
	var shade := Art.paint("#756153" if parka else "#815f52")
	var hair := Art.cloth("#444853" if parka else "#3c2b23", "#282528")
	var lower := 0.61 if parka else 0.88
	var chest := 0.010 if parka else 0.0
	Art.loft(self, Vector3.ZERO, [
		Vector4(lower, 0.249 if parka else 0.164, 0.185 if parka else 0.118, 0.007 if parka else 0.018),
		Vector4(0.93, 0.246 if parka else 0.169, 0.179 if parka else 0.117, 0.015),
		Vector4(1.04, 0.174 if parka else 0.160, 0.126 if parka else 0.113, 0.009),
		Vector4(1.32, 0.206, 0.131 + chest, 0.003), Vector4(1.46, 0.208, 0.103 + chest, 0.007),
		Vector4(1.53, 0.069, 0.065, 0.009)
	], jacket, 20, 0.006)
	Art.loft(self, Vector3(0, 0, -0.082), [
		Vector4(0.90, 0.048, 0.035, 0.003), Vector4(1.02, 0.068, 0.047, 0),
		Vector4(1.30, 0.093, 0.068, 0), Vector4(1.47, 0.078, 0.060, 0.009)
	], inner)
	Art.rod(self, Vector3(0, 1.45, 0), Vector3(0, 1.63, 0.005), 0.058, 0.049, skin)
	Art.face(self, Vector3(0.006, 1.672, -0.004), skin, shade, Art.paint("#49352d"), Art.paint("#6a7778"))
	Art.loft(self, Vector3(0.006, 1.672, 0.004), [
		Vector4(0.036 if parka else 0.046, 0.081, 0.081, 0.004),
		Vector4(0.073, 0.086, 0.083, 0.002), Vector4(0.115, 0.072, 0.068, 0.004),
		Vector4(0.143 if parka else 0.124, 0.028, 0.036, 0.022),
		Vector4(0.151 if parka else 0.129, 0.001, 0.001, 0.026)
	], hair, 20)
	Art.oval(self, Vector3(0.006, 1.683, 0.067), Vector3(0.144, 0.150 if parka else 0.134, 0.055), hair)
	if parka:
		Art.loft(self, Vector3(0.006, 1.672, 0.006), [
			Vector4(0.035, 0.084, 0.084, 0), Vector4(0.065, 0.091, 0.088, 0),
			Vector4(0.080, 0.086, 0.084, 0)
		], hem)
		Art.loft(self, Vector3.ZERO, [
			Vector4(1.445, 0.101, 0.085, -0.013), Vector4(1.489, 0.095, 0.088, -0.012),
			Vector4(1.551, 0.073, 0.072, 0.001)
		], inner, 18)
		var scarf := Art.box(self, Vector3(0.051, 1.327, -0.150), Vector3(0.067, 0.292, 0.020), inner)
		scarf.rotation.z = 0.19
	else:
		var fringe := Art.oval(self, Vector3(-0.035, 1.749, -0.068), Vector3(0.089, 0.037, 0.040), hair)
		fringe.rotation.z = 0.30
	for side: float in [-1.0, 1.0]:
		var leg := Vector3(side * 0.104, 0, side * 0.040)
		Art.loft(self, leg, [
			Vector4(0.14, 0.063, 0.062, 0), Vector4(0.32, 0.069, 0.071, 0.015),
			Vector4(0.51, 0.078, 0.085, -0.009), Vector4(0.67, 0.087, 0.091, 0),
			Vector4(0.92, 0.107, 0.105, 0.016)
		], pants)
		Art.oval(self, leg + Vector3(0, 0.119, -0.081), Vector3(0.148, 0.137, 0.27), boot)
		Art.oval(self, leg + Vector3(0, 0.063, -0.065), Vector3(0.158, 0.057, 0.299), sole)
		Art.rod(self, leg + Vector3(0, 0.106, 0), leg + Vector3(0, 0.25, 0.015), 0.075, 0.064, boot)
		for i in range(3):
			Art.box(self, leg + Vector3(0, 0.161 + i * 0.015, -0.089 + i * 0.010), Vector3(0.048, 0.006, 0.007), leather)
		if parka:
			Art.box(self, leg + Vector3(side * 0.075, 0.52, -0.025), Vector3(0.043, 0.15, 0.116), hem)
		_sleeve(side, jacket, hem, leather, skin, steel)
		Art.seam(self, PackedVector3Array([Vector3(side * 0.069, 1.49, -0.052),
			Vector3(side * 0.126, 1.409, -0.117), Vector3(side * 0.078, 1.302, -0.143),
			Vector3(side * 0.067, lower + 0.025, -0.103)]), 0.012, hem)
		var pocket := Art.box(self, Vector3(side * 0.125, 1.09 if parka else 1.24, -0.098), Vector3(0.080, 0.090, 0.028), hem)
		pocket.rotation.y = side * -0.53
		var flap := Art.box(self, pocket.position + Vector3(0, 0.041, -0.013), Vector3(0.084, 0.021, 0.021), jacket)
		flap.rotation.y = pocket.rotation.y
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
	], jacket)
	Art.rod(arm, Vector3(0, -0.494, -0.037), Vector3(0, -0.442, -0.033), 0.045, 0.047, hem)
	Art.oval(arm, Vector3(0, -0.519, -0.047), Vector3(0.064, 0.078, 0.061), gloves)
	for i in range(4):
		Art.oval(arm, Vector3((i - 1.5) * 0.014, -0.552, -0.054), Vector3(0.013, 0.028, 0.024), skin)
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
