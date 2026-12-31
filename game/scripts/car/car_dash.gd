## O que é próprio da cabine: ponteiros, luz de reserva, rádio, alavanca, retrovisor
## que reflete, lembranças penduradas e as trincas do para-brisa.
extends Node3D

const Places := preload("res://scripts/world/places.gd")
const Stories := preload("res://scripts/world/place_stories.gd")
const Hands := preload("res://scripts/car/car_hands.gd")
const Audio := preload("res://scripts/case_audio.gd")

const MIRROR_AT := Vector3(0.0, 1.41, -0.331)
const MIRROR_SIZE := Vector2(0.205, 0.066)
const RADIO_AT := Vector3(0.0, 1.008, -0.31)
## Só o retrovisor enxerga esta camada: os vultos dos encontros moram nela.
const MIRROR_ONLY := 1 << 18

static var mirror_enabled := true

var radio_on := false
## A B2 põe aqui a estação; até lá toca o chiado do jogo.
var radio: AudioStreamPlayer3D
var _speed: ShaderMaterial
var _fuel: ShaderMaterial
var _reserve: StandardMaterial3D
var _dial: StandardMaterial3D
var _crack: ShaderMaterial
var _glass: MeshInstance3D
var _view: SubViewport
var _eye: Camera3D
var _face: MeshInstance3D
var _lever: Node3D
var _hung: Array[String] = []
var _charms: Array[Node3D] = []
var _needle := 0.0
var _swing := Vector2.ZERO
var _swing_speed := Vector2.ZERO
var _beat := 0


func _ready() -> void:
	_speed = _gauge(Vector3(-0.366, 1.131, -0.3335), 0.068, 0)
	_fuel = _gauge(Vector3(-0.297, 1.128, -0.3345), 0.052, 1)
	_reserve = _paint(Color("#5a1408"), 0.4)
	_ball(Vector3(-0.2625, 1.112, -0.334), 0.0045, _reserve)
	_build_radio()
	_build_lever()
	_build_mirror()
	_crack = ShaderMaterial.new()
	_crack.shader = preload("res://shaders/car_crack.gdshader")
	_glass = MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(1.16, 0.44)
	_glass.mesh = pane
	_glass.material_override = _crack
	_glass.position = Vector3(0, 1.34, -0.52)
	_glass.rotation.x = -0.46
	_glass.hide()
	add_child(_glass)


