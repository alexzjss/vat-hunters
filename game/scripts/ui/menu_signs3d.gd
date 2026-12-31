extends Node3D

## O título e as opções do menu como coisas de beira de estrada: um outdoor com o logo
## e um poste com uma seta de metal para cada opção.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Art := preload("res://scripts/world/art.gd")
const Audio := preload("res://scripts/case_audio.gd")

const ARROW := Vector2(1.55, 0.3)

var _arrows: Array[Node3D] = []
var _skins: Array[StandardMaterial3D] = []
var _labels: Array[Label3D] = []
var _rest: Array[float] = []
var _spot: SpotLight3D
var _click: AudioStreamPlayer
var _lit := -1
var _amount := 0.0


## Onde ficam o outdoor e o poste (no chão) e para onde olham (a câmera).
func build(options: Array, board_at: Vector3, post_at: Vector3, eye: Vector3, ground: Callable) -> void:
	_build_billboard(board_at, eye, ground)
	_build_post(options, post_at, eye, ground)
	_click = AudioStreamPlayer.new()
	_click.stream = Audio.clip("res://assets/audio/car_tick.ogg")
	_click.bus = &"UI"
	add_child(_click)


## Acende a seta `index` (ou nenhuma, com -1).
func light(index: int) -> void:
	if index == _lit:
		return
	_lit = index
	_amount = 0.0
	if index >= 0 and _click.stream != null and is_inside_tree():
		_click.play()


## Retângulo da seta na tela, para o mouse e o teclado.
func screen_rect(index: int, camera: Camera3D) -> Rect2:
	var arrow := _arrows[index]
	var rect := Rect2(camera.unproject_position(arrow.to_global(Vector3.ZERO)), Vector2.ZERO)
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var at := Vector3(corner.x * ARROW.x, corner.y * ARROW.y, 0.0)
		rect = rect.expand(camera.unproject_position(arrow.to_global(at)))
	return rect


func _process(delta: float) -> void:
	_amount = move_toward(_amount, 1.0, delta * 6.0)
	for i in range(_arrows.size()):
		var on := _amount if i == _lit else 0.0
		_skins[i].emission_energy_multiplier = 0.0 + 0.26 * on
		_labels[i].modulate = Color("#bdb8a6").lerp(Color("#fff0bc"), on)
		_arrows[i].rotation.y = _rest[i] - 0.14 * on
	_spot.light_energy = 3.2 * _amount if _lit >= 0 else 0.0
	if _lit >= 0:
		var target := _arrows[_lit].global_position
		_spot.look_at_from_position(target + _spot.get_meta("from"), target)


func _build_billboard(at: Vector3, eye: Vector3, ground: Callable) -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = Vector3(at.x, at.y, at.z)
	holder.rotation.y = atan2(eye.x - at.x, eye.z - at.z)
	var wood := _material(Color("#3a281a"), 0.95)
	var steel := _material(Color("#4b4844"), 0.45, 0.6)
	var size := Vector2(6.4, 2.8)
	const MID := 3.72
	for x: float in [-2.1, 2.1]:
		var foot: Vector3 = holder.transform * Vector3(x, 0, -0.2)
		var low: float = float(ground.call(foot.x, foot.z)) - at.y - 0.3
		_box(holder, Vector3(0.2, MID - low, 0.2), Vector3(x, (MID + low) * 0.5, -0.2), wood)
		# Mão francesa.
		var brace := _box(holder, Vector3(0.09, 2.6, 0.09), Vector3(x * 0.82, 1.5, -0.36), wood)
		brace.rotation.z = signf(x) * 0.5
	_box(holder, Vector3(size.x + 0.24, size.y + 0.24, 0.1), Vector3(0, MID, -0.08), wood)
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	face.mesh = quad
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = Art.texture("res://assets/ui/car/logo.png")
	skin.roughness = 0.55
	skin.metallic = 0.15
	skin.emission_enabled = true
	skin.emission_texture = skin.albedo_texture
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission = Color.WHITE
	skin.emission_energy_multiplier = 0.16
	face.material_override = skin
	face.position = Vector3(0, MID, 0.0)
	holder.add_child(face)
	# Duas lâmpadas em braços sobre o outdoor.
	for x: float in [-1.5, 1.5]:
		_box(holder, Vector3(0.05, 0.05, 0.6), Vector3(x, MID + 1.54, 0.22), steel)
		_box(holder, Vector3(0.24, 0.09, 0.16), Vector3(x, MID + 1.5, 0.52), steel)
		var lamp := SpotLight3D.new()
		lamp.light_color = Color("#ffdca6")
		lamp.light_energy = 2.2
		lamp.spot_range = 4.0
		lamp.spot_angle = 52.0
		holder.add_child(lamp)
		lamp.transform = Transform3D(Basis.IDENTITY, Vector3(x, MID + 1.45, 0.55)).looking_at(Vector3(x, MID - 0.2, 0.0))


