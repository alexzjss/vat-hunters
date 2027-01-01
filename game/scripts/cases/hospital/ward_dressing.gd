## O que trinta anos fechado e seis dias de enchente deixaram no hospital, e a vida do abrigo no
## andar de cima. `c` é o meio do cômodo no chão; +X é leste e -Z, norte, como em ward_rooms.gd.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const WEATHER := preload("res://shaders/hospital_wall.gdshader")
## Pele -> [descasca, mofo, é piso ou teto].
const WORN := {"h_wall": [1.0, 1.0, 0.0], "h_tile": [0.0, 0.8, 0.0], "h_floor": [0.0, 0.3, 1.0], "h_ceiling": [0.9, 1.3, 1.0], "h_concrete": [0.0, 0.7, 0.0], "h_front": [0.93, 0.5, 0.0]}
const CLOTHS := ["h_blanket", "h_linen", "h_blanket_red", "cloth"]
## Objetos pequenos somem a esta distância; as paredes continuam.
const NEAR := 24.0

static var _worn: Dictionary = {}


## Troca as peles lisas pelas gastas. Depois de tudo montado.
static func weather(root: Node) -> void:
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for skin: String in WORN:
			if piece.material_override != null and piece.material_override == Art._skins.get(skin):
				piece.material_override = worn(skin)


## Faixa de gaze em volta de um corpo: oval, torta e de borda irregular.
static func bandage(b: Builder, at: Vector3, wide: Vector2, tall: float, tilt: Vector2, seed_value: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 28
	var point := func(i: int, top: bool) -> Vector3:
		var a := TAU * i / sides
		var fray := 0.006 * sin(a * 11.0 + seed_value * (2.0 if top else 3.0))
		var swell := 1.0 + 0.02 * sin(a * 5.0 + seed_value)
		return at + Vector3(cos(a) * wide.x * swell, (tall * 0.5 if top else -tall * 0.5) + fray + tilt.x * cos(a) + tilt.y * sin(a), sin(a) * wide.y * swell)
	for i in range(sides):
		for corner: Array in [[0, true], [1, false], [1, true], [0, true], [0, false], [1, false]]:
			var a := TAU * (i + int(corner[0])) / sides
			tool.set_normal(Vector3(cos(a), 0, sin(a)))
			tool.add_vertex(point.call(i + int(corner[0]), corner[1]))
	b.add(tool.commit(), Transform3D.IDENTITY, "h_gauze")


static func worn(skin: String) -> ShaderMaterial:
	if not _worn.has(skin):
		var old: StandardMaterial3D = Art._skins[skin]
		var made := ShaderMaterial.new()
		made.shader = WEATHER
		made.set_shader_parameter(&"albedo_tex", old.albedo_texture)
		made.set_shader_parameter(&"normal_tex", old.normal_texture)
		made.set_shader_parameter(&"under_tex", Art.map("hosp_concrete"))
		made.set_shader_parameter(&"noise_tex", _noise())
		made.set_shader_parameter(&"tint", old.albedo_color)
		made.set_shader_parameter(&"scale", old.uv1_scale.x)
		made.set_shader_parameter(&"rough", old.roughness)
		made.set_shader_parameter(&"peel", WORN[skin][0])
		made.set_shader_parameter(&"mould", WORN[skin][1])
		made.set_shader_parameter(&"flat_face", WORN[skin][2])
		if skin == "h_front":
			made.set_shader_parameter(&"base_y", 40.0)
			made.set_shader_parameter(&"storey", 200.0)
			made.set_shader_parameter(&"tide", Vector3(2.1, -1, -1))
		_worn[skin] = made
	return _worn[skin]


static var _grain: ImageTexture


static func _noise() -> ImageTexture:
	if _grain == null:
		var noise := FastNoiseLite.new()
		noise.seed = 31
		noise.frequency = 0.018
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_grain = ImageTexture.create_from_image(image)
	return _grain


## Encurta o alcance dos objetos já postos.
static func near(b: Builder) -> void:
	for piece: Node in b.root.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).visibility_range_end = NEAR


