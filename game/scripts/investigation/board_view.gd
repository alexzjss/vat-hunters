## O quadro em 3D: cortiça no plano XY, virada para +Z. Desenha o estado de
## board.gd e diz o que há em cada ponto, de 0 a 1 a partir do canto de cima.
extends Node3D

const SIZE := Vector2(1.42, 0.86)
const SLIP := Vector2(0.25, 0.085)
const LABEL := Vector2(0.115, 0.06)
const CARD := Vector2(0.142, 0.125)
const QUESTIONS := {
	"creature": ["O que é?", Vector2(0.085, 0.14)], "weakness": ["Fraqueza?", Vector2(0.085, 0.265)],
	"lair": ["Covil?", Vector2(0.085, 0.39)], "who": ["Quem?", Vector2(0.585, 0.14)],
	"how": ["Como?", Vector2(0.585, 0.265)], "why": ["Por quê?", Vector2(0.585, 0.39)],
	"extra": ["", Vector2(0.335, 0.50)],
}
const Fonts := preload("res://scripts/fonts.gd")
const UI := preload("res://scripts/ui_theme.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")
const Materials := preload("res://scripts/investigation/materials.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const CORK := Color("#b08a58")
const INK := Color("#241c13")
const PAPER := Color("#e6dcc3")
const RED := Color("#8f2d2d")
## Cor do papel por ferramenta que achou.
const PAPERS := {"camera": Color("#ece6d4"), "recorder": Color("#c9ced2"), "uv": Color("#cfc4e6"),
	"samples": Color("#dcc7a8"), "thermometer": Color("#c6d6de"), "emf": Color("#cddcc4")}

var inv: Node
## Retratos já revelados: prova -> textura.
var photos: Dictionary = {}
var _cards: Node3D
var _slips: Node3D
var _strings: Node3D
var _hand_marks: Node3D
var _card_nodes: Dictionary = {}


func _ready() -> void:
	var wood := Materials.pbr("farm_wood", Color("#6b523a"), 1.6)
	for side: float in [-1.0, 1.0]:
		_quad(self, Vector3(0, side * (SIZE.y * 0.5 + 0.014), 0.002), Vector2(SIZE.x + 0.056, 0.028), INK, 0.034).material_override = wood
		_quad(self, Vector3(side * (SIZE.x * 0.5 + 0.014), 0, 0.002), Vector2(0.028, SIZE.y), INK, 0.034).material_override = wood
	_quad(self, Vector3.ZERO, SIZE, CORK, 0.012).material_override = _cork()
	for group: String in ["Slips", "Cards", "Strings", "Hands"]:
		var node := Node3D.new()
		node.name = group
		add_child(node)
	_slips = $Slips
	_cards = $Cards
	_strings = $Strings
	_hand_marks = $Hands
	_write(self, "A CRIATURA", to_local_point(Vector2(0.155, 0.05)), 0.0009, INK, 50)
	_write(self, "O CASO", to_local_point(Vector2(0.63, 0.05)), 0.0009, INK, 50)


static func to_local_point(at: Vector2, depth := 0.012) -> Vector3:
	return Vector3((at.x - 0.5) * SIZE.x, (0.5 - at.y) * SIZE.y, depth)


static func to_board(local: Vector3) -> Vector2:
	return Vector2(local.x / SIZE.x + 0.5, 0.5 - local.y / SIZE.y)


static func slip_center(key: String) -> Vector2:
	return QUESTIONS[key][1] + Vector2((LABEL.x + SLIP.x) * 0.5 + 0.012, 0)


func question_at(at: Vector2) -> String:
	for key: String in inv.questions():
		var center := slip_center(key)
		var low := Vector2(QUESTIONS[key][1].x - LABEL.x * 0.5, center.y - SLIP.y * 0.5)
		if Rect2(low, Vector2(center.x + SLIP.x * 0.5 - low.x, SLIP.y)).grow(0.008).has_point(at):
			return key
	return ""


func piece_at(at: Vector2) -> String:
	var pieces: Dictionary = inv.board.pieces
	var list := pieces.keys()
	list.reverse()
	for piece: String in list:
		if Rect2(pieces[piece] - CARD * 0.5, CARD).has_point(at):
			return piece
	return ""


func refresh() -> void:
	for group: Node3D in [_slips, _cards, _strings]:
		for child in group.get_children():
			group.remove_child(child)
			child.queue_free()
	_card_nodes.clear()
	for key: String in inv.questions():
		var label: String = inv.extra_question if key == "extra" else QUESTIONS[key][0]
		var tag := _quad(_slips, to_local_point(QUESTIONS[key][1]), LABEL * SIZE, INK)
		_write(tag, label, Vector3(0, 0, 0.004), 0.00062, PAPER, 40, LABEL.x * SIZE.x)
		var card: String = inv.conclusion(key)
		var slip := _quad(_slips, to_local_point(slip_center(key)), SLIP * SIZE, PAPER if not card.is_empty() else Color("#7d6039"))
		if not card.is_empty():
			slip.rotation.z = 0.012 * (1 if hash(card) % 2 == 0 else -1)
			_write(slip, inv.cards.get(card, card), Vector3(0, 0, 0.004), 0.00078, INK, 62, SLIP.x * SIZE.x * 0.94, Fonts.face("caveat"))
	for piece: String in inv.board.pieces:
		_card(piece, inv.board.pieces[piece])
	for pair: Array in inv.board.strings:
		if inv.board.pieces.has(pair[0]):
			_string(inv.board.pieces[pair[0]] + Vector2(0, -CARD.y * 0.46), pair[1])


func _card(piece: String, at: Vector2) -> void:
	var entry: Dictionary = inv.catalog[piece]
	var node := _quad(_cards, to_local_point(at, 0.018), CARD * SIZE, PAPERS.get(entry.get("tool", ""), Color("#d3c4a2")))
	node.rotation.z = (hash(piece) % 9 - 4) * 0.012
	_card_nodes[piece] = node
	var picture: Texture2D = photos.get(piece)
	var width := CARD.x * SIZE.x * 0.92
	if picture != null:
		var photo := MeshInstance3D.new()
		var film := QuadMesh.new()
		film.size = Vector2(CARD.y * SIZE.y * 0.64 * 4.0 / 3.0, CARD.y * SIZE.y * 0.64)
		photo.mesh = film
		photo.material_override = _paint(Color.WHITE)
		(photo.material_override as StandardMaterial3D).albedo_texture = picture
		photo.position = Vector3(0, 0.014, 0.004)
		node.add_child(photo)
		_write(node, entry.title, Vector3(0, -0.038, 0.004), 0.00036, INK, 30, width)
	else:
		_write(node, entry.title, Vector3(0, 0.025, 0.004), 0.00040, RED, 34, width)
		var body: String = inv.recorder.heard.get(piece, entry.get("text", ""))
		var hand: Dictionary = PilotUI.HANDS.get(entry.get("hand", ""), {})
		var face: Font = Fonts.face(hand.face) if not hand.is_empty() else Fonts.face("caveat")
		_write(node, body.left(44) + ("…" if body.length() > 44 else ""), Vector3(0, -0.022, 0.004), 0.00039, Color(hand.get("ink", "#241c13")), 46, width, face)
	_pin(node, Vector3(0, CARD.y * SIZE.y * 0.46, 0.006))


## Segue a mão local ou a do parceiro sem esperar o estado.
func float_card(piece: String, at: Vector2, who := "") -> void:
	if _card_nodes.has(piece):
		_card_nodes[piece].position = to_local_point(at, 0.035)
	for child in _hand_marks.get_children():
		child.queue_free()
	if not who.is_empty():
		var tag := _quad(_hand_marks, to_local_point(at + Vector2(0.03, CARD.y * 0.7), 0.04), Vector2(0.13, 0.03), INK)
		_write(tag, who, Vector3(0, 0, 0.004), 0.0005, PAPER, 36)


## O barbante contorna as respostas de baixo para não riscar o texto delas.
func _string(from: Vector2, key: String) -> void:
	var end := slip_center(key) + Vector2(SLIP.x * 0.5 - 0.006, 0)
	var row := roundi((end.y - 0.14) / 0.125)
	var path: Array[Vector2] = [from, end]
	if row < 2:
		path = [from, Vector2(end.x + 0.036 - row * 0.013, 0.46), Vector2(end.x + 0.036 - row * 0.013, end.y + 0.02), end]
	for i in range(path.size() - 1):
		_line(_strings, to_local_point(path[i], 0.030), to_local_point(path[i + 1], 0.030))
	for tip: Vector2 in [from, end]:
		_pin(_strings, to_local_point(tip, 0.030))


## Barbante provisório enquanto se puxa.
func pull(from: Vector2, to: Vector2) -> void:
	for child in _hand_marks.get_children():
		child.queue_free()
	_line(_hand_marks, to_local_point(from, 0.036), to_local_point(to, 0.036))


func drop_marks() -> void:
	for child in _hand_marks.get_children():
		child.queue_free()


func _line(parent: Node3D, a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 0.005:
		return
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(a.distance_to(b), 0.0035, 0.0035)
	mesh.mesh = box
	mesh.material_override = _paint(RED)
	mesh.position = (a + b) * 0.5
	mesh.rotation.z = atan2(b.y - a.y, b.x - a.x)
	parent.add_child(mesh)


func _pin(parent: Node3D, at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.006
	ball.height = 0.012
	mesh.mesh = ball
	mesh.material_override = _paint(RED)
	mesh.position = at
	parent.add_child(mesh)


func _write(parent: Node3D, text: String, at: Vector3, pixel: float, color: Color, font_size: int, width := 0.0, face: Font = null) -> Label3D:
	var label := Label3D.new()
	label.font = face if face != null else UI.title_font()
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel
	label.outline_size = 0
	label.modulate = color
	label.position = at
	if width > 0.0:
		label.width = width / pixel
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -4.0
	parent.add_child(label)
	return label


func _quad(parent: Node3D, at: Vector3, size: Vector2, color: Color, depth := 0.003) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, size.y, depth)
	mesh.mesh = box
	mesh.material_override = _paint(color)
	mesh.position = at
	parent.add_child(mesh)
	return mesh


## Cortiça: grão escuro sobre claro, com relevo.
static func _cork() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 0.97
	var speck := FastNoiseLite.new()
	speck.noise_type = FastNoiseLite.TYPE_CELLULAR
	speck.frequency = 0.09
	speck.fractal_octaves = 3
	speck.seed = 4
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color("#8a6539"), Color("#a27c49"), CORK, Color("#bd9763")])
	for relief: bool in [false, true]:
		var grain := NoiseTexture2D.new()
		grain.width = 512
		grain.height = 512
		grain.seamless = true
		grain.noise = speck
		grain.as_normal_map = relief
		if relief:
			grain.bump_strength = 3.0
			material.normal_enabled = true
			material.normal_texture = grain
		else:
			grain.color_ramp = ramp
			material.albedo_texture = grain
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 5.5
	return material


func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material
