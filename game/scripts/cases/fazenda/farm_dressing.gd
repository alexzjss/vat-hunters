## O acabamento do casarão: casa de fazenda decadente, tábua branca descascando por fora
## e papel de parede manchado por dentro. Só aparência: vãos, portas e colisões das
## paredes continuam sendo de farm_map.gd.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Map := preload("res://scripts/cases/fazenda/farm_map.gd")

## nome -> [arquivo, metros por repetição, cor, rugosidade]. Os mapas vêm de tools/fazenda_texturas.py.
const SKINS := {
	"c1_siding": ["c1_siding", 2.0, "#bfbab0", 0.88], "c1_trim": ["c1_siding", 2.6, "#b9b5aa", 0.85],
	"c1_shutter": ["c1_siding", 1.3, "#4c574d", 0.85], "c1_shingles": ["c1_shingles", 2.4, "#a6a8a6", 0.95],
	"c1_floor": ["c1_floor", 2.0, "#a08d7a", 0.68], "c1_dark": ["farm_wood", 1.5, "#8a6c55", 0.6],
	"c1_paper_green": ["c1_paper_green", 1.5, "#b5b2a4", 0.95], "c1_paper_ochre": ["c1_paper_ochre", 1.5, "#b8aa98", 0.95],
	"c1_ceiling": ["plaster", 2.6, "#a29a8c", 0.95], "c1_kitchen": ["plaster", 2.0, "#c9c0ab", 0.93], "c1_curtain": ["hosp_fabric", 0.9, "#6d7263", 1.0],
	"c1_barn": ["c1_siding", 2.2, "#7d5348", 0.92], "c1_dirt": ["vila_soil", 2.6, "#8b7a68", 1.0], "c1_hay": ["vila_thatch", 1.1, "#b39a66", 1.0], "c1_iron": ["vila_iron", 2.0, "#8f8a84", 0.7],
	"c1_rug": ["hosp_fabric", 0.7, "#6e3d33", 1.0], "c1_rug_edge": ["hosp_fabric", 0.7, "#7f6c4b", 1.0],
}
## Papel de cada cômodo; a cozinha é caiada.
const PAPERS := {"office": "c1_paper_green", "sala": "c1_paper_green", "hall": "c1_paper_ochre", "kitchen": "c1_kitchen", "dining": "c1_paper_ochre",
	"bedroom": "c1_paper_green", "corridor": "c1_paper_ochre", "girl": "c1_paper_ochre"}
const LINING := 0.02
const RAIL := 0.92


## Põe os materiais da casa na tabela do mundo, sem mexer no arquivo da B1.
static func load_skins() -> void:
	for id: String in SKINS:
		if Art._skins.has(id):
			continue
		var look: Array = SKINS[id]
		var made := StandardMaterial3D.new()
		made.albedo_color = Color(look[2])
		made.albedo_texture = Art.map(look[0])
		made.normal_texture = Art.map(look[0], "normal")
		made.normal_enabled = made.normal_texture != null
		made.roughness = look[3]
		made.uv1_triplanar = true
		made.uv1_world_triplanar = true
		made.uv1_scale = Vector3.ONE / float(look[1])
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Art._skins[id] = made


# --- por dentro ---

## Vãos de uma parede do cômodo: [começo, fim, peitoril, topo], ao longo dela.
static func _gaps(room: Array, along_x: bool, line: float) -> Array:
	var out := []
	for id: String in Map.DOORS:
		var d: Array = Map.DOORS[id]
		if id != "barn" and d[4] == room[4] and d[2] == along_x and absf((d[1] if along_x else d[0]) - line) < 0.05:
			var c: float = d[0] if along_x else d[1]
			out.append([c - 0.55, c + 0.55, 0.0, 2.1])
	if not along_x:
		for id: String in Map.WINDOWS:
			var w: Array = Map.WINDOWS[id]
			if w[3] == room[4] and absf(w[0] - line) < 0.05:
				out.append([w[1] - 0.5, w[1] + 0.5, 0.9, 2.2])
		if line > 6.9 and not room[4]:
			out.append([1.125, 1.575, 0.5, 2.1])
	return out