static func _rng(id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	return rng


# --- peças ---

## Pano pendurado num varal, com barriga e dobras.
static func hanging(b: Builder, a: Vector3, c: Vector3, drop: float, skin: String, seed_value: int) -> void:
	var across := 9
	var down := 5
	var way := c - a
	var out := way.cross(Vector3.UP).normalized()
	var point := func(i: int, j: int) -> Vector3:
		var u := float(i) / across
		var v := float(j) / down
		return a + way * u + Vector3.DOWN * (drop * v * (1.0 + 0.05 * sin(u * 9.0 + seed_value)) + 0.06 * sin(u * PI)) + out * 0.05 * v * sin(u * 13.0 + seed_value)
	# Malha lisa, dos dois lados.
	for face: float in [1.0, -1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(across):
			for j in range(down):
				for corner: Array in ([[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] if face > 0.0 else [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]):
					var u: int = i + corner[0]
					var v: int = j + corner[1]
					var along: Vector3 = (point.call(u + 1, v) as Vector3) - (point.call(u - 1, v) as Vector3)
					var fall: Vector3 = (point.call(u, v + 1) as Vector3) - (point.call(u, v - 1) as Vector3)
					tool.set_normal(along.cross(fall).normalized() * -face)
					tool.add_vertex(point.call(u, v))
		b.add(tool.commit(), Transform3D.IDENTITY, skin)


static func line(b: Builder, a: Vector3, c: Vector3) -> void:
	var way := c - a
	b.box(Vector3(way.length(), 0.012, 0.012), (a + c) * 0.5, "wood", false, Vector3(0, atan2(-way.z, way.x), 0))


## Monte de lama que a água juntou num canto.
static func silt(b: Builder, at: Vector3, size: Vector3, seed_value: int) -> void:
	b.rock(size, at, seed_value, "dirt", false)


static func papers(b: Builder, c: Vector3, wide: Vector2, count: int, id: String, lift := 0.012) -> void:
	var rng := _rng(id)
	for i in range(count):
		b.box(Vector3(0.21, 0.003, 0.29), c + Vector3(rng.randf_range(-wide.x, wide.x), lift + 0.002 * (i % 4), rng.randf_range(-wide.y, wide.y)), "paper", false,
			Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05)))


## Reboco que caiu do teto.
static func rubble(b: Builder, c: Vector3, wide: float, count: int, id: String) -> void:
	var rng := _rng(id)
	for i in range(count):
		var s := rng.randf_range(0.05, 0.2)
		b.box(Vector3(s * 1.5, s * 0.3, s), c + Vector3(rng.randf_range(-wide, wide), s * 0.14, rng.randf_range(-wide, wide)), "h_concrete" if i % 3 else "whitewash", false,
			Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))


static func candle(b: Builder, at: Vector3, light := false) -> void:
	b.tube(0.05, 0.015, at + Vector3(0, 0.008, 0), "chrome", false)
	b.tube(0.02, 0.09, at + Vector3(0, 0.06, 0), "candle", false)
	b.box(Vector3(0.008, 0.02, 0.008), at + Vector3(0, 0.115, 0), "glow:#ffb35a", false)
	if light:
		b.lamp(at + Vector3(0, 0.3, 0), Color("#ffab5c"), 0.9, 4.2)


static func sign_plate(b: Builder, value: String, at: Vector3, yaw: float) -> void:
	b.box(Vector3(0.95, 0.24, 0.02), at, "h_plank", false, Vector3(0, yaw, 0))
	b.text(value, at + Vector3(0, 0, 0.016).rotated(Vector3.UP, yaw), yaw, 56, Color("#cfcab4"), 0.0026)


# --- cômodos ---

