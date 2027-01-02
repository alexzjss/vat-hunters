## Porto Amaro arrumada demais: tinta gasta pelo sal, mas cortinas iguais, vasos iguais, toalhas
## passadas e um retrato em cada parede. Só o estúdio queimado destoa. Espaço do prédio: frente em
## +Z, `y` é o piso. Nada aqui muda paredes, portas ou provas de port_map.gd e port_case.gd.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Fit := preload("res://scripts/cases/porto/port_fit.gd")
const Bedding := preload("res://scripts/cases/hospital/ward_bedding.gd")
const Mine := preload("res://scripts/cases/mina/mine_dressing.gd")
const Farm := preload("res://scripts/cases/fazenda/farm_dressing.gd")
const WALL := preload("res://shaders/port_wall.gdshader")

## Prédio -> [tinta, quanto descasca, fuligem, mapa].
const PAINT := {
	"lanchonete": ["#8fa8a6", 0.5, 0.0, "c1_siding"], "farmacia": ["#a9b59a", 0.35, 0.0, "plaster"], "delegacia": ["#8d98a6", 0.45, 0.0, "c1_siding"],
	"cinema": ["#a5786c", 0.55, 0.0, "plaster"], "jonas": ["#b9b293", 0.45, 0.0, "c1_siding"], "nico": ["#7f8c93", 0.7, 0.0, "c1_siding"],
	"vilma": ["#b39a9a", 0.4, 0.0, "c1_siding"], "rosalia": ["#c0bba9", 0.35, 0.0, "c1_siding"], "fechada_1": ["#93a08c", 0.75, 0.0, "c1_siding"],
	"studio": ["#6a625a", 0.8, 0.95, "c1_siding"], "galpao": ["#7b8d92", 0.8, 0.0, "old_planks"], "donato": ["#8ba0a8", 0.6, 0.0, "c1_siding"],
	"fechada_3": ["#a69e86", 0.75, 0.0, "c1_siding"],
}
## Cortina de cada casa: a mesma, com a mesma dobra.
const LACE := "c4_lace"
## Luminária ao lado da porta: x e altura.
const PORCH := Vector2(-0.95, 1.95)
const NEAR := 36.0
const CLOSE := 20.0

static var _walls: Dictionary = {}
static var _grain: ImageTexture


static func load_skins() -> void:
	if Art._skins.has("c4_lace"):
		return
	for entry: Array in [["c4_floral", "hosp_flor", 0.5, "#e6ddcc", 1.0], ["c4_stripe", "hosp_listra", 0.5, "#d5d8d2", 1.0], ["c4_plaid", "hosp_xadrez", 0.5, "#d8c8b8", 1.0],
			["c4_ochre", "c1_paper_ochre", 1.9, "#d9cdb4", 0.92], ["c4_clean", "c1_paper_ochre", 1.9, "#fff6dc", 0.92], ["c4_green", "c1_paper_green", 1.9, "#cfd4c2", 0.92], ["c4_board", "c1_siding", 1.5, "#b9b4a4", 0.85],
			["c4_panel", "c1_siding", 1.1, "#8c9384", 0.7], ["c4_tile", "hosp_tile", 1.8, "#a9aca6", 0.45], ["c4_rose", "plaster", 2.4, "#8c6258", 0.95], ["c4_cobble", "vila_cobble", 2.6, "#a3a19a", 0.85], ["c4_lino", "hosp_floor", 1.6, "#7d705f", 0.55]]:
		var made := StandardMaterial3D.new()
		made.albedo_texture = Art.map(entry[1])
		made.normal_texture = Art.map(entry[1], "normal") if FileAccess.file_exists("res://assets/textures/%s_normal.jpg" % entry[1]) or ResourceLoader.exists("res://assets/textures/%s_normal.jpg" % entry[1]) else null
		made.normal_enabled = made.normal_texture != null
		made.albedo_color = Color(entry[3])
		made.roughness = entry[4]
		made.uv1_triplanar = true
		made.uv1_world_triplanar = true
		made.uv1_scale = Vector3.ONE / float(entry[2])
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Art._skins[entry[0]] = made
	for entry: Array in [["c4_lace", "#8d8676", 1.0, 0.0], ["c4_linen", "#d9d4c6", 1.0, 0.0], ["c4_geranium", "#8c2f26", 0.9, 0.0], ["c4_leaf", "#3c4a2c", 0.9, 0.0],
			["c4_clay", "#8a5238", 0.9, 0.0], ["c4_net", "#4a5a52", 1.0, 0.0], ["c4_cork", "#a8865a", 0.95, 0.0], ["c4_rope", "#8d7c5c", 1.0, 0.0], ["c4_hull", "#8c9a98", 0.6, 0.0],
			["c4_ember", "#050505", 1.0, 0.0], ["c4_ash", "#4a4845", 1.0, 0.0], ["c4_trim", "#a29f93", 0.6, 0.0], ["c4_brass", "#8f7440", 0.35, 0.8], ["c4_velvet", "#4a1c1c", 1.0, 0.0],
			["c4_ice", "#b8c8cc", 0.2, 0.0], ["c4_fish", "#8c979a", 0.3, 0.3]]:
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(entry[1])
		made.roughness = entry[2]
		made.metallic = entry[3]
		if entry[0] in ["c4_lace", "c4_linen", "c4_net"]:
			made.cull_mode = BaseMaterial3D.CULL_DISABLED
		Art._skins[entry[0]] = made
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.5, 0.58, 0.6, 0.14)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.roughness = 0.06
	pane.metallic_specular = 0.7
	pane.cull_mode = BaseMaterial3D.CULL_DISABLED
	Art._skins["c4_pane"] = pane
	for id: String in PAINT:
		var base := StandardMaterial3D.new()
		base.albedo_color = Color(PAINT[id][0])
		Art._skins["c4_wall_" + id] = base


static func wall_skin(id: String, fallback: String) -> String:
	return "c4_wall_" + id if PAINT.has(id) else fallback


## Troca a tinta lisa pela gasta. Depois de cada prédio montado.
static func weather(root: Node, id: String, floor_y: float) -> void:
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if piece.material_override in [Art._skins["c4_pane"], Art._skins["c4_lace"], Art._skins["c4_trim"]]:
			# Vidro, renda e caixilho não fazem sombra: a lanterna passa e mostra quem está atrás.
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not PAINT.has(id):
		return
	var plain: Material = Art._skins["c4_wall_" + id]
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if piece.material_override == plain:
			piece.material_override = _worn(id, floor_y)


static func _worn(id: String, floor_y: float) -> ShaderMaterial:
	if not _walls.has(id):
		var look: Array = PAINT[id]
		var made := ShaderMaterial.new()
		made.shader = WALL
		made.set_shader_parameter(&"albedo_tex", Art.map(look[3]))
		made.set_shader_parameter(&"normal_tex", Art.map(look[3], "normal"))
		made.set_shader_parameter(&"under_tex", Art.map("old_planks" if look[3] != "plaster" else "hosp_concrete"))
		made.set_shader_parameter(&"noise_tex", _noise())
		made.set_shader_parameter(&"tint", Color(look[0]))
		made.set_shader_parameter(&"peel", look[1])
		made.set_shader_parameter(&"soot", look[2])
		made.set_shader_parameter(&"base_y", floor_y)
		_walls[id] = made
	return _walls[id]


