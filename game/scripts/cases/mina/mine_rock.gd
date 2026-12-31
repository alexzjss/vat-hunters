## A pele da mina: rocha irregular sobre as paredes retas que valem para a colisão, teto que desce,
## gelo, veios, escoras de tábua e o que a turma e os antigos deixaram. Só enfeite.
extends RefCounted

const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const Art := preload("res://scripts/world/art.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")

const SKINS := {
	"m_rock": ["world_cliff", 2.6, "#8b959e", 0.92], "m_rock_wet": ["world_cliff", 2.2, "#5a6670", 0.38],
	"m_ground": ["gravel", 1.6, "#79828a", 0.95], "m_earth": ["vila_soil", 1.8, "#6f7478", 0.95],
}


static func load_skins() -> void:
	if Art._skins.has("m_rock"):
		return
	for name: String in SKINS:
		var look: Array = SKINS[name]
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(look[2])
		skin.albedo_texture = Art.map(look[0])
		skin.normal_texture = Art.map(look[0], "normal")
		skin.normal_enabled = skin.normal_texture != null
		skin.normal_scale = 1.3
		skin.roughness = look[3]
		skin.uv1_triplanar = true
		skin.uv1_world_triplanar = true
		skin.uv1_scale = Vector3.ONE / float(look[1])
		skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Art._skins[name] = skin
	var pool := StandardMaterial3D.new()
	pool.albedo_color = Color("#16222b")
	pool.roughness = 0.24
	pool.metallic = 0.1
	Art._skins["m_pool"] = pool
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color("#b8bcc2")
	silver.metallic = 0.95
	silver.roughness = 0.3
	Art._skins["m_silver"] = silver


static func _rough(p: Vector3, noise: FastNoiseLite) -> float:
	# Planos quebrados: dois ruídos, um deles em degraus.
	var a := noise.get_noise_3dv(p * 1.0)
	return 0.5 + 0.5 * clampf(a * 1.6 + 0.35 * snappedf(noise.get_noise_3dv(p * 2.3 + Vector3(40, 0, 0)), 0.22), -1.0, 1.0)


static func _noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 311
	noise.frequency = 0.34
	noise.fractal_octaves = 3
	return noise


## Parede de `a` a `c` no plano (x, d), vista do lado de `inward`.
static func wall(b: Builder, a: Vector2, c: Vector2, inward: Vector2, foot: float, high: float, skin: String) -> void:
	var noise := _noise()
	var long := a.distance_to(c)
	# `sheet` olha para right.cross(up): a ordem das pontas decide o lado.
	var right := Vector3(c.x - a.x, 0, -(c.y - a.y))
	var flip := right.cross(Vector3.UP).dot(Vector3(inward.x, 0, -inward.y)) < 0.0
	var from := c if flip else a
	var to := a if flip else c
	Dressing.sheet(b, maxi(2, int(long / 0.42)), 8, func(u: float, v: float) -> Vector3:
		var p := from.lerp(to, u)
		var y := foot - 0.05 + v * (high + 0.1)
		var out := 0.03 + 0.27 * _rough(Vector3(p.x, y, -p.y), noise)
		# Mais cheia no pé e no alto, como rocha aberta a picareta.
		out += 0.12 * pow(absf(v - 0.5) * 2.0, 3.0)
		p += inward * out
		return Vector3(p.x, y, -p.y), skin)


static func ceiling(b: Builder, r: Array, top: float, hole: Vector3, skin: String) -> void:
	var noise := _noise()
	var wide: float = r[1] - r[0]
	var long: float = r[3] - r[2]
	Dressing.sheet(b, maxi(2, int(wide / 0.55)), maxi(2, int(long / 0.55)), func(u: float, v: float) -> Vector3:
		var x: float = lerpf(r[0], r[1], u)
		var d: float = lerpf(r[3], r[2], v)
		var y := top - 0.02 - 0.26 * _rough(Vector3(x, top, -d), noise)
		if hole.is_finite() and maxf(absf(x - hole.x), absf(-d - hole.z)) < 1.35:
			y = top + 0.6
		return Vector3(x, y, -d), skin)


