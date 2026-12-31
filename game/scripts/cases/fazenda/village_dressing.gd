## O acabamento de São Brás do Vau: madeira pintada de cores gastas, uma por morador,
## varandinhas, lenha e varal. As portas ficam todas abertas, com luz âmbar dentro.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/fazenda/farm_dressing.gd")

const COATS := {"v_ochre": "#9c8c6c", "v_blue": "#818d92", "v_rose": "#94807a", "v_green": "#7b8274", "v_white": "#b5b1a6", "v_bare": "#75685b"}
## Prédio -> [cor de janela e porta, parede de dentro, fundura da varandinha (0: sem)].
const TOWN := {
	"venda": ["v_green", "c1_kitchen", 1.9], "oficina": ["wood_dark", "planks", 0.0], "olivia": ["c1_trim", "c1_paper_ochre", 1.6],
	"norberto": ["v_green", "planks", 1.4], "fechada_1": ["c1_trim", "", 1.4], "escola": ["v_blue", "", 1.6], "simao": ["c1_trim", "c1_kitchen", 1.3],
	"fechada_2": ["v_rose", "", 1.3], "capela": ["c1_trim", "c1_kitchen", 0.0],
}


## Fogões acesos: cano por dentro, chaminé por fora.
const STOVES := {"venda": Vector2(4.6, 0.6), "olivia": Vector2(0.4, -3.2), "norberto": Vector2(0.4, -3.0)}


static func load_skins() -> void:
	for id: String in COATS:
		if not Art._skins.has(id):
			var made := (Art.skin("c1_siding") as StandardMaterial3D).duplicate() as StandardMaterial3D
			made.albedo_color = Color(COATS[id])
			made.uv1_scale = Vector3.ONE / 2.7
			Art._skins[id] = made


# --- por fora: o espaço é o do prédio, com a rua em +Z ---