static func _noise() -> ImageTexture:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.seed = 88
		noise.frequency = 0.02
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


static func reach(b: Builder, far: float) -> void:
	for piece: Node in b.root.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).visibility_range_end = far
		(piece as GeometryInstance3D).visibility_range_end_margin = minf(far * 0.1, 30.0)


# --- janelas ---

## Janela com vidro de verdade: caixilho claro, peitoril e a floreira de sempre. `hole` é o vão da
## frente em que ela entra; quem fecha a passagem é a colisão do vidro.
static func window(b: Builder, hole: Dictionary, y: float, z: float, curtain := "c4_lace", box := true, trim := "c4_trim") -> void:
	var m := Vector3(hole.x, y + hole.y + hole.h * 0.5, z)
	var w: float = hole.w
	var h: float = hole.h
	b.box(Vector3(w, h, 0.012), m, "c4_pane", false)
	b.block(Vector3(w, h, 0.1), Transform3D(Basis.IDENTITY, m))
	for x: float in [-0.5, 0.0, 0.5]:
		b.box(Vector3(0.05, h, 0.06), m + Vector3(x * (w - 0.05), 0, 0), trim, false)
	for lift: float in [-0.5, 0.0, 0.5]:
		b.box(Vector3(w, 0.05, 0.06), m + Vector3(0, lift * (h - 0.05), 0), trim, false)
	b.box(Vector3(w + 0.26, 0.06, 0.26), m + Vector3(0, -h * 0.5 - 0.02, 0.06), trim, false)
	if curtain != "":
		# Duas folhas abertas na mesma medida, e a sanefa.
		for side: float in [-1.0, 1.0]:
			Bedding.curtain(b, m + Vector3(side * w * 0.52, h * 0.52, -0.16), m + Vector3(side * w * 0.3, h * 0.52, -0.16), h * 1.06, curtain, 4)
		Bedding.curtain(b, m + Vector3(-w * 0.52, h * 0.52, -0.13), m + Vector3(w * 0.52, h * 0.52, -0.13), 0.2, curtain, 9)
		b.tube(0.012, w + 0.3, m + Vector3(0, h * 0.53, -0.16), "c4_brass", false, Vector3(0, 0, PI * 0.5), -1.0, 6)
	if box:
		_planter(b, m + Vector3(0, -h * 0.5 - 0.17, 0.24), w)


## Três pés de flor vermelha, sempre três, na mesma distância.
static func _planter(b: Builder, at: Vector3, wide: float) -> void:
	b.box(Vector3(wide, 0.2, 0.2), at, "c4_trim", false)
	for i in range(3):
		_bush(b, at + Vector3((i - 1) * wide * 0.3, 0.12, 0), 0.11, i)


static func _bush(b: Builder, at: Vector3, size: float, seed_value: int) -> void:
	for k in range(9):
		var a := k * 2.4 + seed_value
		var lean := Vector3(sin(a), 0, cos(a)) * size * (0.35 + 0.06 * (k % 3))
		b.box(Vector3(size * 0.75, 0.006, size * 0.55), at + lean + Vector3(0, size * (0.25 + 0.16 * (k % 4)), 0), "c4_leaf", false, Vector3(0.5 * cos(a), a, 0.5 * sin(a)))
		if k % 2 == 0:
			b.tube(size * 0.2, size * 0.16, at + lean * 1.1 + Vector3(0, size * (0.85 + 0.1 * (k % 3)), 0), "c4_geranium", false, Vector3(0.3, a, 0.2), size * 0.12, 6)


## Vaso de barro ao lado de uma porta.
static func pot(b: Builder, at: Vector3) -> void:
	b.tube(0.13, 0.28, at + Vector3(0, 0.14, 0), "c4_clay", false, Vector3.ZERO, 0.17, 12)
	b.tube(0.185, 0.04, at + Vector3(0, 0.28, 0), "c4_clay", false, Vector3.ZERO, -1.0, 12)
	_bush(b, at + Vector3(0, 0.3, 0), 0.2, 1)


# --- por fora ---

static func outside(b: Builder, id: String, y: float, size: Vector3) -> void:
	var front := size.z * 0.5
	if id == "studio":
		_burnt_front(b, y, size)
		return
	var shed := id in ["icehouse", "galpao"]
	# Beiral, calhas e o número da casa.
	b.box(Vector3(size.x + 0.5, 0.12, 0.05), Vector3(0, y + size.y - 0.02, front + 0.46), "c4_trim", false)
	b.tube(0.045, size.y + 0.2, Vector3(size.x * 0.5 - 0.05, y + size.y * 0.5 - 0.1, front + 0.16), "rust", false, Vector3.ZERO, -1.0, 8)
	if shed:
		return
	var step := b.ground(0.0, front + 1.5)
	if id != "cinema":
		for side: float in [-1.0, 1.0]:
			pot(b, Vector3(side * 1.25, b.ground(side * 1.25, front + 0.45), front + 0.45))
	else:
		_marquee(b, y, size)
	# Capacho, alinhado.
	b.box(Vector3(0.8, 0.02, 0.46), Vector3(0, y + 0.01, front + 0.42), "c4_rope", false, Vector3(atan2(y - step, 1.6) * 0.9, 0, 0))
	# Luminária, igual em todas as portas; embaixo da placa.
	var side := PORCH.x if id != "cinema" else -1.35
	b.box(Vector3(0.1, 0.16, 0.05), Vector3(side, y + PORCH.y + 0.02, front + 0.1), "c4_brass", false)
	b.tube(0.02, 0.24, Vector3(side, y + PORCH.y + 0.12, front + 0.22), "c4_brass", false, Vector3(PI * 0.5, 0, 0), -1.0, 6)
	b.tube(0.15, 0.1, Vector3(side, y + PORCH.y + 0.1, front + 0.35), "c4_trim", false, Vector3.ZERO, 0.05, 12)


