## A vida das quarenta pessoas no andar de cima. `c` é o meio do cômodo no chão; +X é leste e -Z,
## norte. Nada aqui bloqueia o passo: o meio das salas e a frente das portas ficam livres.
extends RefCounted

const Builder := preload("res://scripts/world/builder.gd")
const Bed := preload("res://scripts/cases/hospital/ward_bedding.gd")
## [x, z, giro, semente, estado]
const BIG_PALLETS := [
	[-8.75, -3.0, 0.03, 1, Bed.SLEPT], [-1.35, -3.0, -0.04, 3, Bed.TOSSED], [6.05, -3.0, 0.05, 8, Bed.MADE],
	[-11.2, 3.0, PI, 4, Bed.TOSSED], [-10.1, 3.0, PI + 0.05, 2, Bed.MADE], [-9.0, 3.05, PI - 0.04, 10, Bed.SLEPT], [-7.75, 3.0, PI + 0.06, 5, Bed.TOSSED],
	[-4.1, 3.0, PI, 7, Bed.MADE], [-2.95, 3.0, PI - 0.06, 6, Bed.TOSSED], [0.4, 3.0, PI + 0.04, 9, Bed.MADE], [4.0, 3.0, PI, 11, Bed.SLEPT], [7.6, 3.05, PI - 0.05, 12, Bed.TOSSED],
]
const KID_PALLETS := [[-4.4, 2.9, PI + 0.06, 1, Bed.CHILD], [-3.35, 2.95, PI - 0.05, 3, Bed.TOSSED], [-2.3, 2.9, PI + 0.03, 4, Bed.MADE], [-1.3, 2.95, PI, 7, Bed.TOSSED]]
## Cama de ferro com gente dormindo: cômodo -> [x, z, giro, semente, tamanho].
const ABED := {
	"big_ward": [[0.5, -2.9, 0.0, 2, 1.0], [7.9, -2.9, 0.0, 4, 1.0], [9.4, 2.7, PI, 5, 1.0]],
	"children": [[2.9, -2.6, 0.0, 6, 0.78]],
	"nurse": [[5.5, 2.5, PI, 7, 1.0]],
}


## Quem dorme de dia: [posição, giro, meia largura, topo, comprimento, semente, tamanho].
static func asleep(id: String) -> Array:
	var out := []
	for spot: Array in {"big_ward": BIG_PALLETS, "children": KID_PALLETS}.get(id, []):
		var size := 0.78 if id == "children" else 1.0
		if spot[4] >= Bed.SLEPT:
			out.append([Vector3(spot[0], 0, spot[1]), spot[2], 0.41 * size, 0.145 * size, 1.84 * size, spot[3], size])
	for spot: Array in ABED.get(id, []):
		out.append([Vector3(spot[0], 0, spot[1]), spot[2], 0.40 * spot[4], 0.585 * spot[4], 1.84 * spot[4], spot[3], spot[4]])
	return out


static func is_taken(id: String, at: Vector3, c: Vector3) -> bool:
	for spot: Array in ABED.get(id, []):
		if Vector2(at.x - c.x - spot[0], at.z - c.z - spot[1]).length() < 0.4:
			return true
	return false