## Uma faixa de parede entre duas alturas, saltando os vãos.
static func _band(b: Builder, along_x: bool, line: float, from: float, to: float, low: float, high: float, floor_y: float, skin: String, thick: float, gaps: Array) -> void:
	var cuts := gaps.filter(func(gap: Array) -> bool: return gap[0] < to and gap[1] > from and gap[2] < high and gap[3] > low)
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var pieces := []
	var at := from
	for cut: Array in cuts:
		pieces.append([at, cut[0], low, high])
		if cut[2] > low:
			pieces.append([cut[0], cut[1], low, cut[2]])
		if cut[3] < high:
			pieces.append([cut[0], cut[1], cut[3], high])
		at = cut[1]
	pieces.append([at, to, low, high])
	for p: Array in pieces:
		var long: float = p[1] - p[0]
		var tall: float = p[3] - p[2]
		if long < 0.03 or tall < 0.02:
			continue
		var mid: float = (p[0] + p[1]) * 0.5
		var y: float = floor_y + (p[2] + p[3]) * 0.5
		b.box(Vector3(long, tall, thick) if along_x else Vector3(thick, tall, long), Vector3(mid, y, line) if along_x else Vector3(line, y, mid), skin, false)


static func rooms(b: Builder) -> void:
	for id: String in Map.ROOMS:
		var r: Array = Map.ROOMS[id]
		var floor_y := Map.UPPER if r[4] else Map.FLOOR
		var tall := 2.6 if r[4] else Map.TALL
		var paper: String = PAPERS[id]
		var x0: float = r[0]
		var x1: float = r[0] + r[2]
		var z0: float = r[1]
		var z1: float = r[1] + r[3]
		for side: Array in [[true, z0, 1.0, x0, x1], [true, z1, -1.0, x0, x1], [false, x0, 1.0, z0, z1], [false, x1, -1.0, z0, z1]]:
			var line: float = side[1]
			var outer: bool = absf(line) > (7.5 if side[0] else 6.9) or r[4] and id != "corridor" and not side[0] and side[2] > 0.0
			var gaps := _gaps(r, side[0], line)
			var skin_line: float = line + side[2] * ((0.08 if outer else 0.06) + LINING * 0.5)
			var a: float = side[3] + 0.06
			var z: float = side[4] - 0.06
			# A parede da escada fica lisa: o lambri entraria nos degraus.
			var stair: bool = id == "hall" and side[0] and side[2] < 0.0
			_band(b, side[0], skin_line, side[3] + 0.02, side[4] - 0.02, 0.0, tall, floor_y, paper, LINING, gaps)
			if stair:
				continue
			var proud: float = line + side[2] * ((0.08 if outer else 0.06) + 0.028)
			_band(b, side[0], proud, a, z, 0.0, RAIL - 0.02, floor_y, "c1_dark", 0.02, gaps)
			_band(b, side[0], proud + side[2] * 0.012, a, z, 0.0, 0.16, floor_y, "c1_dark", 0.03, gaps)
			_band(b, side[0], proud + side[2] * 0.014, a, z, RAIL - 0.05, RAIL + 0.01, floor_y, "c1_dark", 0.045, gaps)
			_band(b, side[0], proud, a, z, tall - 0.12, tall, floor_y, "c1_dark", 0.05, gaps)
			# Montantes do lambri.
			var n := int((z - a) / 0.62)
			for i in range(n + 1):
				var spot := a + (z - a) * i / n
				if gaps.any(func(gap: Array) -> bool: return spot > gap[0] - 0.06 and spot < gap[1] + 0.06):
					continue
				var size := Vector3(0.06, RAIL - 0.2, 0.012)
				b.box(size if side[0] else Vector3(size.z, size.y, size.x), Vector3(spot, floor_y + 0.5, proud + side[2] * 0.014) if side[0] else Vector3(proud + side[2] * 0.014, floor_y + 0.5, spot), "c1_dark", false)
		# Forro, com o vão da escada livre.
		var top := floor_y + tall - 0.012
		if id == "hall":
			b.box(Vector3(9.4, 0.02, 2.86), Vector3(2.25, top, 0), "c1_ceiling", false)
			b.box(Vector3(4.6, 0.02, 1.6), Vector3(-4.7, top, -0.66), "c1_ceiling", false)
		else:
			b.box(Vector3(r[2] - 0.14, 0.02, r[3] - 0.14), Vector3((x0 + x1) * 0.5, top, (z0 + z1) * 0.5), "c1_ceiling", false)