static func _marquee(b: Builder, y: float, size: Vector3) -> void:
	var front := size.z * 0.5
	b.box(Vector3(size.x * 0.7, 0.34, 2.0), Vector3(0, y + 3.3, front + 1.0), "c4_trim", false)
	b.box(Vector3(size.x * 0.7 - 0.1, 0.22, 0.03), Vector3(0, y + 3.3, front + 2.01), "c4_linen", false)
	b.text("HOJE   O RETRATO   HOJE", Vector3(0, y + 3.3, front + 2.04), 0.0, 60, Color("#1c1712"), 0.004)
	for side: float in [-1.0, 1.0]:
		b.tube(0.03, 2.6, Vector3(side * size.x * 0.3, y + 4.4, front + 0.9), "metal", false, Vector3(0.8, 0, 0), -1.0, 6)
		for k in range(2):
			# Cartazes iguais, dos dois lados da porta.
			var across := side * (2.45 if k == 0 else size.x * 0.5 - 0.7)
			b.box(Vector3(0.9, 1.3, 0.04), Vector3(across, y + 1.7, front + 0.1), "c4_brass", false)
			var poster := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(0.8, 1.2)
			poster.mesh = quad
			poster.material_override = _photo(["lurdes", "moraes", "otavio", "jonas"][k + (2 if side > 0.0 else 0)])
			poster.position = Vector3(across, y + 1.7, front + 0.125)
			poster.visibility_range_end = NEAR
			b.root.add_child(poster)


static func _burnt_front(b: Builder, y: float, size: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in range(16):
		var long := rng.randf_range(0.8, 2.6)
		var at := Vector3(rng.randf_range(-size.x * 0.48, size.x * 0.48), 0, size.z * 0.5 + rng.randf_range(0.7, 2.0))
		if absf(at.x) < 1.4:
			continue
		at.y = b.ground(at.x, at.z) + 0.07
		b.box(Vector3(0.11, 0.11, long), at, "c4_ember", false, Vector3(rng.randf_range(-0.1, 0.1), rng.randf() * TAU, 0))
	# O que sobrou de caibros, por cima do telhado.
	for i in range(5):
		b.box(Vector3(0.12, 2.4, 0.14), Vector3(-size.x * 0.34 + i * size.x * 0.17, y + size.y + 1.5, size.z * 0.18 + 0.2 * (i % 2)), "c4_ember", false, Vector3(0.7 + 0.08 * (i % 3), 0, 0.05 * (i - 2)))


# --- por dentro ---

## Papel de parede ou tábua nas paredes, lambri e rodapé. `gaps` são os vãos da frente.
static func lining(b: Builder, y: float, size: Vector3, skin: String, dado: String, gaps: Array, shallow := 0.0) -> void:
	var fitted := b as Fit
	var was: bool = fitted != null and fitted.on
	if was:
		# As paredes são as construídas, não as do molde.
		size = Fit.real(fitted.id, size)
		fitted.on = false
	var tall := size.y - 0.12
	var inset := 0.1
	# `shallow`: quanto do fundo fica sem forro (a sala do covil).
	var deep := size.z - shallow
	var holes: Array = gaps.map(func(hole: Dictionary) -> Dictionary: return {"x": hole.x, "w": hole.w, "y": hole.y, "h": hole.h, "kind": "open", "trim": "c4_trim"})
	for face: Array in [[size.x, Vector3(0, y, size.z * 0.5 - inset), PI, true], [size.x, Vector3(0, y, -size.z * 0.5 + inset), 0.0, false],
			[deep, Vector3(size.x * 0.5 - inset, y, shallow * 0.5), -PI * 0.5, false], [deep, Vector3(-size.x * 0.5 + inset, y, shallow * 0.5), PI * 0.5, false]]:
		if shallow > 0.0 and is_zero_approx(face[2]):
			continue
		var pose := Transform3D(Basis(Vector3.UP, face[2]), face[1])
		var cuts: Array = []
		if face[3]:
			# Vista de dentro, a frente fica ao contrário.
			cuts = holes.map(func(hole: Dictionary) -> Dictionary: return hole.merged({"x": -float(hole.x)}, true))
		_panel(b, face[0] - 0.2, 0.0, tall, pose, skin, cuts, 0.014)
		if dado != "":
			_panel(b, face[0] - 0.2, 0.0, 0.92, pose, dado, cuts, 0.03)
			_rail(b, face[0] - 0.2, 0.94, pose, cuts)
		_rail(b, face[0] - 0.2, 0.06, pose, cuts)
	if was:
		fitted.on = true


static func _panel(b: Builder, long: float, low: float, high: float, pose: Transform3D, skin: String, cuts: Array, thick: float) -> void:
	var edges: Array = cuts.duplicate()
	edges.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.x < q.x)
	var x := -long * 0.5
	var piece := func(from: float, to: float, bottom: float, top: float) -> void:
		if to - from > 0.03 and top - bottom > 0.03:
			b.add(_flat(Vector2(to - from, top - bottom)), pose * Transform3D(Basis.IDENTITY, Vector3((from + to) * 0.5, (bottom + top) * 0.5, thick)), skin)
	for hole: Dictionary in edges:
		var left: float = hole.x - hole.w * 0.5
		piece.call(x, left, low, high)
		piece.call(left, left + hole.w, low, minf(high, hole.y))
		piece.call(left, left + hole.w, minf(high, hole.y + hole.h), high)
		x = left + hole.w
	piece.call(x, long * 0.5, low, high)


static func _flat(size: Vector2) -> Mesh:
	var mesh := QuadMesh.new()
	mesh.size = size
	var tool := SurfaceTool.new()
	tool.create_from(mesh, 0)
	tool.deindex()
	var arrays := tool.commit_to_arrays()
	var clean := []
	clean.resize(Mesh.ARRAY_MAX)
	clean[Mesh.ARRAY_VERTEX] = arrays[Mesh.ARRAY_VERTEX]
	clean[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, clean)
	return out


static func _rail(b: Builder, long: float, lift: float, pose: Transform3D, cuts: Array) -> void:
	var edges: Array = cuts.filter(func(hole: Dictionary) -> bool: return hole.y < lift and hole.y + hole.h > lift)
	edges.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.x < q.x)
	var x := -long * 0.5
	for stop: float in edges.map(func(hole: Dictionary) -> float: return hole.x - hole.w * 0.5) + [long * 0.5]:
		if stop - x > 0.05:
			var at := pose * Transform3D(Basis.IDENTITY, Vector3((x + stop) * 0.5, lift, 0.04))
			b.box(Vector3(stop - x, 0.09, 0.05), at.origin, "c4_trim", false, at.basis.get_euler())
		for hole: Dictionary in edges:
			if is_equal_approx(hole.x - hole.w * 0.5, stop):
				x = hole.x + hole.w * 0.5


## Retratos da família: mesma moldura, mesma altura, mesma distância. `who` são arquivos de
## textures/porto; a frente olha para `out`.
static func portraits(b: Builder, from: Vector3, step: Vector3, out: float, who: Array) -> void:
	var fitted := b as Fit
	var was: bool = fitted != null and fitted.on
	var last := from + step * (who.size() - 1)
	if was:
		from = fitted.fit(from)
		last = fitted.fit(last)
		fitted.on = false
	# Na parede encolhida cabem menos, sempre na mesma distância.
	var count := mini(who.size(), int(from.distance_to(last) / 0.8) + 1)
	for i in range(count):
		var at := from.lerp(last, float(i) / maxi(count - 1, 1))
		b.box(Vector3(0.54, 0.66, 0.022), at, "wood_dark", false, Vector3(0, out, 0))
		b.box(Vector3(0.47, 0.59, 0.006), at + Vector3(0, 0, 0.011).rotated(Vector3.UP, out), "c4_linen", false, Vector3(0, out, 0))
		var print_node := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.37, 0.475)
		print_node.mesh = quad
		print_node.material_override = _photo(who[i])
		print_node.position = at + Vector3(0, 0, 0.0165).rotated(Vector3.UP, out)
		print_node.rotation.y = out
		print_node.visibility_range_end = CLOSE
		b.root.add_child(print_node)
	if was:
		fitted.on = true


