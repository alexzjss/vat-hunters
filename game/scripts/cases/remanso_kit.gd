## Peças de construção do mapa de Remanso Fundo (Caso 5): paredes com vãos,
## telhados, móveis, placas e modelos. Os materiais PBR e a colisão vêm de farm.gd.
extends "res://scripts/cases/wendigo_map.gd"

const PLASTER_OLD := Color("#b9b09c")
const WOOD_DARK := Color("#6d5a4a")
const WOOD_MID := Color("#8f7a66")
const WOOD_PALE := Color("#b09c84")
const IRON := Color("#55585c")
const CLOTH := Color("#8a8478")
const PAPER := Color("#d5cbb0")
const THICK := 0.22

var _prototypes: Dictionary = {}
var _flat_materials: Dictionary = {}


## Material sem textura, para pano, louça, vidro e pequenos objetos.
func _flat(color: Color, roughness := 0.8, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s%.2f%.2f%.2f" % [color.to_html(), roughness, metallic, glow]
	if not _flat_materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		if color.a < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = glow
		_flat_materials[key] = material
	return _flat_materials[key]


func _part(at: Vector3, size: Vector3, material: Material, solid := false) -> MeshInstance3D:
	var mesh := _box(at, size, Color.WHITE, solid)
	mesh.material_override = material
	return mesh


func _tube_part(at: Vector3, radius: float, height: float, material: Material, sides := 14) -> MeshInstance3D:
	var mesh := _cylinder(at, radius, radius, height, Color.WHITE, sides)
	mesh.material_override = material
	return mesh


func _ball_part(at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)
	return mesh


## Barra entre dois pontos: galhos, fios, corrimãos, cruzes inclinadas.
func _rod(from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var length := from.distance_to(to)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.radial_segments = 6
	cylinder.rings = 1
	var mesh := MeshInstance3D.new()
	mesh.mesh = cylinder
	mesh.material_override = material
	var up := (to - from) / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	mesh.transform = Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5)
	add_child(mesh)
	return mesh


## Parede alinhada a um eixo, de `from` a `to` (x, z), com vãos.
## Cada vão: [distância do centro até `from`, largura, base, topo, tipo].
## Tipos: "door" (batente), "window", "boarded" (tábuas), "open".
func _wall(from: Vector2, to: Vector2, base: float, height: float, tone: Color, texture := "plaster", holes: Array = [], thick := THICK) -> void:
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var sorted := holes.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var cursor := 0.0
	for hole: Array in sorted:
		var left: float = hole[0] - hole[1] * 0.5
		var right: float = hole[0] + hole[1] * 0.5
		_slab(from, along, cursor, left, base, base + height, thick, tone, texture)
		_slab(from, along, left, right, base, base + float(hole[2]), thick, tone, texture)
		_slab(from, along, left, right, base + float(hole[3]), base + height, thick, tone, texture)
		_frame(from, along, hole, base, thick)
		cursor = right
	_slab(from, along, cursor, length, base, base + height, thick, tone, texture)
	_trim(from, along, length, base, height, sorted, thick)


## Relevo: rodapé (interrompido nas portas), sanca e cantoneiras.
func _trim(from: Vector2, along: Vector2, length: float, base: float, height: float, holes: Array, thick: float) -> void:
	var wood := _material(WOOD_DARK, "wood")
	var cursor := 0.0
	for hole: Array in holes + [[length, 0.0, 0.0, 0.0, "open"]]:
		var left: float = hole[0] - hole[1] * 0.5
		if float(hole[1]) > 0.0 and float(hole[2]) > 0.2:
			continue
		if left - cursor > 0.05:
			_oriented(from, along, (cursor + left) * 0.5, base + 0.09, left - cursor, 0.16, thick + 0.05, wood)
		cursor = hole[0] + hole[1] * 0.5
	_oriented(from, along, length * 0.5, base + height - 0.07, length, 0.1, thick + 0.07, wood)
	_oriented(from, along, length * 0.5, base + height - 0.15, length, 0.04, thick + 0.035, wood)
	for end: float in [0.03, length - 0.03]:
		_oriented(from, along, end, base + height * 0.5, 0.12, height, thick + 0.06, wood)


func _slab(from: Vector2, along: Vector2, a: float, b: float, low: float, high: float, thick: float, tone: Color, texture: String) -> void:
	if b - a < 0.02 or high - low < 0.02:
		return
	var mid := from + along * (a + b) * 0.5
	var size := Vector3((b - a) if absf(along.x) > 0.5 else thick, high - low, (b - a) if absf(along.y) > 0.5 else thick)
	_box(Vector3(mid.x, (low + high) * 0.5, mid.y), size, tone, true, texture)


## Caixa orientada pelo eixo da parede: `length` corre junto dela.
func _oriented(from: Vector2, along: Vector2, at: float, y: float, length: float, height: float, depth: float, material: Material, solid := false) -> MeshInstance3D:
	var mid := from + along * at
	var size := Vector3(length if absf(along.x) > 0.5 else depth, height, length if absf(along.y) > 0.5 else depth)
	return _part(Vector3(mid.x, y, mid.y), size, material, solid)


func _frame(from: Vector2, along: Vector2, hole: Array, base: float, thick: float) -> void:
	var kind: String = hole[4]
	if kind == "open":
		return
	var at: float = hole[0]
	var width: float = hole[1]
	var low: float = base + float(hole[2])
	var high: float = base + float(hole[3])
	var wood := _material(WOOD_DARK, "wood")
	var depth := thick + 0.09
	for side: float in [-1.0, 1.0]:
		_oriented(from, along, at + side * (width * 0.5 - 0.04), (low + high) * 0.5, 0.09, high - low, depth, wood)
	_oriented(from, along, at, high - 0.04, width, 0.1, depth, wood)
	if kind == "door":
		return
	_oriented(from, along, at, low + 0.04, width + 0.14, 0.09, depth + 0.08, wood)
	_oriented(from, along, at, (low + high) * 0.5, width - 0.08, high - low - 0.1, 0.02,
		_flat(Color(0.12, 0.17, 0.22, 0.55), 0.08, 0.1))
	_oriented(from, along, at, (low + high) * 0.5, 0.05, high - low, 0.07, wood)
	_oriented(from, along, at, (low + high) * 0.5, width, 0.05, 0.07, wood)
	# A vidraça não deixa passar.
	var mid := from + along * at
	var size := Vector3(width if absf(along.x) > 0.5 else 0.1, high - low, width if absf(along.y) > 0.5 else 0.1)
	_wall_collision(Vector3(mid.x, (low + high) * 0.5, mid.y), size)
	if kind == "boarded":
		var normal := Vector2(-along.y, along.x)
		for side: float in [-1.0, 1.0]:
			for i in range(3):
				var plank := _oriented(from + normal * side * (thick * 0.5 + 0.05), along, at,
					low + 0.2 + i * (high - low - 0.4) / 2.0, width + 0.25, 0.16, 0.04, _material(WOOD_MID, "wood"))
				plank.rotation = Vector3(0.0, 0.0, 0.09 * (i - 1)) if absf(along.x) > 0.5 else Vector3(0.09 * (i - 1), 0.0, 0.0)


## Telhado de duas águas sobre um retângulo (x, z), com a cumeeira em `along_x`.
func _pitched_roof(rect: Rect2, base: float, rise: float, tone: Color, wall_tone: Color, along_x := false) -> void:
	var center := rect.get_center()
	var span := (rect.size.y if along_x else rect.size.x) * 0.5 + 0.45
	var length := (rect.size.x if along_x else rect.size.y) + 0.8
	var slope := Vector2(span, rise).length()
	var tilt := atan2(rise, span)
	# O beiral desce para a telha encostar no topo da parede, sem fresta.
	base -= rise * 0.45 / span
	for side: float in [-1.0, 1.0]:
		var offset := Vector3(0, base + rise * 0.5, side * span * 0.5) if along_x else Vector3(side * span * 0.5, base + rise * 0.5, 0)
		var size := Vector3(length, 0.12, slope) if along_x else Vector3(slope, 0.12, length)
		var panel := _box(Vector3(center.x, 0, center.y) + offset, size, tone, false, "roof")
		if along_x:
			panel.rotation.x = side * tilt
		else:
			panel.rotation.z = -side * tilt
		# Fileiras de telha e beiral.
		for row in range(1, int(slope / 0.42)):
			var t := row * 0.42 / slope - 0.5
			var course := _box(Vector3.ZERO, Vector3(length, 0.035, 0.07) if along_x else Vector3(0.07, 0.035, length), tone.darkened(0.3), false, "roof")
			course.transform = panel.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, t * slope) if along_x else Vector3(t * slope, 0.08, 0))
	var ridge_size := Vector3(length, 0.14, 0.2) if along_x else Vector3(0.2, 0.14, length)
	_box(Vector3(center.x, base + rise + 0.06, center.y), ridge_size, WOOD_DARK, false, "wood")
	for end: float in [-1.0, 1.0]:
		var prism := PrismMesh.new()
		prism.size = Vector3((rect.size.y if along_x else rect.size.x), rise * (1.0 - 0.45 / span), THICK)
		var middle := base + rise * 0.45 / span + rise * (1.0 - 0.45 / span) * 0.5
		var offset := Vector3(end * rect.size.x * 0.5, middle, 0) if along_x else Vector3(0, middle, end * rect.size.y * 0.5)
		var gable := _mesh(prism, Vector3(center.x, 0, center.y) + offset, wall_tone, "plaster")
		if along_x:
			gable.rotation.y = PI * 0.5