## Cortinas puídas dos lados das janelas do leste: não tapam vultos nem geada.
static func curtains(b: Builder) -> void:
	for id: String in ["sala_1", "sala_2", "dining", "bedroom", "girl"]:
		var w: Array = Map.WINDOWS[id]
		var y: float = (Map.UPPER if w[3] else Map.FLOOR) + 1.4
		b.box(Vector3(0.025, 0.025, 1.7), Vector3(w[0] - 0.19, y + 0.98, w[1]), "c1_iron", false)
		for side: float in [-1.0, 1.0]:
			for i in range(4):
				var long := 1.75 - 0.22 * ((i * 3 + int(w[1] * 2.0)) % 3)
				b.box(Vector3(0.03, long, 0.075), Vector3(w[0] - 0.19 - 0.025 * (i % 2), y + 0.97 - long * 0.5, w[1] + side * (0.56 + i * 0.07)), "c1_curtain", false, Vector3(0, 0.3 * (1 - 2 * (i % 2)), 0))


# --- por fora ---

static func outside(b: Builder) -> void:
	var top := Map.UPPER + 2.6
	# Cantoneiras, rodapé, cinta entre os andares e cimalha.
	for post: Array in [[-7.0, -8.0, Map.UPPER], [-7.0, 8.0, Map.UPPER], [7.0, -8.0, top], [7.0, 8.0, top], [-1.0, -8.0, top], [-1.0, 8.0, top], [-7.0, -1.5, top], [-7.0, 1.5, top]]:
		var low: float = Map.FLOOR if absf(post[1]) > 2.0 and post[0] != -1.0 else Map.UPPER
		b.box(Vector3(0.24, post[2] - low, 0.24), Vector3(post[0], (post[2] + low) * 0.5, post[1]), "c1_trim", false)
	for z: float in [-8.1, 8.1]:
		b.box(Vector3(14.3, 0.22, 0.06), Vector3(0, Map.FLOOR + 0.05, z), "c1_trim", false)
		b.box(Vector3(8.3, 0.2, 0.06), Vector3(3, Map.UPPER - 0.1, z), "c1_trim", false)
		b.box(Vector3(8.4, 0.26, 0.09), Vector3(3, top - 0.14, z), "c1_trim", false)
	for x: float in [7.1]:
		b.box(Vector3(0.06, 0.22, 16.3), Vector3(x, Map.UPPER - 0.08, 0), "c1_trim", false)
		b.box(Vector3(0.09, 0.26, 16.4), Vector3(x, top - 0.14, 0), "c1_trim", false)
	b.box(Vector3(0.06, 0.22, 16.3), Vector3(-7.1, Map.FLOOR + 0.05, 0), "c1_trim", false)
	# Venezianas nas janelas, uma delas caindo.
	for id: String in Map.WINDOWS:
		var w: Array = Map.WINDOWS[id]
		var y := (Map.UPPER if w[3] else Map.FLOOR) + 1.55
		for side: float in [-1.0, 1.0]:
			if id == "sala_2" and side < 0.0 or id == "sala_1" and side > 0.0 or id == "dining" and side < 0.0 and not w[3]:
				# Vizinhas demais para duas folhas abertas.
				if id != "dining":
					continue
			var tilt := 0.16 if id == "girl" and side > 0.0 else 0.0
			_shutter(b, Vector3(w[0] + w[2] * 0.12, y - tilt * 0.6, w[1] + side * 0.83), tilt)
	# Paredes cegas do norte e do sul: janelas fechadas para sempre.
	for z: float in [-8.0, 8.0]:
		for spot: Array in [[-4.0, Map.FLOOR], [5.4 if z < 0.0 else 1.6, Map.FLOOR], [5.2 if z < 0.0 else 5.0, Map.UPPER], [0.9 if z < 0.0 else 1.6, Map.UPPER]]:
			_blind(b, Vector3(spot[0], spot[1] + 1.55, z + signf(z) * 0.09))


static func _shutter(b: Builder, at: Vector3, tilt: float) -> void:
	var turn := Vector3(tilt, 0, 0)
	var basis := Basis.from_euler(turn)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.05, 1.36, 0.07), at + basis * Vector3(0, 0, side * 0.24), "c1_shutter", false, turn)
	for h: float in [-0.65, 0.0, 0.65]:
		b.box(Vector3(0.05, 0.08, 0.48), at + basis * Vector3(0, h, 0), "c1_shutter", false, turn)
	for i in range(14):
		if (i * 7 + int(at.z * 10.0)) % 13 == 0:
			continue
		b.box(Vector3(0.012, 0.075, 0.42), at + basis * Vector3(0, -0.58 + 0.09 * i, 0), "c1_shutter", false, turn + Vector3(0, 0, 0.5))


