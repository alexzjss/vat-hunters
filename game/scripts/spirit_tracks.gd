## Pegadas de lama deixadas pela entidade. Cada peer desenha as suas; o anfitrião
## só diz onde pisou. Somem com o tempo, então o rastro mais forte é o mais novo.
extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")

const LIFE := 45.0
const FADE := 20.0
const LIMIT := 120
const SIZE := Vector2(0.19, 0.42)
const SPREAD := 0.13
const LIFT := 0.025
const OPACITY := 0.9

var _prints: Array[Dictionary] = []
## Duração e quantidade; as variantes de neve ajustam.
var life := LIFE
var fade := FADE
var limit := LIMIT
## Piso plano (neve do Vale do Corvo); senão segue o relevo da fazenda.
var flat := false
var _next := 0
var _mesh: PlaneMesh
var _material: StandardMaterial3D
## Pé esquerdo: a meia-ferradura no salto, que os documentos permitem reconhecer.
var _left: StandardMaterial3D


func _init() -> void:
	name = "SpiritTracks"
	_mesh = PlaneMesh.new()
	_mesh.size = SIZE
	_material = StandardMaterial3D.new()
	_material.albedo_texture = _sole(false)
	_material.albedo_color = Color(1, 1, 1, OPACITY)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.roughness = 0.22
	_material.metallic_specular = 0.7
	# O pé espelhado inverte o sentido dos triângulos.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_left = _material.duplicate()
	_left.albedo_texture = _sole(true)


## "side" é -1 (pé esquerdo) ou 1 (direito); "yaw" segue a convenção do fantasma (frente = -Z).
func stamp(at: Vector3, yaw: float, side: int, ground: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var foot := at + turn.x * SPREAD * side
	foot.y = _floor(foot, ground) + LIFT
	if _prints.size() < limit:
		var node := MeshInstance3D.new()
		node.mesh = _mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_prints.append({"node": node, "age": 0.0})
	var entry := _prints[_next]
	_next = (_next + 1) % limit
	entry.age = 0.0
	var mark: MeshInstance3D = entry.node
	mark.material_override = (_left if side < 0 else _material).duplicate()
	mark.position = foot
	# Deita a sola na inclinação do terreno para não cortar o relevo.
	var up := Vector3.UP if flat else _slope(foot)
	var forward := (-turn.z).slide(up).normalized()
	mark.basis = Basis(forward.cross(up), up, -forward) * Basis.from_scale(Vector3(1 if side == 0 else -side, 1, 1))
	mark.show()


func fresh_count() -> int:
	return _prints.filter(func(entry: Dictionary) -> bool: return (entry.node as Node3D).visible).size()


func _process(delta: float) -> void:
	for entry in _prints:
		var mark: MeshInstance3D = entry.node
		if not mark.visible:
			continue
		entry.age += delta
		if entry.age >= life:
			mark.hide()
		elif entry.age > life - fade:
			(mark.material_override as StandardMaterial3D).albedo_color.a = OPACITY * (life - entry.age) / fade


## Variantes na neve: "claw" são as pegadas longas com garras da criatura,
## "furrow" os dois sulcos de um corpo arrastado. Chame antes de add_child.
func use_snow(style: StringName) -> void:
	flat = true
	name = "SnowClaws" if style == &"claw" else "DragFurrows"
	_mesh.size = Vector2(0.3, 0.62) if style == &"claw" else Vector2(0.62, 0.8)
	_material.albedo_texture = _claw() if style == &"claw" else _furrow()
	_material.roughness = 0.6
	_left = _material
	life = 60.0 if style == &"claw" else 150.0
	fade = 20.0
	limit = 90 if style == &"claw" else 260


func _claw() -> ImageTexture:
	var image := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(64):
			var p := Vector2(x, y)
			var alpha := clampf((1.0 - Vector2((x - 32) / 13.0, (y - 82) / 30.0).length()) * 3.0, 0.0, 1.0)
			for toe in range(4):
				var from := Vector2(23 + toe * 6, 66)
				var tip := Vector2(9 + toe * 15.3, 18 if toe in [1, 2] else 30)
				var near := Geometry2D.get_closest_point_to_segment(p, from, tip)
				var width := lerpf(5.0, 0.8, from.distance_to(near) / from.distance_to(tip))
				alpha = maxf(alpha, clampf(width - p.distance_to(near), 0.0, 1.0))
			image.set_pixel(x, y, Color(0.07, 0.09, 0.14, alpha * 0.92))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _furrow() -> ImageTexture:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.14
	for y in range(64):
		for x in range(64):
			var wobble := noise.get_noise_2d(x * 0.6, y) * 5.0
			var groove := minf(absf(x - 19 + wobble), absf(x - 45 + wobble))
			var alpha := clampf((8.0 - groove) / 5.0, 0.0, 1.0)
			# Neve revirada entre os sulcos.
			if x > 19 and x < 45:
				alpha = maxf(alpha, 0.28 + noise.get_noise_2d(x * 2.0, y * 2.0) * 0.4)
			image.set_pixel(x, y, Color(0.09, 0.11, 0.17, clampf(alpha, 0.0, 0.9)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Piso mais alto perto do terreno: varanda e assoalho ficam acima do barro.
func _floor(at: Vector3, ground: float) -> float:
	if not is_inside_tree():
		return ground
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, ground + 0.6, at.z), Vector3(at.x, ground - 0.3, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return ground if hit.is_empty() or hit.collider is CharacterBody3D else float((hit.position as Vector3).y)


func _slope(at: Vector3) -> Vector3:
	var x := Terrain.height_at(at.x + 0.15, at.z) - Terrain.height_at(at.x - 0.15, at.z)
	var z := Terrain.height_at(at.x, at.z + 0.15) - Terrain.height_at(at.x, at.z - 0.15)
	return Vector3(-x, 0.3, -z).normalized()


## Sola de bota gerada em código: biqueira, salto e sulcos, com borda irregular.
func _sole(shod: bool) -> ImageTexture:
	var image := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 31
	noise.frequency = 0.11
	for y in range(128):
		for x in range(64):
			var ragged := noise.get_noise_2d(x, y) * 0.22
			var front := Vector2((x - 32) / 23.0, (y - 40) / 33.0).length() + ragged
			var heel := Vector2((x - 32) / 17.0, (y - 106) / 18.0).length() + ragged
			var alpha := clampf((1.0 - minf(front, heel)) * 4.0, 0.0, 1.0)
			if y % 13 < 3 and absi(x - 32) < 15:
				alpha *= 0.35
			var tone := 1.0 + noise.get_noise_2d(y * 2.0, x * 2.0) * 0.5
			var color := Color(0.03 * tone, 0.019 * tone, 0.012 * tone, alpha)
			# Meia-ferradura: um U de barro revirado, aberto para a biqueira.
			var ring := Vector2((x - 32) / 12.5, (y - 106) / 13.0).length()
			if shod and y >= 101 and ring > 0.66 and ring < 1.12:
				color = Color(0.3 * tone, 0.22 * tone, 0.15 * tone, alpha)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