func _paint(color: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = rough
	skin.metallic = metal
	return skin


func _piece(mesh: Mesh, at: Vector3, skin: Material, parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	node.position = at
	parent.add_child(node)
	return node


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _ball(at: Vector3, radius: float, skin: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return _piece(mesh, at, skin, parent)


func _gauge(at: Vector3, size: float, kind: int) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/car_gauge.gdshader")
	skin.set_shader_parameter("kind", kind)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	# Inclinado para os olhos de quem dirige.
	_piece(quad, at, skin).rotation.x = -0.12
	return skin


func _build_radio() -> void:
	_piece(_box(Vector3(0.2, 0.062, 0.03)), RADIO_AT, _paint(Color("#101010"), 0.4))
	_piece(_box(Vector3(0.206, 0.068, 0.022)), RADIO_AT - Vector3(0, 0, 0.002), _paint(Color("#a7a49c"), 0.25, 0.9))
	_dial = _paint(Color("#3a2812"), 0.3)
	_dial.emission_enabled = true
	_dial.emission = Color("#d98a35")
	_dial.emission_energy_multiplier = 0.0
	_piece(_box(Vector3(0.1, 0.02, 0.004)), RADIO_AT + Vector3(0, 0.01, 0.016), _dial)
	_piece(_box(Vector3(0.0016, 0.02, 0.005)), RADIO_AT + Vector3(0.018, 0.01, 0.0165), _paint(Color("#b02a10"), 0.5))
	for i in range(5):
		_piece(_box(Vector3(0.016, 0.01, 0.008)), RADIO_AT + Vector3(-0.04 + i * 0.02, -0.014, 0.017), _paint(Color("#d8cfb4"), 0.45))
	for side: float in [-1.0, 1.0]:
		var knob := CylinderMesh.new()
		knob.top_radius = 0.011
		knob.bottom_radius = 0.013
		knob.height = 0.018
		_piece(knob, RADIO_AT + Vector3(side * 0.075, 0, 0.022), _paint(Color("#c9c4ba"), 0.25, 0.9)).rotation.x = PI * 0.5
	radio = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/radio_am.ogg")), -13.0, 14.0, RADIO_AT)


func _build_lever() -> void:
	_lever = Node3D.new()
	_lever.position = Vector3(0.045, 0.69, -0.09)
	add_child(_lever)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.006
	rod.bottom_radius = 0.008
	rod.height = 0.17
	_piece(rod, Vector3(0, 0.085, 0), _paint(Color("#b9b6ae"), 0.25, 0.9), _lever)
	_ball(Vector3(0, 0.178, 0), 0.021, _paint(Color("#0f0d0c"), 0.2), _lever)
	var boot := CylinderMesh.new()
	boot.top_radius = 0.012
	boot.bottom_radius = 0.05
	boot.height = 0.045
	_piece(boot, Vector3(0, 0.012, 0), _paint(Color("#120f0d"), 0.8), _lever)


func _build_mirror() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(384, 124)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.positional_shadow_atlas_size = 0
	add_child(_view)
	_eye = Camera3D.new()
	_eye.fov = 21.0
	_eye.near = 0.3
	_eye.far = 190.0
	_eye.cull_mask = 1 | MIRROR_ONLY
	_view.add_child(_eye)
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_texture = _view.get_texture()
	skin.albedo_color = Color(0.8, 0.84, 0.88)
	# Espelho troca os lados.
	skin.uv1_scale = Vector3(-1, 1, 1)
	skin.uv1_offset = Vector3(1, 0, 0)
	var quad := QuadMesh.new()
	quad.size = MIRROR_SIZE
	_face = _piece(quad, MIRROR_AT, skin)
	_face.rotation.x = -0.03


func set_radio(on: bool) -> void:
	radio_on = on
	_dial.emission_energy_multiplier = 1.1 if on else 0.0
	if radio.stream != null:
		radio.playing = on


## Trincas (0 a 1), pelo estrago do carro.
func set_cracks(level: float) -> void:
	_glass.visible = level > 0.22
	_crack.set_shader_parameter("level", level)


## Pendura as lembranças no retrovisor e as espalha sobre o painel.
func hang(places: Array[String]) -> void:
	for id in places:
		if id in _hung or not Stories.KEEPSAKES.has(id):
			continue
		var index := _hung.size()
		_hung.append(id)
		var charm := Places.trinket(Stories.KEEPSAKES[id].look)
		if index < 3:
			# As três primeiras balançam no espelho.
			var string := Node3D.new()
			string.position = Vector3(-0.035 + index * 0.035, 1.372, -0.345)
			add_child(string)
			var length := 0.05 + 0.022 * index
			_piece(_box(Vector3(0.0012, length, 0.0012)), Vector3(0, -length * 0.5, 0), _paint(Color("#4a3a2a"), 1.0), string)
			charm.position = Vector3(0, -length - 0.058, 0)
			string.add_child(charm)
			_charms.append(string)
		else:
			charm.position = Vector3(0.12 + (index - 3) * 0.105, 1.158, -0.44 + 0.02 * sin(index * 2.0))
			charm.rotation.y = 0.5 * sin(index * 1.7)
			add_child(charm)


func advance(delta: float, car: RigidBody3D, fuel_share: float, seated: bool) -> void:
	_needle = lerpf(_needle, absf(car.speed) * 3.6 / 160.0, 1.0 - exp(-6.0 * delta))
	_speed.set_shader_parameter("value", _needle)
	_fuel.set_shader_parameter("value", fuel_share if car.engine_on or fuel_share <= 0.0 else fuel_share * 0.98)
	var glow := 1.0 if car.lights_on else 0.25
	_speed.set_shader_parameter("glow", glow)
	_fuel.set_shader_parameter("glow", glow)
	var low := fuel_share < 0.16 and fuel_share > 0.0
	_reserve.emission_enabled = low
	_reserve.emission = Color("#ff4a12")
	_reserve.emission_energy_multiplier = 2.2 if fmod(Time.get_ticks_msec() * 0.001, 1.6) < 1.1 or fuel_share > 0.08 else 0.2
	# Os pendentes respondem à curva e ao freio.
	var push := Vector2(car.steer_angle * car.speed * 0.09, (car.throttle - car.brake) * 0.12)
	_swing_speed += ((push - _swing) * 46.0 - _swing_speed * 2.6) * delta
	_swing += _swing_speed * delta
	for i in range(_charms.size()):
		_charms[i].rotation = Vector3(_swing.y * (1.0 + 0.1 * i), 0, _swing.x * (1.0 + 0.13 * i))
	_beat += 1
	var see := seated and mirror_enabled and DisplayServer.get_name() != "headless"
	_face.visible = see
	# Meia cadência basta num espelho pequeno.
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if see and _beat % 2 == 0 else SubViewport.UPDATE_DISABLED
	if see:
		var back := car.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.36, 2.35))
		_eye.global_transform = back * Transform3D(Basis(Vector3.RIGHT, -0.045), Vector3.ZERO)
		if _view.world_3d != get_world_3d():
			_view.world_3d = get_world_3d()


## Ponto do mundo que aparece no retrovisor, `far` metros atrás.
func behind(car: Node3D, far: float, aside: float) -> Vector3:
	return car.global_transform * Vector3(aside, 0, 2.35 + far)


func shift_lever(amount: float) -> void:
	_lever.rotation.x = amount * 0.16
