## Monta construções: junta todas as peças do mesmo material numa malha só (poucas
## chamadas de desenho) e guarda a colisão das peças sólidas. Portas e luzes que se
## mexem ficam como nós próprios, nos grupos que a IA da B4 procura.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Kit := preload("res://scripts/scenery_kit.gd")
const World := preload("res://scripts/world/world_data.gd")

var root: Node3D
var reach := 420.0
var _tools: Dictionary = {}
var _body: StaticBody3D
var _shapes: Dictionary = {}
var _bevels: Dictionary = {}


func _init(parent: Node3D, at := Transform3D.IDENTITY) -> void:
	root = Node3D.new()
	root.transform = at
	parent.add_child(root)
	_body = StaticBody3D.new()
	_body.collision_mask = 0
	root.add_child(_body)


## Marca um piso, para o mato não nascer dentro.
func paved(size: Vector2, at: Vector3) -> void:
	World.add_floor(root.global_transform * Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.z)), size * 0.5 + Vector2(0.35, 0.35))


## Altura do chão, no espaço desta construção.
func ground(x: float, z: float) -> float:
	var p := root.to_global(Vector3(x, 0, z))
	return World.height_at(p.x, p.z) - root.global_position.y


func add(mesh: Mesh, pose: Transform3D, skin: String) -> void:
	if not _tools.has(skin):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[skin] = tool
	for i in range(mesh.get_surface_count()):
		(_tools[skin] as SurfaceTool).append_from(mesh, i, pose)


func box(size: Vector3, at: Vector3, skin: String, solid := true, turn := Vector3.ZERO) -> void:
	var pose := Transform3D(Basis.from_euler(turn), at)
	var bevel := minf(size.x, minf(size.y, size.z)) > 0.05
	if not _bevels.has(size):
		if bevel:
			_bevels[size] = Kit.bevel_box(size, 0.014)
		else:
			var plain := BoxMesh.new()
			plain.size = size
			# Sem índice nem tangente, como as chanfradas.
			var tool := SurfaceTool.new()
			tool.create_from(plain, 0)
			tool.deindex()
			var arrays := tool.commit_to_arrays()
			var clean := []
			clean.resize(Mesh.ARRAY_MAX)
			clean[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
			clean[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, clean)
			_bevels[size] = mesh
	add(_bevels[size], pose, skin)
	if solid:
		block(size, pose)


func tube(radius: float, height: float, at: Vector3, skin: String, solid := false, turn := Vector3.ZERO, top := -1.0, sides := 14) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := radius if top < 0.0 else top
	var h := height * 0.5
	for i in range(sides):
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		for corner: Array in [[da, radius, -h], [da, up, h], [db, up, h], [da, radius, -h], [db, up, h], [db, radius, -h]]:
			tool.set_normal(corner[0])
			tool.add_vertex(corner[0] * corner[1] + Vector3(0, corner[2], 0))
		for cap: Array in [[Vector3.UP, h, up, da, db], [Vector3.DOWN, -h, radius, db, da]]:
			for p: Vector3 in [Vector3.ZERO, cap[4], cap[3]]:
				tool.set_normal(cap[0])
				tool.add_vertex(p * cap[2] + Vector3(0, cap[1], 0))
	var pose := Transform3D(Basis.from_euler(turn), at)
	add(tool.commit(), pose, skin)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		_collide(shape, pose)


func block(size: Vector3, pose: Transform3D) -> void:
	if not _shapes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_shapes[size] = shape
	_collide(_shapes[size], pose)


func _collide(shape: Shape3D, pose: Transform3D) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.transform = pose
	_body.add_child(holder)


## Quatro vértices, na ordem horária vista de fora.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, skin: String) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal := (c - a).cross(b - a).normalized()
	for p: Vector3 in [a, b, c, a, c, d]:
		tool.set_normal(normal)
		tool.add_vertex(p)
	add(tool.commit(), Transform3D.IDENTITY, skin)


## Parede de `length` ao longo de X local, com vãos [{x, w, y, h, kind}]. kind:
## "open", "window", "lit", "board" ou "door".
func wall(length: float, height: float, pose: Transform3D, skin: String, holes: Array = [], thick := 0.16) -> void:
	var cuts: Array = holes.duplicate()
	cuts.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.x < q.x)
	var x := -length * 0.5
	for hole: Dictionary in cuts:
		var left: float = hole.x - hole.w * 0.5
		var right: float = hole.x + hole.w * 0.5
		if left - x > 0.02:
			_slab(Vector3(left - x, height, thick), pose, Vector3((x + left) * 0.5, height * 0.5, 0), skin)
		if hole.y > 0.02:
			_slab(Vector3(hole.w, hole.y, thick), pose, Vector3(hole.x, hole.y * 0.5, 0), skin)
		var above: float = height - hole.y - hole.h
		if above > 0.02:
			_slab(Vector3(hole.w, above, thick), pose, Vector3(hole.x, height - above * 0.5, 0), skin)
		_opening(hole, pose, thick)
		x = right
	if length * 0.5 - x > 0.02:
		_slab(Vector3(length * 0.5 - x, height, thick), pose, Vector3((x + length * 0.5) * 0.5, height * 0.5, 0), skin)


