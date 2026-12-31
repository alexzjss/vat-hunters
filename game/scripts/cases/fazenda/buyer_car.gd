## O sedã do comprador, parado na porteira com gelo por dentro dos vidros. A lataria é uma
## superfície curva, passada por seções ao longo do comprimento. A frente é -Z.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const SIDES := 28
## [z, embaixo, em cima, meia largura]
const BODY := [[-2.32, 0.46, 0.66, 0.60], [-2.26, 0.38, 0.78, 0.74], [-2.05, 0.33, 0.86, 0.82], [-1.5, 0.30, 0.91, 0.86], [-0.9, 0.29, 0.955, 0.88], [-0.2, 0.28, 0.97, 0.89],
	[0.7, 0.28, 0.97, 0.89], [1.35, 0.30, 0.955, 0.88], [1.9, 0.34, 0.92, 0.84], [2.18, 0.40, 0.86, 0.77], [2.28, 0.48, 0.72, 0.64]]
const GLASS := [[-0.92, 0.88, 0.95, 0.72], [-0.62, 0.88, 1.20, 0.71], [-0.32, 0.88, 1.385, 0.69], [0.3, 0.88, 1.42, 0.69], [0.85, 0.88, 1.40, 0.68], [1.2, 0.88, 1.22, 0.67], [1.55, 0.88, 0.95, 0.66]]
const ROOF := [[-0.42, 1.33, 1.37, 0.55], [-0.28, 1.355, 1.425, 0.61], [0.3, 1.38, 1.455, 0.62], [0.82, 1.36, 1.43, 0.61], [0.98, 1.33, 1.37, 0.54]]


static func build() -> Node3D:
	var root := Node3D.new()
	var dark := Art.skin("black")
	# Doze mil quilômetros de estrada de terra e três noites de geada.
	var paint := _worn([Color("#54211b"), Color("#5e2a22"), Color("#6b5344"), Color("#8d8d88")], [0.0, 0.5, 0.68, 0.95], 0.5, 0.62)
	var ice := _worn([Color(0.8, 0.86, 0.9, 0.97), Color(0.9, 0.94, 0.97, 0.94), Color(0.6, 0.7, 0.76, 0.72)], [0.0, 0.55, 1.0], 0.35, 0.55)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color("#7d7a73")
	chrome.metallic = 0.75
	chrome.roughness = 0.46
	var hub := StandardMaterial3D.new()
	hub.albedo_color = Color("#5b5650")
	hub.metallic = 0.5
	hub.roughness = 0.6
	_skin(root, BODY, 3.6, paint)
	_skin(root, GLASS, 3.2, ice)
	_skin(root, ROOF, 2.6, paint)
	for side: float in [-1.0, 1.0]:
		# Colunas, frisos, maçanetas e espelho.
		_bar(root, Vector3(side * 0.665, 0.95, -0.88), Vector3(side * 0.585, 1.39, -0.36), 0.045, paint)
		_bar(root, Vector3(side * 0.715, 0.95, 0.32), Vector3(side * 0.66, 1.24, 0.31), 0.028, paint)
		_bar(root, Vector3(side * 0.63, 0.95, 1.50), Vector3(side * 0.575, 1.39, 0.92), 0.06, paint)
		_bar(root, Vector3(side * 0.885, 0.66, -1.85), Vector3(side * 0.885, 0.66, 1.85), 0.018, chrome)
		_bar(root, Vector3(side * 0.80, 0.965, -0.85), Vector3(side * 0.80, 0.965, 1.45), 0.016, chrome)
		for z: float in [0.12, 1.0]:
			_bar(root, Vector3(side * 0.90, 0.84, z), Vector3(side * 0.90, 0.84, z + 0.14), 0.018, chrome)
		_ball(root, Vector3(side * 0.93, 1.02, -0.72), Vector3(0.09, 0.07, 0.05), chrome)
		# Faróis, lanternas e caixas de roda.
		_wheel(root, Vector3(side * 0.60, 0.68, -2.27), 0.105, 0.05, chrome, Vector3.BACK)
		_wheel(root, Vector3(side * 0.60, 0.68, -2.295), 0.088, 0.04, _lamp(), Vector3.BACK)
		_wheel(root, Vector3(side * 0.60, 0.70, 2.25), 0.07, 0.05, _red(), Vector3.BACK)
		for z: float in [-1.38, 1.38]:
			_wheel(root, Vector3(side * 0.775, 0.37, z), 0.375, 0.20, dark, Vector3.RIGHT)
			_wheel(root, Vector3(side * 0.765, 0.31, z), 0.31, 0.19, Art.skin("tar"), Vector3.RIGHT)
			_wheel(root, Vector3(side * 0.868, 0.31, z), 0.06, 0.03, chrome, Vector3.RIGHT)
			_wheel(root, Vector3(side * 0.86, 0.31, z), 0.17, 0.02, hub, Vector3.RIGHT)
	for end: float in [-1.0, 1.0]:
		_bar(root, Vector3(-0.80, 0.48, end * 2.33), Vector3(0.80, 0.48, end * 2.33), 0.06, chrome)
	for i in range(5):
		_bar(root, Vector3(-0.42, 0.60 + i * 0.035, -2.315), Vector3(0.42, 0.60 + i * 0.035, -2.315), 0.01, chrome)
	_bar(root, Vector3(-0.18, 0.60, 2.31), Vector3(0.18, 0.60, 2.31), 0.055, Art.skin("paint_cream"))
	return root


