extends Node3D

## O interior do Maverick como menu: o rádio e o painel encaixados no painel do carro, o
## botão das luzes e o mapa aberto em cima do painel. Filho do carro; todas as medidas
## são no espaço dele (-Z é a frente).

const Sign := preload("res://scripts/ui/road_sign.gd")
const Style := preload("res://scripts/ui/car_style.gd")
const Mesh3 := preload("res://scripts/ui/car_mesh.gd")
const Relief := preload("res://scripts/ui/relief.gd")

const KNOB_AT := Vector3(-0.68, 1.0, -0.29)
## Onde cada tela fica: centro, largura em metros e abertura da câmera.
const SURFACES := {
	# O mapa fica aberto em cima do painel, junto ao para-brisa.
	"map": {"at": Vector3(0.34, 1.2, -0.42), "width": 0.5, "fov": 50.0, "tilt": -1.4},
	"radio": {"at": Vector3(0.0, 1.035, -0.235), "width": 0.25, "fov": 46.0},
	"options": {"at": Vector3(0.36, 1.045, -0.23), "width": 0.29, "fov": 46.0},
}
## O quanto o papel dobra, em metros.
const CREASE := 0.011

var _faces := {}
var _reliefs := {}
var _mounts := {}
var _folded: Node3D
var _knob: Node3D
var _open := ""
var _pull := 0.0
var _unfold := 0.0
var _stowed := false


func _init() -> void:
	_build_radio()
	_build_options()
	_build_knob()
	_build_folded_map()


## A tela de um objeto: a imagem vai na face da peça e o que é tecla ganha volume.
func add_screen(id: String, texture: Texture2D, pixels: Vector2i, root: Control) -> void:
	var width: float = SURFACES[id].width
	var size := Vector2(width, width * pixels.y / pixels.x)
	var mount := Node3D.new()
	mount.position = SURFACES[id].at
	mount.rotation.x = SURFACES[id].get("tilt", 0.0)
	mount.hide()
	add_child(mount)
	_mounts[id] = mount

	var skin := StandardMaterial3D.new()
	skin.albedo_texture = texture
	skin.roughness = 0.9 if id == "map" else 0.45
	skin.metallic = 0.0 if id == "map" else 0.25
	# Luz própria fraca para a leitura não depender do pôr do sol.
	skin.emission_enabled = true
	skin.emission_texture = texture
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission = Color.WHITE
	skin.emission_energy_multiplier = 0.12 if id == "map" else 0.3
	if id == "map":
		skin.albedo_color = Color(0.64, 0.62, 0.58)
	if id == "map":
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var face := MeshInstance3D.new()
	if id == "map":
		face.mesh = _paper_mesh(size)
	else:
		var quad := QuadMesh.new()
		quad.size = size
		face.mesh = quad
	face.material_override = skin
	mount.add_child(face)
	_faces[id] = face

	var relief := Relief.new()
	mount.add_child(relief)
	relief.setup(root, texture, Vector2(pixels), size, id == "map")
	if id == "map":
		relief.depth_at = _crease
	_reliefs[id] = relief
	_build_bezel(id, mount, size)


func open(id: String, instant := false) -> void:
	_open = id
	_unfold = 1.0 if instant else 0.0
	if id == "quit" and instant:
		_pull = 1.0
	_apply()


## Na partida o mapa sai do painel, para não ficar na frente dos dois.
func stow_map() -> void:
	_stowed = true


func screen_size(id: String) -> Vector2:
	var width: float = SURFACES[id].width
	var mesh: Mesh = (_faces[id] as MeshInstance3D).mesh
	return Vector2(width, mesh.get_aabb().size.y)


## Ponto do carro em que está o lugar `uv` (0 a 1) de uma tela.
func point_on(id: String, uv: Vector2) -> Vector3:
	var size := screen_size(id)
	var at := Vector3((uv.x - 0.5) * size.x, (0.5 - uv.y) * size.y, 0.006)
	if id == "map":
		at.z += _crease(uv.x)
	return _surface(id) * at


