## Peças do cenário do Hospital São Lázaro: materiais, arquitetura com relevo,
## móveis e objetos. Modelos e texturas CC0 do Poly Haven (ver CREDITS.md).
extends "res://scripts/cases/wendigo_map.gd"

const Hero := preload("res://scripts/hero_model.gd")
const Vegetation := preload("res://scripts/farm_vegetation.gd")

## Repetições por metro, rugosidade e metal de cada textura do hospital.
const LOOKS := {
	"hosp_wall": [0.42, 0.95, 0.0], "hosp_tile": [0.62, 0.55, 0.0], "hosp_floor": [0.5, 0.6, 0.0],
	"hosp_concrete": [0.34, 0.75, 0.0], "hosp_ceiling": [0.5, 1.0, 0.0], "hosp_rust": [0.9, 0.85, 0.45],
	"hosp_plank": [0.8, 0.9, 0.0], "hosp_fabric": [2.2, 1.0, 0.0],
}
const TRIM_TILE := Color("#7d9088")
const ENAMEL := Color("#c9c7b8")

var _props_cache: Dictionary[String, Node3D] = {}
var _finishes: Dictionary[String, StandardMaterial3D] = {}


func _material(color: Color, texture := "") -> StandardMaterial3D:
	if not LOOKS.has(texture):
		return super(color, texture)
	var key := texture + color.to_html()
	if not _materials.has(key):
		var look: Array = LOOKS[texture]
		var path := "res://assets/textures/" + texture
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.albedo_texture = _texture(path + "_albedo.jpg")
		material.normal_texture = _texture(path + "_normal.jpg")
		material.normal_enabled = material.normal_texture != null
		material.normal_scale = 0.25 if texture == "hosp_ceiling" else 1.0
		material.roughness = look[1]
		material.roughness_texture = _texture(path + "_roughness.jpg")
		material.metallic = look[2]
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * float(look[0])
		_materials[key] = material
	return _materials[key]


