extends Node3D

## Dá volume ao que a tela desenha: cada tecla, foto, alavanca e chave vira uma peça
## 3D no lugar certo, com a própria imagem na face. A interface continua mandando.

const Mesh3 := preload("res://scripts/ui/car_mesh.gd")

var _root: Control
var _pixels := Vector2.ONE
var _size := Vector2.ONE
var _texture: Texture2D
var _paper := false
var _seen := 0
## Altura da superfície em cada ponto (o papel dobrado não é plano).
var depth_at: Callable


func setup(root: Control, texture: Texture2D, pixels: Vector2, size: Vector2, paper: bool) -> void:
	_root = root
	_texture = texture
	_pixels = pixels
	_size = size
	_paper = paper


func refresh() -> void:
	if _root == null:
		return
	var pieces: Array[Dictionary] = []
	_scan(_root, Rect2(Vector2.ZERO, _pixels), pieces)
	var key := hash(str(pieces))
	if key == _seen:
		return
	_seen = key
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for piece in pieces:
		_build(piece)


func _rect(control: Control) -> Rect2:
	return control.get_global_transform() * Rect2(Vector2.ZERO, control.size)


func _scan(node: Node, clip: Rect2, pieces: Array[Dictionary]) -> void:
	var control := node as Control
	if control != null:
		if not control.visible:
			return
		var rect := _rect(control)
		var inside := clip.grow(2).encloses(rect) and rect.size.x > 1.0
		if control is CheckButton:
			if inside:
				pieces.append({"kind": "toggle", "rect": rect, "on": (control as CheckButton).button_pressed})
		elif control is Button:
			if inside:
				var button := control as Button
				pieces.append({"kind": "photo" if _paper and button.get_theme_stylebox("normal") is StyleBoxEmpty else "key",
					"rect": rect, "down": button.button_pressed or button.get_draw_mode() == BaseButton.DRAW_PRESSED,
					"text": button.text, "hover": button.is_hovered()})
		elif control is HSlider:
			if inside:
				var slider := control as HSlider
				pieces.append({"kind": "slider", "rect": rect, "at": slider.ratio})
		elif control is LineEdit:
			if inside:
				pieces.append({"kind": "window", "rect": rect})
		elif control is TabBar:
			var bar := control as TabBar
			for i in range(bar.tab_count):
				var tab := bar.get_tab_rect(i)
				pieces.append({"kind": "key", "rect": Rect2(rect.position + tab.position, tab.size), "down": i != bar.current_tab,
					"text": bar.get_tab_title(i), "hover": false})
		elif _paper and control is PanelContainer and inside:
			pieces.append({"kind": "sheet", "rect": rect})
		if control.clip_contents:
			clip = clip.intersection(rect)
	for child in node.get_children(true):
		_scan(child, clip, pieces)


## Centro do retângulo (em pixels) no plano da tela, em metros.
func _place(rect: Rect2) -> Vector3:
	var middle := rect.get_center() / _pixels
	var at := Vector3((middle.x - 0.5) * _size.x, (0.5 - middle.y) * _size.y, 0.0)
	if depth_at.is_valid():
		at.z = maxf(depth_at.call(rect.position.x / _pixels.x), depth_at.call(rect.end.x / _pixels.x))
	return at


func _face(rect: Rect2, at: Vector3, glow: float) -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = _texture
	skin.roughness = 0.85 if _paper else 0.4
	if _paper:
		skin.albedo_color = Color(0.64, 0.62, 0.58)
	skin.emission_enabled = true
	skin.emission_texture = _texture
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission = Color.WHITE
	skin.emission_energy_multiplier = glow
	skin.uv1_scale = Vector3(rect.size.x / _pixels.x, rect.size.y / _pixels.y, 1)
	skin.uv1_offset = Vector3(rect.position.x / _pixels.x, rect.position.y / _pixels.y, 0)
	var quad := QuadMesh.new()
	quad.size = rect.size / _pixels * _size
	Mesh3.add(self, quad, at, skin)