static func dress(id: String, b: Builder, c: Vector3) -> void:
	match id:
		"children":
			line(b, c + Vector3(-5.2, 2.15, 0.4), c + Vector3(1.6, 2.15, 0.4))
			for i in range(5):
				hanging(b, c + Vector3(-4.8 + i * 1.2, 2.14, 0.4), c + Vector3(-4.2 + i * 1.2, 2.14, 0.4), 0.45 + 0.15 * (i % 2), CLOTHS[i % 4], i)
			b.prop("hospital/rubber_duck_toy", c + Vector3(4.2, 0, 2.6), 0.8, 0.1)
			b.prop("hospital/painted_wooden_stool", c + Vector3(2.2, 0, 2.4), 0.3, 0.45)
			for i in range(3):
				b.box(Vector3(0.9, 0.06, 1.7), c + Vector3(-3.2 + i * 1.4, 0.03, 2.6), CLOTHS[(i + 1) % 3], false, Vector3(0, 0.1 * sin(i * 3.0), 0))
			candle(b, c + Vector3(3.6, 0.5, 1.75), true)
			papers(b, c + Vector3(3.4, 0, 2.2), Vector2(1.2, 0.8), 7, id)
		"nurse":
			b.prop("hospital/binder_notebook", c + Vector3(-2.5, 0.78, -0.75), 0.4, 0.3)
			b.prop("hospital/office_notepads", c + Vector3(-1.9, 0.78, -0.55), 0.2, 0.3)
			b.prop("hospital/painted_wooden_chair_01", c + Vector3(-2.1, 0, 0.1), 0.15, 0.9, Vector3(0.4, 0.5, 0.4))
			b.prop("hospital/tea_set_01", c + Vector3(5.1, 0.83, 0.6), 0.4, 0.5)
			b.prop("hospital/vintage_crutches_01", c + Vector3(6.1, 0, -2.2), 0.2, 1.25)
			candle(b, c + Vector3(-2.7, 0.78, -1.15), true)
			hanging(b, c + Vector3(-6.3, 2.3, -2.2), c + Vector3(-4.2, 2.3, -2.2), 1.9, "h_linen", 4)
			line(b, c + Vector3(-6.4, 2.31, -2.2), c + Vector3(-4.1, 2.31, -2.2))
			sign_plate(b, "ENFERMAGEM", c + Vector3(-1.0, 2.5, 4.36), PI)
		"old_ward":
			rubble(b, c + Vector3(2.0, 0, -1.6), 1.2, 16, id)
			papers(b, c + Vector3(-1.0, 0, -0.6), Vector2(3.2, 1.8), 10, id)
			b.prop("hospital/painted_wooden_chair_01", c + Vector3(-1.5, 0, 1.3), 2.0, 0.9)
			b.prop("hospital/trashbag", c + Vector3(4.6, 0, -3.4), 0.5, 0.6)
			hanging(b, c + Vector3(3.4, 2.3, 3.9), c + Vector3(3.4, 2.3, 1.5), 2.0, "h_gauze", 3)
			candle(b, c + Vector3(-2.9, 0.012, 1.2), true)
		"bathroom":
			rubble(b, c + Vector3(4.2, 0, -2.4), 0.9, 10, id)
			b.tube(0.22, 0.4, c + Vector3(-1.2, 0.2, -2.8), "metal", false)
			hanging(b, c + Vector3(0.4, 2.0, -3.0), c + Vector3(2.0, 2.0, -3.0), 1.1, "h_linen", 6)
			line(b, c + Vector3(0.2, 2.01, -3.0), c + Vector3(2.6, 2.01, -3.0))
			b.prop("hospital/trashbag", c + Vector3(5.6, 0, 1.2), 1.5, 0.55)
		"waiting":
			b.prop("hospital/brass_pan_01", c + Vector3(0.0, 0.78, 0.95), 0.4, 0.42)
			b.prop("hospital/tea_set_01", c + Vector3(-1.5, 0.78, 1.0), 0.0, 0.5)
			for i in range(4):
				b.prop("hospital/plastic_monobloc_chair_01", c + Vector3(-5.6 + i * 0.9, 0, -2.8), PI + 0.1 * sin(i * 4.0), 0.82, Vector3(0.45, 0.45, 0.45))
			for i in range(6):
				b.box(Vector3(0.34, 0.26, 0.28), c + Vector3(5.9, 0.13 + 0.27 * (i % 3), -1.2 + 0.4 * (i / 3)), ["h_plank", "cloth", "wood"][i % 3], i < 3, Vector3(0, 0.1 * sin(i * 2.0), 0))
			candle(b, c + Vector3(-0.6, 0.78, 0.7), true)
			b.prop("hospital/trashbag", c + Vector3(6.2, 0, 2.0), 0.0, 0.6)
			sign_plate(b, "ESPERA", c + Vector3(1.6, 2.5, -4.1), 0.0)
		"big_ward":
			line(b, c + Vector3(-11.6, 2.25, 0.2), c + Vector3(11.2, 2.25, 0.2))
			for i in range(13):
				var x := -11.0 + i * 1.65
				# Livre diante de quem conversa: Ivone e Amadeu.
				if i % 4 == 2 or absf(x + 0.4 - 7.6) < 1.9 or absf(x + 0.4 + 8.6) < 1.5:
					continue
				hanging(b, c + Vector3(x, 2.24, 0.2), c + Vector3(x + 0.55 + 0.3 * (i % 3), 2.24, 0.2), 0.5 + 0.3 * (i % 3), CLOTHS[i % 4], i * 3)
			for i in range(7):
				b.box(Vector3(0.85, 0.07, 1.75), c + Vector3(-9.8 + i * 1.25, 0.035, 2.8), CLOTHS[i % 3], false, Vector3(0, 0.06 * sin(i * 5.0), 0))
				b.box(Vector3(0.45, 0.1, 0.28), c + Vector3(-9.8 + i * 1.25, 0.11, 3.5), "h_gauze", false)
			b.prop("world/vintage_suitcase", c + Vector3(-3.6, 0, -1.4), 0.4, 0.6)
			b.prop("hospital/painted_wooden_chair_01", c + Vector3(6.4, 0, -1.1), 2.6, 0.9)
			b.prop("hospital/plastic_monobloc_chair_01", c + Vector3(-7.2, 0, -1.0), 0.7, 0.82)
			b.prop("hospital/brass_pan_01", c + Vector3(3.2, 0, 0.9), 1.2, 0.4)
			b.prop("world/pot_enamel_01", c + Vector3(2.6, 0, 1.1), 0.2, 0.3)
			for x: float in [-6.6, 2.0, 9.6]:
				candle(b, c + Vector3(x, 0.012, 0.9), true)
			b.prop("hospital/trashbag", c + Vector3(11.3, 0, 3.6), 1.0, 0.6)
		"canteen":
			for i in range(3):
				b.prop("hospital/tea_set_01", c + Vector3(-5.2 + i * 5.4, 0.78, 0.75), i * 0.8, 0.45)
			b.prop("world/pot_enamel_01", c + Vector3(4.0, 0.78, 0.5), 0.0, 0.3)
			b.prop("hospital/trashbag", c + Vector3(-9.2, 0, 3.4), 0.0, 0.6)
			b.prop("hospital/trashbag", c + Vector3(-8.6, 0, 3.7), 1.1, 0.5)
			candle(b, c + Vector3(-0.9, 0.78, 0.5), true)
			sign_plate(b, "REFEITÓRIO", c + Vector3(-1.6, 2.5, -4.1), 0.0)
		"lab":
			b.prop("hospital/chemistry_set", c + Vector3(-3.4, 0.92, -3.5), 0.2, 0.5)
			b.prop("hospital/painted_wooden_stool", c + Vector3(0.4, 0, -2.4), 0.5, 0.55)
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(4.6, 0, 1.2), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
			_flooded(b, c, Vector2(5.0, 3.8), id)
		"xray":
			_flooded(b, c, Vector2(6.0, 3.8), id)
			for i in range(3):
				b.box(Vector3(0.36, 0.44, 0.01), c + Vector3(-4.5 + i * 0.5, 1.75, -3.93), "glass", false)
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(5.6, 0, 1.4), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
		"archive":
			b.prop("hospital/wooden_bookshelf_worn", c + Vector3(4.9, 0, -2.4), PI * 0.5, 2.0, Vector3(0.4, 2.0, 1.0))
			b.prop("hospital/binder_notebook", c + Vector3(3.1, 0.78, 1.7), 0.5, 0.3)
			b.prop("hospital/book_encyclopedia_set_01", c + Vector3(4.2, 0.78, 1.5), 0.1, 0.5)
			_flooded(b, c, Vector2(5.0, 3.8), id)
		"dressings":
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(-1.0, 0, 3.8), 0.0, 1.9, Vector3(1.0, 1.9, 0.5))
			b.prop("hospital/vintage_crutches_01", c + Vector3(6.0, 0, -2.0), 0.3, 1.25)
			_flooded(b, c, Vector2(6.0, 3.8), id)
		"lobby":
			_flooded(b, c, Vector2(4.4, 3.6), id)
			for i in range(3):
				b.prop("hospital/plastic_monobloc_chair_01", c + Vector3(3.9, 0, -2.6 + i * 1.0), -PI * 0.5 + 0.2 * sin(i * 3.0), 0.82, Vector3(0.45, 0.45, 0.45))
			sign_plate(b, "RECEPÇÃO", c + Vector3(-2.9, 2.4, -4.1), 0.0)
			hanging(b, c + Vector3(-4.7, 3.0, 2.8), c + Vector3(-4.7, 3.0, 0.6), 1.7, "h_gauze", 2)
		"kitchen":
			_flooded(b, c, Vector2(4.8, 3.8), id)
			b.prop("hospital/brass_pan_01", c + Vector3(1.2, 0.78, 0.5), 0.5, 0.45)
			b.prop("world/pot_enamel_01", c + Vector3(-0.3, 0.78, 0.8), 0.0, 0.32)
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(4.6, 0, -2.2), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
			b.prop("world/russian_food_cans_01", c + Vector3(0.7, 0.78, 0.9), 0.3, 0.35)
		"power":
			_engine(b, c + Vector3(1.8, 0.3, -2.4))
			b.prop("hospital/portable_generator", c + Vector3(4.6, 0.3, 0.9), 0.4, 0.62, Vector3(0.7, 0.6, 0.5))
			b.prop("world/barrel_03", c + Vector3(5.5, 0.3, -0.9), 0.0, 0.9, Vector3(0.6, 0.9, 0.6))
			b.prop("world/metal_jerrycan", c + Vector3(5.2, 0.3, 0.1), 0.6, 0.45)
			b.prop("hospital/metal_tool_chest", c + Vector3(-5.4, 0.3, -2.9), 0.0, 0.6)
			b.prop("hospital/utility_box_01", c + Vector3(-1.6, 1.3, -4.0), 0.0, 0.7)
			b.prop("hospital/painted_wooden_chair_01", c + Vector3(-4.5, 0.3, -0.75), PI, 0.9)
			b.prop("hospital/industrial_caged_sconce", c + Vector3(3.9, 2.5, -4.1), 0.0, 0.35)
			for i in range(3):
				b.tube(0.035, 3.0, c + Vector3(-2.3 + i * 0.12, 2.9, -4.1), "h_rust", false, Vector3(0, 0, PI * 0.5))
			candle(b, c + Vector3(-4.1, 1.08, 0.3), true)
			_flooded(b, c + Vector3(0, 0, 3.2), Vector2(5.6, 0.7), id)
		"chapel":
			for i in range(5):
				candle(b, c + Vector3(-0.7 + i * 0.35, 0.95, 3.3), i == 2)
			_flooded(b, c, Vector2(4.0, 3.8), id)
			hanging(b, c + Vector3(-0.9, 0.98, 3.08), c + Vector3(0.9, 0.98, 3.08), 0.45, "h_linen", 1)
		"phones":
			b.prop("hospital/vintage_telephone_wall_clock", c + Vector3(-3.6, 1.2, 4.1), PI, 0.8)
			b.prop("hospital/painted_wooden_chair_01", c + Vector3(-0.6, 0, 2.5), 0.2, 0.9)
			b.prop("hospital/binder_notebook", c + Vector3(1.0, 1.7, 3.6), 0.3, 0.3)
			for i in range(5):
				b.tube(0.008, 0.7, c + Vector3(-1.1 + i * 0.5, 1.15 - 0.05 * (i % 2), 3.24), "black", false, Vector3(0, 0, PI * 0.5 + 0.5 * sin(i * 3.0)))
			_flooded(b, c, Vector2(7.0, 3.8), id)
		"baths", "gallery", "laundry", "linen", "boiler", "store", "lockers", "cold":
			_drowned(id, b, c)


