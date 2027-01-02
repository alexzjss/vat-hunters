## PROVA DA ESTRADA (C5). Legenda, as duas respostas e o que os olhos sentem quando se cede:
## a estrada fica âmbar e macia, e a borda fecha. Nenhuma barra.
extends CanvasLayer

const KEYS := [["◖", "◗"], ["LB", "RB"]]

var _line: Label
var _gesture: Label
var _answers: HBoxContainer
var _sides: Array[Label] = []
var _marks: Array[Label] = []
var _tint: ShaderMaterial
var _veil: ColorRect
var _line_left := 0.0
var _veil_time := 0.0
var _veil_long := 1.0
var _veil_kind := ""
var _token := 0
var _warm := 0.0
var _fog := 0.0
var _pad := false


func _ready() -> void:
	layer = 4
	var cover := ColorRect.new()
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint = ShaderMaterial.new()
	_tint.shader = preload("res://shaders/ride_yield.gdshader")
	cover.material = _tint
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_bottom = -118
	_gesture = _label(column, 17, Color("#b9ad97"))
	_line = _label(column, 24, Color("#efe6d2"))
	_answers = HBoxContainer.new()
	_answers.alignment = BoxContainer.ALIGNMENT_CENTER
	_answers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_answers.add_theme_constant_override("separation", 56)
	column.add_child(_answers)
	for side in range(2):
		var pair := HBoxContainer.new()
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.custom_minimum_size.x = 330
		pair.alignment = BoxContainer.ALIGNMENT_END if side == 0 else BoxContainer.ALIGNMENT_BEGIN
		pair.add_theme_constant_override("separation", 12)
		_answers.add_child(pair)
		var text := _label(null, 22, Color("#e8e2d4"))
		var mark := _label(null, 22, Color("#e0b978"))
		for piece: Label in ([text, mark] if side == 0 else [mark, text]):
			pair.add_child(piece)
		_sides.append(text)
		_marks.append(mark)
	_answers.modulate.a = 0.0
	_veil = ColorRect.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(0, 0, 0, 0)
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _label(parent: Node, size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 7)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(label)
	return label


func say(line: String) -> void:
	_gesture.text = ""
	_line.text = "“%s”" % line
	_line_left = 2.2 + line.length() * 0.055


## Abre a pergunta; {} a fecha.
func ask(question: Dictionary) -> void:
	var token: int = question.get("token", 0)
	if token == _token:
		return
	_token = token
	if token == 0:
		_line_left = minf(_line_left, 1.6)
		return
	_gesture.text = question.gesture
	_line.text = "“%s”" % question.line
	_line_left = 60.0
	_sides[0].text = question.left
	_sides[1].text = question.right
	for text in _sides:
		text.modulate = Color.WHITE


func answered(left: bool) -> void:
	_sides[1 if left else 0].modulate.a = 0.25
	_line_left = 1.6


func curtain(seconds: float, kind: String) -> void:
	_veil_time = seconds
	_veil_long = seconds
	_veil_kind = kind


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		_pad = true
	elif event is InputEventKey or event is InputEventMouseMotion:
		_pad = false


func advance(delta: float, ride: Node3D) -> void:
	var mine: bool = ride.target == ride.me()
	var P: Dictionary = ride.Phase
	_line_left -= delta
	if _line_left <= 0.0 and _token == 0:
		_line.text = ""
		_gesture.text = ""
	# As respostas vêm depois da fala, para se ler uma coisa de cada vez.
	_answers.modulate.a = move_toward(_answers.modulate.a, 1.0 if _token != 0 else 0.0, delta * (1.6 if _token != 0 else 4.0))
	for i in range(2):
		_marks[i].text = KEYS[1 if _pad else 0][i]
	var goal: float = ride.given if mine and ride.phase in [P.TALK, P.DRAG] else 0.0
	_warm = lerpf(_warm, goal, 1.0 - exp(-2.5 * delta))
	# O vidro embaça para os dois: é como o parceiro percebe.
	var near: bool = ride.phase in [P.WARN, P.TALK, P.DRAG, P.WHEEL, P.TRIP] and ride.world.seats.seat_of(ride.me()) >= 0
	_fog = move_toward(_fog, (0.15 if ride.window else 1.0) if near else 0.0, delta * 0.5)
	_tint.set_shader_parameter("warm", _warm)
	_tint.set_shader_parameter("fog", _fog)
	_veil_time = maxf(0.0, _veil_time - delta)
	var part := 1.0 - _veil_time / maxf(0.01, _veil_long)
	var depth := 0.0 if _veil_time <= 0.0 else (minf(1.0, sin(PI * part) * 3.0) if _veil_kind != "blink" else 1.0 - part)
	_veil.color = Color("#2a333e", depth) if _veil_kind == "fog" else Color(0, 0.004, 0.008, depth)