static func dress(t: Tunnels, b: Builder) -> void:
	var deep := -Tunnels.DEEP
	var skin := Builder.new(t)
	skin.reach = 120.0
	for id: String in Tunnels.ROOMS:
		ceiling(skin, Tunnels.ROOMS[id], deep + Tunnels.HIGH, t.vent_offset(id) if id in Tunnels.LAIRS else Vector3.INF, "m_rock_wet" if id == "pool" else "m_rock")
	for edge: Array in t.edges:
		var a: Vector2 = edge[0]
		var c: Vector2 = edge[1]
		var middle := (a + c) * 0.5
		var way := (c - a).normalized()
		var side := Vector2(-way.y, way.x)
		if not t._cells.has(Vector2i((middle + side * 0.5).floor())):
			side = -side
		wall(skin, a, c, side, deep, Tunnels.HIGH, "m_rock_wet" if middle.x > 39.0 else "m_rock")
	for node: Node in skin.finish().get_children():
		if node is MeshInstance3D:
			# As paredes retas de trás já fazem sombra; esta casca fina só se riscaria toda.
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gallery(b, deep)
	_chamber(b, deep)
	_lairs(b, deep)
	_mouth(b)


static func _gallery(b: Builder, y: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	# Cascalho e lascas no pé das paredes, fora do caminho dos trilhos.
	for i in range(46):
		var side := -1.0 if i % 2 == 0 else 1.0
		var fat := dice.randf_range(0.12, 0.42)
		b.rock(Vector3(fat * 1.3, fat * 0.8, fat), Vector3(side * dice.randf_range(2.2, 2.75), y + fat * 0.2, -dice.randf_range(19.0, 53.0)), i, "m_rock", false)
	# Tábuas entre as escoras, onde o teto ameaça.
	for d: int in Tunnels.SUPPORTS:
		for i in range(5):
			b.box(Vector3(0.22, 0.045, 2.1 + 0.3 * sin(i * 3.0 + d)), Vector3(-1.9 + i * 0.95, y + Tunnels.HIGH - 0.27, -d + 0.2 * sin(i + d)), "wood_dark", false, Vector3(0.02 * sin(i * 2.0), 0.03 * cos(i * 4.0), 0))
		for side: float in [-1.0, 1.0]:
			# Escora diagonal e cunha.
			b.box(Vector3(0.14, 1.1, 0.14), Vector3(side * 2.35, y + Tunnels.HIGH - 0.6, -d), "wood_dark", false, Vector3(0, 0, side * 0.75))
	# Fio da turma, preso às vigas.
	for i in range(Tunnels.SUPPORTS.size() - 1):
		Dressing.wire(b, Vector3(1.75, y + Tunnels.HIGH - 0.3, -float(Tunnels.SUPPORTS[i])), Vector3(1.75, y + Tunnels.HIGH - 0.3, -float(Tunnels.SUPPORTS[i + 1])), 0.12)
	# Fora do trilho: quem corre e ele passam pelo meio.
	cart(b, Vector3(-2.1, y, -46.2), 0.12, true)
	for i in range(3):
		b.rock(Vector3(0.45, 0.35, 0.4), Vector3(-2.4 + i * 0.35, y + 0.12, -47.6 - 0.2 * i), 140 + i, "m_rock", false)
	# Gelo que entra pela rampa.
	for i in range(7):
		var x := -2.6 + i * 0.85
		Dressing.icicles(b, Vector3(x, y + Tunnels.HIGH - 0.15, -18.6 - i % 3), Vector3(x + 0.7, y + Tunnels.HIGH - 0.15, -18.9 - i % 3), 150 + i, 0.55)
	b.prop("farm/wooden_ladder", Vector3(-2.55, y, -34.5), PI * 0.5, 2.0)
	b.prop("vila/rusted_spade_01", Vector3(2.45, y, -27.0), 0.8, 1.1)


## Vagonete de minério; cheio ou vazio.
static func cart(b: Builder, at: Vector3, yaw: float, full: bool) -> void:
	var basis := Basis(Vector3.UP, yaw)
	var put := func(size: Vector3, off: Vector3, skin: String, turn := Vector3.ZERO, solid := false) -> void:
		b.box(size, at + basis * off, skin, solid, turn + Vector3(0, yaw, 0))
	put.call(Vector3(0.95, 0.06, 1.4), Vector3(0, 0.34, 0), "rust")
	for side: float in [-1.0, 1.0]:
		put.call(Vector3(0.05, 0.62, 1.45), Vector3(side * 0.52, 0.66, 0), "red_iron", Vector3(0, 0, side * -0.14))
		put.call(Vector3(1.0, 0.62, 0.05), Vector3(0, 0.66, side * 0.72), "red_iron", Vector3(side * 0.14, 0, 0))
		put.call(Vector3(1.22, 0.05, 0.06), Vector3(0, 0.97, side * 0.78), "rust")
		put.call(Vector3(0.06, 0.05, 1.6), Vector3(side * 0.58, 0.97, 0), "rust")
		for end: float in [-1.0, 1.0]:
			Dressing.tube(b, 0.16, 0.07, at + basis * Vector3(side * 0.36, 0.2, end * 0.42), "rust", false, Vector3(0, yaw, PI * 0.5), -1.0, 14)
	b.block(Vector3(1.1, 1.0, 1.5), Transform3D(basis, at + Vector3(0, 0.5, 0)))
	if full:
		for i in range(7):
			b.rock(Vector3(0.42, 0.3, 0.4), at + basis * Vector3(-0.28 + (i % 3) * 0.28, 0.86 + 0.05 * (i % 2), -0.45 + (i / 3) * 0.42), 160 + i, "m_rock", false)
			b.box(Vector3(0.05, 0.02, 0.04), at + basis * Vector3(-0.2 + (i % 3) * 0.24, 1.03, -0.4 + (i / 3) * 0.4), "m_silver", false, Vector3(i, i * 2.0, 0.4))


static func _chamber(b: Builder, y: float) -> void:
	# O veio que os trouxe até aqui, na parede do leste e no teto.
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in range(64):
		var v := i / 63.0
		var d := 57.2 + 9.0 * v
		var h := 0.7 + 1.5 * v + 0.16 * sin(v * 21.0)
		b.box(Vector3(0.03, dice.randf_range(0.03, 0.09), dice.randf_range(0.05, 0.2)), Vector3(6.78 - 0.1 * absf(sin(v * 33.0)), y + h, -d), "m_silver", false, Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.3, 0.3), 0))
	for i in range(18):
		var side := -1.0 if i % 2 == 0 else 1.0
		var fat := dice.randf_range(0.15, 0.5)
		b.rock(Vector3(fat * 1.3, fat * 0.8, fat), Vector3(side * dice.randf_range(6.1, 6.7), y + fat * 0.2, -dice.randf_range(57.0, 66.2)), 200 + i, "m_rock", false)
	# Tocos de vela onde passaram os dias.
	for i in range(9):
		var x := -3.4 + i * 0.17
		Dressing.tube(b, 0.022, 0.03 + 0.012 * (i % 4), Vector3(x, y + 0.02, -66.25 + 0.06 * (i % 3)), "candle", false, Vector3.ZERO, 0.017, 8)
		Dressing.tube(b, 0.05, 0.006, Vector3(x, y + 0.005, -66.25 + 0.06 * (i % 3)), "candle", false, Vector3.ZERO, -1.0, 9)
	b.prop("farm/sledgehammer_01", Vector3(6.35, y, -60.4), 1.2, 1.0)
	for i in range(3):
		b.prop("world/russian_food_cans_01", Vector3(-6.2 + 0.22 * i, y, -58.0 - 0.13 * (i % 2)), i * 1.3, 0.1)


