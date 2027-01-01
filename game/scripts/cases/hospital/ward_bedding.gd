## Pano com volume e as coisas de quem mora no abrigo: colchão, travesseiro, coberta caída,
## gente dormindo, trouxa, sapato, balde. Nada aqui tem colisão. Medidas em metros, com a
## cabeceira em -Z antes do giro.
extends RefCounted

const Builder := preload("res://scripts/world/builder.gd")
const COVERS := ["h_plaid", "h_quilt", "h_blanket", "h_floral", "h_blanket_red", "h_wool"]
const TICKS := ["h_stripe", "h_linen", "h_stripe", "h_gauze"]
const MADE := 0
const TOSSED := 1
const SLEPT := 2
const CHILD := 3

static var _made: Dictionary = {}


## Malha de grade a partir de `point(u, v)`, com a barra virada para baixo.
static func sheet(key: String, across: int, down: int, point: Callable) -> ArrayMesh:
	if _made.has(key):
		return _made[key]
	var wide := across + 3
	var spots := PackedVector3Array()
	for j in range(-1, down + 2):
		for i in range(-1, across + 2):
			var p: Vector3 = point.call(clampf(float(i) / across, 0, 1), clampf(float(j) / down, 0, 1))
			if i < 0 or j < 0 or i > across or j > down:
				p = Vector3(p.x, maxf(p.y - 0.018, 0.002), p.z)
			spots.append(p)
	var normals := PackedVector3Array()
	var tall := down + 3
	for j in range(tall):
		for i in range(wide):
			var along := spots[j * wide + mini(i + 1, wide - 1)] - spots[j * wide + maxi(i - 1, 0)]
			var deep := spots[mini(j + 1, tall - 1) * wide + i] - spots[maxi(j - 1, 0) * wide + i]
			var out := deep.cross(along)
			normals.append(out.normalized() if out.length_squared() > 1e-12 else Vector3.UP)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(tall - 1):
		for i in range(wide - 1):
			var k := j * wide + i
			for spot: int in [k, k + 1, k + wide + 1, k, k + wide + 1, k + wide]:
				tool.set_normal(normals[spot])
				tool.add_vertex(spots[spot])
	_made[key] = tool.commit()
	return _made[key]


static func _pose(at: Vector3, yaw: float, lean := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean), at)


## -1..1, com mais pontos perto da borda.
static func _edge(t: float) -> float:
	var s := t * 2.0 - 1.0
	return signf(s) * (1.0 - pow(1.0 - absf(s), 1.7))


## Almofadado de canto redondo: colchão, travesseiro, trouxa de roupa dobrada.
static func pad(b: Builder, size: Vector3, at: Vector3, yaw: float, skin: String, seed_value := 0, soft := 7.0, tufts := 0.0, lean := 0.0) -> void:
	var kind := seed_value % 4
	var fine := 8 if size.x * size.z < 0.3 else 14
	b.add(sheet("pad%s%.1f%.2f%d" % [size, soft, tufts, kind], fine, int(fine * 1.3), func(u: float, v: float) -> Vector3:
		var x := _edge(u)
		var z := _edge(v)
		var rise := pow(maxf(0.0, 1.0 - pow(absf(x), soft)), 0.45) * pow(maxf(0.0, 1.0 - pow(absf(z), soft)), 0.45)
		var dent := (0.03 if tufts > 0.0 else 0.10) * sin(x * 3.1 + kind * 2.0) * sin(z * 2.7 + kind)
		if tufts > 0.0:
			dent += tufts * maxf(0.0, cos(x * 9.5)) * maxf(0.0, cos(z * 15.0))
		var slack := 1.0 - 0.05 * (1.0 - absf(z)) * (0.0 if soft > 5.0 else 1.0)
		return Vector3(x * size.x * 0.5 * slack, size.y * rise * (1.0 - dent), z * size.z * 0.5)), _pose(at, yaw, lean), skin)


## Coberta por cima de um colchão de meia largura `half` e topo `top`. Cai dos lados até o chão.
static func cover(b: Builder, half: float, top: float, long: float, at: Vector3, yaw: float, skin: String, seed_value: int, way := MADE, size := 1.0) -> void:
	b.add(cover_mesh(half, top, long, seed_value, way, size), _pose(at, yaw), skin)