func _build_post(options: Array, at: Vector3, eye: Vector3, ground: Callable) -> void:
	var holder := Node3D.new()
	add_child(holder)
	var low: float = ground.call(at.x, at.z)
	holder.position = Vector3(at.x, 0, at.z)
	holder.rotation.y = atan2(eye.x - at.x, eye.z - at.z)
	if options.size() > 4:
		# Uma seta a mais: o poste encolhe, sem cobrir o outdoor nem sumir no capim.
		holder.scale = Vector3.ONE * 0.8
		holder.position.y = 0.2
	var wood := _material(Color("#2e2014"), 0.95)
	_box(holder, Vector3(0.12, 1.7 - low, 0.12), Vector3(0, (1.6 + low) * 0.5, -0.17), wood)
	_box(holder, Vector3(0.17, 0.05, 0.17), Vector3(0, 1.67, -0.17), wood)
	var rust := _rust()
	for i in range(options.size()):
		var arrow := Node3D.new()
		arrow.position = Vector3(0, 1.5 - i * 0.34, 0)
		# Cada seta aponta para um lado, um pouco tortas.
		var way := 1.0 if i % 2 == 0 else -1.0
		arrow.rotation = Vector3(0, way * 0.09, [0.02, -0.025, 0.015, -0.018][i % 4])
		holder.add_child(arrow)
		var skin := StandardMaterial3D.new()
		skin.albedo_texture = rust
		skin.albedo_color = Color(0.72, 0.72, 0.72)
		skin.roughness = 0.5
		skin.metallic = 0.3
		skin.uv1_triplanar = true
		skin.uv1_scale = Vector3.ONE * 0.9
		skin.uv1_offset = Vector3(i * 0.37, i * 0.61, 0)
		skin.emission_enabled = true
		skin.emission = Color("#2f8a62")
		_plank(arrow, ARROW, way, 0.0, skin)
		_plank(arrow, ARROW + Vector2(0.05, 0.05), way, -0.014, _material(Color("#8f8a74"), 0.5, 0.2))
		var label := Label3D.new()
		label.text = String(options[i]).to_upper()
		label.double_sided = false
		label.font = Sign.font()
		label.font_size = 96
		label.pixel_size = 0.00148
		label.outline_size = 0
		label.shaded = false
		label.position = Vector3(-way * 0.07, 0, 0.03)
		arrow.add_child(label)
		_arrows.append(arrow)
		_skins.append(skin)
		_labels.append(label)
		_rest.append(way * 0.09)
	_spot = SpotLight3D.new()
	_spot.light_color = Color("#ffe6b8")
	_spot.spot_range = 3.5
	_spot.spot_angle = 24.0
	_spot.light_energy = 0.0
	_spot.set_meta("from", holder.basis * Vector3(0.3, 0.5, 1.6))
	add_child(_spot)


## Uma tábua de metal em forma de seta, com a ponta para `way`.
func _plank(parent: Node3D, size: Vector2, way: float, depth: float, material: Material) -> void:
	var w := size.x * 0.5
	var h := size.y * 0.5
	var outline := [Vector2(-w, -h), Vector2(w - h, -h), Vector2(w, 0), Vector2(w - h, h), Vector2(-w, h), Vector2(-w + h * 0.35, 0)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Array in [[0, 1, 5], [1, 3, 5], [1, 2, 3], [5, 3, 4]]:
		var points: Array = tri.map(func(i: int) -> Vector3: return Vector3(outline[i].x * way, outline[i].y, depth + 0.014))
		if way > 0.0:
			points.reverse()
		for point: Vector3 in points:
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(point)
	var face := MeshInstance3D.new()
	face.mesh = tool.commit()
	face.material_override = material
	parent.add_child(face)


## Tinta verde de placa comida pela ferrugem.
func _rust() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 17
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.6, 0.66, 0.74, 1.0])
	ramp.colors = PackedColorArray([Color("#0f3527"), Color("#1a5a41"), Color("#1f6248"), Color("#5a3a1c"), Color("#6e3214"), Color("#31170c")])
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	return texture


func _material(colour: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