static func _lairs(b: Builder, y: float) -> void:
	# Casa de máquinas: caldeira rebitada, volante, correia partida, carvão.
	Dressing.tube(b, 0.95, 3.0, Vector3(-49, y + 1.05, -87.2), "rust", true, Vector3(0, 0, PI * 0.5), -1.0, 20)
	for i in range(4):
		Dressing.tube(b, 0.99, 0.09, Vector3(-50.3 + i * 0.87, y + 1.05, -87.2), "red_iron", false, Vector3(0, 0, PI * 0.5), -1.0, 20)
	Dressing.tube(b, 0.16, 1.4, Vector3(-48.2, y + 2.4, -87.2), "rust", false)
	for i in range(8):
		b.box(Vector3(0.07, 1.7, 0.09), Vector3(-45.2, y + 1.1, -87.4), "rust", false, Vector3(i * PI / 8.0, 0, 0))
	for i in range(20):
		var a := TAU * i / 20.0
		b.box(Vector3(0.14, 0.3, 0.1), Vector3(-45.2, y + 1.1 + cos(a) * 0.9, -87.4 + sin(a) * 0.9), "red_iron", false, Vector3(a + PI * 0.5, 0, 0))
	for i in range(12):
		b.rock(Vector3(0.4, 0.3, 0.38), Vector3(-52.8 + 0.3 * (i % 4), y + 0.1 + 0.16 * (i / 6), -78.0 - 0.3 * (i / 4)), 230 + i, "tar", false)
	# Estábulo: baias, cochos, arreios e feno de quando havia burros.
	for x: float in [-4.6, -1.6, 1.6, 4.6]:
		for h: float in [0.5, 1.0]:
			b.box(Vector3(0.05, 0.16, 3.3), Vector3(x + 0.1, y + h, -105.0), "m_board", false, Vector3(0.01 * x, 0, 0))
		Dressing.tube(b, 0.09, 2.4, Vector3(x, y + 1.2, -103.3), "wood_dark", false)
	for i in range(3):
		var x := -3.1 + i * 3.1
		b.box(Vector3(1.8, 0.4, 0.5), Vector3(x, y + 0.45, -106.5), "m_board", false)
		b.rock(Vector3(1.7, 0.35, 1.3), Vector3(x + 0.2, y + 0.05, -104.8), 250 + i, "m_tarp_ochre", false)
	for i in range(4):
		Dressing.tube(b, 0.02, 0.7, Vector3(6.6, y + 1.5 - 0.05 * i, -(97.0 + i * 0.5)), "tar", false, Vector3(0.25 * i, 0, 0.15))
	# Poço: água presa debaixo do gelo, com bordas de pedra e uma bomba morta.
	b.box(Vector3(7.9, 0.03, 5.9), Vector3(48.5, y + 0.135, -84), "m_pool", false)
	for i in range(22):
		var a := TAU * i / 22.0
		b.rock(Vector3(0.9, 0.4, 0.7), Vector3(48.5 + cos(a) * 4.3, y + 0.05, -84 + sin(a) * 3.3), 270 + i, "m_rock_wet", false)
	Dressing.tube(b, 0.12, 2.6, Vector3(52.6, y + 1.3, -80.6), "rust", false)
	b.box(Vector3(0.9, 0.5, 0.6), Vector3(52.4, y + 0.25, -80.0), "rust")
	for i in range(9):
		Dressing.icicles(b, Vector3(42.0 + i * 1.3, y + Tunnels.HIGH - 0.1, -78.0 - i % 4), Vector3(43.0 + i * 1.3, y + Tunnels.HIGH - 0.1, -78.6 - i % 4), 300 + i, 0.8)