static func cover_mesh(half: float, top: float, long: float, seed_value: int, way: int, size := 1.0) -> ArrayMesh:
	var kind := seed_value % 5
	var reach := half + (0.34 if top > 0.3 else 0.16) * size
	return sheet("cover%.2f%.2f%.2f%d%d%.2f" % [half, top, long, kind, way, size], 24, 26, func(u: float, v: float) -> Vector3:
		var s := (u * 2.0 - 1.0) * reach
		var z := (v - 0.5) * long
		var slip := 0.05 * sin(v * 4.0 + kind * 1.7)
		if way == TOSSED:
			# Empurrada para os pés de quem levantou.
			z = lerpf(-0.05 + 0.16 * sin(u * 3.0 + kind), 0.5, pow(v, 0.85)) * long
			slip *= 2.4
		s += slip
		var over := maxf(0.0, absf(s) - half)
		var x := signf(s) * minf(absf(s), half + 0.045 + 0.022 * (1.0 + sin(z * 11.0 + kind)) * minf(1.0, over * 6.0))
		var y := top + 0.034 - over * 0.98
		if y < 0.012:
			# Sobra no chão.
			x += signf(s) * (0.012 - y) * 0.9
			y = 0.012 + 0.012 * absf(sin(z * 16.0 + s * 9.0))
		var flat := 1.0 - minf(1.0, over * 9.0)
		y += flat * (0.010 * sin(s * 13.0 + z * 7.0 + kind) + 0.008 * sin(z * 17.0 - s * 9.0) + 0.008 * sin(z * 4.0 + kind * 2.0))
		if way == TOSSED:
			var heap := exp(-pow((v - 0.45) * 3.0, 2.0))
			y += flat * heap * (0.10 + 0.075 * sin(s * 9.0 + v * 7.0 + kind) + 0.06 * sin(v * 24.0 + s * 5.0) + 0.03 * sin(s * 27.0 + v * 9.0))
			y = maxf(y, top + 0.036 if over < 0.03 else 0.014)
		elif way == SLEPT or way == CHILD:
			# Corpo de lado: ombro, cintura, quadril, joelhos dobrados, pés.
			var k := v
			var lift := 0.0
			for lump: Array in [[0.13, 0.11, 0.25, 0.0], [0.30, 0.13, 0.19, 0.01], [0.50, 0.13, 0.25, -0.01], [0.70, 0.12, 0.17, 0.12], [0.90, 0.10, 0.11, 0.05]]:
				var spread := 0.15 + 0.03 * sin(kind)
				var side := (1.0 if kind % 2 == 0 else -1.0) * float(lump[3])
				lift += pow(float(lump[2]) * size * exp(-pow((k - float(lump[0])) / float(lump[1]), 2.0) * 0.6) * exp(-pow((s / size - side) / spread, 2.0)), 3.0)
			y += pow(lift, 1.0 / 3.0) * (1.0 + 0.05 * sin(s * 21.0 + z * 13.0))
		return Vector3(x, y, z))


## Trouxa amarrada, com o nó em cima.
static func bundle(b: Builder, at: Vector3, size: float, skin: String, seed_value: int) -> void:
	var kind := seed_value % 4
	b.add(sheet("bundle%.2f%d" % [size, kind], 16, 9, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var gather := 1.0 + 0.07 * sin(a * 7.0 + kind) * (1.0 - v) + 0.05 * sin(a * 3.0 + kind * 2.0)
		var r := sin(PI * lerpf(0.36, 0.97, v)) * gather
		return Vector3(cos(a) * r, (1.0 - cos(PI * lerpf(0.0, 0.93, v))) * 0.40 + 0.05 * v * sin(a * 7.0), sin(a) * r) * size * 0.5), _pose(at, seed_value), skin)
	for i in range(2):
		pad(b, Vector3(0.10, 0.05, 0.26) * size * 1.3, at + Vector3(0, 0.40 * size, 0), seed_value + PI * 0.5 * i + 0.4, skin, i, 2.4)