static func _blind(b: Builder, at: Vector3) -> void:
	b.box(Vector3(1.24, 1.6, 0.05), at, "c1_trim", false)
	for side: float in [-1.0, 1.0]:
		for i in range(14):
			b.box(Vector3(0.46, 0.08, 0.012), at + Vector3(side * 0.26, -0.6 + 0.092 * i, signf(at.z) * 0.035), "c1_shutter", false, Vector3(signf(at.z) * -0.4, 0, 0))
		b.box(Vector3(0.05, 1.36, 0.04), at + Vector3(side * 0.51, 0, signf(at.z) * 0.035), "c1_shutter", false)
	b.box(Vector3(1.4, 0.09, 0.16), at + Vector3(0, -0.82, signf(at.z) * 0.04), "c1_trim", false)


## Colunas torneadas, mãos-francesas e balaústres. Um trecho perdeu os seus.
static func porch(b: Builder) -> void:
	var x := Map.PORCH.y - 0.12
	for i in range(-2, 3):
		var z := i * 4.0 * 0.985
		b.box(Vector3(0.2, 0.75, 0.2), Vector3(x, Map.FLOOR + 0.37, z), "c1_trim")
		b.tube(0.075, 1.75, Vector3(x, Map.FLOOR + 1.6, z), "c1_trim", true, Vector3.ZERO, 0.06, 12)
		b.box(Vector3(0.22, 0.12, 0.22), Vector3(x, Map.FLOOR + 0.8, z), "c1_trim", false)
		b.box(Vector3(0.2, 0.34, 0.2), Vector3(x, Map.FLOOR + 2.62, z), "c1_trim", false)
		b.box(Vector3(0.15, FLOOR_GAP, 0.15), Vector3(x, Map.FLOOR * 0.5 - 0.1, z), "wood_dark")
		for side: float in [-1.0, 1.0]:
			if absf(z + side) < 8.0:
				b.box(Vector3(0.05, 0.07, 0.62), Vector3(x, Map.FLOOR + 2.44, z + side * 0.28), "c1_trim", false, Vector3(-side * 0.75, 0, 0))
	b.box(Vector3(0.12, 0.2, 16.2), Vector3(x, Map.FLOOR + 2.76, 0), "c1_trim", false)
	for span: float in [-4.8, 4.8]:
		for h: float in [0.9, 0.16]:
			b.box(Vector3(0.07, 0.07, 6.3), Vector3(x, Map.FLOOR + h, span), "c1_trim", h > 0.5)
		b.block(Vector3(0.07, 0.8, 6.3), Transform3D(Basis.IDENTITY, Vector3(x, Map.FLOOR + 0.5, span)))
		for i in range(42):
			var z := span - 3.08 + i * 0.15
			if span > 0.0 and i in [20, 21, 22, 24, 31] or span < 0.0 and i in [7, 8]:
				continue
			b.tube(0.018, 0.7, Vector3(x, Map.FLOOR + 0.53, z), "c1_trim", false, Vector3.ZERO, 0.018, 6)
		# Treliça por baixo do piso.
		for i in range(32):
			for lean: float in [-0.8, 0.8]:
				b.box(Vector3(0.012, 0.62, 0.03), Vector3(Map.PORCH.y + 0.01, Map.FLOOR - 0.28, span - 3.1 + i * 0.2), "c1_trim", false, Vector3(lean, 0, 0))


const FLOOR_GAP := 0.7


# --- celeiro, alojamento e terreiro ---