## O que cada um trouxe, ao pé de onde dorme.
static func belongings(b: Builder, at: Vector3, yaw: float, k: int) -> void:
	var place := func(x: float, z: float) -> Vector3: return at + Vector3(x, 0, z).rotated(Vector3.UP, yaw)
	match k % 8:
		0:
			Bed.bundle(b, place.call(0.0, 0.0), 0.5, "h_plaid", k)
			Bed.shoes(b, place.call(0.1, 0.5), yaw + 0.3, "h_boot")
		1:
			b.prop("world/vintage_suitcase", place.call(0.0, -0.1), yaw + 0.2, 0.55)
			Bed.stack(b, place.call(0.05, 0.42), yaw, 3, k)
			Bed.mug(b, place.call(-0.2, 0.55))
		2:
			Bed.pack(b, place.call(0.0, -0.1), yaw, "h_orange")
			Bed.bottle(b, place.call(0.26, 0.1), "h_jug", 1.7)
			Bed.shoes(b, place.call(-0.05, 0.5), yaw - 0.2, "h_wool")
		3:
			Bed.bucket(b, place.call(0.0, 0.0), "paint_blue")
			Bed.heap(b, place.call(0.05, 0.5), 0.6, "h_stripe", k)
		4:
			b.prop("hospital/cardboard_box_01", place.call(0.0, 0.0), yaw + 0.3, 0.42)
			Bed.stack(b, place.call(0.02, 0.5), yaw + 0.1, 4, k)
		5:
			Bed.bundle(b, place.call(0.0, -0.1), 0.44, "h_floral", k)
			Bed.bundle(b, place.call(0.06, 0.38), 0.34, "h_wool", k + 1)
			Bed.books(b, place.call(-0.1, 0.72), yaw, 2)
		6:
			Bed.pack(b, place.call(0.0, 0.0), yaw + 0.3, "h_wool")
			Bed.shoes(b, place.call(0.0, 0.42), yaw + PI, "h_boot")
			b.box(Vector3(0.16, 0.02, 0.22), place.call(0.22, 0.3) + Vector3(0, 0.01, 0), "paper", false, Vector3(0, k, 0))
		7:
			Bed.basin(b, place.call(0.0, 0.0), "chrome")
			Bed.jug(b, place.call(0.1, 0.42), k)
			Bed.mug(b, place.call(-0.16, 0.36), "paint_blue")


## Desenho ou bilhete pregado. `yaw` olha para dentro da sala.
static func pinned(b: Builder, at: Vector3, yaw: float, k: int) -> void:
	var tilt := 0.07 * sin(k * 5.0)
	b.box(Vector3(0.2, 0.27, 0.004), at, "paper", false, Vector3(0, yaw, tilt))
	var out := Vector3(0, 0, 0.004).rotated(Vector3.UP, yaw)
	for i in range(3 + k % 3):
		var spot := Vector3(0.05 * sin(k + i * 2.3), 0.08 - 0.045 * i, 0).rotated(Vector3.UP, yaw)
		b.box(Vector3(0.05 + 0.05 * absf(sin(i * 3.0 + k)), 0.012, 0.003), at + out + spot, (["paint_blue", "paint_red", "black", "paint_green"] as Array)[(i + k) % 4], false, Vector3(0, yaw, tilt + 0.5 * sin(i * 4.0 + k)))


static func vest(b: Builder, at: Vector3, yaw: float) -> void:
	for side: float in [-1.0, 1.0]:
		Bed.pad(b, Vector3(0.19, 0.09, 0.5), at + Vector3(side * 0.11, 0, 0).rotated(Vector3.UP, yaw), yaw, "h_orange", 1, 5.0)
	b.box(Vector3(0.42, 0.03, 0.03), at + Vector3(0, 0.085, 0.05).rotated(Vector3.UP, yaw), "black", false, Vector3(0, yaw, 0))