## O motor do gerador, por cima do bloco de ward_rooms.gd: grades, tampas, correia e escape.
static func _engine(b: Builder, at: Vector3) -> void:
	b.box(Vector3(3.1, 0.14, 1.5), at + Vector3(0, 0.07, 0), "h_rust", false)
	for i in range(11):
		b.box(Vector3(0.05, 0.62, 0.04), at + Vector3(-1.2 + i * 0.085, 0.72, 0.67), "black", false)
	b.box(Vector3(1.06, 0.74, 0.03), at + Vector3(-0.77, 0.72, 0.655), "h_rust", false)
	for x: float in [0.25, 0.95]:
		b.box(Vector3(0.58, 0.8, 0.035), at + Vector3(x, 0.72, 0.665), "metal", false)
		b.box(Vector3(0.04, 0.16, 0.05), at + Vector3(x + 0.2, 0.72, 0.69), "chrome", false)
	for i in range(4):
		b.tube(0.15, 0.2, at + Vector3(-0.95 + i * 0.45, 1.38, -0.05), "h_rust", false)
		b.tube(0.05, 0.16, at + Vector3(-0.95 + i * 0.45, 1.52, -0.05), "chrome", false)
		b.tube(0.018, 0.5, at + Vector3(-0.95 + i * 0.45, 1.5, 0.22), "black", false, Vector3(0.9, 0, 0))
	b.tube(0.06, 1.7, at + Vector3(-0.28, 1.42, -0.4), "h_rust", false, Vector3(0, 0, PI * 0.5))
	b.tube(0.38, 0.09, at + Vector3(-1.48, 0.75, 0), "h_rust", false, Vector3(0, 0, PI * 0.5), -1.0, 24)
	b.tube(0.1, 0.13, at + Vector3(-1.5, 0.75, 0), "chrome", false, Vector3(0, 0, PI * 0.5))
	b.box(Vector3(0.7, 0.4, 0.2), at + Vector3(0.85, 1.52, 0.3), "metal", false, Vector3(-0.3, 0, 0))
	for i in range(3):
		b.tube(0.06, 0.02, at + Vector3(0.63 + i * 0.22, 1.56, 0.415), "white", false, Vector3(PI * 0.5 - 0.3, 0, 0), -1.0, 16)
	silt(b, at + Vector3(0.4, -0.02, 0.95), Vector3(1.2, 0.05, 0.5), 5)