## Vermelho desbotado, mata-juntas, porta de correr emperrada; dentro, baias, feno e tesouras.
static func barn(b: Builder, y: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in range(20):
			b.box(Vector3(0.05, 4.6, 0.07), Vector3(side * 9.1, y + 2.3, -73.4 + i * 1.2), "c1_barn", false)
	for i in range(16):
		var x := -9.0 + i * 1.2
		b.box(Vector3(0.07, 4.6, 0.05), Vector3(x, y + 2.3, -74.1), "c1_barn", false)
		if absf(x) > 0.7:
			b.box(Vector3(0.07, 4.6, 0.05), Vector3(x, y + 2.3, -49.9), "c1_barn", false)
	for x: float in [-9.05, 9.05]:
		for z: float in [-74.05, -49.95]:
			b.box(Vector3(0.26, 4.7, 0.26), Vector3(x, y + 2.35, z), "c1_trim", false)
	# Por dentro a tábua é crua: ninguém pinta o que as vacas veem.
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.03, 4.5, 23.7), Vector3(side * 8.9, y + 2.25, -62), "planks", false)
	b.box(Vector3(17.7, 4.5, 0.03), Vector3(0, y + 2.25, -73.9), "planks", false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(8.2, 4.5, 0.03), Vector3(side * 4.72, y + 2.25, -50.1), "planks", false)
	b.box(Vector3(1.3, 2.3, 0.03), Vector3(0, y + 3.35, -50.1), "planks", false)
	for z: float in [-73.86, -50.14]:
		b.box(Vector3(17.8, 0.3, 0.1), Vector3(0, y + 4.5, z), "wood_dark", false)
	# As folhas grandes de correr, soltas do trilho há anos.
	b.box(Vector3(9.0, 0.12, 0.1), Vector3(2.0, y + 3.35, -49.8), "c1_iron", false)
	for spot: Array in [[2.55, 0.0], [5.35, 0.035]]:
		b.box(Vector3(2.6, 3.1, 0.07), Vector3(spot[0], y + 1.68, -49.78), "c1_barn", false, Vector3(0, 0, spot[1]))
		for h: float in [-1.45, 0.0, 1.45]:
			b.box(Vector3(2.6, 0.16, 0.05), Vector3(spot[0], y + 1.68 + h, -49.73), "c1_trim", false, Vector3(0, 0, spot[1]))
		b.box(Vector3(0.14, 3.3, 0.05), Vector3(spot[0], y + 1.68, -49.72), "c1_trim", false, Vector3(0, 0, spot[1] + 0.72))
	b.box(Vector3(1.8, 1.5, 0.07), Vector3(0, y + 5.6, -49.86), "black", false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.14, 1.7, 0.1), Vector3(side * 0.95, y + 5.6, -49.84), "c1_trim", false)
	# Esteios, vigas e mãos-francesas.
	for z: float in [-56.0, -62.0, -68.0]:
		for x: float in [-4.6, 4.6]:
			b.box(Vector3(0.22, 5.4, 0.22), Vector3(x, y + 2.7, z), "wood_dark")
			for side: float in [-1.0, 1.0]:
				b.box(Vector3(1.4, 0.12, 0.12), Vector3(x + side * 0.5, y + 4.1, z), "wood_dark", false, Vector3(0, 0, side * 0.8))
		b.box(Vector3(17.8, 0.24, 0.2), Vector3(0, y + 4.6, z), "wood_dark", false)
	for x: float in [-4.6, 4.6]:
		b.box(Vector3(0.18, 0.2, 23.6), Vector3(x, y + 4.75, -62), "wood_dark", false)
	# Baias: a do fundo, a oeste, serve de esconderijo.
	for entry: Array in [[-7.7, -70.9, 2.5], [7.8, -66.2, 2.4], [7.8, -70.0, 2.4]]:
		for h in range(5):
			b.box(Vector3(entry[2], 0.2, 0.05), Vector3(entry[0], y + 0.25 + h * 0.27, entry[1]), "planks", h == 2)
		b.box(Vector3(0.14, 1.7, 0.14), Vector3(entry[0] - signf(entry[0]) * entry[2] * 0.5, y + 0.85, entry[1]), "wood_dark")
	b.box(Vector3(0.05, 1.1, 0.8), Vector3(-6.45, y + 0.65, -73.3), "planks", false, Vector3(0, 0.5, 0))
	# Feno: fardos empilhados e o que se espalhou.
	for bale: Array in [[7.9, 0.24, -62.6, 0.0], [7.9, 0.24, -63.7, 0.05], [7.9, 0.72, -63.1, -0.06], [6.8, 0.24, -63.2, 1.5], [-7.9, 0.24, -60.4, 0.04], [-7.9, 0.24, -61.5, -0.05], [-7.9, 0.72, -61.0, 0.1], [-7.8, 0.24, -65.2, 0.3]]:
		b.box(Vector3(1.1, 0.46, 0.95) if bale[3] < 1.0 else Vector3(0.95, 0.46, 1.1), Vector3(bale[0], y + bale[1], bale[2]), "c1_hay", true, Vector3(0, fmod(bale[3], 1.5), 0))
	for spot: Array in [[7.4, -64.8, 1.3], [-7.6, -72.4, 1.4], [-7.2, -63.2, 1.1], [7.8, -68.0, 1.3], [2.6, -70.5, 0.9]]:
		b.tube(spot[2], 0.12, Vector3(spot[0], y + 0.07, spot[1]), "c1_hay", false, Vector3.ZERO, spot[2] * 0.55, 11)
	# Bancada e ferramentas de quem não voltou.
	_table(b, Vector3(-7.9, y + 0.02, -57.4), Vector2(0.9, 2.2), 0.85, "wood_dark")
	aged(b.prop("fazenda/handsaw_wood", Vector3(-7.9, y + 0.88, -57.8), 0.4, 0.6))
	aged(b.prop("farm/sledgehammer_01", Vector3(-8.6, y + 0.05, -59.2), 0.0, 0.9))
	aged(b.prop("vila/wooden_ladder", Vector3(6.9, y + 0.05, -56.6), 0.3, 3.0))
	aged(b.prop("fazenda/wooden_barrels_01", Vector3(7.6, y + 0.04, -52.6), 0.6, 1.5, Vector3(1.4, 0.9, 1.0)))
	aged(b.prop("vila/rusted_spade_01", Vector3(-8.7, y + 0.05, -56.0), 0.0, 1.3))
	aged(b.prop("wooden_bucket_01", Vector3(6.3, y + 0.04, -69.0), 0.0, 0.34))