static func dress(id: String, b: Builder, c: Vector3) -> void:
	match id:
		"big_ward":
			_big_ward(b, c)
		"nurse":
			_nurse(b, c)
		"children":
			_children(b, c)
		"canteen":
			for t in range(3):
				var top := c + Vector3(-6.0 + t * 5.4, 0.78, 0.6)
				for i in range(4):
					var spot := top + Vector3(-1.15 + i * 0.74, 0, 0.24 if i % 2 else -0.2)
					if t == 0 and i == 0 or t == 2 and i < 2:
						continue
					b.tube(0.1, 0.014, spot + Vector3(0, 0.008, 0), "white", false, Vector3.ZERO, 0.12, 18)
					b.tube(0.055, 0.05, spot + Vector3(0.0, 0.035, 0), "white", false, Vector3.ZERO, 0.085, 16)
					b.box(Vector3(0.016, 0.005, 0.17), spot + Vector3(0.15, 0.004, 0), "chrome", false, Vector3(0, 0.2 * sin(i * 4.0), 0))
					if i % 2:
						Bed.mug(b, spot + Vector3(-0.16, 0, 0.02), "paint_cream")
			for i in range(5):
				Bed.jug(b, c + Vector3(-9.3 + 0.32 * (i % 3), 0, -3.7 + 0.34 * (i / 3)), i)
			Bed.stack(b, c + Vector3(9.3, 0, 3.7), 0.2, 6, 2, Vector2(0.5, 0.36))
		"waiting":
			for i in range(5):
				vest(b, c + Vector3(-5.9 + 0.02 * i, 0.02 + i * 0.085, 1.7), 0.1 * sin(i * 3.0))
			Bed.bundle(b, c + Vector3(-5.0, 0, 2.3), 0.46, "h_quilt", 2)
			Bed.pack(b, c + Vector3(-2.7, 0.47, 3.35), PI, "h_wool")
			Bed.heap(b, c + Vector3(-4.0, 0.47, 3.4), 0.55, "h_plaid", 1)
			for i in range(3):
				Bed.jug(b, c + Vector3(4.1 + i * 0.34, 0, 3.8), i)
		"old_ward":
			Bed.stack(b, c + Vector3(4.9, 0, 2.9), 0.1, 5, 1)
			Bed.bundle(b, c + Vector3(4.7, 0, 2.2), 0.42, "h_floral", 1)