static var _photos: Dictionary = {}


static func _photo(who: String) -> StandardMaterial3D:
	if not _photos.has(who):
		var made := StandardMaterial3D.new()
		made.albedo_texture = Art.texture("res://assets/textures/porto/retrato_%s.jpg" % who)
		made.albedo_color = Color(1.5, 1.42, 1.25)
		made.roughness = 0.5
		# Mais perto do rosto do que na vitrine.
		made.uv1_scale = Vector3(0.9, 0.9, 1)
		made.uv1_offset = Vector3(0.05, 0.06, 0)
		_photos[who] = made
	return _photos[who]


## Mesa com toalha passada: cai reta e igual dos quatro lados.
static func tablecloth(b: Builder, at: Vector3, size: Vector2, skin := "c4_plaid") -> void:
	b.box(Vector3(size.x + 0.06, 0.012, size.y + 0.06), at + Vector3(0, 0.006, 0), skin, false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(size.x + 0.06, 0.24, 0.01), at + Vector3(0, -0.11, side * (size.y * 0.5 + 0.03)), skin, false)
		b.box(Vector3(0.01, 0.24, size.y + 0.06), at + Vector3(side * (size.x * 0.5 + 0.03), -0.11, 0), skin, false)


static func plate(b: Builder, at: Vector3) -> void:
	b.tube(0.1, 0.014, at + Vector3(0, 0.008, 0), "white", false, Vector3.ZERO, 0.12, 16)


static func cup(b: Builder, at: Vector3) -> void:
	b.tube(0.07, 0.01, at + Vector3(0, 0.005, 0), "white", false, Vector3.ZERO, -1.0, 12)
	b.tube(0.03, 0.06, at + Vector3(0, 0.04, 0), "white", false, Vector3.ZERO, 0.04, 10)


static func inside(b: Builder, id: String, y: float, size: Vector3, gaps: Array) -> void:
	match id:
		"lanchonete": _diner(b, y, size, gaps)
		"farmacia": _pharmacy(b, y, size, gaps)
		"delegacia": _station(b, y, size, gaps)
		"jonas": _jonas(b, y, size, gaps)
		"nico": _nico(b, y, size, gaps)
		"cinema": _cinema(b, y, size, gaps)
		"studio": _studio(b, y, size)
		"icehouse": _icehouse(b, y, size, gaps)
		"galpao": _nets(b, y, size, gaps)


static func _diner(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "c4_ochre", "c4_panel", gaps)
	# Três mesas, a mesma toalha, o mesmo açucareiro, no mesmo canto.
	for x: float in [-4.4, 0.0, 4.4]:
		tablecloth(b, Vector3(x, y + 0.777, 3.0), Vector2(1.2, 0.8))
		for side: float in [-1.0, 1.0]:
			if not (x > 4.0 and side > 0.0):
				cup(b, Vector3(x - side * 0.3, y + 0.79, 3.0 + side * 0.2))
			b.box(Vector3(1.2, 0.62, 0.08), Vector3(x, y + 0.72, 3.0 + side * 1.07), "paint_red", false)
			b.box(Vector3(1.24, 0.05, 0.1), Vector3(x, y + 1.05, 3.0 + side * 1.07), "c4_brass", false)
		b.tube(0.035, 0.11, Vector3(x - 0.42, y + 0.845, 3.0), "c4_linen", false, Vector3.ZERO, 0.03, 10)
		b.tube(0.032, 0.02, Vector3(x - 0.42, y + 0.91, 3.0), "chrome", false, Vector3.ZERO, -1.0, 10)
	# Balcão: friso, bancos redondos, e a prateleira de xícaras voltadas para o mesmo lado.
	for i in range(8):
		b.box(Vector3(0.03, 0.9, 0.02), Vector3(-4.4 + i * 0.9, y + 0.5, -1.18), "c4_brass", false)
	for i in range(4):
		var at := Vector3(-4.0 + i * 1.3, y, -0.72)
		if absf(at.x + 3.4) > 0.5 and absf(at.x - 1.6) > 0.3:
			b.tube(0.17, 0.07, at + Vector3(0, 0.7, 0), "paint_red", false)
			b.tube(0.03, 0.66, at + Vector3(0, 0.34, 0), "chrome", false, Vector3.ZERO, -1.0, 8)
			b.tube(0.16, 0.03, at + Vector3(0, 0.015, 0), "chrome", false)
	b.prop("remanso/CashRegister_01", Vector3(0.9, y + 1.075, -1.5), 0.0, 0.5)
	for lift: float in [1.55, 2.0]:
		b.box(Vector3(4.6, 0.04, 0.26), Vector3(-1.2, y + lift, -5.72), "c4_trim", false)
		for i in range(11):
			if lift < 1.6:
				cup(b, Vector3(-3.3 + i * 0.42, y + lift + 0.02, -5.72))
			else:
				b.tube(0.1, 0.012, Vector3(-3.3 + i * 0.42, y + lift + 0.12, -5.78), "white", false, Vector3(1.35, 0, 0), 0.11, 14)
	b.prop("hospital/wall_clock", Vector3(3.0, y + 2.5, -5.86), 0.0, 0.34)
	b.prop("vila/carrot_cake", Vector3(-3.0, y + 1.08, -1.5), 0.4, 0.26)
	b.tube(0.17, 0.02, Vector3(-3.0, y + 1.075, -1.5), "white", false)
	# O lugar de Jonas: a única mesa vazia com flor.
	_bush(b, Vector3(4.4, y + 0.93, 3.0), 0.1, 2)
	b.tube(0.035, 0.14, Vector3(4.4, y + 0.86, 3.0), "white", false, Vector3.ZERO, 0.025, 10)
	portraits(b, Vector3(-6.37, y + 1.85, -3.0), Vector3(0, 0, 1.15), PI * 0.5, ["lurdes", "moraes", "jonas", "otavio", "lurdes", "jonas"])