static func lodge(b: Builder, at: Vector3) -> void:
	# Cobertores ainda dobrados, um fogareiro e as roupas nos pregos.
	for i in range(4):
		b.box(Vector3(0.72, 0.09, 0.5), at + Vector3(-7.5 + i * 2.2, 0.52, 3.1), "cloth", false, Vector3(0, 0.1 * sin(i * 2.0), 0))
	aged(b.prop("barrel_stove", at + Vector3(8.4, 0, 0.4), -PI * 0.5, 1.0, Vector3(0.6, 1.0, 0.7)))
	aged(b.prop("vila/wooden_stool_01", at + Vector3(4.6, 0, 1.8), 0.5, 0.45))
	b.box(Vector3(5.0, 0.08, 0.04), at + Vector3(-3.0, 1.75, 3.86), "wood_dark", false)
	for i in range(3):
		b.box(Vector3(0.5, 0.95, 0.1), at + Vector3(-4.8 + i * 1.7, 1.25, 3.78), "cloth", false, Vector3(0, 0, 0.05 * sin(i * 3.0)))


static func yard(b: Builder, map: Node3D) -> void:
	var g := func(x: float, z: float, lift := 0.0) -> Vector3: return Vector3(x, map.ground(x, z) + lift, z)
	# Varal com lençóis que ninguém recolheu.
	for x: float in [-20.0, -13.5]:
		b.box(Vector3(0.11, 2.3, 0.11), g.call(x, -5.0, 1.1), "wood_dark")
		b.box(Vector3(0.09, 0.09, 1.0), g.call(x, -5.0, 2.15), "wood_dark", false)
	b.box(Vector3(6.5, 0.012, 0.012), g.call(-16.75, -5.0, 2.12), "black", false)
	for i in range(3):
		b.box(Vector3(1.5, 1.35 - 0.2 * (i % 2), 0.02), g.call(-18.9 + i * 1.9, -5.0, 1.45 + 0.1 * (i % 2)), "white", false, Vector3(0.05 * sin(i * 2.0), 0.04, 0))
	# Cocho, cepo com machado, barris e uma cerca de varas em ruína.
	b.box(Vector3(2.2, 0.1, 0.7), g.call(16, -26, 0.25), "planks")
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(2.2, 0.4, 0.07), g.call(16, -26 + side * 0.35, 0.45), "planks", false)
	b.tube(0.34, 0.5, g.call(-13, -40, 0.22), "wood", true)
	aged(b.prop("farm/wooden_axe", g.call(-13, -40, 0.47), 0.7, 0.8))
	aged(b.prop("world/barrel_03", g.call(8.4, -10.4), 0.3, 0.95, Vector3(0.6, 0.95, 0.6)))
	aged(b.prop("wooden_bucket_01", g.call(-23.0, 27.2), 0.0, 0.34))
	aged(b.prop("world/old_tyre", g.call(-10.6, 9.4), 0.0, 0.62))
	for run: Array in [[Vector2(26, -22), Vector2(26, 0), 9], [Vector2(-30, -20), Vector2(-30, 20), 14], [Vector2(-28, 34), Vector2(10, 34), 13]]:
		for i in range(int(run[2]) + 1):
			var at: Vector2 = (run[0] as Vector2).lerp(run[1], float(i) / run[2])
			b.box(Vector3(0.12, 1.25, 0.12), g.call(at.x, at.y, 0.5), "wood_dark", true, Vector3(0.06 * sin(i * 2.7), 0, 0.07 * sin(i * 1.9)))
			if i == int(run[2]) or i % 5 == 3:
				continue
			var next: Vector2 = (run[0] as Vector2).lerp(run[1], float(i + 1) / run[2])
			var way := next - at
			for h: float in [0.45, 0.9]:
				var from: Vector3 = g.call(at.x, at.y, h)
				var to: Vector3 = g.call(next.x, next.y, h + 0.08 * sin(i * 3.1 + h * 9.0))
				var pose := Transform3D(Basis.looking_at((to - from).normalized()), (from + to) * 0.5)
				b.add(b._board(Vector3(0.05, 0.09, snappedf(way.length(), 0.01) + 0.1)), pose, "wood_dark")