func _finish(name: String, color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	if not _finishes.has(name):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		_finishes[name] = material
	return _finishes[name]


func _surface(mesh: Mesh, material: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	(parent if parent != null else self).add_child(node)
	return node


## Um modelo CC0 no chão, virado `yaw` (a frente dele é +Z). `solid` dá colisão.
func _prop(asset: String, at: Vector3, yaw := 0.0, solid := false, scale_by := 1.0) -> Node3D:
	if not _props_cache.has(asset):
		_props_cache[asset] = Hero.load_model("hospital/" + asset)
	var holder := Node3D.new()
	holder.name = asset
	add_child(holder)
	holder.position = at
	holder.rotation.y = yaw
	var source := _props_cache[asset]
	if source == null:
		return holder
	var model := source.duplicate() as Node3D
	model.scale *= scale_by
	holder.add_child(model)
	if solid:
		var bounds := Hero.mesh_bounds(model)
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		var body := _shape_collision(holder, bounds.get_center(), shape)
		body.name = "Solid"
	return holder


func _exit_tree() -> void:
	# Os moldes carregados não estão na árvore.
	for source: Node3D in _props_cache.values():
		if source != null:
			source.free()
	_props_cache.clear()


# --- arquitetura ---

## Parede reta: reboco gasto em cima, azulejo até 1,35 m, rodapé, friso
## arredondado, sanca e pilares nos trechos longos.
func _lined_wall(from: Vector2, to: Vector2, y: float, height: float, upper: Color) -> void:
	var span := to - from
	var along_x := absf(span.x) >= absf(span.y)
	var length := span.length()
	var center := (from + to) / 2.0
	var at := Vector3(center.x, y, center.y)
	var size := func(run: float, high: float, thick: float) -> Vector3:
		return Vector3(run, high, thick) if along_x else Vector3(thick, high, run)
	_box(at + Vector3.UP * (height / 2.0), size.call(length + 0.3, height, 0.3), upper, true, "hosp_wall")
	var tiles := minf(1.35, height)
	_box(at + Vector3.UP * (tiles / 2.0), size.call(length + 0.33, tiles, 0.34), TRIM_TILE, false, "hosp_tile")
	_box(at + Vector3.UP * 0.09, size.call(length + 0.36, 0.18, 0.39), Color("#5b645f"), false, "hosp_concrete")
	_box(at + Vector3.UP * tiles, size.call(length + 0.36, 0.05, 0.37), Color("#9aa49b"), false, "hosp_concrete")
	var side := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var run := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	for face: float in [-1.0, 1.0]:
		var bead := _cylinder(at + Vector3.UP * (tiles + 0.02) + side * face * 0.18, 0.028, 0.028, length + 0.3,
			Color("#a4ada4"), 10, "hosp_concrete")
		bead.quaternion = Quaternion(Vector3.UP, run)
		_damp(at + side * face * 0.176, along_x, face, length, tiles)
	if height > 3.0:
		_box(at + Vector3.UP * (height - 0.12), size.call(length + 0.3, 0.12, 0.42), upper.darkened(0.15), false, "hosp_wall")
		_box(at + Vector3.UP * (height - 0.21), size.call(length + 0.3, 0.06, 0.36), upper.darkened(0.25), false, "hosp_wall")
	var bays := int(length / 4.2)
	for i in range(1, bays + 1):
		var spot := at + run * (length * (float(i) / (bays + 1) - 0.5))
		_box(spot + Vector3.UP * (height / 2.0), size.call(0.34, height, 0.44), upper.darkened(0.08), false, "hosp_wall")
		_box(spot + Vector3.UP * 0.16, size.call(0.46, 0.32, 0.5), Color("#69736d"), false, "hosp_concrete")
		_box(spot + Vector3.UP * (height - 0.18), size.call(0.46, 0.16, 0.5), upper.darkened(0.2), false, "hosp_wall")


## Mancha de umidade subindo pela parede: transparência recortada por ruído.
func _damp(at: Vector3, along_x: bool, face: float, length: float, reach: float) -> void:
	if not _finishes.has("damp"):
		var noise := FastNoiseLite.new()
		noise.seed = 41
		noise.frequency = 0.018
		noise.fractal_octaves = 5
		var image := Image.create(512, 128, false, Image.FORMAT_RGBA8)
		for py in range(128):
			for px in range(512):
				var rise := py / 127.0
				var alpha := clampf((rise + noise.get_noise_2d(px, py) * 1.3 - 0.45) * 1.8, 0.0, 0.8)
				image.set_pixel(px, py, Color(0.035, 0.045, 0.025, alpha))
		image.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.35
		_finishes["damp"] = material
	var quad := QuadMesh.new()
	quad.size = Vector2(length, reach)
	var node := _surface(quad, _finishes["damp"], at + Vector3.UP * (reach / 2.0))
	node.rotation.y = (0.0 if face > 0.0 else PI) if along_x else face * PI / 2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Batente de um vão: ombreiras e verga em dois degraus.
func _door_frame(at: Vector3, width: float, height: float, along_x: bool) -> void:
	var run := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
	for step: Array in [[0.16, 0.46, Color("#4d5a52")], [0.07, 0.54, Color("#66746b")]]:
		var wide: float = step[0]
		var thick: float = step[1]
		var post := Vector3(wide, height, thick) if along_x else Vector3(thick, height, wide)
		for side: float in [-1.0, 1.0]:
			_box(at + run * side * (width / 2.0 + wide / 2.0 - 0.02) + Vector3.UP * (height / 2.0), post, step[2], false, "hosp_rust")
		var head := Vector3(width + wide * 2.0, wide, thick) if along_x else Vector3(thick, wide, width + wide * 2.0)
		_box(at + Vector3.UP * (height + wide / 2.0), head, step[2], false, "hosp_rust")


## Janela alta com moldura, peitoril, travessas e vidro escuro com o luar.
## `normal` aponta para dentro da sala.
func _tall_window(at: Vector3, normal: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.rotation.y = atan2(normal.x, normal.z)
	var glass := _finish("glass", Color("#1d2c3d"), 0.04, 0.6)
	glass.emission_enabled = true
	glass.emission = Color("#24384f")
	glass.emission_energy_multiplier = 0.55
	var pane := QuadMesh.new()
	pane.size = Vector2(1.3, 1.5)
	_surface(pane, glass, Vector3(0, 0, 0.02), root)
	var wood := _material(Color("#8f9a8c"), "hosp_plank")
	var bars: Array = [[Vector3(0, 0.79, 0.05), Vector3(1.5, 0.11, 0.1)], [Vector3(0, -0.79, 0.09), Vector3(1.62, 0.09, 0.2)],
		[Vector3(-0.7, 0, 0.05), Vector3(0.11, 1.6, 0.1)], [Vector3(0.7, 0, 0.05), Vector3(0.11, 1.6, 0.1)],
		[Vector3(0, 0, 0.045), Vector3(0.06, 1.5, 0.05)], [Vector3(0, 0.25, 0.045), Vector3(1.3, 0.05, 0.05)],
		[Vector3(0, -0.28, 0.045), Vector3(1.3, 0.05, 0.05)]]
	for bar: Array in bars:
		var box := BoxMesh.new()
		box.size = bar[1]
		_surface(box, wood, bar[0], root)


## Tubulação com luvas nas emendas e registro, presa à parede ou ao teto.
func _pipe(from: Vector3, to: Vector3, radius: float, valve := false) -> void:
	var run := from.direction_to(to)
	var length := from.distance_to(to)
	var spin := Quaternion(Vector3.UP, run)
	var pipe := _cylinder((from + to) / 2.0, radius, radius, length, Color("#8f8478"), 14, "hosp_rust")
	pipe.quaternion = spin
	var joints := maxi(2, int(length / 2.2) + 1)
	for i in range(joints):
		var at := from.lerp(to, float(i) / (joints - 1))
		var collar := _cylinder(at, radius * 1.4, radius * 1.4, radius * 1.1, Color("#6f665c"), 14, "hosp_rust")
		collar.quaternion = spin
	if not valve:
		return
	var hub := from.lerp(to, 0.4)
	var out := run.cross(Vector3.UP if absf(run.y) < 0.9 else Vector3.RIGHT).normalized()
	_cylinder(hub + Vector3.DOWN * (radius + 0.05), 0.02, 0.02, 0.14, Color("#55504a"), 8, "hosp_rust")
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.075
	wheel.outer_radius = 0.1
	var ring := _surface(wheel, _finish("valve", Color("#7a2018"), 0.55, 0.5), hub + Vector3.DOWN * (radius + 0.13))
	for angle: float in [0.0, PI / 2.0]:
		var spoke := BoxMesh.new()
		spoke.size = Vector3(0.18, 0.012, 0.018)
		_surface(spoke, _finishes["valve"], Vector3.ZERO, ring).rotation.y = angle
	ring.rotation.z = out.y * 0.2


# --- móveis ---

## Caixa de cantos arredondados e superfície irregular (colchão, travesseiro).
func _soft_box(size: Vector3, sag: float, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 2.6
	var half := size / 2.0
	var round_by := minf(half.y, 0.09)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := 18
	for axis in range(3):
		for side: float in [-1.0, 1.0]:
			var grid: Array[Vector3] = []
			for j in range(cuts + 1):
				for i in range(cuts + 1):
					var p := Vector3.ZERO
					p[axis] = side * half[axis]
					p[(axis + 1) % 3] = lerpf(-1.0, 1.0, float(i) / cuts) * half[(axis + 1) % 3]
					p[(axis + 2) % 3] = lerpf(-1.0, 1.0, float(j) / cuts) * half[(axis + 2) % 3]
					var core := p.clamp(-half + Vector3.ONE * round_by, half - Vector3.ONE * round_by)
					p = core + (p - core).normalized() * round_by
					var middle := (1.0 - pow(p.x / half.x, 2.0)) * (1.0 - pow(p.z / half.z, 2.0))
					p.y -= sag * maxf(0.0, middle) * (1.0 if p.y > 0.0 else 0.3)
					p.y += noise.get_noise_3dv(p) * 0.018
					grid.append(p)
			for j in range(cuts):
				for i in range(cuts):
					var a := j * (cuts + 1) + i
					var quad: Array[int] = [a, a + 1, a + cuts + 2, a, a + cuts + 2, a + cuts + 1]
					if side < 0.0:
						quad.reverse()
					for index in quad:
						surface.add_vertex(grid[index])
	surface.index()
	surface.generate_normals()
	return surface.commit()


## Cama de ferro enferrujada; algumas ainda têm colchão manchado.
func _iron_bed(at: Vector3, yaw: float, dressed: bool, seed_value: int) -> void:
	var bed := _prop("old_bed_frame", at, yaw)
	if dressed:
		var linen := _material(Color("#b3ab93"), "hosp_fabric")
		_surface(_soft_box(Vector3(0.78, 0.17, 1.82), 0.05, seed_value), linen, Vector3(0, 0.55, 0), bed)
		var pillow := _surface(_soft_box(Vector3(0.52, 0.13, 0.34), 0.02, seed_value + 1),
			_material(Color("#cdc7b4"), "hosp_fabric"), Vector3(0.02, 0.67, -0.68), bed)
		pillow.rotation.y = 0.18 * sin(seed_value * 2.0)
		var sheet := _surface(_soft_box(Vector3(0.84, 0.05, 0.9), 0.03, seed_value + 2),
			_material(Color("#8d9a8f"), "hosp_fabric"), Vector3(0.03, 0.65, 0.36), bed)
		sheet.rotation.y = 0.07 * cos(seed_value * 3.0)


## Armário de aço com porta rebaixada, venezianas, puxador e pés.
func _steel_locker(at: Vector3, open: bool) -> void:
	var paint := _material(Color("#5d7a78"), "hosp_rust")
	var dark := _finish("shade", Color("#141816"), 0.8)
	var root := Node3D.new()
	add_child(root)
	root.position = at
	# A porta olha para o corredor.
	root.rotation.y = PI
	var panel := func(parent: Node3D, place: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
		var box := BoxMesh.new()
		box.size = size
		return _surface(box, material, place, parent)
	panel.call(root, Vector3(0, 1.0, -0.26), Vector3(0.88, 1.82, 0.03), paint)
	for x: float in [-0.43, 0.43]:
		panel.call(root, Vector3(x, 1.0, 0), Vector3(0.04, 1.82, 0.55), paint)
	for y: float in [0.11, 1.45, 1.92]:
		panel.call(root, Vector3(0, y, 0), Vector3(0.88, 0.04, 0.55), paint)
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.22, 0.22]:
			panel.call(root, Vector3(x, 0.045, z), Vector3(0.07, 0.09, 0.07), dark)
	var hinge := Node3D.new()
	hinge.position = Vector3(0.43, 0, 0.29)
	hinge.rotation.y = 1.15 if open else 0.0
	root.add_child(hinge)
	panel.call(hinge, Vector3(-0.43, 1.0, 0), Vector3(0.85, 1.8, 0.025), paint)
	panel.call(hinge, Vector3(-0.43, 1.0, 0.018), Vector3(0.7, 1.62, 0.012), paint)
	for i in range(5):
		panel.call(hinge, Vector3(-0.43, 1.68 - i * 0.055, 0.027), Vector3(0.4, 0.016, 0.006), dark)
		panel.call(hinge, Vector3(-0.43, 0.52 - i * 0.055, 0.027), Vector3(0.4, 0.016, 0.006), dark)
	panel.call(hinge, Vector3(-0.76, 1.02, 0.05), Vector3(0.035, 0.16, 0.045), _finish("steel", Color("#8d9296"), 0.35, 0.9))
	_wall_collision(at + Vector3.UP * 0.95, Vector3(0.9, 1.9, 0.55))


## Banheira esmaltada de pés de garra, moldada em anéis.
func _bathtub(at: Vector3) -> void:
	var enamel := _finish("enamel", ENAMEL, 0.18)
	var stain := _finish("tubdirt", Color("#4c4434"), 0.6)
	# [altura, meio comprimento, meia largura], de fora para dentro.
	var rings: Array = [[0.14, 0.62, 0.24], [0.2, 0.78, 0.33], [0.42, 0.9, 0.4], [0.68, 0.96, 0.44],
		[0.74, 1.01, 0.48], [0.78, 0.99, 0.47], [0.76, 0.91, 0.39], [0.55, 0.84, 0.35], [0.34, 0.74, 0.29], [0.3, 0.5, 0.18]]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 40
	var point := func(ring: Array, step: int) -> Vector3:
		var angle := TAU * step / around
		# Superelipse: retângulo de cantos bem redondos.
		var c := cos(angle)
		var s := sin(angle)
		return Vector3(signf(c) * pow(absf(c), 0.6) * ring[1], ring[0], signf(s) * pow(absf(s), 0.6) * ring[2])
	for r in range(rings.size() - 1):
		for i in range(around):
			for vertex: Vector3 in [point.call(rings[r], i), point.call(rings[r + 1], i), point.call(rings[r + 1], i + 1),
					point.call(rings[r], i), point.call(rings[r + 1], i + 1), point.call(rings[r], i + 1)]:
				surface.add_vertex(vertex)
	surface.index()
	surface.generate_normals()
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface(surface.commit(), enamel, at)
	var bottom := PlaneMesh.new()
	bottom.size = Vector2(1.0, 0.36)
	_surface(bottom, stain, at + Vector3.UP * 0.301)
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.25, 0.25]:
			var leg := _cylinder(at + Vector3(x, 0.09, z), 0.055, 0.03, 0.18, Color("#7a6a4a"), 10, "hosp_rust")
			leg.rotation = Vector3(-signf(z) * 0.3, 0, signf(x) * 0.3)
			_cylinder(at + Vector3(x * 1.05, 0.025, z * 1.1), 0.045, 0.045, 0.05, Color("#7a6a4a"), 10, "hosp_rust")
	_pipe(at + Vector3(0.9, 0.0, 0.0), at + Vector3(0.9, 1.05, 0.0), 0.025)
	_pipe(at + Vector3(0.9, 1.05, 0.0), at + Vector3(0.68, 1.05, 0.0), 0.022)
	_wall_collision(at + Vector3.UP * 0.4, Vector3(2.0, 0.8, 1.0))


## Folha com o desenho de criança: cabeça sem pele, corpo de palito e banheira.
func _drawing(at: Vector3, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image := Image.create(160, 210, false, Image.FORMAT_RGB8)
	image.fill(Color("#d6cdb2"))
	var stroke := func(from: Vector2, to: Vector2, ink: Color) -> void:
		for i in range(64):
			var p := from.lerp(to, i / 63.0) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			image.fill_rect(Rect2i(Vector2i(p) - Vector2i(2, 2), Vector2i(4, 4)), ink)
	var red := Color("#7e2118")
	var black := Color("#2c2a28")
	var head := Vector2(80 + rng.randf_range(-10, 10), 58)
	# Cabeça riscada com força, sem pele: contorno torto e rabiscos por dentro.
	for i in range(14):
		var next := head + Vector2.from_angle(TAU * (i + 1) / 14.0) * rng.randf_range(24.0, 34.0)
		stroke.call(head + Vector2.from_angle(TAU * i / 14.0) * rng.randf_range(24.0, 34.0), next, red)
	for i in range(9):
		var from := head + Vector2(rng.randf_range(-24, 24), rng.randf_range(-24, 12))
		stroke.call(from, from + Vector2(rng.randf_range(-16, 16), rng.randf_range(4, 20)), red)
	for i in range(6):
		stroke.call(head + Vector2(-15 + i * 6, 16), head + Vector2(-12 + i * 6, 24), black)
		stroke.call(head + Vector2(-12 + i * 6, 24), head + Vector2(-9 + i * 6, 16), black)
	for side: float in [-1.0, 1.0]:
		image.fill_rect(Rect2i(Vector2i(head + Vector2(side * 11.0 - 6.0, -9.0)), Vector2i(12, 12)), black)
		stroke.call(head + Vector2(0, 45), head + Vector2(side * 45.0, 70.0), black)
		stroke.call(head + Vector2(0, 80), head + Vector2(side * 24.0, 105.0), black)
	stroke.call(head + Vector2(0, 30), head + Vector2(0, 80), black)
	var blue := Color("#2f4a66")
	stroke.call(Vector2(20, 165), Vector2(140, 165), blue)
	stroke.call(Vector2(20, 165), Vector2(36, 196), blue)
	stroke.call(Vector2(36, 196), Vector2(124, 196), blue)
	stroke.call(Vector2(124, 196), Vector2(140, 165), blue)
	var material := StandardMaterial3D.new()
	image.generate_mipmaps()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = Color("#a89e88")
	material.roughness = 0.95
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, 0.6)
	_surface(quad, material, at).rotation.z = rng.randf_range(-0.08, 0.08)


## Suporte de soro: tripé com rodízios, haste, ganchos e a bolsa vazia.
func _drip_stand(at: Vector3, tilt: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.rotation.z = tilt
	var steel := _finish("steel", Color("#8d9296"), 0.35, 0.9)
	var rod := func(from: Vector3, to: Vector3, radius: float) -> void:
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = from.distance_to(to)
		mesh.radial_segments = 8
		_surface(mesh, steel, (from + to) / 2.0, root).quaternion = Quaternion(Vector3.UP, from.direction_to(to))
	rod.call(Vector3(0, 0.08, 0), Vector3(0, 1.85, 0), 0.014)
	for i in range(5):
		var out := Vector3(0.24, 0, 0).rotated(Vector3.UP, TAU * i / 5.0)
		rod.call(Vector3(0, 0.12, 0), out + Vector3(0, 0.05, 0), 0.011)
		var wheel := SphereMesh.new()
		wheel.radius = 0.028
		wheel.height = 0.056
		_surface(wheel, _finish("shade", Color("#141816"), 0.8), out + Vector3(0, 0.03, 0), root)
	for side: float in [-1.0, 1.0]:
		rod.call(Vector3(0, 1.82, 0), Vector3(side * 0.13, 1.86, 0), 0.008)
		rod.call(Vector3(side * 0.13, 1.86, 0), Vector3(side * 0.13, 1.81, 0), 0.007)
	var bag := _finish("drip", Color(0.75, 0.68, 0.45, 0.6), 0.1)
	bag.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface(_soft_box(Vector3(0.13, 0.22, 0.05), 0.0, 3), bag, Vector3(0.13, 1.68, 0), root)


## Biombo de três folhas com pano manchado e armação de ferro.
func _folding_screen(at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.rotation.y = yaw
	var steel := _finish("steel", Color("#8d9296"), 0.35, 0.9)
	var cloth := _material(Color("#8f998a"), "hosp_fabric")
	for i in range(3):
		var leaf := Node3D.new()
		leaf.position = Vector3((i - 1) * 0.6, 0, 0.09 if i == 1 else 0.0)
		leaf.rotation.y = (0.32 if i == 0 else (-0.32 if i == 2 else 0.0))
		root.add_child(leaf)
		_surface(_soft_box(Vector3(0.56, 1.25, 0.025), 0.0, 20 + i), cloth, Vector3(0, 0.98, 0), leaf)
		for bar: Array in [[Vector3(-0.29, 0.85, 0), Vector3(0.028, 1.7, 0.028)], [Vector3(0.29, 0.85, 0), Vector3(0.028, 1.7, 0.028)],
				[Vector3(0, 1.64, 0), Vector3(0.6, 0.028, 0.028)], [Vector3(0, 0.32, 0), Vector3(0.6, 0.028, 0.028)]]:
			var mesh := BoxMesh.new()
			mesh.size = bar[1]
			_surface(mesh, steel, bar[0], leaf)
	_wall_collision(at + Vector3.UP * 0.8, Vector3(1.7, 1.6, 0.3) if absf(sin(yaw)) < 0.5 else Vector3(0.3, 1.6, 1.7))


## Balcão de atendimento: tampo com beirada, almofadas na frente e rodapé.
func _counter(at: Vector3, length: float) -> void:
	var wood := _material(Color("#8a7358"), "hosp_plank")
	var dark := _material(Color("#584735"), "hosp_plank")
	_box(at + Vector3.UP * 0.53, Vector3(length, 1.02, 0.6), Color("#8a7358"), true, "hosp_plank").material_override = wood
	_box(at + Vector3.UP * 1.08, Vector3(length + 0.16, 0.07, 0.76), Color("#584735"), false, "hosp_plank").material_override = dark
	_box(at + Vector3.UP * 0.06, Vector3(length + 0.06, 0.12, 0.66), Color("#584735"), false, "hosp_plank").material_override = dark
	var panels := int(length / 0.7)
	for i in range(panels):
		var x := (i - (panels - 1) / 2.0) * (length / panels)
		_box(at + Vector3(x, 0.56, 0.31), Vector3(length / panels - 0.16, 0.66, 0.025), Color("#584735"), false, "hosp_plank")
		_box(at + Vector3(x, 0.56, 0.325), Vector3(length / panels - 0.28, 0.5, 0.02), Color("#8a7358"), false, "hosp_plank")


## Papéis e trapos boiando na água.
func _debris(rect: Rect2, y: float, count: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var paper := _finish("paper", Color("#8f8b7b"), 0.4)
	var rag := _finish("rag", Color("#3d3a30"), 0.3)
	for i in range(count):
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(rng.randf_range(0.12, 0.24), rng.randf_range(0.16, 0.3))
		var node := _surface(sheet, paper if i % 3 else rag,
			Vector3(rng.randf_range(rect.position.x, rect.end.x), y + rng.randf_range(0.004, 0.012), rng.randf_range(rect.position.y, rect.end.y)))
		node.rotation.y = rng.randf() * TAU
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