func _sign(at: Vector3, text: String, yaw: float, tint := PAPER, size := 0.006, board := Vector2.ZERO) -> Label3D:
	if board != Vector2.ZERO:
		var plank := _part(at - Vector3(sin(yaw), 0, cos(yaw)) * 0.04, Vector3(board.x, board.y, 0.05), _material(WOOD_DARK, "wood"))
		plank.rotation.y = yaw
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = size
	label.modulate = tint
	label.outline_size = 6
	label.position = at
	label.rotation.y = yaw
	add_child(label)
	return label


## Modelo de assets/models, encaixado na altura pedida. Origem na base.
func _prop(asset: String, at: Vector3, height: float, yaw := 0.0, solid := Vector3.ZERO) -> Node3D:
	if not _prototypes.has(asset):
		var source := HeroModel.load_model(asset)
		if source != null and not HeroModel.fit(source, 0.0, Vector3.AXIS_Y, 1.0, Vector3.ZERO):
			source.free()
			source = null
		_prototypes[asset] = source
	if _prototypes[asset] == null:
		return null
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation.y = yaw
	pivot.scale = Vector3.ONE * height
	pivot.add_child((_prototypes[asset] as Node3D).duplicate())
	add_child(pivot)
	if solid != Vector3.ZERO:
		_wall_collision(at + Vector3.UP * solid.y * 0.5, solid)
	return pivot


