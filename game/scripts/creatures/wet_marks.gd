## Marcas de água do Caso 3: pegadas molhadas no chão seco (bota de caçador ou pé
## descalço pequeno), mão molhada na parede e marolas. Cada peer desenha as suas;
## o anfitrião só diz onde. Tudo some com o tempo.
extends Node3D

enum Kind { BOOT, CHILD, HAND, STAIN }

const LIFE := 40.0
const FADE := 18.0
const LIMIT := 90
const SPREAD := 0.12
const RING_LIFE := 2.4
const RING_LIMIT := 48
const SIZES: Array[Vector2] = [Vector2(0.17, 0.36), Vector2(0.11, 0.2), Vector2(0.2, 0.24), Vector2(0.9, 1.0)]
const OPACITY := 0.85

var _marks: Array[Dictionary] = []
var _next := 0
var _rings: Array[Dictionary] = []
var _next_ring := 0
var _materials: Array[StandardMaterial3D] = []
var _ring_mesh := TorusMesh.new()
var _ring_material := StandardMaterial3D.new()


func _init() -> void:
	name = "WetMarks"
	for kind in range(SIZES.size()):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _shape(kind)
		material.albedo_color = Color(1, 1, 1, OPACITY)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Molhado: quase espelho, para a lanterna denunciar.
		material.roughness = 0.08
		material.metallic_specular = 0.9
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials.append(material)
	_ring_mesh.inner_radius = 0.47
	_ring_mesh.outer_radius = 0.5
	_ring_material.albedo_color = Color(0.55, 0.68, 0.66, 0.45)
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.roughness = 0.2


## `side` -1 esquerdo, 1 direito; `yaw` com a frente em -Z.
func stamp(at: Vector3, yaw: float, side: int, kind: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var basis_of := turn * Basis.from_scale(Vector3(-side, 1, 1))
	_add(at + turn.x * SPREAD * side + Vector3.UP * 0.012, basis_of, kind)


## Mão molhada numa parede; `normal` sai dela.
func hand(at: Vector3, normal: Vector3) -> void:
	var up := Vector3.UP.slide(normal).normalized()
	_add(at + normal * 0.02, Basis(up.cross(normal), normal, -up), Kind.HAND)


## Lodo remexido boiando onde ele esteve, quando não há parede nem chão seco.
func stain(at: Vector3, yaw: float) -> void:
	_add(at, Basis(Vector3.UP, yaw), Kind.STAIN)


## Um anel que abre na superfície: o rastro de quem anda na água.
func ripple(at: Vector3, width := 1.0) -> void:
	if _rings.size() < RING_LIMIT:
		var node := MeshInstance3D.new()
		node.mesh = _ring_mesh
		node.material_override = _ring_material.duplicate()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_rings.append({"node": node, "age": 0.0, "width": 1.0})
	var entry := _rings[_next_ring]
	_next_ring = (_next_ring + 1) % RING_LIMIT
	entry.age = 0.0
	entry.width = width
	var ring: MeshInstance3D = entry.node
	ring.position = at
	ring.scale = Vector3(0.2 * width, 0.1, 0.2 * width)
	ring.show()


## Pegada de um tipo que ainda está visível perto de `at`; INF se não houver.
func nearest(at: Vector3, kind: int, reach: float) -> Vector3:
	var found := Vector3.INF
	for entry in _marks:
		var node: MeshInstance3D = entry.node
		if node.visible and entry.kind == kind and node.position.distance_to(at) < reach:
			reach = node.position.distance_to(at)
			found = node.position
	return found


func count(kind: int) -> int:
	return _marks.filter(func(entry: Dictionary) -> bool: return entry.kind == kind and (entry.node as Node3D).visible).size()


func _add(at: Vector3, basis_of: Basis, kind: int) -> void:
	if _marks.size() < LIMIT:
		var node := MeshInstance3D.new()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_marks.append({"node": node, "age": 0.0, "kind": kind})
	var entry := _marks[_next]
	_next = (_next + 1) % LIMIT
	entry.age = 0.0
	entry.kind = kind
	var mark: MeshInstance3D = entry.node
	var plane := PlaneMesh.new()
	plane.size = SIZES[kind]
	mark.mesh = plane
	mark.material_override = _materials[kind].duplicate()
	mark.transform = Transform3D(basis_of, at)
	mark.show()


func _process(delta: float) -> void:
	for entry in _marks:
		var mark: MeshInstance3D = entry.node
		if not mark.visible:
			continue
		entry.age += delta
		if entry.age >= LIFE:
			mark.hide()
		elif entry.age > LIFE - FADE:
			(mark.material_override as StandardMaterial3D).albedo_color.a = OPACITY * (LIFE - entry.age) / FADE
	for entry in _rings:
		var ring: MeshInstance3D = entry.node
		if not ring.visible:
			continue
		entry.age += delta
		var t: float = entry.age / RING_LIFE
		if t >= 1.0:
			ring.hide()
			continue
		var size: float = (0.2 + t * 1.1) * entry.width
		ring.scale = Vector3(size, 0.1, size)
		(ring.material_override as StandardMaterial3D).albedo_color.a = 0.45 * (1.0 - t)


## Silhueta gerada em código: bota, pé descalço com dedos ou mão pequena.
func _shape(kind: int) -> ImageTexture:
	var image := Image.create(64, 80 if kind >= Kind.HAND else 128, false, Image.FORMAT_RGBA8)
	var height := image.get_height()
	var noise := FastNoiseLite.new()
	noise.seed = 7 + kind
	noise.frequency = 0.12
	var blobs: Array = []
	match kind:
		Kind.BOOT:
			blobs = [[Vector2(32, 42), Vector2(22, 32)], [Vector2(32, 104), Vector2(16, 18)]]
		Kind.CHILD:
			blobs = [[Vector2(32, 104), Vector2(15, 18)], [Vector2(40, 76), Vector2(9, 24)], [Vector2(31, 48), Vector2(22, 17)]]
			for toe in range(5):
				blobs.append([Vector2(13 + toe * 9.5, 16 + absf(toe - 1) * 3.5), Vector2(6, 9) if toe == 1 else Vector2(4.5, 6)])
		Kind.HAND:
			blobs = [[Vector2(32, 56), Vector2(17, 18)], [Vector2(9, 52), Vector2(6, 11)]]
			for finger in range(4):
				blobs.append([Vector2(18 + finger * 10, 22 - (4 if finger in [1, 2] else 0)), Vector2(4, 17)])
		Kind.STAIN:
			blobs = [[Vector2(30, 38), Vector2(24, 26)], [Vector2(46, 56), Vector2(14, 16)], [Vector2(20, 60), Vector2(11, 12)]]
	for y in range(height):
		for x in range(64):
			var near := 9.0
			for blob: Array in blobs:
				near = minf(near, ((Vector2(x, y) - blob[0]) / blob[1]).length())
			var alpha := clampf((1.0 - near - noise.get_noise_2d(x, y) * 0.3) * 4.0, 0.0, 1.0)
			if kind == Kind.BOOT and y % 13 < 3:
				alpha *= 0.4
			var tint := Color(0.06, 0.05, 0.03, alpha * 0.8) if kind == Kind.STAIN else Color(0.02, 0.035, 0.035, alpha * 0.9)
			image.set_pixel(x, y, tint)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
