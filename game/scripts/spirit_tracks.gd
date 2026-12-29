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
var _next := 0
var _mesh: PlaneMesh
var _material: StandardMaterial3D


func _init() -> void:
	name = "SpiritTracks"
	_mesh = PlaneMesh.new()
	_mesh.size = SIZE
	_material = StandardMaterial3D.new()
	_material.albedo_texture = _sole()
	_material.albedo_color = Color(1, 1, 1, OPACITY)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.roughness = 0.22
	_material.metallic_specular = 0.7
	# O pé espelhado inverte o sentido dos triângulos.
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED


## "side" é -1 (pé esquerdo) ou 1 (direito); "yaw" segue a convenção do fantasma (frente = -Z).
func stamp(at: Vector3, yaw: float, side: int, ground: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var foot := at + turn.x * SPREAD * side
	foot.y = _floor(foot, ground) + LIFT
	if _prints.size() < LIMIT:
		var node := MeshInstance3D.new()
		node.mesh = _mesh
		node.material_override = _material.duplicate()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_prints.append({"node": node, "age": 0.0})
	var entry := _prints[_next]
	_next = (_next + 1) % LIMIT
	entry.age = 0.0
	var mark: MeshInstance3D = entry.node
	mark.position = foot
	# Deita a sola na inclinação do terreno para não cortar o relevo.
	var up := _slope(foot)
	var forward := (-turn.z).slide(up).normalized()
	mark.basis = Basis(forward.cross(up), up, -forward) * Basis.from_scale(Vector3(-side, 1, 1))
	(mark.material_override as StandardMaterial3D).albedo_color.a = OPACITY
	mark.show()


func fresh_count() -> int:
	return _prints.filter(func(entry: Dictionary) -> bool: return (entry.node as Node3D).visible).size()


func _process(delta: float) -> void:
	for entry in _prints:
		var mark: MeshInstance3D = entry.node
		if not mark.visible:
			continue
		entry.age += delta
		if entry.age >= LIFE:
			mark.hide()
		elif entry.age > LIFE - FADE:
			(mark.material_override as StandardMaterial3D).albedo_color.a = OPACITY * (LIFE - entry.age) / FADE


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
func _sole() -> ImageTexture:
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
			image.set_pixel(x, y, Color(0.03 * tone, 0.019 * tone, 0.012 * tone, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