static func shoes(b: Builder, at: Vector3, yaw: float, skin := "leather", size := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		var turn := yaw + side * 0.12
		var spot := at + Vector3(side * 0.07 * size, 0, 0.02 * side).rotated(Vector3.UP, yaw)
		pad(b, Vector3(0.095, 0.055, 0.27) * size, spot, turn, skin, 1, 3.2)
		pad(b, Vector3(0.085, 0.10, 0.13) * size, spot + Vector3(0, 0, 0.06 * size).rotated(Vector3.UP, turn), turn, skin, 2, 3.2)


static func bucket(b: Builder, at: Vector3, skin := "metal", size := 1.0) -> void:
	b.tube(0.11 * size, 0.27 * size, at + Vector3(0, 0.135 * size, 0), skin, false, Vector3.ZERO, 0.15 * size, 18)
	b.tube(0.135 * size, 0.004, at + Vector3(0, 0.272 * size, 0), "tar", false, Vector3.ZERO, -1.0, 18)
	for i in range(9):
		var a := PI * i / 8.0
		b.box(Vector3(0.055, 0.007, 0.007) * size, at + Vector3(cos(a) * 0.15, 0.27 + sin(a) * 0.05, 0.10 * sin(a)) * size, skin, false, Vector3(0, 0, a + PI * 0.5))


static func basin(b: Builder, at: Vector3, skin := "white") -> void:
	b.tube(0.15, 0.11, at + Vector3(0, 0.055, 0), skin, false, Vector3.ZERO, 0.22, 20)
	b.tube(0.2, 0.004, at + Vector3(0, 0.112, 0), "h_linen", false, Vector3.ZERO, -1.0, 20)


## Galão de água, com a alça.
static func jug(b: Builder, at: Vector3, yaw: float) -> void:
	b.tube(0.125, 0.29, at + Vector3(0, 0.145, 0), "h_jug", false, Vector3(0, yaw, 0), 0.12, 16)
	b.tube(0.118, 0.07, at + Vector3(0, 0.325, 0), "h_jug", false, Vector3(0, yaw, 0), 0.04, 16)
	b.tube(0.034, 0.05, at + Vector3(0, 0.38, 0), "paint_cream", false, Vector3.ZERO, -1.0, 12)
	for lift: float in [0.09, 0.2]:
		b.tube(0.129, 0.012, at + Vector3(0, lift, 0), "h_jug", false, Vector3.ZERO, -1.0, 16)


static func bottle(b: Builder, at: Vector3, skin := "h_amber", size := 1.0) -> void:
	b.tube(0.032 * size, 0.11 * size, at + Vector3(0, 0.055 * size, 0), skin, false, Vector3.ZERO, -1.0, 10)
	b.tube(0.032 * size, 0.03 * size, at + Vector3(0, 0.125 * size, 0), skin, false, Vector3.ZERO, 0.014 * size, 10)
	b.tube(0.016 * size, 0.025 * size, at + Vector3(0, 0.15 * size, 0), "paper", false, Vector3.ZERO, -1.0, 8)
	b.tube(0.0328 * size, 0.045 * size, at + Vector3(0, 0.05 * size, 0), "paper", false, Vector3.ZERO, -1.0, 10)


static func mug(b: Builder, at: Vector3, skin := "white") -> void:
	b.tube(0.038, 0.085, at + Vector3(0, 0.043, 0), skin, false, Vector3.ZERO, 0.042, 12)
	b.tube(0.036, 0.003, at + Vector3(0, 0.0865, 0), "tar", false, Vector3.ZERO, -1.0, 12)
	b.box(Vector3(0.03, 0.045, 0.01), at + Vector3(0.05, 0.043, 0), skin, false)


static func books(b: Builder, at: Vector3, yaw: float, count: int) -> void:
	for i in range(count):
		b.box(Vector3(0.16 - 0.01 * i, 0.028, 0.22), at + Vector3(0, 0.015 + 0.03 * i, 0), ["paint_red", "paint_green", "h_plank", "paint_blue"][(i + count) % 4], false, Vector3(0, yaw + 0.3 * sin(i * 5.0), 0))
		b.box(Vector3(0.152 - 0.01 * i, 0.02, 0.222), at + Vector3(0.006, 0.015 + 0.03 * i, 0), "paper", false, Vector3(0, yaw + 0.3 * sin(i * 5.0), 0))


## Mochila encostada.
static func pack(b: Builder, at: Vector3, yaw: float, skin: String) -> void:
	lump(b, Vector3(0.34, 0.46, 0.2), at, yaw, skin, 0)
	lump(b, Vector3(0.26, 0.2, 0.1), at + Vector3(0, 0.05, 0.10).rotated(Vector3.UP, yaw), yaw, skin, 1)
	lump(b, Vector3(0.3, 0.1, 0.22), at + Vector3(0, 0.36, 0.01).rotated(Vector3.UP, yaw), yaw, skin, 2)
	b.tube(0.014, 0.1, at + Vector3(0, 0.48, -0.03).rotated(Vector3.UP, yaw), "black", false, Vector3(0, yaw, PI * 0.5), -1.0, 8)


## Volume fechado e macio, do chão até `size.y`.
static func lump(b: Builder, size: Vector3, at: Vector3, yaw: float, skin: String, seed_value := 0) -> void:
	var round := func(t: float) -> float: return signf(t) * pow(absf(t), 0.5)
	b.add(sheet("lump%s%d" % [size, seed_value % 3], 20, 14, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var t := PI * v
		var crease := 1.0 + 0.035 * sin(a * 5.0 + t * 4.0 + seed_value) + 0.02 * sin(a * 11.0 - t * 7.0)
		return Vector3(-round.call(sin(t)) * round.call(cos(a)) * crease, 1.0 + round.call(cos(t)) * crease, round.call(sin(t)) * round.call(sin(a)) * crease) * size * 0.5), _pose(at, yaw), skin)


## Roupa dobrada, em pilha.
static func stack(b: Builder, at: Vector3, yaw: float, count: int, seed_value: int, wide := Vector2(0.34, 0.28)) -> void:
	for i in range(count):
		pad(b, Vector3(wide.x, 0.065, wide.y), at + Vector3(0.008 * sin(i * 4.0), i * 0.052, 0.006 * cos(i * 3.0)), yaw + 0.08 * sin(i * 3.0 + seed_value), (["h_linen", "h_wool", "h_stripe", "h_floral", "h_blanket", "h_gauze"] as Array)[(i + seed_value) % 6], i, 6.0)


## Roupa largada.
static func heap(b: Builder, at: Vector3, size: float, skin: String, seed_value: int) -> void:
	var kind := seed_value % 4
	b.add(sheet("heap%.2f%d" % [size, kind], 15, 15, func(u: float, v: float) -> Vector3:
		var p := Vector2(u * 2.0 - 1.0, v * 2.0 - 1.0)
		var r := p.length() * (1.0 + 0.16 * sin(p.angle() * 3.0 + kind) + 0.1 * sin(p.angle() * 5.0))
		var y := maxf(0.0, 1.0 - r * 0.85) * (0.24 + 0.10 * sin(p.x * 7.0 + p.y * 5.0 + kind) + 0.07 * sin(p.y * 13.0 - p.x * 4.0))
		return Vector3(p.x, maxf(y, 0.01), p.y) * size * 0.5), _pose(at, seed_value * 1.1), skin)


## Uma cama pronta sobre o colchão: lençol, travesseiro e coberta no estado pedido.
static func bedding(b: Builder, at: Vector3, yaw: float, half: float, top: float, long: float, seed_value: int, way: int, size := 1.0) -> void:
	var skin: String = COVERS[seed_value % COVERS.size()]
	var place := func(p: Vector3) -> Vector3: return at + p.rotated(Vector3.UP, yaw)
	pad(b, Vector3(0.56, 0.14, 0.36) * size, place.call(Vector3(0.03 * sin(seed_value * 2.0), top - 0.01, -long * 0.5 + 0.24 * size)), yaw + 0.14 * sin(seed_value * 3.0), ["h_gauze", "h_linen", "h_floral", "h_stripe"][seed_value % 4], seed_value, 2.5)
	if way == TOSSED:
		cover(b, half, top, long * 0.80, place.call(Vector3(0, 0, long * 0.09)), yaw, skin, seed_value, way, size)
	elif way == MADE:
		cover(b, half, top, long * 0.70, place.call(Vector3(0, 0, long * 0.14)), yaw, skin, seed_value, way, size)
		# Dobra do lençol por cima da coberta.
		pad(b, Vector3(half * 2.0 + 0.03, 0.03, 0.2 * size), place.call(Vector3(0, top + 0.012, -long * 0.19)), yaw, "h_linen", seed_value, 9.0)


## Colchonete no chão.
static func pallet(b: Builder, at: Vector3, yaw: float, seed_value: int, way := MADE, size := 1.0) -> void:
	pad(b, Vector3(0.84, 0.15, 1.86) * size, at, yaw, TICKS[seed_value % 4], seed_value, 9.0, 0.16)
	bedding(b, at, yaw, 0.41 * size, 0.135 * size, 1.84 * size, seed_value, way, size)


## Quem dorme: o travesseiro e o colchão já estão postos; aqui vão a coberta que respira e o cabelo.
static func sleeper(parent: Node3D, at: Vector3, yaw: float, half: float, top: float, long: float, seed_value: int, size := 1.0) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	node.rotation.y = yaw
	var b := Builder.new(node)
	var k := seed_value
	cover(b, half, top, long * 0.80, Vector3(0, 0, long * 0.095), 0.0, COVERS[k % COVERS.size()], k, CHILD if size < 1.0 else SLEPT, size)
	# Cabeça virada para o outro lado: só o cabelo aparece fora da coberta.
	var head := Vector3(0.02, top + 0.15 * size, -long * 0.5 + 0.27 * size)
	b.add(sheet("hair%d%.2f" % [k % 3, size], 22, 16, func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var t := PI * v
		var d := Vector3(-sin(t) * cos(a), cos(t), sin(t) * sin(a))
		var lock := 1.0 + 0.035 * sin(a * 9.0 + 5.0 * t + k) + 0.02 * sin(a * 23.0 + t * 3.0)
		var tail := 0.10 * maxf(0.0, -d.z) * float(k % 3)
		return Vector3(d.x * 0.098, d.y * 0.088, d.z * (0.118 + tail)) * lock * size * 1.05), Transform3D(Basis(Vector3.UP, 0.25 * sin(k * 2.0)), head), ["h_hair", "h_hair_gray", "h_hair_brown"][k % 3])
	b.finish()
	node.set_meta(&"beat", 0.9 + 0.13 * (k % 4))
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).visibility_range_end = 26.0
		(piece as GeometryInstance3D).visibility_range_end_margin = 1.0
	return node