func _slab(size: Vector3, pose: Transform3D, at: Vector3, skin: String, solid := true) -> void:
	var where := pose * Transform3D(Basis.IDENTITY, at)
	if not _bevels.has(size):
		_bevels[size] = Kit.bevel_box(size, 0.012)
	add(_bevels[size], where, skin)
	if solid:
		block(size, where)


func _opening(hole: Dictionary, pose: Transform3D, thick: float) -> void:
	var middle := Vector3(hole.x, hole.y + hole.h * 0.5, 0)
	var trim: String = hole.get("trim", "wood_dark")
	for side: float in [-1.0, 1.0]:
		_slab(Vector3(0.09, hole.h + 0.12, thick + 0.08), pose, middle + Vector3(side * hole.w * 0.5, 0, 0), trim, false)
	_slab(Vector3(hole.w + 0.2, 0.1, thick + 0.1), pose, middle + Vector3(0, hole.h * 0.5, 0), trim, false)
	match hole.get("kind", "window"):
		"window", "lit", "dark":
			_slab(Vector3(hole.w + 0.24, 0.07, thick + 0.2), pose, middle - Vector3(0, hole.h * 0.5, 0), trim, false)
			_slab(Vector3(hole.w, hole.h, 0.03), pose, middle, "glow:#d98f3f" if hole.kind == "lit" else "glass")
			_slab(Vector3(0.05, hole.h, 0.07), pose, middle, trim, false)
			_slab(Vector3(hole.w, 0.05, 0.07), pose, middle, trim, false)
		"board":
			_slab(Vector3(hole.w, hole.h, 0.04), pose, middle, "black")
			for i in range(int(hole.h / 0.34)):
				var tilt := Transform3D(Basis(Vector3.BACK, sin(hole.x * 7.0 + i * 2.3) * 0.12), middle + Vector3(0, -hole.h * 0.5 + 0.2 + i * 0.34, thick * 0.5 + 0.04))
				add(_board(Vector3(hole.w + 0.3, 0.2, 0.035)), pose * tilt, "planks")
		"door":
			_slab(Vector3(hole.w, hole.h, 0.06), pose, middle, hole.get("skin", "wood_dark"))
			for y: float in [-0.25, 0.22]:
				_slab(Vector3(hole.w * 0.68, hole.h * 0.32, 0.09), pose, middle + Vector3(0, hole.h * y, 0), hole.get("skin", "wood_dark"), false)
			_slab(Vector3(0.05, 0.05, 0.2), pose, middle + Vector3(hole.w * 0.36, -0.05, 0), "chrome", false)


func _board(size: Vector3) -> Mesh:
	if not _bevels.has(size):
		_bevels[size] = Kit.bevel_box(size, 0.008)
	return _bevels[size]


## Telhado de duas águas; a cumeeira corre em X. Fecha as empenas com `gable`.
func roof(size: Vector2, rise: float, at: Vector3, skin: String, gable := "", eave := 0.45) -> void:
	var half := size * 0.5
	var slope := sqrt(half.y * half.y + rise * rise)
	var long := slope * (half.y + eave) / half.y
	var angle := atan2(rise, half.y)
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(0, rise, 0) + Vector3(0, -sin(angle), side * cos(angle)) * long * 0.5
		box(Vector3(size.x + eave * 2.0, 0.09, long), at + middle + Vector3(0, 0.05, 0), skin, true, Vector3(side * angle, 0, 0))
	box(Vector3(size.x + eave * 2.0 + 0.04, 0.12, 0.3), at + Vector3(0, rise + 0.07, 0), skin, false)
	if gable != "":
		for side: float in [-1.0, 1.0]:
			var x := side * (half.x - 0.08)
			var a := at + Vector3(x, 0, -half.y)
			var b := at + Vector3(x, rise, 0)
			var c := at + Vector3(x, 0, half.y)
			for flip in range(2):
				var tool := SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				var face := [a, b, c] if flip == 0 else [c, b, a]
				var normal: Vector3 = ((face[2] - face[0]) as Vector3).cross(face[1] - face[0]).normalized()
				for p: Vector3 in face:
					tool.set_normal(normal)
					tool.add_vertex(p + normal * 0.06)
				add(tool.commit(), Transform3D.IDENTITY, gable)