## Ponto da tela atingido pelo raio, de (0,0) a (1,1); fora dela os valores saem da faixa.
func surface_uv(id: String, origin: Vector3, direction: Vector3) -> Vector2:
	var to_local := (global_transform * _surface(id)).affine_inverse()
	var from := to_local * origin
	var ray := to_local.basis * direction
	if absf(ray.z) < 0.0001:
		return Vector2(-1, -1)
	var hit := from + ray * ((0.006 - from.z) / ray.z)
	var size := screen_size(id)
	return Vector2(hit.x / size.x + 0.5, 0.5 - hit.y / size.y)


## Onde a tela fica quando está aberta.
func _surface(id: String) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, SURFACES[id].get("tilt", 0.0)), SURFACES[id].at)


func _process(delta: float) -> void:
	_pull = move_toward(_pull, 1.0 if _open == "quit" else 0.0, delta * 2.4)
	_knob.position = KNOB_AT + Vector3(0, 0, 0.035 * smoothstep(0.35, 1.0, _pull))
	if _open == "map" and _unfold < 1.0:
		_unfold = minf(1.0, _unfold + delta / 0.9)
	_apply()
	if _reliefs.has(_open):
		(_reliefs[_open] as Relief).refresh()


## O mapa se abre no lugar; os aparelhos já estão prontos.
func _apply() -> void:
	var t := smoothstep(0.0, 1.0, _unfold)
	for id: String in _mounts:
		var mount: Node3D = _mounts[id]
		mount.visible = id == _open
		if id == "map" and id == _open:
			mount.scale = Vector3(lerpf(0.45, 1.0, t), lerpf(0.55, 1.0, t), 1.0)
	_folded.visible = _open != "map" and not _stowed


static func _crease(u: float) -> float:
	# Sanfona de quatro panos, com as bordas levemente caídas.
	var fold := absf(fposmod(u * 4.0, 2.0) - 1.0)
	return CREASE * (fold - 0.5) - 0.012 * pow(absf(u - 0.5) * 2.0, 4.0)


func _paper_mesh(size: Vector2) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 32
	for i in range(columns):
		var u0 := float(i) / columns
		var u1 := float(i + 1) / columns
		for corner: Vector2 in [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 0), Vector2(u1, 1), Vector2(u0, 1)]:
			tool.set_uv(corner)
			tool.add_vertex(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, _crease(corner.x)))
	tool.generate_normals()
	return tool.commit()


## A carcaça em volta de cada aparelho.
func _build_bezel(id: String, mount: Node3D, size: Vector2) -> void:
	if id == "map":
		return
	var shell := Mesh3.material(Color("#141517") if id == "radio" else Color("#2c1a0f"), 0.4, 0.35)
	Mesh3.box(mount, Vector3(size.x + 0.075, size.y + 0.03, 0.09), Vector3(0, 0, -0.048), shell, 0.012)
	# Aro cromado.
	for side: float in [-1.0, 1.0]:
		Mesh3.box(mount, Vector3(size.x + 0.012, 0.006, 0.012), Vector3(0, side * (size.y * 0.5 + 0.003), 0.0), Mesh3.chrome(), 0.0028)
		Mesh3.box(mount, Vector3(0.006, size.y + 0.012, 0.012), Vector3(side * (size.x * 0.5 + 0.003), 0, 0.0), Mesh3.chrome(), 0.0028)
		var x := side * (size.x * 0.5 + 0.022)
		Mesh3.dial(mount, Vector3(x, -size.y * 0.22, -0.004), 0.0135, side * 0.9)
		Mesh3.dial(mount, Vector3(x, size.y * 0.24, -0.004), 0.01, -side * 0.4)
		for y: float in [-0.5, 0.5]:
			Mesh3.screw(mount, Vector3(x, y * (size.y + 0.006), -0.002), x * 9.0 + y)
	if id == "radio":
		_build_microphone(mount, Vector3(-size.x * 0.5 - 0.075, -0.02, 0.0))