## Lençol pendurado para dividir, com dobras fundas. Dos dois lados.
static func curtain(b: Builder, a: Vector3, c: Vector3, drop: float, skin: String, seed_value: int) -> void:
	var way := c - a
	var out := way.cross(Vector3.UP).normalized()
	var wide := way.length()
	var deep := clampf(wide * 0.5, 0.35, 1.0)
	for side: float in [1.0, -1.0]:
		var mesh := sheet("curtain%s%s%.2f%d" % [a, c, drop, int(side)], clampi(int(wide * 18.0), 10, 44), 10, func(u: float, v: float) -> Vector3:
			var along := u if side > 0.0 else 1.0 - u
			var wave := deep * (0.03 + 0.05 * v) * (sin(along * wide * 13.0 + seed_value) + 0.5 * sin(along * wide * 23.0 + v * 2.0))
			var peak := 0.03 * absf(sin(along * PI * maxf(1.0, roundf(wide / 0.55)))) * (1.0 - v)
			return a + way * (along + 0.012 * sin(v * 5.0 + along * 20.0) * v) + Vector3.DOWN * (drop * v * (1.0 + 0.03 * sin(along * 5.0 + seed_value)) + peak) + out * (wave + side * 0.004))
		b.add(mesh, Transform3D.IDENTITY, skin)


