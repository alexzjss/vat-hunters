## Os móveis de cada cômodo do hospital. `c` é o meio do cômodo no chão; +X é leste e -Z, norte.
extends RefCounted

const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const Bedding := preload("res://scripts/cases/hospital/ward_bedding.gd")
const Shelter := preload("res://scripts/cases/hospital/ward_shelter.gd")
const BLANKETS := ["h_blanket", "h_linen", "h_blanket_red"]


static func furnish(id: String, b: Builder, c: Vector3) -> void:
	match id:
		"children":
			for i in range(3):
				var cot := c + Vector3(-3.9 + i * 3.4, 0, -2.6)
				bed(b, cot, i, 0.78, false, 0.0, Shelter.is_taken(id, cot, c))
			b.box(Vector3(1.6, 0.5, 1.0), c + Vector3(3.6, 0.25, 1.4), "h_plank")
			for i in range(6):
				b.box(Vector3.ONE * 0.13, c + Vector3(3.2 + 0.2 * (i % 4), 0.57 + 0.13 * (i / 4), 1.3 + 0.17 * (i % 2)), ["paint_red", "paint_blue", "paint_yellow"][i % 3], false, Vector3(0, i, 0))
			for i in range(5):
				b.box(Vector3(0.3, 0.22, 0.01), c + Vector3(-5.38, 1.5 + 0.1 * sin(i * 3.0), -1.5 + i * 0.6), "paper", false, Vector3(0, PI * 0.5, 0.06 * sin(i * 5.0)))
		"nurse":
			desk(b, c + Vector3(-2.0, 0, -0.9))
			b.box(Vector3(0.6, 0.35, 0.4), c + Vector3(-1.5, 0.95, -1.0), "metal")
			b.box(Vector3(0.04, 0.3, 0.04), c + Vector3(-2.2, 0.9, -0.8), "chrome", false)
			b.tube(0.04, 0.07, c + Vector3(-2.2, 1.07, -0.8), "black", false)
			b.prop("hospital/vintage_cabinet_01", c + Vector3(4.4, 0, -3.4), 0.0, 1.9, Vector3(1.0, 1.9, 0.5))
			b.prop("hospital/Shelf_01", c + Vector3(1.6, 0, -3.6), 0.0, 1.9, Vector3(1.1, 1.9, 0.5))
			for i in range(2):
				Bedding.stack(b, c + Vector3(-6.05, 0, 0.75 + i * 0.6), PI * 0.5, 8 - i * 2, i, Vector2(0.54, 0.5))
			b.box(Vector3(1.2, 0.06, 0.6), c + Vector3(4.9, 0.8, 0.6), "h_plank")
			for x: float in [4.4, 5.4]:
				b.box(Vector3(0.07, 0.78, 0.5), c + Vector3(x, 0.39, 0.6), "h_plank")
			b.tube(0.11, 0.26, c + Vector3(4.8, 0.96, 0.6), "chrome", false)
		"old_ward":
			for i in range(3):
				bed(b, c + Vector3(-3.9 + i * 3.2, 0, 2.7), i + 1, 1.0, i == 0, PI)
		"bathroom":
			for i in range(4):
				b.box(Vector3(0.08, 2.1, 1.7), c + Vector3(-5.6 + i * 1.5, 1.05, 3.2), "h_plank")
			for i in range(3):
				b.tube(0.19, 0.42, c + Vector3(-4.85 + i * 1.5, 0.21, 3.5), "white", true, Vector3.ZERO, 0.23)
				b.box(Vector3(0.5, 0.18, 0.4), c + Vector3(2.4 + i * 1.3, 0.82, 3.9), "white")
				b.box(Vector3(0.5, 0.6, 0.02), c + Vector3(2.4 + i * 1.3, 1.6, 4.12), "glass", false)
			b.box(Vector3(1.1, 0.012, 0.14), c + Vector3(1.0, 0.012, -3.85), "white", false)
		"waiting":
			for i in range(2):
				bench(b, c + Vector3(-4.4 + i * 3.0, 0, 3.4))
			table(b, c + Vector3(-1.2, 0, 0.9), 2.6)
			for i in range(5):
				b.tube(0.07, 0.34, c + Vector3(-2.1 + i * 0.4, 0.86, 0.9 + 0.1 * (i % 2)), "wood", false, Vector3(PI * 0.5, 0.3 * i, 0))
			b.prop("hospital/cardboard_box_01", c + Vector3(5.6, 0, 3.0), 0.4, 0.6, Vector3(0.5, 0.5, 0.5))
			b.prop("hospital/cardboard_box_01", c + Vector3(5.0, 0, 3.6), 0.1, 0.5, Vector3(0.4, 0.4, 0.4))
			# A gaiola do papagaio, com um pano por cima.
			b.tube(0.24, 0.55, c + Vector3(3.4, 1.05, 3.5), "h_blanket_red", false, Vector3.ZERO, 0.14)
			b.box(Vector3(0.5, 0.76, 0.5), c + Vector3(3.4, 0.38, 3.5), "h_plank")
		"big_ward":
			for i in range(6):
				var cot := c + Vector3(-10.6 + i * 3.7, 0, -2.9)
				bed(b, cot, i, 1.0, false, 0.0, Shelter.is_taken(id, cot, c))
			for i in range(4):
				var cot := c + Vector3(-1.4 + i * 3.6, 0, 2.7)
				bed(b, cot, i + 2, 1.0, false, PI, Shelter.is_taken(id, cot, c))
			# Lençóis em cordas, entre as famílias.
			for i in range(3):
				Bedding.curtain(b, c + Vector3(-5.1 + i * 7.3, 2.19, -3.95), c + Vector3(-5.1 + i * 7.3, 2.19, -1.45), 1.72, ["h_stripe", "h_quilt", "h_linen"][i], i)
				b.box(Vector3(0.02, 0.02, 4.2), c + Vector3(-5.1 + i * 7.3, 2.2, -2.2), "wood", false)
			# O rádio do barco, em cima de um caixote.
			b.box(Vector3(0.7, 0.7, 0.5), c + Vector3(10.6, 0.35, -0.6), "h_plank")
			b.prop("vila/vintage_radio_transceiver", c + Vector3(10.6, 0.7, -0.6), -PI * 0.5, 0.42)
			b.box(Vector3(0.16, 0.12, 0.01), c + Vector3(9.2, 1.45, -3.98), "paper", false)
			for i in range(3):
				b.box(Vector3(0.5, 0.33, 0.3), c + Vector3(-9.0 + i * 6.0, 0.17, -0.9), "h_plank", false, Vector3(0, i, 0))
				Bedding.pad(b, Vector3(0.48, 0.05, 0.3), c + Vector3(-9.0 + i * 6.0, 0.33, -0.9), i, ["h_floral", "h_plaid", "h_wool"][i], i, 5.0)
		"canteen":
			for i in range(3):
				table(b, c + Vector3(-6.0 + i * 5.4, 0, 0.6), 3.0)
				bench(b, c + Vector3(-6.0 + i * 5.4, 0, 1.7))
				bench(b, c + Vector3(-6.0 + i * 5.4, 0, -0.5))
			for i in range(9):
				b.box(Vector3(0.09, 0.02, 0.045), c + Vector3(-6.8 + i * 0.11, 0.8, 0.5 + 0.07 * (i % 3)), "candle", false, Vector3(0, i * 0.8, 0))
			phone(b, c + Vector3(8.6, 1.4, -4.1))
		"lab":
			bench_long(b, c + Vector3(-1.0, 0, -3.5), 6.6)
			b.prop("hospital/vintage_cabinet_01", c + Vector3(-4.6, 0, 0.6), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
			b.box(Vector3(0.38, 0.16, 0.28), c + Vector3(-2.4, 1.0, -3.4), "h_plank", false)
			for i in range(9):
				b.tube(0.035, 0.16, c + Vector3(-1.4 + i * 0.28, 0.99, -3.6 + 0.1 * (i % 2)), "glass", false)
		"xray":
			b.box(Vector3(2.1, 0.75, 0.75), c + Vector3(0.6, 0.37, -1.6), "metal")
			b.box(Vector3(0.3, 2.3, 0.3), c + Vector3(1.9, 1.15, -2.5), "h_rust")
			b.box(Vector3(1.3, 0.25, 0.35), c + Vector3(1.2, 2.1, -1.8), "h_rust", false)
			b.box(Vector3(1.4, 0.9, 0.08), c + Vector3(-4.0, 1.7, -4.0), "white", false)
		"archive":
			for i in range(4):
				b.prop("hospital/drawer_cabinet", c + Vector3(-4.6 + i * 1.5, 0, 3.6), PI, 1.35, Vector3(0.6, 1.35, 0.6))
			for i in range(2):
				b.prop("hospital/Shelf_01", c + Vector3(-4.0 + i * 2.6, 0, -0.8), 0.0, 1.9, Vector3(1.1, 1.9, 0.5))
			table(b, c + Vector3(3.6, 0, 1.6), 1.6)
		"dressings":
			b.box(Vector3(2.0, 0.75, 0.75), c + Vector3(3.6, 0.37, 2.6), "metal")
			b.box(Vector3(1.9, 0.12, 0.7), c + Vector3(3.6, 0.8, 2.6), "h_linen", false)
			for i in range(7):
				b.tube(0.06, 0.1, c + Vector3(-5.7, 1.15, 1.4 - i * 0.24), "h_gauze", false, Vector3(0, 0, PI * 0.5))
			b.box(Vector3(0.45, 1.1, 2.0), c + Vector3(-6.0, 0.55, 0.7), "h_plank")
		"lobby":
			b.box(Vector3(3.2, 1.05, 0.7), c + Vector3(-2.9, 0.52, -1.4), "h_plank")
			b.box(Vector3(3.3, 0.06, 0.85), c + Vector3(-2.9, 1.08, -1.4), "wood_dark", false)
			b.box(Vector3(1.5, 1.0, 0.05), c + Vector3(3.6, 1.7, -4.1), "h_plank", false)
			for i in range(6):
				b.box(Vector3(0.24, 0.3, 0.01), c + Vector3(3.1 + 0.33 * (i % 4), 1.5 + 0.36 * (i / 4), -4.06), "paper", false, Vector3(0, 0, 0.05 * sin(i * 4.0)))
			# Por dentro, a porta de entrada.
			b.box(Vector3(2.4, 2.6, 0.1), c + Vector3(0, 1.3, 4.1), "h_rust", false)
			b.box(Vector3(0.05, 2.6, 0.13), c + Vector3(0, 1.3, 4.08), "black", false)
			for x: float in [-0.5, 0.5]:
				b.box(Vector3(0.5, 0.7, 0.14), c + Vector3(x, 1.8, 4.08), "glow:#7f8b92", false)
		"kitchen":
			b.box(Vector3(2.6, 0.9, 0.9), c + Vector3(-1.0, 0.45, -3.5), "metal")
			table(b, c + Vector3(0.4, 0, 0.6), 2.4)
			for i in range(5):
				b.tube(0.14 - 0.01 * i, 0.16, c + Vector3(-2.0 + i * 0.45, 0.99, -3.5), "chrome", false)
		"power":
			# Piso elevado, com rampa na porta.
			b.box(Vector3(12.6, 0.3, 6.6), c + Vector3(0, 0.15, -0.8), "h_concrete")
			b.mesh_solid(PackedVector3Array([c + Vector3(-1.2, 0.0, 3.9), c + Vector3(1.4, 0.0, 3.9), c + Vector3(1.4, 0.3, 2.5), c + Vector3(-1.2, 0.0, 3.9), c + Vector3(1.4, 0.3, 2.5), c + Vector3(-1.2, 0.3, 2.5)]))
			b.box(Vector3(2.6, 0.06, 1.45), c + Vector3(0.1, 0.13, 3.2), "h_plank", false, Vector3(0.21, 0, 0))
			b.box(Vector3(2.8, 1.3, 1.3), c + Vector3(1.8, 0.95, -2.4), "paint_green")
			b.box(Vector3(0.9, 0.7, 1.0), c + Vector3(3.6, 0.65, -2.4), "metal")
			b.tube(0.1, 2.0, c + Vector3(2.6, 2.5, -2.4), "h_rust", false)
			b.box(Vector3(2.2, 1.7, 0.3), c + Vector3(-3.6, 1.6, -3.95), "metal")
			for i in range(5):
				b.box(Vector3(0.14, 0.3, 0.1), c + Vector3(-4.4 + i * 0.4, 1.7, -3.76), "paint_red" if i > 1 else "paint_yellow", false, Vector3(0.5 if i > 1 else -0.5, 0, 0))
			table(b, c + Vector3(-4.6, 0.3, 0.2), 1.5)
			b.prop("hospital/wall_clock", c + Vector3(-6.32, 2.3, -1.6), PI * 0.5, 0.42)
			phone(b, c + Vector3(-1.6, 1.7, -4.05))
		"chapel":
			for i in range(3):
				bench(b, c + Vector3(0, 0, -1.6 + i * 1.5))
			b.box(Vector3(1.8, 0.95, 0.6), c + Vector3(0, 0.47, 3.4), "h_plank")
			b.box(Vector3(0.1, 1.2, 0.08), c + Vector3(0, 2.2, 4.05), "wood_dark", false)
			b.box(Vector3(0.7, 0.1, 0.08), c + Vector3(0, 2.4, 4.05), "wood_dark", false)
		"phones":
			b.box(Vector3(3.4, 1.7, 0.6), c + Vector3(0, 0.85, 3.6), "h_plank")
			for i in range(24):
				b.tube(0.02, 0.03, c + Vector3(-1.3 + 0.24 * (i % 12), 1.2 + 0.2 * (i / 12), 3.28), "chrome", false, Vector3(PI * 0.5, 0, 0), -1.0, 8)
			phone(b, c + Vector3(3.4, 1.4, 4.05))
		"baths":
			for i in range(6):
				var t := c + Vector3(-8.0 + 5.5 * (i % 3), 0, -1.65 + 3.5 * (i / 3))
				for side: float in [-1.0, 1.0]:
					b.box(Vector3(3.4, 1.15, 0.2), t + Vector3(0, 0.57, side * 1.0), "h_tile")
					b.box(Vector3(0.2, 1.15, 2.0), t + Vector3(side * 1.7, 0.57, 0), "h_tile")
				b.box(Vector3(3.2, 0.06, 1.8), t + Vector3(0, 0.12, 0), "h_tile", false)
				var sheet := MeshInstance3D.new()
				var shape := BoxMesh.new()
				shape.size = Vector3(3.2, 0.02, 1.8)
				sheet.mesh = shape
				sheet.material_override = Art.skin("tar")
				sheet.name = "TubWater%d" % i
				sheet.position = t + Vector3(0, 1.02, 0)
				b.root.add_child(sheet)
				b.text(str(i + 1), t + Vector3(0, 0.98, 1.12), 0.0, 90, Color("#c8c2aa"), 0.003)
		"gallery":
			b.box(Vector3(13.6, 1.15, 6.4), c + Vector3(0, 0.57, 0.9), "h_concrete")
			b.box(Vector3(4.6, 1.3, 0.3), c + Vector3(0, 2.2, 4.0), "metal")
			# Degraus da porta até o piso seco.
			b.mesh_solid(PackedVector3Array([c + Vector3(-1.0, 0.0, -4.15), c + Vector3(1.0, 0.0, -4.15), c + Vector3(1.0, 1.15, -2.3), c + Vector3(-1.0, 0.0, -4.15), c + Vector3(1.0, 1.15, -2.3), c + Vector3(-1.0, 1.15, -2.3)]))
			for i in range(6):
				b.box(Vector3(2.0, 0.2, 0.33), c + Vector3(0, 0.06 + i * 0.19, -4.0 + i * 0.31), "h_concrete", false)
		"laundry":
			for i in range(3):
				b.tube(0.55, 1.3, c + Vector3(-3.4 + i * 1.7, 0.65, -3.2), "metal", true)
		"linen":
			for i in range(3):
				b.prop("hospital/Shelf_01", c + Vector3(-4.4 + i * 1.5, 0, -3.6), 0.0, 1.9, Vector3(1.1, 1.9, 0.5))
		"boiler":
			b.tube(1.0, 3.0, c + Vector3(-3.6, 1.2, 1.6), "h_rust", true, Vector3(0, 0, PI * 0.5))
			b.box(Vector3(1.9, 2.4, 1.6), c + Vector3(3.4, 1.2, 2.8), "brick")
			b.box(Vector3(0.9, 0.8, 0.1), c + Vector3(3.4, 1.2, 1.95), "h_rust", false)
		"store":
			for i in range(5):
				b.prop("hospital/cardboard_box_01", c + Vector3(-3.0 + i * 1.3, 0, 3.0), i * 0.7, 0.7, Vector3(0.6, 0.6, 0.6))
		"lockers":
			for i in range(5):
				b.box(Vector3(0.7, 1.9, 0.5), c + Vector3(-1.4 + i * 0.75, 0.95, 3.7), "paint_green")
		"cold":
			for i in range(6):
				b.box(Vector3(0.9, 0.8, 0.12), c + Vector3(-1.2 + (i % 3) * 1.1, 0.6 + 1.0 * (i / 3), 4.05), "chrome", false)


static func bed(b: Builder, at: Vector3, seed_value: int, size := 1.0, bare := false, yaw := 0.0, taken := false) -> void:
	b.prop("hospital/old_bed_frame", at, yaw, 2.0 * size, Vector3(0.95, 0.6, 1.95) * size)
	Bedding.pad(b, Vector3(0.82, 0.17, 1.82) * size, at + Vector3(0, 0.42 * size, 0), yaw, "h_stripe" if bare or seed_value % 2 else "h_linen", seed_value, 9.0, 0.16)
	if not bare:
		Bedding.bedding(b, at, yaw, 0.40 * size, 0.585 * size, 1.84 * size, seed_value, Bedding.SLEPT if taken else [Bedding.MADE, Bedding.TOSSED][(seed_value / 2) % 2], size)


static func table(b: Builder, at: Vector3, long: float) -> void:
	b.box(Vector3(long, 0.06, 0.8), at + Vector3(0, 0.75, 0), "h_plank")
	for x: float in [-1.0, 1.0]:
		b.box(Vector3(0.08, 0.74, 0.65), at + Vector3(x * (long * 0.5 - 0.15), 0.37, 0), "h_plank")


static func desk(b: Builder, at: Vector3) -> void:
	table(b, at, 1.8)
	b.box(Vector3(0.45, 0.6, 0.6), at + Vector3(-0.55, 0.42, 0), "h_plank")


static func bench(b: Builder, at: Vector3) -> void:
	b.box(Vector3(2.4, 0.06, 0.36), at + Vector3(0, 0.45, 0), "h_plank")
	for x: float in [-0.9, 0.9]:
		b.box(Vector3(0.07, 0.44, 0.32), at + Vector3(x, 0.22, 0), "h_plank", false)


static func bench_long(b: Builder, at: Vector3, long: float) -> void:
	b.box(Vector3(long, 0.86, 0.7), at + Vector3(0, 0.43, 0), "h_plank")
	b.box(Vector3(long + 0.06, 0.05, 0.76), at + Vector3(0, 0.89, 0), "h_concrete", false)


## Telefone interno, de parede.
static func phone(b: Builder, at: Vector3) -> void:
	b.box(Vector3(0.2, 0.28, 0.1), at, "black", false)
	b.box(Vector3(0.05, 0.22, 0.05), at + Vector3(-0.15, 0, 0.04), "black", false)
