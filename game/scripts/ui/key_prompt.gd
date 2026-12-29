extends Control
## O botão pedido, sozinho, embaixo no centro. Apertar: a tecla respira. Segurar:
## um anel enche em volta. Várias vezes: a tecla bate e o anel soma cada toque.

enum Mode { PRESS, HOLD, REPEAT }

const CLICK := "CLIQUE"
const PAPER := Color("#E8E2D4")
const INK := Color(0.04, 0.06, 0.08, 0.82)
const AMBER := Color("#E0B978")
const GAP := 14.0

var keys := PackedStringArray()
var mode := Mode.PRESS
## 0 a 1; negativo quando o passo não informa quanto falta.
var progress := -1.0
var _clock := 0.0
var _shown := 0.0
var _kick := 0.0
var _last_progress := -1.0


func _init() -> void:
	custom_minimum_size = Vector2(190, 66)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lê o que os casos escrevem: "[E] …", "Segure [E] …", "… (3/10)", "[2] + segure [E/Clique] …".
## Devolve false quando não há botão no texto.
func read(prompt: String, filled := -1.0) -> bool:
	var found := PackedStringArray()
	var rest := prompt
	while true:
		var open := rest.find("[")
		var close := rest.find("]", open)
		if open < 0 or close < 0:
			break
		var key := rest.substr(open + 1, close - open - 1).get_slice("/", 0).to_upper()
		if not key in found:
			found.append(key)
		rest = rest.substr(close + 1)
	var next := Mode.PRESS
	var value := filled
	var count := RegEx.create_from_string("\\((\\d+)/(\\d+)\\)").search(prompt)
	if count != null:
		next = Mode.REPEAT
		value = float(count.get_string(1)) / maxf(1.0, float(count.get_string(2)))
	elif prompt.to_lower().contains("segur"):
		next = Mode.HOLD
		# "(40%)": o Caso 4 escreve o quanto já foi no próprio texto.
		var percent := RegEx.create_from_string("(\\d+)%").search(prompt)
		if percent != null:
			value = float(percent.get_string(1)) / 100.0
	show_keys(found, next, value)
	return not found.is_empty()


func show_keys(next: PackedStringArray, how: Mode, value := -1.0) -> void:
	if next != keys or how != mode:
		keys = next
		mode = how
		_clock = 0.0
		_last_progress = value
	elif how == Mode.REPEAT and value > _last_progress:
		_kick = 1.0
		_last_progress = value
	progress = value
	visible = not keys.is_empty()


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if visible else 0.0, delta * 7.0)
	if not visible:
		_shown = 0.0
		return
	_clock += delta
	_kick = maxf(0.0, _kick - delta * 6.0)
	queue_redraw()


func _draw() -> void:
	if keys.is_empty():
		return
	var widths: Array[float] = []
	var total := GAP * (keys.size() - 1)
	for key in keys:
		widths.append(92.0 if key == "ESPAÇO" else 34.0)
		total += widths[-1]
	var x := (size.x - total) * 0.5
	for i in range(keys.size()):
		# Com duas teclas, é a última que se segura ou repete.
		_cap(Vector2(x + widths[i] * 0.5, size.y * 0.5), widths[i], keys[i], i == keys.size() - 1)
		x += widths[i] + GAP


func _cap(center: Vector2, width: float, key: String, active: bool) -> void:
	var sink := 0.0
	if active and mode == Mode.REPEAT:
		sink = maxf(_kick, maxf(0.0, sin(_clock * 13.0))) * 3.0
	elif active and mode == Mode.HOLD:
		sink = 2.0
	var breath := 0.82 + 0.18 * sin(_clock * 3.0) if mode == Mode.PRESS else 1.0
	var at := center + Vector2(0, sink)
	var box := Rect2(at - Vector2(width, 34.0) * 0.5, Vector2(width, 34.0))
	var face := StyleBoxFlat.new()
	face.bg_color = Color(INK, INK.a * _shown)
	face.border_color = Color(PAPER, breath * _shown)
	face.set_border_width_all(2)
	face.border_width_bottom = 2 if sink > 0.0 else 4
	face.set_corner_radius_all(6)
	draw_style_box(face, box)
	var ink := Color(PAPER, _shown)
	if key == CLICK:
		# Um mouse com o botão esquerdo aceso.
		var body := Rect2(at - Vector2(7, 11), Vector2(14, 21))
		draw_rect(Rect2(body.position, Vector2(7, 9)), Color(AMBER, _shown))
		draw_rect(body, ink, false, 1.5)
		draw_line(at + Vector2(0, -11), at + Vector2(0, -2), ink, 1.5)
		draw_line(at + Vector2(-7, -2), at + Vector2(7, -2), ink, 1.5)
	else:
		var text_size := 16 if key.length() == 1 else 12
		var font := ThemeDB.fallback_font
		var measured := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size)
		draw_string(font, at + Vector2(-measured.x * 0.5, text_size * 0.36), key, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)
	if not active or mode == Mode.PRESS:
		return
	if width > 34.0:
		# Tecla larga: a medida corre numa barra embaixo, não num círculo.
		var bar := Rect2(center.x - width * 0.5, center.y + 25.0, width, 3.0)
		draw_rect(bar, Color(PAPER, 0.2 * _shown))
		draw_rect(Rect2(bar.position, Vector2(width * clampf(progress, 0.0, 1.0), 3.0)), Color(AMBER, _shown))
		return
	var radius := 29.0
	draw_arc(center, radius, 0, TAU, 64, Color(PAPER, 0.18 * _shown), 2.5, true)
	if progress > 0.0:
		draw_arc(center, radius, -PI * 0.5, TAU * progress - PI * 0.5, 64, Color(AMBER, _shown), 3.0, true)
	elif mode == Mode.HOLD:
		# Sem medida do quanto falta: um traço dá a volta devagar.
		var from := _clock * 2.2
		draw_arc(center, radius, from, from + 1.2, 24, Color(AMBER, 0.8 * _shown), 2.5, true)