static func corridor(level: int, b: Builder, x: float, w: float) -> void:
	var c := Vector3(x + w * 0.5, 0, -10.0)
	var id := "corridor%d_%d" % [level, int(x)]
	var rng := _rng(id)
	# Fios que penderam do teto.
	for i in range(int(w / 7.0)):
		var at := c + Vector3(rng.randf_range(-w, w) * 0.46, 3.38, rng.randf_range(-1.0, 1.0))
		b.tube(0.006, 0.5 + 0.4 * (i % 2), at + Vector3(0.03, -0.3, 0), "black", false, Vector3(0.1, 0, 0.15 * sin(i * 2.0)))
	if level == 2:
		line(b, c + Vector3(-w * 0.4, 2.5, 1.1), c + Vector3(w * 0.4, 2.5, 1.1))
		for i in range(int(w / 4.0)):
			var p := c + Vector3(-w * 0.36 + i * 3.1, 2.49, 1.1)
			hanging(b, p, p + Vector3(0.7, 0, 0), 0.55 + 0.2 * (i % 2), CLOTHS[(i + 1) % 4], i + int(x))
		for i in range(int(w / 6.0)):
			b.box(Vector3(0.36, 0.3, 0.3), c + Vector3(-w * 0.4 + i * 5.3, 0.15, 1.2), ["h_plank", "cloth"][i % 2], false, Vector3(0, i, 0))
		rubble(b, c + Vector3(w * 0.3, 0, -0.9), 0.5, 7, id)
		if x == 0.0:
			# O lampião dos pequenos.
			b.prop("world/vintage_oil_lamp", Vector3(0.55, 0, -8.9), 0.4, 0.34)
			b.lamp(Vector3(0.9, 0.75, -9.2), Color("#ffb765"), 1.5, 5.5)
	else:
		papers(b, c, Vector2(w * 0.45, 1.2), int(w * 0.5), id)
		silt(b, c + Vector3(-w * 0.45, -0.05, -1.15), Vector3(1.5, 0.22, 0.6), hash(id) % 99)
		silt(b, c + Vector3(w * 0.38, -0.05, 1.2), Vector3(1.9, 0.2, 0.5), hash(id) % 77)
		if level == 1 and w > 20.0:
			b.prop("hospital/wheelchair_01", c + Vector3(w * 0.22, 0.02, -1.0), 2.2, 0.95, Vector3(0.6, 0.5, 0.6))
			b.prop("hospital/trashbag", c + Vector3(-w * 0.3, 0, 1.1), 0.4, 0.55)
		if level == 0 and w > 20.0:
			b.prop("hospital/old_bed_frame", c + Vector3(w * 0.3, 0.05, -0.95), PI * 0.5 + 0.06, 2.0, Vector3(0.95, 0.6, 1.95))