static func _big_ward(b: Builder, c: Vector3) -> void:
	for spot: Array in BIG_PALLETS:
		Bed.pallet(b, c + Vector3(spot[0], 0, spot[1]), spot[2], spot[3], spot[4])
	# Ao pé de cada cama e colchonete; as pistas e quem conversa ficam de fora.
	var at := [[-9.75, -3.5, 0.0], [-7.85, -3.3, 0.0], [-6.1, -3.5, 0.1], [-4.1, -3.6, 0.0], [-2.3, -3.5, 0.0], [-0.45, -3.6, 0.1], [1.45, -3.6, 0.0], [3.0, -3.5, 0.2], [5.1, -3.6, 0.0], [7.0, -3.6, 0.0],
		[-3.5, 1.7, 1.2], [-0.5, 3.6, PI], [1.35, 3.6, PI], [3.2, 3.6, PI], [4.9, 3.6, PI], [6.75, 3.65, PI], [8.5, 3.6, PI], [-11.5, 1.6, 0.6], [-9.5, 1.75, 2.9], [-8.3, 1.7, 3.3]]
	for i in range(at.size()):
		belongings(b, c + Vector3(at[i][0], 0, at[i][1]), at[i][2], i * 3 + 1)
	# Famílias sentadas ali há pouco: fora da passagem do meio e da frente da porta.
	for i in range(6):
		var spot: Array = [[-11.0, 0.55, 0.2], [-2.9, -1.25, 0.1], [0.9, -1.3, -0.1], [4.3, -1.3, 0.05], [2.3, 1.2, 0.0], [9.3, 0.9, 0.1]][i]
		Bed.nook(b, c + Vector3(spot[0], 0, spot[1]), spot[2], i)
	for i in range(3):
		Bed.stack(b, c + Vector3(-6.9 + i * 0.55, 0, -3.95), 0.0, 9 - i * 2, i + 2, Vector2(0.5, 0.36))
	# Mais dois lençóis, do lado do corredor, e o que se junta em volta deles.
	for i in range(2):
		var x: float = [1.35, 8.55][i]
		Bed.curtain(b, c + Vector3(x, 2.19, 1.75), c + Vector3(x, 2.19, 4.0), 1.66, ["h_floral", "h_stripe"][i], i + 4)
		b.tube(0.012, 2.6, c + Vector3(x, 2.2, 2.9), "h_plank", false, Vector3(PI * 0.5, 0, 0), -1.0, 6)
	for i in range(11):
		var z := -1.95 if i < 6 else 1.95
		var x: float = [-9.6, -7.9, -2.5, -0.1, 4.9, 8.9, -10.6, -3.5, 0.0, 4.7, 6.7][i]
		if i % 3 == 0:
			Bed.heap(b, c + Vector3(x, 0, z), 0.62, ["h_wool", "h_floral", "h_blanket", "h_stripe"][i % 4], i)
		elif i % 3 == 1:
			Bed.bundle(b, c + Vector3(x, 0, z), 0.48, ["h_quilt", "h_plaid", "h_linen"][i % 3], i)
		else:
			Bed.lump(b, Vector3(0.62, 0.3, 0.3), c + Vector3(x, 0, z), i * 0.7, ["h_orange", "h_wool", "h_blanket_red"][(i / 3) % 3], i)
	# Sapatos tirados no pé da cama.
	for i in range(6):
		Bed.shoes(b, c + Vector3(-10.9 + i * 3.7, 0, -1.72), 0.2 * sin(i * 3.0), ["h_boot", "h_wool", "h_boot"][i % 3], 1.0 if i % 3 else 0.75)
	# Canto da comida: fogareiro, panelas e água, entre as janelas.
	b.box(Vector3(0.5, 0.34, 0.4), c + Vector3(-11.55, 0.17, -1.2), "h_plank", false)
	b.tube(0.09, 0.09, c + Vector3(-11.55, 0.385, -1.2), "paint_blue", false)
	b.prop("world/pot_enamel_01", c + Vector3(-11.55, 0.43, -1.2), 0.5, 0.26)
	for i in range(6):
		Bed.jug(b, c + Vector3(-11.7 + 0.28 * (i % 2), 0, -0.6 + 0.3 * (i / 2)), i)
	# Cobertas que chegaram de barco, ainda em pilha.
	for i in range(3):
		Bed.stack(b, c + Vector3(11.5, 0, 1.3 + i * 0.5), PI * 0.5, 5 - i, i, Vector2(0.44, 0.36))
	# Coletes e um varalzinho de meias.
	for i in range(4):
		vest(b, c + Vector3(11.4, 0.01 + i * 0.085, 0.45), 0.2 * sin(i * 2.0))
	for i in range(7):
		pinned(b, c + Vector3(-3.3 + i * 0.31 + 0.05 * sin(i * 3.0), 1.5 + 0.13 * sin(i * 2.2), 4.14), PI, i)
	# Livro aberto, dominó e brinquedos no corredor das camas.
	Bed.books(b, c + Vector3(1.0, 0, 1.5), 0.6, 3)
	b.prop("hospital/rubber_duck_toy", c + Vector3(-2.6, 0, 1.55), 1.0, 0.09)
	Bed.mug(b, c + Vector3(3.3, 0, 1.45))
	Bed.mug(b, c + Vector3(3.5, 0, 1.6), "paint_blue")


static func _children(b: Builder, c: Vector3) -> void:
	for spot: Array in KID_PALLETS:
		Bed.pallet(b, c + Vector3(spot[0], 0, spot[1]), spot[2], spot[3], spot[4], 0.78)
	for i in range(3):
		Bed.shoes(b, c + Vector3(-4.3 + i * 1.05, 0, 1.95), 0.3 * sin(i * 4.0), ["h_orange", "h_boot", "h_wool"][i], 0.66)
	Bed.pack(b, c + Vector3(-2.2, 0, -3.8), 0.1, "h_orange")
	Bed.stack(b, c + Vector3(1.2, 0, -3.8), 0.1, 5, 3)
	Bed.bundle(b, c + Vector3(-5.0, 0, -1.2), 0.4, "h_quilt", 0)
	Bed.books(b, c + Vector3(4.4, 0.5, 1.15), 0.3, 3)
	for i in range(6):
		pinned(b, c + Vector3(-1.9 - 0.3 * i, 1.35 + 0.12 * sin(i * 2.0), 4.14), PI, i + 3)