static func outside(b: Builder, id: String, size: Vector3, y: float, open: bool) -> void:
	var trim: String = TOWN[id][0]
	var front := size.z * 0.5
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(size.x + 0.2, 0.2, 0.06), Vector3(0, y + size.y - 0.1, side * (front + 0.1)), "c1_trim", false)
		b.box(Vector3(0.06, 0.2, size.z + 0.2), Vector3(side * (size.x * 0.5 + 0.1), y + size.y - 0.1, 0), "c1_trim", false)
	if id != "oficina" and id != "capela":
		for side: float in [-1.0, 1.0]:
			for fold: float in [-1.0, 1.0]:
				_shutter(b, Vector3(side * size.x * 0.3 + fold * 0.87, y + 1.47, front + 0.12), trim, 0.12 if not open and fold > 0.0 else 0.0)
	if open and id != "oficina" and id != "capela":
		b.rock(Vector3(0.24, 0.16, 0.2), Vector3(1.2, y + 0.06, front + 0.75), 5, "stone", false)
	if STOVES.has(id):
		var at: Vector2 = STOVES[id]
		b.box(Vector3(0.6, 2.6, 0.6), Vector3(at.x, y + size.y + 1.35, at.y), "brick", false)
		b.box(Vector3(0.74, 0.14, 0.74), Vector3(at.x, y + size.y + 2.65, at.y), "brick", false)
		b.tube(0.07, size.y - 0.95, Vector3(at.x, y + 0.95 + (size.y - 0.95) * 0.5, at.y), "c1_iron", false, Vector3.ZERO, -1.0, 10)
	var deep: float = TOWN[id][2]
	if deep > 0.0:
		_stoop(b, size, y, deep, id)
	match id:
		"venda":
			_wood(b, Vector3(-4.4, y, front + 0.5), 1.4)
			b.box(Vector3(2.0, 0.07, 0.42), Vector3(3.4, y + 0.45, front + 0.55), "wood")
			for x: float in [-0.8, 0.8]:
				b.box(Vector3(0.08, 0.42, 0.36), Vector3(3.4 + x, y + 0.21, front + 0.55), "wood_dark", false)
			Dressing.aged(b.prop("vila/wicker_basket_01", Vector3(1.6, y, front + 0.55), 0.3, 0.42))
			Dressing.aged(b.prop("fazenda/wooden_barrels_01", Vector3(-6.6, b.ground(-6.6, 2.4), 2.4), 1.2, 1.4))
		"oficina":
			Dressing.aged(b.prop("world/old_tyre", Vector3(5.2, b.ground(5.2, front + 0.4), front + 0.4), 0.0, 0.66))
			Dressing.aged(b.prop("world/rusted_wheel_rim_01", Vector3(4.4, b.ground(4.4, front + 0.6), front + 0.6), 0.8, 0.42))
			Dressing.aged(b.prop("world/metal_jerrycan", Vector3(5.7, b.ground(5.7, front + 0.9), front + 0.9), 0.4, 0.46))
		"olivia":
			_washing(b, Vector3(-size.x * 0.5 - 4.2, 0, -1.0), 5.0)
			Dressing.aged(b.prop("rockingchair_01", Vector3(-3.6, y, front + 0.6), PI + 0.3, 1.05))
			_wood(b, Vector3(4.0, y, front + 0.4), 1.0)
		"norberto":
			_wood(b, Vector3(-size.x * 0.5 - 0.5, b.ground(-size.x * 0.5 - 0.5, 0), 0), 2.6, true)
			Dressing.aged(b.prop("vila/rusted_spade_01", Vector3(3.6, y, front + 0.25), 0.2, 1.3))
			b.tube(0.32, 0.5, Vector3(-size.x * 0.5 - 1.9, b.ground(-size.x * 0.5 - 1.9, 1.2) + 0.2, 1.2), "wood", true)
		"simao":
			_wood(b, Vector3(2.6, y, front + 0.45), 1.1)
			for i in range(3):
				b.box(Vector3(0.62, 0.9 + 0.1 * i, 0.12), Vector3(size.x * 0.5 + 1.2 + i * 0.5, b.ground(size.x * 0.5 + 1.2 + i * 0.5, 1.6) + 0.4, 1.6 + 0.2 * i), "stone", true, Vector3(0.12, 0.2 * i, 0.03))
		"fechada_1", "fechada_2":
			b.box(Vector3(1.9, 0.2, 0.05), Vector3(0, y + 1.25, front + 0.14), "planks", false, Vector3(0, 0, 0.32))
			b.box(Vector3(1.9, 0.2, 0.05), Vector3(0, y + 1.0, front + 0.17), "planks", false, Vector3(0, 0, -0.28))
		"escola":
			b.text("ESCOLA RURAL", Vector3(0, y + 2.75, front + 0.2), 0.0, 84, Color("#2f3a40"))
			b.box(Vector3(0.1, 4.2, 0.1), Vector3(5.8, b.ground(5.8, front + 3.0) + 2.0, front + 3.0), "wood_dark")


## A folha da entrada, que fica escancarada e calçada com uma pedra. Devolve a dobradiça;
## giro 0 é fechada.
static func leaf(parent: Node3D, id: String, size: Vector3, y: float) -> Node3D:
	var wide := 4.2 if id == "oficina" else (1.8 if id == "capela" else 1.14)
	var tall := 2.7 if id in ["oficina", "capela"] else 2.1
	var middle := -1.6 if id == "oficina" else 0.0
	var hinge := Node3D.new()
	hinge.position = Vector3(middle + wide * 0.5, y, size.z * 0.5 + 0.03)
	parent.add_child(hinge)
	var skin: String = "own:" + (TOWN[id][0] as String)
	for part: Array in [[Vector3(wide, tall, 0.05), Vector3(-wide * 0.5, tall * 0.5, 0)], [Vector3(wide * 0.72, tall * 0.33, 0.075), Vector3(-wide * 0.5, tall * 0.26, 0)], [Vector3(wide * 0.72, tall * 0.38, 0.075), Vector3(-wide * 0.5, tall * 0.71, 0)]]:
		var node := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		node.mesh = mesh
		node.material_override = Art.skin(skin)
		node.position = part[1]
		hinge.add_child(node)
	return hinge