# --- móveis ---

## Os móveis fixos. Cadeiras, caneca e banquinho das pistas são de farm_case.gd.
static func furnish(b: Builder, map: Node3D) -> void:
	var f := Map.FLOOR
	var u := Map.UPPER
	# Sala: a lareira de tijolo, o consolo e a única poltrona seca.
	b.box(Vector3(2.0, 1.35, 0.5), Vector3(3, f + 0.67, -7.7), "brick")
	b.box(Vector3(1.5, 1.5, 0.42), Vector3(3, f + 2.1, -7.74), "brick", false)
	b.box(Vector3(1.08, 0.85, 0.12), Vector3(3, f + 0.45, -7.42), "black", false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.2, 1.36, 0.1), Vector3(3 + side * 0.88, f + 0.68, -7.42), "c1_dark", false)
	b.box(Vector3(2.3, 0.09, 0.62), Vector3(3, f + 1.42, -7.6), "c1_dark", false)
	b.box(Vector3(2.0, 0.16, 0.5), Vector3(3, f + 1.29, -7.62), "c1_dark", false)
	b.box(Vector3(1.9, 0.04, 0.62), Vector3(3, f + 0.03, -7.16), "stone", false)
	aged(b.prop("fazenda/mantel_clock_01", Vector3(3, f + 1.465, -7.6), 0.0, 0.42))
	aged(b.prop("brass_candleholders", Vector3(2.25, f + 1.465, -7.6), 0.3, 0.34))
	aged(b.prop("fazenda/ornate_mirror_01", Vector3(3, f + 1.75, -7.5), 0.0, 0.95))
	aged(b.prop("vila/vintage_grandfather_clock_01", Vector3(6.4, f, -7.4), -PI * 0.25, 2.1, Vector3(0.6, 2.1, 0.5)))
	aged(b.prop("wooden_bookshelf_worn", Vector3(-0.6, f, -6.9), PI * 0.5, 1.9, Vector3(0.9, 1.9, 0.4)))
	b.box(Vector3(2.9, 0.012, 2.1), Vector3(3, f + 0.016, -5.1), "c1_rug_edge", false)
	b.box(Vector3(2.6, 0.013, 1.8), Vector3(3, f + 0.018, -5.1), "c1_rug", false)
	var seat := b.prop("fazenda/ArmChair_01", Vector3(3, f, -5.15), PI, 1.05, Vector3(0.95, 0.5, 0.75))
	tinted(seat, Color("#6b4a38"))
	aged(b.prop("fazenda/small_wooden_table_01", Vector3(4.15, f, -5.3), 0.2, 0.6, Vector3(0.45, 0.55, 0.45)))
	# Cozinha.
	aged(b.prop("barrel_stove", Vector3(-4.6, f, 2.1), 0.0, 1.0, Vector3(0.7, 1.0, 0.6)))
	aged(b.prop("fazenda/brass_pot_01", Vector3(-4.6, f + 1.0, 2.1), 0.4, 0.26))
	_table(b, Vector3(-4.2, f, 6.5), Vector2(1.7, 0.9), 0.79, "wood")
	aged(b.prop("fazenda/painted_wooden_cabinet", Vector3(-5.5, f, 7.62), PI, 1.15, Vector3(1.1, 0.9, 0.5)))
	aged(b.prop("fazenda/painted_wooden_shelves", Vector3(-6.72, f + 1.35, 3.1), PI * 0.5, 0.8))
	b.box(Vector3(0.6, 0.5, 0.5), Vector3(-3.2, f + 0.25, 2.15), "planks")
	aged(b.prop("fazenda/wooden_bowl_01", Vector3(-4.75, f + 0.8, 6.72), 0.0, 0.24))
	# Escritório.
	_table(b, Vector3(-4.6, f, -6.4), Vector2(1.7, 0.8), 0.8, "c1_dark")
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.4, 0.6, 0.62), Vector3(-4.6 + side * 0.58, f + 0.42, -6.4), "c1_dark", false)
		for h: float in [0.24, 0.42, 0.6]:
			b.box(Vector3(0.34, 0.15, 0.02), Vector3(-4.6 + side * 0.58, f + h, -6.08), "wood_dark", false)
	aged(b.prop("fazenda/vintage_wooden_drawer_01", Vector3(-6.55, f, -6.9), PI * 0.5, 1.05, Vector3(1.0, 0.9, 0.5)))
	aged(b.prop("wooden_bookshelf_worn", Vector3(-6.65, f, -2.4), PI * 0.5, 1.9, Vector3(0.9, 1.9, 0.4)))
	b.box(Vector3(1.2, 0.06, 0.08), Vector3(-2.6, f + 1.7, -7.84), "metal", false)
	# Jantar.
	_table(b, Vector3(3.2, f, 4.9), Vector2(2.6, 1.1), 0.8, "c1_dark")
	aged(b.prop("brass_candleholders", Vector3(3.2, f + 0.8, 4.9), 0.9, 0.42))
	aged(b.prop("GothicCabinet_01", Vector3(-0.55, f, 7.2), PI * 0.5, 2.0, Vector3(1.0, 2.0, 0.5)))
	aged(b.prop("fazenda/vintage_cabinet_01", Vector3(3.6, f, 7.62), PI, 2.05, Vector3(1.7, 2.0, 0.45)))
	# Quartos.
	aged(b.prop("fazenda/GothicBed_01", Vector3(3.4, u, -6.65), 0.0, 2.15, Vector3(1.6, 0.6, 2.0)))
	aged(b.prop("fazenda/ClassicNightstand_01", Vector3(4.75, u, -7.5), 0.0, 0.6, Vector3(0.5, 0.55, 0.4)))
	aged(b.prop("fazenda/GothicCommode_01", Vector3(6.55, u, -2.2), -PI * 0.5, 1.15, Vector3(1.1, 1.0, 0.5)))
	aged(b.prop("GothicCabinet_01", Vector3(-0.55, u, -3.0), PI * 0.5, 2.0, Vector3(1.0, 2.0, 0.5)))
	aged(b.prop("vintage_day_bed", Vector3(5.9, u, 6.6), 0.0, 1.9, Vector3(1.0, 0.5, 1.9)))
	aged(b.prop("fazenda/painted_wooden_nightstand", Vector3(-0.45, u, 5.0), PI * 0.5, 0.75, Vector3(0.5, 0.72, 0.5)))
	# Retratos: um deles, virado para a parede, não se explica.
	for spot: Array in [[Vector3(4.4, f + 1.65, -1.4), 0.0], [Vector3(-3.0, f + 1.65, -1.4), 0.0], [Vector3(0.4, u + 1.6, -1.4), 0.0], [Vector3(4.9, f + 1.7, 1.6), 0.0]]:
		aged(b.prop("fazenda/hanging_picture_frame_01", spot[0], spot[1], 0.62))