## Pintura ou gelo manchado por ruído, preso à peça.
static func _worn(colors: Array, stops: Array, scale: float, rough: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(stops)
	ramp.colors = PackedColorArray(colors)
	var image := noise.get_seamless_image(256, 256)
	image.convert(Image.FORMAT_RGBA8)
	for y in range(256):
		for x in range(256):
			image.set_pixel(x, y, ramp.sample(image.get_pixel(x, y).r))
	image.generate_mipmaps()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = ImageTexture.create_from_image(image)
	skin.uv1_triplanar = true
	skin.uv1_scale = Vector3.ONE / (scale * 3.0)
	skin.roughness = rough
	return skin


static func _lamp() -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#c9ccc4")
	skin.roughness = 0.12
	return skin


static func _red() -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#5c1410")
	skin.roughness = 0.2
	return skin


## Superfície lisa que passa pelas seções; `power` maior deixa os cantos mais quadrados.
static func _skin(root: Node3D, stations: Array, power: float, material: Material) -> void:
	var rows := []
	for k in range(stations.size() * 4 - 3):
		var at := k / 4.0
		var i := mini(int(at), stations.size() - 2)
		var row := []
		for part in range(4):
			row.append(cubic_interpolate(stations[i][part], stations[i + 1][part], stations[maxi(i - 1, 0)][part], stations[mini(i + 2, stations.size() - 1)][part], at - i))
		rows.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var point := func(k: int, s: int) -> Vector3:
		var row: Array = rows[k]
		var a := TAU * s / SIDES
		var x := signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
		var y := signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
		return Vector3(x * row[3], lerpf(row[1], row[2], 0.5 + y * 0.5), row[0])
	for k in range(rows.size() - 1):
		for s in range(SIDES):
			for corner: Array in [[k, s], [k + 1, s], [k, s + 1], [k, s + 1], [k + 1, s], [k + 1, s + 1]]:
				tool.add_vertex(point.call(corner[0], corner[1]))
	for end: Array in [[0, false], [rows.size() - 1, true]]:
		var row: Array = rows[end[0]]
		var middle := Vector3(0, (row[1] + row[2]) * 0.5, row[0])
		for s in range(SIDES):
			var pair := [point.call(end[0], s), point.call(end[0], s + 1)]
			if end[1]:
				pair.reverse()
			tool.add_vertex(middle)
			tool.add_vertex(pair[0])
			tool.add_vertex(pair[1])
	tool.index()
	tool.generate_normals()
	_place(root, tool.commit(), material)


static func _place(root: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	root.add_child(node)
	return node


static func _bar(root: Node3D, from: Vector3, to: Vector3, thick: float, material: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = thick
	mesh.height = from.distance_to(to) + thick
	mesh.radial_segments = 10
	mesh.rings = 2
	var node := _place(root, mesh, material)
	node.position = (from + to) * 0.5
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


static func _wheel(root: Node3D, at: Vector3, radius: float, wide: float, material: Material, axis: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = wide
	mesh.radial_segments = 26
	var node := _place(root, mesh, material)
	node.position = at
	node.quaternion = Quaternion(Vector3.UP, axis)


static func _ball(root: Node3D, at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var node := _place(root, mesh, material)
	node.position = at
	node.scale = size