static func _shutter(b: Builder, at: Vector3, skin: String, tilt: float) -> void:
	var turn := Vector3(0, 0, tilt)
	var basis := Basis.from_euler(turn)
	b.box(Vector3(0.52, 1.18, 0.03), at + Vector3(0, -tilt * 0.4, 0), skin, false, turn)
	for h: float in [-0.52, 0.0, 0.52]:
		b.box(Vector3(0.52, 0.08, 0.05), at + basis * Vector3(0, h, 0.012) + Vector3(0, -tilt * 0.4, 0), skin, false, turn)


## Varandinha de telheiro baixo, com o piso na altura do da casa.
static func _stoop(b: Builder, size: Vector3, y: float, deep: float, id: String) -> void:
	var front := size.z * 0.5
	var wide := size.x - 0.6
	var mid := front + deep * 0.5
	for side: float in [-1.0, 1.0]:
		# O meio fica livre: é onde a rampa sobe.
		var from := 1.05
		var long := wide * 0.5 - from
		b.box(Vector3(long, 0.07, deep), Vector3(side * (from + long * 0.5), y - 0.02, mid), "wood_dark")
		var ground := minf(b.ground(side * wide * 0.5, front + deep), b.ground(side * from, front))
		b.box(Vector3(long, maxf(0.1, y - ground), 0.05), Vector3(side * (from + long * 0.5), (y + ground) * 0.5 - 0.06, front + deep - 0.04), "wood_dark", false)
		for x: float in [from, wide * 0.5]:
			b.box(Vector3(0.12, 2.5, 0.12), Vector3(side * x, y + 1.2, front + deep - 0.1), "c1_trim")
			b.box(Vector3(0.05, 0.06, 0.5), Vector3(side * x, y + 2.2, front + deep - 0.32), "c1_trim", false, Vector3(-0.75, 0, 0))
		if id != "venda":
			b.box(Vector3(long, 0.06, 0.06), Vector3(side * (from + long * 0.5), y + 0.85, front + deep - 0.1), "c1_trim", false)
			for i in range(int(long / 0.17)):
				if (i * 5 + id.length()) % 11 != 0:
					b.box(Vector3(0.035, 0.8, 0.03), Vector3(side * (from + 0.1 + i * 0.17), y + 0.43, front + deep - 0.1), "c1_trim", false)
	b.box(Vector3(wide + 0.5, 0.08, deep + 0.45), Vector3(0, y + 2.6, mid + 0.1), "c1_shingles", false, Vector3(0.16, 0, 0))
	b.box(Vector3(wide + 0.2, 0.14, 0.1), Vector3(0, y + 2.42, front + deep - 0.1), "c1_trim", false)


## Lenha rachada, empilhada contra a parede.
static func _wood(b: Builder, at: Vector3, long: float, along_z := false) -> void:
	for row in range(5):
		for i in range(int(long / 0.15)):
			var off := (i - long / 0.3) * 0.15 + 0.03 * (row % 2)
			b.tube(0.068, 0.42, at + (Vector3(0, 0.08 + row * 0.13, off) if along_z else Vector3(off, 0.08 + row * 0.13, 0)), "wood" if (i + row) % 3 > 0 else "wood_dark", false,
				Vector3(0, 0, PI * 0.5) if along_z else Vector3(PI * 0.5, 0, 0), -1.0, 7)
	b.block(Vector3(0.45, 0.7, long) if along_z else Vector3(long, 0.7, 0.45), Transform3D(Basis.IDENTITY, at + Vector3(0, 0.35, 0)))


static func _washing(b: Builder, at: Vector3, long: float) -> void:
	for side: float in [-0.5, 0.5]:
		b.box(Vector3(0.1, 2.2, 0.1), Vector3(at.x, b.ground(at.x, at.z + side * long) + 1.0, at.z + side * long), "wood_dark")
	var y := b.ground(at.x, at.z) + 2.0
	b.box(Vector3(0.012, 0.012, long), Vector3(at.x, y, at.z), "black", false)
	for i in range(4):
		b.box(Vector3(0.02, 0.7 + 0.25 * (i % 2), 0.75), Vector3(at.x, y - 0.36 - 0.12 * (i % 2), at.z - long * 0.36 + i * 0.95), ["white", "c1_curtain", "white", "cloth"][i], false, Vector3(0, 0, 0.05 * sin(i * 2.0)))