## Tampo com saia e pernas torneadas.
static func _table(b: Builder, at: Vector3, size: Vector2, tall: float, skin: String) -> void:
	b.box(Vector3(size.x, 0.045, size.y), at + Vector3(0, tall - 0.022, 0), skin, false)
	b.box(Vector3(size.x - 0.16, 0.1, size.y - 0.16), at + Vector3(0, tall - 0.095, 0), skin, false)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var foot := at + Vector3(x * (size.x - 0.2), 0, z * (size.y - 0.2))
			b.box(Vector3(0.08, 0.16, 0.08), foot + Vector3(0, tall - 0.13, 0), skin, false)
			b.tube(0.026, tall - 0.2, foot + Vector3(0, (tall - 0.2) * 0.5, 0), skin, false, Vector3.ZERO, 0.042, 10)
	b.block(Vector3(size.x, tall, size.y), Transform3D(Basis.IDENTITY, at + Vector3(0, tall * 0.5, 0)))


## Doze anos sem cera: escurece o que o modelo traz claro.
static func aged(node: Node3D) -> Node3D:
	tinted(node, Color("#8b7a6a"))
	return node


static func tinted(node: Node3D, color: Color) -> void:
	for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in range(part.mesh.get_surface_count()):
			var skin := part.get_active_material(i) as BaseMaterial3D
			if skin != null:
				skin = skin.duplicate() as BaseMaterial3D
				skin.albedo_color = color
				part.set_surface_override_material(i, skin)