static func _pharmacy(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "c4_green", "c4_panel", gaps)
	# Potes na mesma ordem em todas as prateleiras, com rótulo.
	for h: float in [0.5, 1.1, 1.7, 2.3]:
		for i in range(18):
			b.box(Vector3(0.07, 0.05, 0.002), Vector3(-4.2 + i * 0.5, y + h + 0.1, -4.535), "paper", false)
	for x: float in [-4.55, -1.5, 1.5, 4.55]:
		b.box(Vector3(0.05, 2.4, 0.36), Vector3(x, y + 1.25, -4.62), "wood", false)
	b.box(Vector3(9.3, 0.14, 0.42), Vector3(0, y + 2.68, -4.62), "wood", false)
	b.box(Vector3(1.4, 0.3, 0.44), Vector3(2.0, y + 1.19, -0.8), "glass", false)
	b.box(Vector3(1.44, 0.03, 0.48), Vector3(2.0, y + 1.35, -0.8), "c4_brass", false)
	for i in range(4):
		b.tube(0.03, 0.12, Vector3(1.5 + i * 0.32, y + 1.42, -0.8), ["c4_clay", "paint_green", "white", "c4_clay"][i], false, Vector3.ZERO, 0.025, 8)
	b.prop("hospital/chemistry_set", Vector3(-2.4, y + 1.05, -0.75), 0.5, 0.42)
	b.prop("hospital/office_notepads", Vector3(-0.5, y + 1.05, -0.7), 0.1, 0.3)
	# A balança de pesar gente.
	b.box(Vector3(0.42, 0.06, 0.5), Vector3(4.6, y + 0.03, 3.42), "c4_trim", false)
	b.tube(0.16, 0.05, Vector3(4.6, y + 1.62, 3.0), "c4_brass", false, Vector3(PI * 0.5, 0, 0))
	for x: float in [-5.1, -2.5]:
		Farm.aged(b.prop("painted_wooden_chair_01", Vector3(x, y, 4.1), PI, 0.95, Vector3(0.5, 0.9, 0.5)))
	pot(b, Vector3(-4.3, y, 4.3))
	b.prop("fazenda/mantel_clock_01", Vector3(-2.85, y + 1.05, -0.8), 0.0, 0.34)
	portraits(b, Vector3(-6.37, y + 1.85, -2.6), Vector3(0, 0, 1.2), PI * 0.5, ["otavio", "lurdes", "jonas", "moraes"])
	portraits(b, Vector3(6.37, y + 1.85, -1.4), Vector3(0, 0, 1.2), -PI * 0.5, ["jonas", "otavio", "lurdes"])


static func _station(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "plaster", "c4_wall_delegacia", gaps)
	Farm.aged(b.prop("remanso/metal_office_desk", Vector3(4.4, y, 1.6), -PI * 0.5, 2.0, Vector3(1.0, 0.8, 2.0)))
	b.prop("hospital/drawer_cabinet", Vector3(-1.4, y, -5.05), 0.0, 1.5, Vector3(0.9, 1.5, 0.45))
	b.prop("vila/vintage_radio_transceiver", Vector3(4.5, y + 0.64, 1.0), -PI * 0.5, 0.45)
	b.prop("hospital/binder_notebook", Vector3(4.3, y + 0.64, 1.9), -1.2, 0.34)
	b.prop("world/SchoolChair_01", Vector3(0.4, y, 0.75), 0.0, 0.95)
	for i in range(3):
		Farm.aged(b.prop("painted_wooden_chair_01", Vector3(-5.9, y, 1.0 + i * 0.9), PI * 0.5, 0.95, Vector3(0.5, 0.9, 0.5)))
	# Quadro de avisos: folhas da mesma medida, nenhuma torta.
	b.box(Vector3(0.03, 1.0, 1.9), Vector3(6.36, y + 1.7, 1.6), "c4_cork", false)
	for i in range(8):
		b.box(Vector3(0.006, 0.3, 0.21), Vector3(6.34, y + 1.95 - 0.46 * (i / 4), 0.95 + (i % 4) * 0.42), "paper", false)
	# Cela: cama feita, manta dobrada.
	Bedding.pad(b, Vector3(1.8, 0.1, 0.66), Vector3(-5.0, y + 0.42, -4.9), 0.0, "c4_stripe")
	b.box(Vector3(0.42, 0.12, 0.5), Vector3(-5.6, y + 0.58, -4.9), "c4_linen", false)
	b.prop("hospital/metal_trash_can", Vector3(2.3, y, -5.0), 0.3, 0.6)
	b.prop("hospital/wall_clock", Vector3(0.2, y + 2.55, -5.38), 0.0, 0.34)
	portraits(b, Vector3(-6.37, y + 1.9, 1.0), Vector3(0, 0, 1.1), PI * 0.5, ["moraes", "jonas", "lurdes", "otavio"])


static func _jonas(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "c4_ochre", "", gaps)
	# A cozinha de uma casa em que tudo foi lavado.
	b.box(Vector3(2.44, 0.04, 0.64), Vector3(4.4, y + 0.92, -4.5), "wood_dark", false)
	b.box(Vector3(0.5, 0.02, 0.38), Vector3(4.0, y + 0.93, -4.5), "metal", false)
	b.tube(0.014, 0.26, Vector3(4.0, y + 1.06, -4.66), "chrome", false, Vector3.ZERO, -1.0, 8)
	for i in range(3):
		b.box(Vector3(0.74, 0.7, 0.02), Vector3(3.6 + i * 0.8, y + 0.48, -4.19), "c4_panel", false)
	b.box(Vector3(2.4, 0.6, 0.32), Vector3(4.4, y + 1.95, -4.72), "c4_panel", false)
	b.prop("vila/pot_enamel_01", Vector3(-4.6, y + 0.98, -3.8), 0.4, 0.28)
	Farm.aged(b.prop("fazenda/painted_wooden_cabinet", Vector3(-1.9, y, -4.5), 0.0, 1.5, Vector3(1.15, 1.5, 0.55)))
	# Cama de casal feita de um lado só.
	Bedding.pad(b, Vector3(0.9, 0.16, 1.9), Vector3(-5.0, y + 0.5, 2.6), 0.0, "c4_linen")
	b.box(Vector3(0.94, 0.05, 1.3), Vector3(-5.0, y + 0.6, 2.85), "c4_floral", false)
	b.box(Vector3(0.6, 0.1, 0.36), Vector3(-5.0, y + 0.64, 1.9), "c4_linen", false)
	Farm.aged(b.prop("fazenda/painted_wooden_nightstand", Vector3(-6.0, y, 1.3), PI * 0.5, 0.62, Vector3(0.5, 0.6, 0.5)))
	b.prop("vila/vintage_oil_lamp", Vector3(-6.0, y + 0.6, 1.3), 0.0, 0.42)
	b.prop("vila/vintage_suitcase", Vector3(5.5, y + 0.26, 3.6), 0.2, 0.46)
	# Três cadeiras no lugar; a quarta é a da prova.
	for seat: Array in [[-1.45, 0.42, PI], [-0.55, 0.42, PI], [-1.0, -1.62, 0.0]]:
		Farm.aged(b.prop("painted_wooden_chair_01", Vector3(seat[0], y, seat[1]), seat[2], 0.95))
	b.box(Vector3(2.6, 0.012, 1.8), Vector3(-4.6, y + 0.036, 0.0), "c4_plaid", false)
	# A marca de um quadro tirado, entre os outros.
	portraits(b, Vector3(-2.2, y + 1.85, -4.885), Vector3(0.9, 0, 0), 0.0, ["jonas"])
	portraits(b, Vector3(1.2, y + 1.85, -4.885), Vector3(0.9, 0, 0), 0.0, ["jonas"])
	b.box(Vector3(0.54, 0.66, 0.004), Vector3(0.5, y + 1.85, -4.884), "c4_clean", false)