## Casa completa: base, quatro paredes com vãos, piso e telhado. A frente é +Z.
## `front`, `back`, `left` e `right` são listas de vãos.
func house(size: Vector3, at: Vector3, look: Dictionary) -> void:
	var skin: String = look.get("wall", "siding")
	var w := size.x
	var h := size.y
	var d := size.z
	var floor_y := -INF
	# O piso assenta no ponto mais alto do terreno; a base desce até o mais baixo.
	var low := INF
	paved(Vector2(w, d), at)
	for corner: Vector2 in [Vector2(-w, -d), Vector2(w, -d), Vector2(-w, d), Vector2(w, d), Vector2.ZERO]:
		var g := ground(at.x + corner.x * 0.5, at.z + corner.y * 0.5)
		low = minf(low, g)
		floor_y = maxf(floor_y, g)
	floor_y += 0.06
	var deep := floor_y - low + 0.5
	box(Vector3(w + 0.16, deep, d + 0.16), Vector3(at.x, floor_y - deep * 0.5, at.z), look.get("base", "rubble"))
	var base := Transform3D(Basis.IDENTITY, Vector3(at.x, floor_y, at.z))
	box(Vector3(w - 0.2, 0.03, d - 0.2), Vector3(at.x, floor_y + 0.015, at.z), look.get("floor", "floor"), false)
	wall(w, h, base * Transform3D(Basis.IDENTITY, Vector3(0, 0, d * 0.5)), skin, look.get("front", []))
	wall(w, h, base * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -d * 0.5)), skin, look.get("back", []))
	wall(d, h, base * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w * 0.5, 0, 0)), skin, look.get("right", []))
	wall(d, h, base * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-w * 0.5, 0, 0)), skin, look.get("left", []))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(Vector3(0.2, h, 0.2), Vector3(at.x + x * w * 0.5, floor_y + h * 0.5, at.z + z * d * 0.5), look.get("trim", "wood_dark"), false)
	if look.get("roof", "shingles") != "":
		roof(Vector2(w, d), look.get("rise", d * 0.32), Vector3(at.x, floor_y + h, at.z), look.get("roof", "shingles"), skin)
	if look.get("chimney", false):
		box(Vector3(0.7, h * 0.9 + 1.4, 0.7), Vector3(at.x + w * 0.3, floor_y + h + 0.4, at.z - d * 0.2), "brick", false)


func prop(asset: String, at: Vector3, yaw := 0.0, size := 0.0, solid := Vector3.ZERO) -> Node3D:
	var node := Art.prop(asset, size)
	node.position = at
	node.rotation.y = yaw
	root.add_child(node)
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).visibility_range_end = minf(reach, 140.0)
	if solid != Vector3.ZERO:
		block(solid, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, solid.y * 0.5, 0)))
	return node


## Luz com causa, no grupo que a B4 usa para apagar.
func lamp(at: Vector3, color := Color("#ffb566"), energy := 2.2, wide := 9.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = wide
	light.position = at
	light.distance_fade_enabled = true
	light.distance_fade_begin = 130.0
	light.distance_fade_length = 40.0
	light.add_to_group("ai_light")
	root.add_child(light)
	return light


func text(value: String, at: Vector3, yaw := 0.0, size := 64, color := Color("#ece7d6"), pixel := 0.005) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.font_size = size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.position = at
	label.rotation.y = yaw
	label.visibility_range_end = 150.0
	root.add_child(label)
	return label


## Rocha irregular: esfera achatada e amassada por ruído, com a face de baixo no chão.
func rock(size: Vector3, at: Vector3, seed_value: int, skin := "cliff", solid := true) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.55
	noise.fractal_octaves = 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var sides := 18
	var point := func(r: int, s: int) -> Vector3:
		var v := PI * r / rings
		var u := TAU * (s % sides) / sides
		var p := Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
		# Achata em planos, como pedra partida.
		var cube := p / maxf(absf(p.x), maxf(absf(p.y), absf(p.z)))
		p = p.lerp(cube, 0.42)
		p *= 1.0 + 0.34 * noise.get_noise_3dv(p * 2.2 + Vector3(seed_value, 0, 0))
		return p * size * 0.5
	for r in range(rings):
		for s in range(sides):
			for corner: Array in [[r, s], [r + 1, s], [r, s + 1], [r, s + 1], [r + 1, s], [r + 1, s + 1]]:
				tool.add_vertex(point.call(corner[0], corner[1]))
	tool.generate_normals()
	var turn := Basis(Vector3.UP, seed_value * 1.3)
	var made := tool.commit()
	add(made, Transform3D(turn, at), skin)
	if solid:
		# Exata: um casco convexo taparia o vão das grutas.
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(made.get_faces())
		_collide(shape, Transform3D(turn, at))


## Malha com colisão exata, para rampas e escadas. `up` vira todas as faces para cima:
## colisão dos dois lados prende o corpo de quem anda nelas.
func mesh_solid(faces: PackedVector3Array, up := true) -> void:
	if up:
		for i in range(0, faces.size(), 3):
			# Na Godot a face de fora gira no sentido horário.
			if (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).y < 0.0:
				var swap := faces[i + 1]
				faces[i + 1] = faces[i + 2]
				faces[i + 2] = swap
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	_collide(shape, Transform3D.IDENTITY)


func finish() -> Node3D:
	for skin: String in _tools:
		var node := MeshInstance3D.new()
		node.mesh = (_tools[skin] as SurfaceTool).commit()
		node.material_override = Art.skin(skin)
		node.visibility_range_end = reach
		node.visibility_range_end_margin = 30.0
		root.add_child(node)
	_tools.clear()
	return root