## O microfone de mão do PX, pendurado ao lado, com o cabo espiralado.
func _build_microphone(mount: Node3D, at: Vector3) -> void:
	var body := Mesh3.material(Color("#1b1c1e"), 0.35, 0.3)
	Mesh3.box(mount, Vector3(0.042, 0.064, 0.026), at, body, 0.01)
	Mesh3.knob(mount, at + Vector3(0, 0.012, 0.014), 0.015, 0.003, Mesh3.chrome())
	for i in range(5):
		Mesh3.box(mount, Vector3(0.024, 0.0018, 0.002), at + Vector3(0, 0.0, 0.0162) + Vector3(0, 0.004 + i * 0.004, 0),
			Mesh3.material(Color("#0a0a0a"), 0.8), 0.0006)
	Mesh3.box(mount, Vector3(0.006, 0.022, 0.012), at + Vector3(-0.023, 0.008, 0), Mesh3.material(Color("#8d2019"), 0.4), 0.0025)
	var points := PackedVector3Array()
	var start := at + Vector3(0, -0.034, 0)
	var end := Vector3(-0.09, -0.11, -0.03)
	for i in range(241):
		var t := i / 240.0
		var along := start.lerp(end, t) + Vector3(0, -0.035 * sin(t * PI), 0)
		var angle := t * TAU * 22.0
		points.append(along + Vector3(0, sin(angle), cos(angle)) * 0.0065)
	Mesh3.tube(mount, points, 0.0022, Mesh3.material(Color("#141414"), 0.45))


## O rádio e o painel como são vistos antes de a câmera chegar.
func _build_radio() -> void:
	var at: Vector3 = SURFACES.radio.at
	Mesh3.box(self, Vector3(0.24, 0.12, 0.05), at + Vector3(0, 0, -0.06), Mesh3.material(Color("#15181a"), 0.35, 0.3), 0.01)
	Mesh3.box(self, Vector3(0.13, 0.034, 0.004), at + Vector3(0, 0.02, -0.034), Mesh3.material(Color("#c97a1c"), 0.2, 0.0, 0.7), 0.002)
	for side: float in [-1.0, 1.0]:
		Mesh3.dial(self, at + Vector3(side * 0.09, -0.022, -0.036), 0.016, side * 0.7)


func _build_options() -> void:
	var at: Vector3 = SURFACES.options.at
	Mesh3.box(self, Vector3(0.28, 0.11, 0.05), at + Vector3(0, -0.02, -0.065), Mesh3.material(Color("#3a2416"), 0.45, 0.1), 0.01)
	for i in range(3):
		Mesh3.dial(self, at + Vector3(-0.08 + i * 0.08, -0.02, -0.042), 0.017, 0.8 - i * 0.7)


func _build_knob() -> void:
	Mesh3.knob(self, KNOB_AT + Vector3(0, 0, -0.012), 0.036, 0.012, Mesh3.material(Color("#14161a"), 0.3, 0.5))
	_knob = Node3D.new()
	_knob.position = KNOB_AT
	add_child(_knob)
	Mesh3.knob(_knob, Vector3(0, 0, -0.012), 0.007, 0.05, Mesh3.chrome(), 12)
	Mesh3.dial(_knob, Vector3.ZERO, 0.021, 0.0)
	var label := Label3D.new()
	label.text = "LUZES"
	label.font = Sign.font()
	label.font_size = 48
	label.pixel_size = 0.00036
	label.modulate = Color("#ffd9a0")
	label.outline_size = 0
	label.position = KNOB_AT + Vector3(0, -0.052, 0.004)
	add_child(label)


## O mapa rodoviário dobrado em cima do painel.
func _build_folded_map() -> void:
	_folded = Node3D.new()
	_folded.position = Vector3(0.34, 1.19, -0.42)
	_folded.rotation = Vector3(0.05, -0.3, 0)
	add_child(_folded)
	var skin := Mesh3.material(Color.WHITE, 0.9)
	skin.albedo_texture = Style.texture("paper")
	skin.emission_enabled = true
	skin.emission = Color("#3a3020")
	for i in range(3):
		var leaf := Mesh3.box(_folded, Vector3(0.23 - i * 0.006, 0.004, 0.15 - i * 0.004), Vector3(i * 0.003, i * 0.0045, 0), skin, 0.0015)
		leaf.rotation.y = i * 0.025