static func _nico(b: Builder, y: float, _size: Vector3, gaps: Array) -> void:
	lining(b, y, _size, "planks", "", gaps)
	# A única casa bagunçada: caixas, livros, fitas de filme penduradas.
	b.prop("hospital/Shelf_01", Vector3(5.6, y, 1.6), -PI * 0.5, 2.0, Vector3(0.3, 2.0, 1.0))
	for i in range(7):
		Bedding.books(b, Vector3(5.55, y + 0.5 + 0.42 * (i % 4), 1.3 + 0.5 * (i % 2)), PI * 0.5, 3 + i % 3)
	Bedding.bedding(b, Vector3(4.6, y, -2.6), 0.0, 0.45, 0.5, 1.9, 7, 1)
	b.prop("hospital/cardboard_box_01", Vector3(0.0, y, 3.8), 0.4, 0.5)
	b.prop("hospital/cardboard_box_01", Vector3(0.7, y, 3.7), -0.3, 0.44)
	b.prop("vila/wooden_stool_01", Vector3(2.0, y, 3.3), 0.2, 0.46)
	b.prop("vila/vintage_oil_lamp", Vector3(1.66, y + 0.79, 2.8), 0.0, 0.4)
	for i in range(9):
		# Tiras de filme no varal do quarto escuro.
		b.box(Vector3(0.035, 0.42 + 0.06 * (i % 4), 0.002), Vector3(-5.3 + i * 0.2 + (1.9 if i > 4 else 0.0), y + 1.66 - 0.03 * (i % 4), -3.2), "c4_ember", false, Vector3(0, 0.2 * (i % 3), 0))
	for i in range(6):
		b.tube(0.05, 0.2, Vector3(-5.25 + i * 0.16, y + 1.0, 3.6), ["c4_clay", "glass", "white"][i % 3], false, Vector3.ZERO, 0.03, 9)
	b.box(Vector3(0.9, 0.05, 0.3), Vector3(-2.2, y + 1.5, 4.3), "wood", false)
	b.box(Vector3(0.24, 0.5, 0.24), Vector3(-1.98, y + 1.15, -4.0), "black", false)
	b.tube(0.05, 0.3, Vector3(-1.98, y + 1.5, -4.0), "chrome", false)


static func _cinema(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "c4_rose", "c4_velvet", gaps, 9.1)
	# Cortinas da tela, corredor e luminárias de parede.
	for side: float in [-1.0, 1.0]:
		Bedding.curtain(b, Vector3(-2.6 + side * 3.3, y + 4.4, -2.7), Vector3(-2.6 + side * 2.2, y + 4.4, -2.7), 3.5, "c4_velvet", 5)
	Bedding.curtain(b, Vector3(-6.0, y + 4.5, -2.66), Vector3(0.8, y + 4.5, -2.66), 0.6, "c4_velvet", 8)
	b.box(Vector3(1.5, 0.014, 9.4), Vector3(-0.6, y + 0.037, 2.0), "c4_velvet", false)
	for row in range(4):
		for x: float in [-4.6, 3.4]:
			for k in range(7):
				b.box(Vector3(0.06, 0.3, 0.5), Vector3(x - 2.7 + k * 0.9, y + 0.56, 5.18 - row * 1.5), "wood_dark", false)
	b.box(Vector3(2.7, 0.05, 1.5), Vector3(2.8, y + 1.07, 9.9), "c4_brass", false)
	for i in range(3):
		b.tube(0.02, 1.0, Vector3(-1.6 + i * 1.2, y + 0.5, 8.0), "c4_brass", false, Vector3.ZERO, -1.0, 8)
		b.tube(0.14, 0.03, Vector3(-1.6 + i * 1.2, y + 0.015, 8.0), "c4_brass", false)
		if i < 2:
			Mine.wire(b, Vector3(-1.6 + i * 1.2, y + 0.95, 8.0), Vector3(-0.4 + i * 1.2, y + 0.95, 8.0), 0.18)
	pot(b, Vector3(-8.0, y, 11.6))
	pot(b, Vector3(8.0, y, 7.5))


static func _studio(b: Builder, y: float, size: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(34):
		# Cinza e carvão, com o caminho livre no meio.
		var at := Vector3(rng.randf_range(0.2, 6.4), y + 0.04, rng.randf_range(0.6, 8.2))
		if absf(at.x - 3.9) < 0.8 or absf(at.x) < 1.0:
			continue
		b.box(Vector3(rng.randf_range(0.08, 0.3), 0.05, rng.randf_range(0.1, 0.5)), at, ["c4_ember", "c4_ash"][i % 2], false, Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0))
	for i in range(4):
		b.box(Vector3(0.16, 0.16, 4.6), Vector3(1.4 + i * 1.5, y + 2.7 - 0.24 * (i % 2), 4.4), "c4_ember", false, Vector3(0.18 * (i % 2), 0.08 * i, 0))
	# Câmeras de estúdio derretidas e molduras sem foto.
	for i in range(5):
		b.box(Vector3(0.4, 0.52, 0.03), Vector3(6.3 - 0.06 * i, y + 0.3, 4.4 + i * 0.16), "c4_ember", false, Vector3(0.12 * i, PI * 0.5 + 0.1 * i, 0))
	b.box(Vector3(0.3, 0.3, 0.3), Vector3(5.6, y + 0.9, 7.4), "c4_ember", false, Vector3(0.3, 0.4, 0.2))
	for i in range(3):
		b.tube(0.02, 1.0, Vector3(5.6 + sin(i * 2.1) * 0.24, y + 0.42, 7.4 + cos(i * 2.1) * 0.24), "c4_ember", false, Vector3(cos(i * 2.1) * -0.4, 0, sin(i * 2.1) * 0.4), -1.0, 6)