## O MakeHuman traz a pele clara de estúdio: aqui ela pega frio e terra.
static func weathered(figure: Node3D) -> void:
	for part: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		for i in range(part.mesh.get_surface_count()):
			var old := part.get_active_material(i) as BaseMaterial3D
			if old == null:
				continue
			var skin := old.duplicate() as BaseMaterial3D
			var body: bool = part.name.to_lower().begins_with("human") and part.name.length() < 7
			skin.albedo_color = old.albedo_color * (Color(0.72, 0.62, 0.55) if body else Color(0.74, 0.72, 0.7))
			skin.roughness = maxf(skin.roughness, 0.72 if body else 0.9)
			skin.metallic = 0.0
			part.set_surface_override_material(i, skin)


# --- por dentro ---

## Reveste as quatro paredes, saltando os mesmos vãos da fachada.
static func lining(b: Builder, id: String, size: Vector3, y: float, look: Dictionary) -> void:
	var skin: String = TOWN[id][1]
	var x := size.x * 0.5 - 0.1
	var z := size.z * 0.5 - 0.1
	for face: Array in [["front", z, true, 1.0], ["back", -z, true, -1.0], ["right", x, false, -1.0], ["left", -x, false, 1.0]]:
		var half := (size.x if face[2] else size.z) * 0.5 - 0.09
		var gaps: Array = look.get(face[0], []).map(func(hole: Dictionary) -> Array:
			var c: float = hole.x * face[3]
			return [c - hole.w * 0.5, c + hole.w * 0.5, hole.y, hole.y + hole.h])
		Dressing._band(b, face[2], face[1], -half, half, 0.0, size.y, y, skin, 0.02, gaps)
		var inward: float = -signf(face[1])
		Dressing._band(b, face[2], face[1] + inward * 0.02, -half, half, 0.0, 0.14, y, "c1_dark", 0.025, gaps)
		if id in ["olivia", "simao"]:
			Dressing._band(b, face[2], face[1] + inward * 0.018, -half, half, 0.84, 0.9, y, "c1_dark", 0.035, gaps)
	b.box(Vector3(size.x - 0.2, 0.03, size.z - 0.2), Vector3(0, y + size.y - 0.02, 0), "planks" if id in ["oficina", "norberto"] else "c1_ceiling", false)