func _build(piece: Dictionary) -> void:
	var rect: Rect2 = piece.rect
	var at := _place(rect)
	var size := rect.size / _pixels * _size
	match piece.kind:
		"key":
			var height := 0.0025 if piece.down else (0.008 if piece.hover else 0.006)
			Mesh3.box(self, Vector3(size.x, size.y, height), at + Vector3(0, 0, height * 0.5 - 0.0006), Mesh3.chrome(), 0.0025)
			_face(rect.grow(-3), at + Vector3(0, 0, height), 0.45)
		"photo":
			# Foto revelada, um pouco levantada do mapa, presa por um alfinete.
			Mesh3.box(self, Vector3(size.x, size.y, 0.002), at + Vector3(0, 0, 0.0025), Mesh3.material(Color("#e9e2d2"), 0.6), 0.0008)
			_face(rect, at + Vector3(0, 0, 0.0037), 0.15)
			var pin := at + Vector3(0, size.y * 0.5 - 11.0 / _pixels.y * _size.y, 0.004)
			var head := SphereMesh.new()
			head.radius = 0.0075
			head.height = 0.015
			Mesh3.knob(self, pin + Vector3(0, 0, 0.004), 0.0022, 0.009, Mesh3.chrome(), 10)
			Mesh3.add(self, head, pin + Vector3(0.001, -0.001, 0.011), Mesh3.material(Color("#a81d18"), 0.18, 0.15))
		"sheet":
			Mesh3.box(self, Vector3(size.x, size.y, 0.0022), at + Vector3(0, 0, 0.002), Mesh3.material(Color("#d8cdb0"), 0.9), 0.001)
			_face(rect, at + Vector3(0, 0, 0.0033), 0.12)
			# O clipe que prende a ficha.
			var top := at + Vector3(0, size.y * 0.5, 0.006)
			Mesh3.box(self, Vector3(0.07, 0.02, 0.007), top, Mesh3.chrome(), 0.003)
			Mesh3.knob(self, top + Vector3(0, 0, 0.005), 0.005, 0.004, Mesh3.material(Color("#333333"), 0.5, 0.6), 12)
		"window":
			# A moldura cromada que encaixa o visor.
			var rim := 0.0035
			for side: float in [-1.0, 1.0]:
				Mesh3.box(self, Vector3(size.x + rim * 2, rim, 0.007), at + Vector3(0, side * (size.y + rim) * 0.5, 0.0025), Mesh3.chrome(), 0.0015)
				Mesh3.box(self, Vector3(rim, size.y, 0.007), at + Vector3(side * (size.x + rim) * 0.5, 0, 0.0025), Mesh3.chrome(), 0.0015)
		"toggle":
			# A chave de alavanca, na ponta direita da linha.
			var base := at + Vector3(size.x * 0.5 - 0.009, 0, 0)
			Mesh3.knob(self, base + Vector3(0, 0, 0.002), 0.008, 0.005, Mesh3.chrome(), 6)
			var arm := Node3D.new()
			arm.position = base + Vector3(0, 0, 0.004)
			arm.rotation.x = -0.6 if piece.on else 0.6
			add_child(arm)
			Mesh3.knob(arm, Vector3(0, 0, 0.009), 0.0028, 0.018, Mesh3.chrome(), 10)
			var tip := SphereMesh.new()
			tip.radius = 0.0045
			tip.height = 0.009
			Mesh3.add(arm, tip, Vector3(0, 0, 0.019), Mesh3.chrome())
			var lamp := SphereMesh.new()
			lamp.radius = 0.0028
			lamp.height = 0.0056
			Mesh3.add(self, lamp, base + Vector3(-0.017, 0, 0.001),
				Mesh3.material(Color("#7dff5a") if piece.on else Color("#3a1c10"), 0.2, 0.0, 1.6 if piece.on else 0.0))
		"slider":
			var grab := 22.0 / _pixels.x * _size.x
			var x := at.x - size.x * 0.5 + grab * 0.5 + (size.x - grab) * float(piece.at)
			Mesh3.box(self, Vector3(size.x, 0.0035, 0.002), at + Vector3(0, 0, 0.001), Mesh3.material(Color("#0c0b0a"), 0.7), 0.001)
			Mesh3.box(self, Vector3(grab * 0.45, size.y * 0.5, 0.006), Vector3(x, at.y, at.z + 0.004), Mesh3.chrome(), 0.002)
			Mesh3.box(self, Vector3(grab * 0.8, size.y * 0.72, 0.006), Vector3(x, at.y, at.z + 0.009), Mesh3.chrome(), 0.0028)