## Térreo: a água subiu a 80 cm, baixou, e deixou tudo onde boiou.
static func _flooded(b: Builder, c: Vector3, wide: Vector2, id: String) -> void:
	var rng := _rng(id)
	papers(b, c, wide * 0.9, int(wide.x * 2.4), id)
	for i in range(2):
		var corner := Vector3((wide.x - 0.4) * (1.0 if i == 0 else -1.0), -0.04, wide.y * (1.0 if rng.randf() < 0.5 else -1.0) * 0.92)
		silt(b, c + corner, Vector3(1.4, 0.24, 0.9), rng.randi() % 99)
	rubble(b, c + Vector3(rng.randf_range(-wide.x, wide.x) * 0.5, 0, rng.randf_range(-wide.y, wide.y) * 0.4), 0.7, 7, id + "r")


static func _drowned(id: String, b: Builder, c: Vector3) -> void:
	var wide := Vector2(4.2, 3.4)
	match id:
		"baths":
			wide = Vector2(11.0, 3.6)
			for i in range(6):
				var t := c + Vector3(-8.0 + 5.5 * (i % 3), 0, -1.65 + 3.5 * (i / 3))
				# Torneira, cano e a correia que segurava quem entrava.
				b.tube(0.03, 0.6, t + Vector3(-1.72, 1.4, 0), "chrome", false)
				b.tube(0.025, 0.34, t + Vector3(-1.56, 1.68, 0), "chrome", false, Vector3(0, 0, PI * 0.5))
				for z: float in [-0.09, 0.09]:
					b.tube(0.035, 0.03, t + Vector3(-1.72, 1.5, z), "chrome", false, Vector3(PI * 0.5, 0, 0))
				for x: float in [-0.5, 0.6]:
					b.box(Vector3(0.05, 0.42, 0.008), t + Vector3(x, 0.97, 1.11), "tar", false, Vector3(0.06, 0, 0.09 * sin(i * 2.0 + x)))
					b.box(Vector3(0.07, 0.04, 0.02), t + Vector3(x, 0.78, 1.13), "chrome", false)
				# Fio grosso do teto até a borda: é por ele que a corrente desce.
				b.tube(0.016, 2.25, t + Vector3(1.6, 2.28, 0.85), "black", false, Vector3(0.02, 0, 0.03))
				b.box(Vector3(0.14, 0.1, 0.1), t + Vector3(1.6, 1.2, 0.95), "h_rust", false)
			for z: float in [-0.8, 2.7]:
				b.tube(0.045, 22.0, c + Vector3(0, 3.3, z), "h_rust", false, Vector3(0, 0, PI * 0.5))
			b.prop("hospital/industrial_caged_sconce", c + Vector3(-4.0, 2.4, -4.15), 0.0, 0.35)
			b.prop("hospital/metal_stool_01", c + Vector3(-2.7, 0, 0.3), 0.4, 0.7)
			sign_plate(b, "HIDROTERAPIA", c + Vector3(0.5, 2.5, 4.13), PI)
		"gallery":
			b.prop("hospital/power_box_01", c + Vector3(3.6, 1.9, 3.95), PI, 0.9)
			b.prop("hospital/power_box_01", c + Vector3(-3.6, 1.9, 3.95), PI, 0.9)
			for i in range(6):
				b.tube(0.03, 1.1, c + Vector3(-1.0 + i * 0.4, 3.35, 3.95), "h_rust", false)
			b.prop("hospital/painted_wooden_stool", c + Vector3(2.4, 1.15, 1.4), 0.5, 0.5)
			sign_plate(b, "NÃO LIGAR MAIS DE UM", c + Vector3(0, 3.05, 3.8), PI)
			return
		"laundry":
			wide = Vector2(4.8, 3.6)
			for i in range(3):
				b.tube(0.4, 0.05, c + Vector3(-3.4 + i * 1.7, 1.33, -3.2), "chrome", false)
				b.tube(0.05, 1.9, c + Vector3(-3.4 + i * 1.7, 2.3, -3.6), "h_rust", false)
			line(b, c + Vector3(-5.2, 2.4, 2.2), c + Vector3(5.2, 2.4, 2.2))
			for i in range(4):
				hanging(b, c + Vector3(-4.6 + i * 2.4, 2.39, 2.2), c + Vector3(-3.2 + i * 2.4, 2.39, 2.2), 1.5, "h_linen", i * 7)
		"linen":
			wide = Vector2(5.8, 3.6)
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(5.7, 0, -1.6), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
			for i in range(8):
				b.box(Vector3(0.6, 0.12, 0.45), c + Vector3(-4.4 + (i % 3) * 1.5, 1.05 + 0.13 * (i / 3), -3.6), CLOTHS[i % 3], false, Vector3(0, 0.1 * sin(i), 0))
		"boiler":
			wide = Vector2(6.2, 3.6)
			for i in range(4):
				b.tube(0.06, 4.2, c + Vector3(-4.6 + i * 0.9, 2.9, -0.6 + 0.2 * i), "h_rust", false, Vector3(PI * 0.5, 0, 0))
			for x: float in [-4.6, -2.6]:
				b.tube(0.16, 0.04, c + Vector3(x, 2.25, 1.6), "red_iron", false)
			b.tube(0.16, 0.05, c + Vector3(-2.06, 1.4, 1.6), "white", false, Vector3(0, 0, PI * 0.5))
		"store":
			b.prop("hospital/steel_frame_shelves_01", c + Vector3(-4.4, 0, -1.2), PI * 0.5, 1.9, Vector3(0.5, 1.9, 1.0))
			b.prop("hospital/medical_box", c + Vector3(0.2, 0, 3.2), 0.4, 0.5)
			b.prop("hospital/metal_trash_can", c + Vector3(-3.9, 0, 2.0), 0.0, 0.6)
			b.prop("hospital/wheelchair_01", c + Vector3(4.0, 0, -2.6), 2.4, 0.95)
		"lockers":
			for i in range(5):
				b.box(Vector3(0.02, 1.7, 0.48), c + Vector3(-1.72 + i * 0.75, 0.95, 3.35), "paint_green", false, Vector3(0, [0.0, 0.9, 0.2, 0.0, 1.2][i], 0))
			b.prop("world/vintage_suitcase", c + Vector3(3.6, 0, -2.8), 0.4, 0.6)
		"cold":
			b.box(Vector3(2.0, 0.08, 0.75), c + Vector3(0.6, 0.85, 0.4), "chrome")
			for x: float in [-0.3, 1.5]:
				b.box(Vector3(0.06, 0.82, 0.6), c + Vector3(x, 0.41, 0.4), "metal")
			hanging(b, c + Vector3(-0.35, 0.9, 0.05), c + Vector3(1.55, 0.9, 0.05), 0.5, "h_linen", 5)
	var rng := _rng(id)
	for i in range(3):
		silt(b, c + Vector3(rng.randf_range(-wide.x, wide.x), -0.05, (1.0 if i % 2 else -1.0) * wide.y), Vector3(1.9, 0.35, 1.0), i * 13 + hash(id) % 50)
	rubble(b, c + Vector3(rng.randf_range(-wide.x, wide.x) * 0.6, 0, 0.4), 0.9, 9, id)