static func _icehouse(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "c4_tile", "", gaps, 9.1)
	# Peixe no gelo, todos com a cabeça para o mesmo lado.
	for i in range(4):
		var z := 11.0 - i * 2.2
		b.box(Vector3(1.34, 0.05, 0.84), Vector3(6.6, y + 0.85, z), "c4_ice", false)
		for k in range(5):
			fish(b, Vector3(6.1 + k * 0.25, y + 0.91, z), 0.0, 0.5)
	for i in range(7):
		# Ganchos em fila, e o que pende de alguns.
		b.tube(0.012, 0.3, Vector3(-5.5 + i * 1.5, y + 3.25, 0.0), "chrome", false, Vector3(0.3, 0, 0), -1.0, 6)
		if i in [1, 2, 4]:
			fish(b, Vector3(-5.5 + i * 1.5, y + 2.55, 0.0), 0.0, 1.1, true)
	for i in range(3):
		b.box(Vector3(1.0, 0.34, 0.6), Vector3(-7.6, y + 0.17 + 0.35 * i, 2.4), "planks", i == 0)
	b.prop("world/metal_jerrycan", Vector3(-3.9, y + 0.9, 5.3), 0.2, 0.44)
	b.box(Vector3(0.5, 0.02, 0.34), Vector3(-5.6, y + 0.92, 5.0), "c4_trim", false)
	for x: float in [-3.0, 3.0]:
		for i in range(6):
			# Cortina de tiras do frigorífico.
			b.box(Vector3(0.14, 2.3, 0.006), Vector3(x * 0.0 + 4.55 + i * 0.16 * signf(x), y + 1.3, -4.86), "c4_pane", false)


static func fish(b: Builder, at: Vector3, yaw: float, long: float, hung := false) -> void:
	var turn := Vector3(0, yaw, 0) if not hung else Vector3(-PI * 0.5, yaw, 0)
	var way := Basis.from_euler(turn)
	b.tube(long * 0.11, long * 0.5, at + way * Vector3(0, 0, long * 0.05), "c4_fish", false, Vector3(turn.x + PI * 0.5, yaw, 0), long * 0.04, 8)
	b.tube(long * 0.04, long * 0.24, at + way * Vector3(0, 0, -long * 0.3), "c4_fish", false, Vector3(turn.x + PI * 0.5, yaw, 0), long * 0.11, 8)
	b.box(Vector3(0.01, long * 0.2, long * 0.14), at + way * Vector3(0, 0, long * 0.38), "c4_fish", false, turn)


static func _nets(b: Builder, y: float, size: Vector3, gaps: Array) -> void:
	lining(b, y, size, "planks", "", gaps)
	# Redes penduradas em ordem, com as boias na mesma altura.
	for i in range(3):
		net(b, Vector3(-5.5, y + 2.6, -5.6 + i * 2.6), Vector3(-5.5, y + 2.6, -3.5 + i * 2.6), 2.2, i)
	Bedding.lump(b, Vector3(2.0, 0.55, 1.4), Vector3(-3.6, y + 0.4, -3.6), 0.2, "c4_net", 5)
	for i in range(6):
		b.tube(0.06, 0.12, Vector3(-4.4 + i * 0.3, y + 0.72 - 0.05 * absf(i - 2.5), -3.3), "c4_cork", false, Vector3(0, 0.5 * i, PI * 0.5), -1.0, 9)
	for i in range(5):
		b.tube(0.16, 0.05, Vector3(4.6, y + 1.9, 4.9 + 0.0 * i) + Vector3(0, -0.06 * i, 0.07 * i), "c4_rope", false, Vector3(0, 0, PI * 0.5), -1.0, 14)
	b.prop("world/lifebuoy", Vector3(5.86, y + 1.5, 1.2), -PI * 0.5, 0.8)
	b.prop("hospital/metal_tool_chest", Vector3(4.6, y + 0.9, -6.5), 0.1, 0.5)
	b.prop("vila/wooden_ladder", Vector3(-5.2, y, 6.2), 0.3, 1.4)
	for i in range(3):
		_crab_pot(b, Vector3(2.45 + i * 0.72, y, 6.7))
		_crab_pot(b, Vector3(2.45 + i * 0.72, y + 0.42, 6.7))


## Rede pendurada entre dois pontos: malha de fios, com barriga.
static func net(b: Builder, a: Vector3, c: Vector3, drop: float, seed_value: int) -> void:
	var across := int(a.distance_to(c) / 0.22)
	var down := int(drop / 0.22)
	var knot := func(i: int, k: int) -> Vector3:
		var u := float(i) / across
		var v := float(k) / down
		var out := (c - a).normalized().cross(Vector3.UP)
		return a.lerp(c, u) + Vector3.DOWN * (drop * v + 0.16 * sin(u * PI) * v) + out * 0.09 * sin(u * 5.0 + seed_value + v * 2.0) * v
	for i in range(across + 1):
		for k in range(down + 1):
			var here: Vector3 = knot.call(i, k)
			if i < across and k < down:
				_thread(b, here, knot.call(i + 1, k + 1))
				_thread(b, knot.call(i + 1, k), knot.call(i, k + 1))
	for i in range(across / 2):
		b.tube(0.04, 0.09, knot.call(i * 2, down), "c4_cork", false, Vector3(0, 0, PI * 0.5), -1.0, 7)


static func _thread(b: Builder, a: Vector3, c: Vector3) -> void:
	var way := (c - a).normalized()
	var side := way.cross(Vector3(way.z, 0, -way.x).normalized() if Vector2(way.x, way.z).length() > 0.05 else Vector3.RIGHT).normalized() * 0.005
	b.quad(a - side, a + side, c + side, c - side, "c4_net")


static func _crab_pot(b: Builder, at: Vector3) -> void:
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.26, 0.26]:
			b.box(Vector3(0.03, 0.4, 0.03), at + Vector3(x, 0.2, z), "planks", false)
	for lift: float in [0.02, 0.2, 0.39]:
		for z: float in [-0.26, 0.26]:
			b.box(Vector3(0.64, 0.025, 0.025), at + Vector3(0, lift, z), "planks", false)
		for x: float in [-0.3, 0.3]:
			b.box(Vector3(0.025, 0.025, 0.55), at + Vector3(x, lift, 0), "planks", false)
	for x in range(5):
		b.box(Vector3(0.012, 0.38, 0.5), at + Vector3(-0.24 + x * 0.12, 0.2, 0), "c4_net", false)


## Vestido no cabide: ombros estreitos, saia com pregas.
static func gown(b: Builder, at: Vector3, yaw: float, skin: String) -> void:
	var along := Vector3(cos(yaw), 0, -sin(yaw))
	for front: float in [-0.05, 0.05]:
		var out := Vector3(sin(yaw), 0, cos(yaw)) * front
		Bedding.curtain(b, at + out - along * 0.17, at + out + along * 0.17, 0.5, skin, 3)
		Bedding.curtain(b, at + out - along * 0.24 + Vector3.DOWN * 0.48, at + out + along * 0.24 + Vector3.DOWN * 0.48, 0.66, skin, 6)
	b.box(Vector3(0.4, 0.02, 0.02), at + Vector3(0, 0.01, 0), "wood", false, Vector3(0, yaw, 0))


# --- ruas e cais ---