static func _nurse(b: Builder, c: Vector3) -> void:
	# Dois leitos de triagem: um atrás do lençol, outro no canto, com soro.
	for spot: Array in [[Vector3(-5.1, 0, -3.35), PI * 0.5, 9], [Vector3(-5.3, 0, -0.75), PI * 0.5, 10], [Vector3(5.5, 0, 2.5), PI, 7]]:
		b.prop("hospital/old_bed_frame", c + spot[0], spot[1], 2.0)
		b.block(Vector3(0.95, 0.6, 1.95), Transform3D(Basis(Vector3.UP, spot[1]), c + spot[0] + Vector3(0, 0.3, 0)))
		Bed.pad(b, Vector3(0.82, 0.17, 1.82), c + spot[0] + Vector3(0, 0.42, 0), spot[1], "h_linen", spot[2], 9.0, 0.16)
		Bed.bedding(b, c + spot[0], spot[1], 0.40, 0.58, 1.84, spot[2], {9: Bed.MADE, 10: Bed.TOSSED, 7: Bed.SLEPT}[spot[2]])
	# Quem chegou por último ficou no chão.
	for i in range(2):
		Bed.pallet(b, c + Vector3(0.55 + i * 1.15, 0, -1.95), 0.05 - 0.09 * i, 13 + i * 3, [Bed.TOSSED, Bed.MADE][i])
	Bed.shoes(b, c + Vector3(0.6, 0, -0.75), 0.2, "h_boot")
	# Quem espera a vez se ajeitou no chão, fora do caminho da porta à mesa.
	Bed.nook(b, c + Vector3(-4.1, 0, 2.0), 0.15, 4)
	Bed.bundle(b, c + Vector3(-3.05, 0, 2.35), 0.48, "h_quilt", 2)
	Bed.pack(b, c + Vector3(-3.1, 0, 1.75), -0.5, "h_orange")
	Bed.nook(b, c + Vector3(1.2, 0, 1.75), -0.1, 1)
	Bed.lump(b, Vector3(0.62, 0.3, 0.3), c + Vector3(0.1, 0, 1.95), 0.5, "h_wool", 1)
	Bed.stack(b, c + Vector3(2.25, 0, 1.6), 0.2, 5, 4)
	# Haste do soro.
	var drip := c + Vector3(4.75, 0, 3.5)
	b.tube(0.012, 1.75, drip + Vector3(0, 0.875, 0), "chrome", false)
	for i in range(3):
		b.box(Vector3(0.24, 0.02, 0.02), drip + Vector3(0, 0.02, 0), "chrome", false, Vector3(0, i * PI / 3.0, 0))
	b.box(Vector3(0.18, 0.012, 0.012), drip + Vector3(0.05, 1.74, 0), "chrome", false)
	Bed.pad(b, Vector3(0.12, 0.045, 0.19), drip + Vector3(0.12, 1.62, 0.02), 0.0, "h_jug", 1, 4.0, 0.0, PI * 0.5)
	b.tube(0.004, 0.85, drip + Vector3(0.27, 1.14, -0.05), "h_gauze", false, Vector3(0.1, 0, 0.38))
	# Mesa de curativos: bandeja, frascos, rolos, tesoura, bacia e toalhas.
	var top := c + Vector3(4.9, 0.83, 0.6)
	b.box(Vector3(0.36, 0.012, 0.24), top + Vector3(-0.36, 0.006, 0.08), "chrome", false)
	for i in range(3):
		Bed.bottle(b, top + Vector3(-0.47 + i * 0.1, 0.012, 0.12), ["h_amber", "h_jug", "h_amber"][i], 0.9)
	for i in range(5):
		b.tube(0.035, 0.07, top + Vector3(-0.15 + 0.08 * (i % 3), 0.036 + 0.066 * (i / 3), -0.19), "h_gauze", false, Vector3(PI * 0.5, 0.1 * i, 0))
	Bed.stack(b, c + Vector3(5.2, 0.0, 0.62), 0.05, 5, 0, Vector2(0.36, 0.3))
	# Escrivaninha: remédios contados, papéis e caneca.
	var desk := c + Vector3(-2.0, 0.78, -0.9)
	for i in range(7):
		Bed.bottle(b, desk + Vector3(-0.05 + 0.085 * i - 0.24 * (i / 5), 0, 0.24 - 0.1 * (i / 5)), "h_amber" if i % 3 else "h_jug", 0.62)
	Bed.mug(b, desk + Vector3(0.72, 0, 0.2))
	for i in range(4):
		b.box(Vector3(0.21, 0.003, 0.29), desk + Vector3(-0.72 + 0.02 * i, 0.003 + 0.003 * i, 0.1), "paper", false, Vector3(0, 0.15 * sin(i * 3.0), 0))
	# Bancada nova ao longo das janelas: caixas de remédio, lençóis lavados e a chaleira.
	var bench := c + Vector3(-0.6, 0, -3.75)
	b.box(Vector3(2.3, 0.05, 0.6), bench + Vector3(0, 0.78, 0), "h_plank", false)
	for x: float in [-1.05, 1.05]:
		b.box(Vector3(0.06, 0.76, 0.5), bench + Vector3(x, 0.38, 0), "h_plank", false)
	b.block(Vector3(2.3, 0.8, 0.6), Transform3D(Basis.IDENTITY, bench + Vector3(0, 0.4, 0)))
	b.prop("hospital/medical_box", bench + Vector3(-0.75, 0.81, 0.0), 0.2, 0.4)
	for i in range(3):
		Bed.stack(b, bench + Vector3(-0.22 + i * 0.38, 0.805, -0.02), 0.04 * i, 5 - i, i * 2)
	for i in range(9):
		Bed.bottle(b, bench + Vector3(0.72 + 0.085 * (i % 4), 0.805, -0.14 + 0.1 * (i / 4)), ["h_amber", "h_amber", "h_jug"][i % 3], 0.8 + 0.25 * (i % 2))
	for i in range(4):
		b.box(Vector3(0.36, 0.28, 0.4), bench + Vector3(-0.8 + 0.42 * (i % 3), 0.14 + 0.285 * (i / 3), 0.0), ["h_plank", "white", "paint_green"][i % 3], false, Vector3(0, 0.08 * sin(i * 4.0), 0))
	Bed.bucket(b, bench + Vector3(0.75, 0, 0.12), "white")
	# Roupa suja e lavada, pano de chão e água.
	b.tube(0.3, 0.62, c + Vector3(-6.0, 0.31, 2.6), "h_wool", false, Vector3.ZERO, 0.34, 18)
	Bed.heap(b, c + Vector3(-6.0, 0.56, 2.6), 0.66, "h_linen", 2)
	Bed.heap(b, c + Vector3(-5.45, 0, 2.9), 0.6, "h_gauze", 1)
	for i in range(6):
		Bed.jug(b, c + Vector3(6.1 - 0.32 * (i / 2), 0, -3.9 + 0.33 * (i % 2)) + Vector3(0, 0, 0.0), i)
	Bed.bucket(b, c + Vector3(0.5, 0, 3.75), "metal")
	b.tube(0.013, 1.35, c + Vector3(0.42, 0.68, 3.93), "h_plank", false, Vector3(0.14, 0, 0.1))
	Bed.heap(b, c + Vector3(0.52, 0.2, 3.78), 0.34, "h_gauze", 3)
	# Fila de quem espera: cadeiras, com casaco e sacola deixados no lugar.
	for i in range(3):
		b.prop("hospital/plastic_monobloc_chair_01", c + Vector3(-4.9 + i * 0.78, 0, 3.75), PI + 0.08 * sin(i * 4.0) + PI, 0.82, Vector3(0.45, 0.45, 0.45))
	Bed.heap(b, c + Vector3(-4.12, 0.42, 3.72), 0.44, "h_plaid", 0)
	Bed.bundle(b, c + Vector3(-3.0, 0, 3.55), 0.36, "h_floral", 1)
	# Quadro de leitos, escrito à mão.
	var board := c + Vector3(-3.6, 1.65, 4.13)
	b.box(Vector3(1.7, 1.0, 0.03), board, "h_plank", false)
	b.box(Vector3(1.58, 0.88, 0.02), board + Vector3(0, 0, -0.012), "paint_green", false)
	for i in range(14):
		b.box(Vector3(0.24 + 0.09 * sin(i * 3.0), 0.018, 0.006), board + Vector3(0.52 - 0.5 * (i / 5), 0.27 - 0.15 * (i % 5), -0.024), "paper", false)
	for i in range(5):
		pinned(b, c + Vector3(-5.1 - 0.27 * i, 1.55 + 0.1 * sin(i * 2.0), 4.13), PI, i * 2)
	# Doações que chegaram de barco, por separar, entre a porta e a mesa.
	var pile := c + Vector3(1.3, 0, 0.4)
	for i in range(5):
		b.box(Vector3(0.48, 0.32, 0.38), pile + Vector3(0.52 * (i % 3) - 0.1, 0.16 + 0.325 * (i / 3), 0.03 * sin(i * 3.0)), ["h_plank", "h_box", "h_box", "h_plank", "h_box"][i], false, Vector3(0, 0.12 * sin(i * 2.6), 0))
	b.block(Vector3(1.6, 0.6, 0.5), Transform3D(Basis.IDENTITY, pile + Vector3(0.42, 0.3, 0)))
	Bed.heap(b, pile + Vector3(0.95, 0.32, 0.0), 0.55, "h_quilt", 1)
	Bed.stack(b, pile + Vector3(0.05, 0.65, 0.0), 0.1, 4, 3)
	Bed.bundle(b, pile + Vector3(-0.35, 0, 0.5), 0.46, "h_plaid", 0)
	Bed.bundle(b, pile + Vector3(0.25, 0, 0.55), 0.38, "h_floral", 3)
	Bed.pack(b, pile + Vector3(0.85, 0, 0.45), 0.2, "h_wool")
	# Colchões de sobra, empilhados, e a cadeira de rodas que ainda roda.
	for i in range(5):
		Bed.pad(b, Vector3(0.84, 0.16, 1.86), c + Vector3(3.5 + 0.03 * sin(i * 3.0), i * 0.145, -1.5), PI * 0.5 + 0.05 * sin(i * 2.4), ["h_stripe", "h_linen", "h_stripe", "h_gauze", "h_stripe"][i], i, 9.0, 0.16)
	b.block(Vector3(1.86, 0.74, 0.84), Transform3D(Basis.IDENTITY, c + Vector3(3.5, 0.37, -1.5)))
	Bed.heap(b, c + Vector3(3.1, 0.73, -1.45), 0.62, "h_plaid", 2)
	b.prop("hospital/wheelchair_01", c + Vector3(1.5, 0, 2.9), 2.6, 0.95)
	# Biombo de lençol do leito do canto.
	for x: float in [3.95, 4.05]:
		b.tube(0.014, 1.75, c + Vector3(x, 0.87, 1.55 + (x - 3.95) * 18.0), "chrome", false)
	Bed.curtain(b, c + Vector3(3.95, 1.74, 1.55), c + Vector3(4.05, 1.74, 3.35), 1.35, "h_stripe", 1)