## O que boia: sobe e desce com a lâmina d'água.
static func flotsam(level: int, sheet: Node3D, size: Vector2, tower: float) -> void:
	var b := Builder.new(sheet, Transform3D(Basis.IDENTITY, Vector3(-(size.x - tower) * 0.5, 0, size.y * 0.5)))
	b.reach = NEAR
	var rng := _rng("flotsam%d" % level)
	for i in range(120 if level == 0 else 70):
		var at := Vector3(rng.randf_range(0.6, size.x - 0.6), 0.006, -rng.randf_range(0.5, size.y - 0.5))
		if i % 9 == 0:
			b.tube(0.035, 0.2, at, "glass", false, Vector3(PI * 0.5, rng.randf() * TAU, 0), -1.0, 9)
		elif i % 11 == 0:
			b.box(Vector3(rng.randf_range(0.3, 0.9), 0.03, 0.12), at, "h_plank", false, Vector3(0, rng.randf() * TAU, 0))
		elif i % 7 == 0:
			b.box(Vector3(0.4, 0.012, 0.3), at, CLOTHS[i % 4], false, Vector3(0, rng.randf() * TAU, 0))
		else:
			b.box(Vector3(0.21, 0.003, 0.29), at, "paper", false, Vector3(rng.randf_range(-0.02, 0.02), rng.randf() * TAU, 0))
	b.finish()
	if level == 0:
		var duck := b.prop("hospital/rubber_duck_toy", Vector3(45.0, 0.0, -10.4), 1.0, 0.1)
		duck.name = "Duck"