## A boca: esteios grossos, tábuas de contenção, neve em cima, trilho que sai e o vagonete tombado.
static func _mouth(b: Builder) -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(6):
			b.box(Vector3(0.07, 0.3, 3.4), Vector3(side * 2.42, 0.1 + i * 0.36, 0.0), "m_board", false, Vector3(0.012 * sin(i * 3.0), 0, 0.02 * side))
		b.box(Vector3(0.2, 1.7, 0.2), Vector3(side * 1.75, 2.15, 1.72), "m_batten", false, Vector3(0, 0, side * 0.72))
		b.box(Vector3(0.36, 3.2, 0.36), Vector3(side * 2.2, 1.1, -1.2), "m_batten")
	for i in range(8):
		b.box(Vector3(5.0, 0.07, 0.34), Vector3(0.03 * sin(i * 5.0), 3.05, 1.55 - i * 0.4), "m_board", false, Vector3(0, 0.02 * sin(i * 2.0), 0))
	Dressing.sheet(b, 9, 7, func(u: float, v: float) -> Vector3:
		var bump := 0.3 * sin(u * PI) * sin(v * PI) + 0.06 * sin(u * 17.0) * sin(v * 9.0)
		return Vector3(-2.7 + u * 5.4, 3.08 + maxf(0.0, bump), 1.95 - v * 3.5), "m_snow")
	Dressing.icicles(b, Vector3(-2.4, 2.62, 1.96), Vector3(2.4, 2.62, 1.96), 320, 0.6)
	# Trilho para fora, torto, engolido pela neve.
	for x: float in [-0.35, 0.35]:
		var last := Vector3(x, 0.06, 1.5)
		for i in range(1, 9):
			var p := Vector3(x + 0.035 * i * i, 0, 1.5 + i * 1.1)
			p.y = b.ground(p.x, p.z) + 0.05
			var way := p - last
			b.box(Vector3(0.06, 0.08, way.length() + 0.04), (p + last) * 0.5, "rust", false, Basis.looking_at(way.normalized()).get_euler())
			last = p
	cart(b, Vector3(6.6, b.ground(6.6, 6.4) - 0.2, 6.4), 0.9, true)
	Dressing.bank(b, Vector2(4.9, 7.6), Vector2(8.6, 6.2), 2.2, 0.42, 341)
	# O barranco em que a mina entra: pedra na frente, neve funda por cima.
	for side: float in [-1.0, 1.0]:
		b.rock(Vector3(5.6, 5.4, 6.4), Vector3(side * 5.0, 0.6, -5.2), 350 + int(side), "m_rock")
		b.rock(Vector3(3.6, 3.4, 4.0), Vector3(side * 7.8, 0.3, -4.0), 353 + int(side), "m_rock")
		b.rock(Vector3(4.4, 1.2, 4.6), Vector3(side * 5.1, 3.0, -5.6), 356 + int(side), "m_snow", false)
	Dressing.sheet(b, 26, 20, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 23.0
		# Começa atrás da pedra da frente: antes disso taparia a rampa.
		var z := -8.0 - v * 14.0
		var crest := pow(clampf(1.0 - pow(absf(x) / 11.5, 2.2), 0.0, 1.0), 0.8) * smoothstep(0.0, 0.1, v) * smoothstep(1.0, 0.25, v)
		var lumps := 0.22 * sin(x * 1.1 + z * 0.6) + 0.16 * sin(x * 2.3 - z * 1.4)
		return Vector3(x, b.ground(x, z) - 0.12 + crest * (3.6 + lumps), z), "m_snow", true)
	# Pilha de rejeito, com neve por cima.
	for i in range(9):
		var p := Vector2(-7.4 - 0.9 * (i % 3), 3.0 + 1.1 * (i / 3))
		b.rock(Vector3(1.7, 1.1, 1.5), Vector3(p.x, b.ground(p.x, p.y) + 0.15, p.y), 330 + i, "m_rock", i % 2 == 0)
	Dressing.bank(b, Vector2(-10.5, 3.4), Vector2(-6.0, 3.8), 3.4, 1.0, 340)
	b.prop("vila/vintage_oil_lamp", Vector3(-1.75, 2.12, 1.95), 0.0, 0.4)