## Calçamento que acompanha o chão, do meio da rua para os lados.
static func street(b: Builder, x: float, from: float, to: float, wide: float) -> void:
	var z := from
	while z < to:
		var next := minf(z + 2.0, to)
		for k in range(4):
			var left := x - wide * 0.5 + wide * 0.25 * k
			var right := left + wide * 0.25
			# A rua é abaulada, e o meio-fio fica rente ao mato.
			var lift := func(at: float, along: float) -> Vector3:
				var off: float = absf(at - x) / (wide * 0.5)
				return Vector3(at, b.ground(at, along) + 0.045 + 0.04 * (1.0 - off * off), along)
			b.quad(lift.call(left, z), lift.call(right, z), lift.call(right, next), lift.call(left, next), "c4_cobble")
		z = next
	for side: float in [-1.0, 1.0]:
		z = from
		while z < to:
			var at := x + side * wide * 0.5
			var here := b.ground(at, z + 1.0)
			var tip := b.ground(at, z + 2.0) - b.ground(at, z)
			b.box(Vector3(0.18, 0.2, 1.97), Vector3(at, here + 0.03, z + 1.0), "concrete", false, Vector3(-atan2(tip, 2.0), 0, 0))
			z += 2.0


## Postes do mesmo modelo, à mesma distância, com um fio de ponta a ponta.
static func lamps(b: Builder, x: float, from: float, to: float, side: float) -> void:
	var last := Vector3.INF
	var z := from
	while z <= to:
		var at := Vector3(x, b.ground(x, z), z)
		b.prop("world/street_lamp_01", at, PI * 0.5 * side, 4.3, Vector3(0.24, 4.0, 0.24))
		var top := at + Vector3(0, 4.15, 0)
		if last.is_finite():
			Mine.wire(b, last, top, 0.35)
		last = top
		z += 20.0


## Correntinha baixa na beira do canal: frades brancos, todos da mesma altura.
static func chain(b: Builder, path: Array) -> void:
	for i in range(path.size()):
		var at: Vector3 = path[i]
		b.tube(0.07, 0.62, at + Vector3(0, 0.31, 0), "c4_trim", false, Vector3.ZERO, 0.055, 9)
		b.tube(0.075, 0.05, at + Vector3(0, 0.62, 0), "rust", false, Vector3.ZERO, 0.03, 9)
		if i > 0 and at.distance_to(path[i - 1]) < 5.5:
			Mine.wire(b, path[i - 1] + Vector3(0, 0.54, 0), at + Vector3(0, 0.54, 0), 0.16)


## Roupa no varal, por tamanho.
static func washing(b: Builder, a: Vector3, c: Vector3, seed_value: int) -> void:
	for end: Vector3 in [a, c]:
		b.tube(0.045, 2.1, Vector3(end.x, b.ground(end.x, end.z) + 1.05, end.z), "planks", true, Vector3.ZERO, -1.0, 8)
	var top := maxf(b.ground(a.x, a.z), b.ground(c.x, c.z)) + 2.0
	var p := Vector3(a.x, top, a.z)
	var q := Vector3(c.x, top, c.z)
	Mine.wire(b, p, q, 0.06)
	for i in range(6):
		var u := 0.08 + i * 0.15
		Bedding.curtain(b, p.lerp(q, u), p.lerp(q, u + 0.11), 0.5 + 0.09 * i, ["c4_linen", "c4_stripe", "c4_linen", "c4_floral", "c4_linen", "c4_stripe"][(i + seed_value) % 6], i)


## Barco de pesca de madeira, com cabine. Origem na linha d'água; a proa olha para +X.
static func boat(b: Builder, at: Vector3, yaw: float, skin: String, seed_value: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var ring := func(k: int, high: bool) -> Vector2:
		# Meia largura e fundo, da popa à proa.
		var u := k / 10.0
		return Vector2(1.15 * pow(maxf(0.0, 1.0 - pow(maxf(0.0, u - 0.35) / 0.65, 2.2)), 0.6) * (1.0 if high else 0.62), (0.72 + 0.45 * u * u) if high else -0.55)
	for k in range(10):
		var x0 := -3.2 + k * 0.64
		var x1 := x0 + 0.64
		for side: float in [-1.0, 1.0]:
			var a0: Vector2 = ring.call(k, true)
			var a1: Vector2 = ring.call(k + 1, true)
			var c0: Vector2 = ring.call(k, false)
			var c1: Vector2 = ring.call(k + 1, false)
			var p := [Vector3(x0, a0.y, side * a0.x), Vector3(x1, a1.y, side * a1.x), Vector3(x1, c1.y, side * c1.x), Vector3(x0, c0.y, side * c0.x)]
			for i in range(4):
				p[i] = at + turn * (p[i] as Vector3)
			if side > 0.0:
				b.quad(p[1], p[0], p[3], p[2], skin)
				b.quad(p[0], p[1], p[2], p[3], "planks")
			else:
				b.quad(p[0], p[1], p[2], p[3], skin)
				b.quad(p[1], p[0], p[3], p[2], "planks")
			var mid: Vector3 = (p[0] + p[1]) * 0.5
			var way: Vector3 = p[1] - p[0]
			b.box(Vector3(way.length() + 0.03, 0.07, 0.1), mid, "c4_trim", false, Vector3(0, atan2(-way.z, way.x), atan2(way.y, Vector2(way.x, way.z).length())))
	var put := func(size: Vector3, where: Vector3, what: String) -> void:
		b.box(size, at + turn * where, what, false, Vector3(0, yaw, 0))
	put.call(Vector3(0.1, 1.27, 2.3), Vector3(-3.2, 0.08, 0), skin)
	put.call(Vector3(5.4, 0.06, 1.9), Vector3(-0.5, 0.25, 0), "planks")
	put.call(Vector3(1.5, 1.5, 1.4), Vector3(0.4, 1.0, 0), "c4_trim")
	put.call(Vector3(1.52, 0.42, 1.2), Vector3(0.4, 1.35, 0), "glass")
	put.call(Vector3(1.9, 0.08, 1.7), Vector3(0.4, 1.8, 0), skin)
	b.tube(0.05, 3.4, at + turn * Vector3(-0.7, 1.9, 0), "planks", false, Vector3.ZERO, 0.035, 8)
	Mine.wire(b, at + turn * Vector3(-0.7, 3.5, 0), at + turn * Vector3(3.0, 1.1, 0), 0.1)
	Mine.wire(b, at + turn * Vector3(-0.7, 3.5, 0), at + turn * Vector3(-3.1, 0.8, 0), 0.1)
	Bedding.lump(b, Vector3(1.1, 0.35, 0.9), at + turn * Vector3(-2.0, 0.4, 0), yaw, "c4_net", seed_value)


static func bollard(b: Builder, at: Vector3) -> void:
	b.tube(0.13, 0.42, at + Vector3(0, 0.21, 0), "rust", false, Vector3.ZERO, 0.11, 12)
	b.tube(0.17, 0.07, at + Vector3(0, 0.44, 0), "rust", false, Vector3.ZERO, -1.0, 12)
	for i in range(3):
		b.tube(0.15, 0.045, at + Vector3(0, 0.12 + i * 0.05, 0), "c4_rope", false, Vector3.ZERO, -1.0, 12)