## Modelo do Poly Haven no tamanho real dele. A frente é +Z, virada por `yaw`.
func _model(asset: String, at: Vector3, yaw := 0.0, solid := false, scale_by := 1.0) -> Node3D:
	if not _prototypes.has(asset):
		_prototypes[asset] = HeroModel.load_model(asset)
	var pivot := Node3D.new()
	pivot.name = asset.get_file()
	pivot.position = at
	pivot.rotation.y = yaw
	add_child(pivot)
	var source := _prototypes[asset] as Node3D
	if source == null:
		return pivot
	var model := source.duplicate() as Node3D
	model.scale *= scale_by
	pivot.add_child(model)
	if solid:
		var bounds := HeroModel.mesh_bounds(model)
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		_shape_collision(pivot, bounds.get_center(), shape)
	return pivot


func _exit_tree() -> void:
	for source: Variant in _prototypes.values():
		if source != null:
			(source as Node3D).free()
	_prototypes.clear()


# --- móveis ---

func _desk(at: Vector3, size := Vector2(1.5, 0.8), top := 0.82) -> void:
	_box(at + Vector3(0, top, 0), Vector3(size.x, 0.07, size.y), WOOD_MID, true, "wood")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(at + Vector3(x * (size.x * 0.5 - 0.08), top * 0.5, z * (size.y * 0.5 - 0.08)), Vector3(0.09, top, 0.09), WOOD_DARK, false, "wood")


func _chair(at: Vector3, yaw: float, fallen := false) -> void:
	var chair := _prop("painted_wooden_chair_01", at, 0.95, yaw)
	if chair != null:
		# A pintura branca do modelo brilha no escuro; aqui é madeira gasta.
		for part: MeshInstance3D in chair.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _material(WOOD_MID, "wood")
	if chair != null and fallen:
		chair.rotation.z = PI * 0.5
		chair.position.y += 0.24


func _bed(at: Vector3, size: Vector2, sheet: Color) -> void:
	_box(at + Vector3(0, 0.3, 0), Vector3(size.x, 0.18, size.y), WOOD_DARK, true, "wood")
	_part(at + Vector3(0, 0.46, 0), Vector3(size.x - 0.1, 0.16, size.y - 0.1), _flat(sheet, 0.95))
	_part(at + Vector3(0, 0.56, -size.y * 0.5 + 0.28), Vector3(size.x * 0.6, 0.1, 0.34), _flat(sheet.lightened(0.2), 0.95))
	var fold := _part(at + Vector3(0.04, 0.57, size.y * 0.18), Vector3(size.x - 0.04, 0.05, size.y * 0.55), _flat(sheet.darkened(0.3), 0.98))
	fold.rotation.y = 0.07
	_box(at + Vector3(0, 0.65, -size.y * 0.5), Vector3(size.x, 0.85, 0.09), WOOD_DARK, false, "wood")