static func inside(b: Builder, id: String, size: Vector3, y: float) -> void:
	var back := -size.z * 0.5
	match id:
		"venda":
			for spot: Array in [[-4.4, 0.5], [-3.6, 0.42], [4.3, 0.5]]:
				b.box(Vector3(0.7, spot[1], 0.5), Vector3(spot[0], y + spot[1] * 0.5, back + 0.75), "planks")
			Dressing.aged(b.prop("barrel_stove", Vector3(4.6, y, 0.6), -PI * 0.5, 1.0, Vector3(0.7, 1.0, 0.6)))
			Dressing.aged(b.prop("vila/wooden_stool_01", Vector3(0.6, y, 0.4), 0.4, 0.5))
			Dressing.aged(b.prop("vila/vintage_radio_transceiver", Vector3(0.4, y + 1.05, -0.75), 0.2, 0.4))
			Dressing.aged(b.prop("vila/pot_enamel_01", Vector3(4.6, y + 1.0, 0.6), 0.0, 0.28))
		"oficina":
			Dressing.aged(b.prop("farm/sledgehammer_01", Vector3(5.5, y, -2.0), 0.0, 0.85))
			for i in range(7):
				b.box(Vector3(0.05, 0.28 + 0.05 * (i % 3), 0.02), Vector3(2.4 + i * 0.4, y + 1.7, back + 0.15), "metal", false, Vector3(0, 0, 0.1 * sin(i * 2.0)))
			b.box(Vector3(3.2, 0.9, 0.03), Vector3(3.6, y + 1.7, back + 0.13), "wood_dark", false)
			Dressing.aged(b.prop("fazenda/wooden_barrels_01", Vector3(-4.6, y, 2.4), 0.3, 1.4, Vector3(1.3, 0.9, 1.0)))
		"olivia":
			b.box(Vector3(2.6, 0.012, 1.9), Vector3(1.4, y + 0.045, 0.9), "c1_rug_edge", false)
			b.box(Vector3(2.3, 0.013, 1.6), Vector3(1.4, y + 0.047, 0.9), "c1_rug", false)
			Dressing.aged(b.prop("fazenda/mantel_clock_01", Vector3(-2.2, y + 0.79, -1.5), 0.0, 0.34))
			Dressing.aged(b.prop("fazenda/hanging_picture_frame_01", Vector3(-1.2, y + 1.5, back + 0.13), 0.0, 0.55))
			Dressing.aged(b.prop("fazenda/painted_wooden_cabinet", Vector3(-3.6, y, back + 0.42), 0.0, 1.15, Vector3(1.1, 0.9, 0.5)))
			Dressing.aged(b.prop("vintage_day_bed", Vector3(2.4, y, back + 0.6), PI * 0.5, 1.8, Vector3(1.8, 0.5, 0.9)))
		"norberto":
			Dressing.aged(b.prop("barrel_stove", Vector3(0.4, y, back + 0.5), 0.0, 1.0, Vector3(0.6, 1.0, 0.6)))
			Dressing.aged(b.prop("fazenda/Lantern_01", Vector3(2.75, y + 0.79, -2.3), 0.4, 0.3))
			b.box(Vector3(1.0, 0.05, 0.04), Vector3(-1.4, y + 1.7, back + 0.14), "wood_dark", false)
			b.box(Vector3(0.45, 0.85, 0.09), Vector3(-1.6, y + 1.25, back + 0.18), "cloth", false)
		"simao":
			Dressing.aged(b.prop("fazenda/small_wooden_table_01", Vector3(1.6, y, -1.8), 0.0, 0.8, Vector3(0.6, 0.6, 0.6)))
			Dressing.aged(b.prop("fazenda/Lantern_01", Vector3(1.6, y + 0.62, -1.8), 0.4, 0.3))
			Dressing.aged(b.prop("vila/wooden_stool_01", Vector3(1.6, y, -0.9), 0.4, 0.5))
			b.lamp(Vector3(0, y + 2.2, 0), Color("#ffb566"), 1.0, 6.0)
		"capela":
			for side: float in [-1.0, 1.0]:
				Dressing.aged(b.prop("brass_candleholders", Vector3(side * 1.5, y + 0.02, -3.2), 0.4 * side, 0.7))
			b.box(Vector3(1.3, 0.012, 9.0), Vector3(0, y + 0.045, 2.2), "c1_rug", false)


## A queimadura antiga: argola e duas voltas, o desenho do cabo da chave.
static func scar() -> Node3D:
	var root := Node3D.new()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#7c2f28")
	skin.roughness = 0.55
	var ring := TorusMesh.new()
	ring.inner_radius = 0.010
	ring.outer_radius = 0.0135
	ring.rings = 20
	ring.ring_segments = 6
	for part: Array in [[ring, Vector3(0, 0.012, 0), Vector3(PI * 0.5, 0, 0)], [null, Vector3(-0.004, -0.014, 0), Vector3.ZERO], [null, Vector3(0.004, -0.014, 0), Vector3.ZERO]]:
		var node := MeshInstance3D.new()
		if part[0] == null:
			var line := BoxMesh.new()
			line.size = Vector3(0.003, 0.026, 0.003)
			node.mesh = line
		else:
			node.mesh = part[0]
		node.material_override = skin
		node.position = (part[1] as Vector3) + Vector3(0, 0, -0.0182)
		node.rotation = part[2]
		root.add_child(node)
	root.scale = Vector3.ONE * 1.35
	return root