## Cantinho de família: pano no chão, caixote de mesa, canecas, prato e vela apagada.
static func nook(b: Builder, at: Vector3, yaw: float, k: int) -> void:
	var place := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x, y, z).rotated(Vector3.UP, yaw)
	b.add(sheet("rug%d" % (k % 3), 18, 14, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 1.5
		var z := (v - 0.5) * 1.15
		return Vector3(x + 0.03 * sin(z * 9.0 + k % 3), 0.011 + 0.008 * absf(sin(x * 7.0 + z * 5.0 + k % 3)) + 0.02 * maxf(0.0, sin(x * 4.0 - z * 9.0 + k % 3) - 0.8) * 5.0, z + 0.03 * sin(x * 8.0))), _pose(at, yaw), COVERS[(k * 2 + 1) % 6])
	b.box(Vector3(0.56, 0.24, 0.36), place.call(0, 0.145, 0), "h_plank", false, Vector3(0, yaw + 0.1, 0))
	pad(b, Vector3(0.5, 0.018, 0.3), place.call(0, 0.264, 0), yaw + 0.16, "h_linen", k, 9.0)
	mug(b, place.call(-0.16, 0.28, 0.04), "white" if k % 2 else "paint_blue")
	mug(b, place.call(0.18, 0.28, -0.07), "paint_cream")
	b.tube(0.06, 0.05, place.call(0.03, 0.305, 0.03), "white", false, Vector3.ZERO, 0.09, 16)
	for i in range(2):
		pad(b, Vector3(0.42, 0.1, 0.4), place.call(-0.56 + 1.12 * i, 0.012, 0.1 * sin(k + i * 2.0)), yaw + 0.4 * sin(k + i), ["h_floral", "h_wool", "h_quilt", "h_plaid"][(k + i) % 4], k + i, 3.0)