## Estante com potes, latas ou livros, conforme a semente.
func _shelves(at: Vector3, width: float, yaw: float, seed_value: int, books := false) -> void:
	var direction := Basis(Vector3.UP, yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var frame := _box(at + direction * Vector3(0, 1.0, -0.17), Vector3(width, 2.0, 0.05), WOOD_DARK, false, "wood")
	frame.rotation.y = yaw
	for side: float in [-1.0, 1.0]:
		var post := _box(at + direction * Vector3(side * width * 0.5, 1.0, 0), Vector3(0.07, 2.0, 0.38), WOOD_DARK, false, "wood")
		post.rotation.y = yaw
	for level in range(4):
		var y := 0.25 + level * 0.52
		var board := _box(at + direction * Vector3(0, y, 0), Vector3(width, 0.05, 0.36), WOOD_MID, false, "wood")
		board.rotation.y = yaw
		var x := -width * 0.5 + 0.15
		while x < width * 0.5 - 0.15:
			var tone := Color.from_hsv(rng.randf(), rng.randf_range(0.15, 0.45), rng.randf_range(0.22, 0.55))
			if books:
				var tall := rng.randf_range(0.24, 0.38)
				var book := _part(at + direction * Vector3(x, y + 0.025 + tall * 0.5, 0.02), Vector3(0.06, tall, 0.24), _flat(tone, 0.8))
				book.rotation = Vector3(0, yaw, rng.randf_range(-0.05, 0.05))
				x += 0.075
			else:
				if rng.randf() < 0.75:
					var tall := rng.randf_range(0.12, 0.26)
					_tube_part(at + direction * Vector3(x, y + 0.025 + tall * 0.5, 0.0), 0.065, tall, _flat(tone, 0.25, 0.3), 10)
				x += 0.19
	var body := _box(at + direction * Vector3(0, 1.0, 0), Vector3(width, 2.0, 0.36), WOOD_DARK)
	body.rotation.y = yaw
	body.visible = false
	_collision(body, Vector3.ZERO, Vector3(width, 2.0, 0.36))


## Papéis, cacos e tábuas espalhados num retângulo.
func _debris(rect: Rect2, floor_y: float, count: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(count):
		var at := Vector3(rng.randf_range(rect.position.x, rect.end.x), floor_y + 0.012 + 0.001 * (i % 7),
			rng.randf_range(rect.position.y, rect.end.y))
		var piece: MeshInstance3D
		match i % 3:
			0:
				piece = _part(at, Vector3(0.21, 0.004, 0.29), _flat(PAPER.darkened(rng.randf_range(0.2, 0.5)), 0.95))
			1:
				piece = _box(at, Vector3(rng.randf_range(0.3, 0.9), 0.025, 0.08), WOOD_DARK, false, "wood")
			_:
				piece = _part(at, Vector3(0.07, 0.015, 0.05), _flat(Color("#9aa4a8"), 0.15, 0.2))
		piece.rotation.y = rng.randf() * TAU


func _picture(at: Vector3, yaw: float, size: Vector2, crooked := 0.0) -> void:
	var frame := _part(at, Vector3(size.x, size.y, 0.04), _material(WOOD_DARK, "wood"))
	frame.rotation = Vector3(0, yaw, crooked)
	var photo := _part(at + Vector3(sin(yaw), 0, cos(yaw)) * 0.025, Vector3(size.x - 0.1, size.y - 0.1, 0.008), _flat(Color("#6b6255"), 0.6))
	photo.rotation = frame.rotation


func _lamp_post(at: Vector3, lit := true) -> void:
	_model("remanso/street_lamp_01", at)
	_wall_collision(at + Vector3.UP, Vector3(0.3, 2.0, 0.3))
	var head := Vector3(0, 3.45, 0)
	if not lit:
		return
	_ball_part(at + head, 0.06, _flat(Color("#e8a85a"), 0.5, 0.0, 2.4))
	var light := OmniLight3D.new()
	light.position = at + head
	light.light_color = Color("#ffb066")
	light.light_energy = 2.6
	light.omni_range = 9.5
	light.light_volumetric_fog_energy = 1.2
	Atmosphere.fade_light(light, 34.0)
	add_child(light)


func _dim_light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	Atmosphere.fade_light(light, 18.0)
	add_child(light)
