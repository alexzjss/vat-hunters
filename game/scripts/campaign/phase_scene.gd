extends CanvasLayer

## As passagens da campanha (chegada, anoitecer, amanhecer, derrota): faixas de cinema,
## a hora correndo e poucas falas. Só mostra; quem encerra é o anfitrião.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Audio := preload("res://scripts/case_audio.gd")
const HoldSkip := preload("res://scripts/cinematics/hold_skip.gd")

const SECONDS := {"arrival": 5.0, "dusk": 17.0, "dawn": 15.0, "lost": 17.0}
const BAR := 78.0

signal skip_held
signal finished

var kind := ""
## A cabine (cabin_view.gd), quando a passagem é vista de dentro do carro.
var view: Node3D
## Batidas numa porta, em segundos da cena.
var knocks: Array = []
var _heard := 0
var elapsed := 0.0
var _hours := Vector2.ZERO
var _cycle: Node
var _lines: Array = []
var _bars: Array[ColorRect] = []
var _fade: ColorRect
var _text: Label
var _over := false


## `lines`: [[segundo, fala]]. `hours`: de que hora a que hora a luz corre.
func play(scene_kind: String, cycle: Node, hours: Vector2, lines: Array, coop: bool) -> void:
	kind = scene_kind
	_cycle = cycle
	_hours = hours
	_lines = lines
	layer = 8
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for preset: int in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(bar)
		bar.set_anchors_and_offsets_preset(preset)
		_bars.append(bar)
	_text = Sign.text(holder, "", 23)
	_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_text.offset_top = -150
	_text.offset_bottom = -96
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.add_theme_constant_override("outline_size", 8)
	var skip := HoldSkip.new()
	holder.add_child(skip)
	if coop:
		skip.set_note("os dois")
	skip.held.connect(func() -> void: skip_held.emit())
	_draw_at(0.0)


## Pulada ou encerrada: não mexe mais na hora, mesmo antes de sair da árvore.
func stop() -> void:
	_over = true
	set_process(false)


func duration() -> float:
	return SECONDS[kind]


func _process(delta: float) -> void:
	if _over:
		return
	elapsed += delta
	if _heard < knocks.size() and elapsed >= float(knocks[_heard]):
		_heard += 1
		var knock := AudioStreamPlayer.new()
		knock.stream = Audio.clip("res://assets/audio/knock.ogg")
		knock.bus = &"SFX"
		knock.volume_db = -6.0
		add_child(knock)
		if knock.stream != null:
			knock.play()
	_draw_at(clampf(elapsed / duration(), 0.0, 1.0))
	if elapsed >= duration():
		_over = true
		finished.emit()


func _draw_at(t: float) -> void:
	if view != null:
		view.step(elapsed, duration())
	var bars := BAR * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.94, 1.0, t))
	_bars[0].offset_bottom = bars
	_bars[1].offset_top = -bars
	if kind == "arrival":
		# Uma noite no carro: escurece, e já é de manhã.
		_fade.color.a = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.7, 1.0, t))
		_cycle.hour = _hours.x if t < 0.5 else _hours.y
	else:
		# Dentro do carro abre e fecha no escuro: cobre a troca de câmera e o abrir dos olhos.
		var edge := (1.0 - smoothstep(0.02, 0.09, t)) + smoothstep(0.93, 1.0, t) if view != null else 0.0
		_fade.color.a = smoothstep(0.8, 1.0, t) if kind == "lost" and t > 0.5 else edge
		_cycle.hour = lerpf(_hours.x, _hours.y, smoothstep(0.0, 1.0, t))
	var shown := ""
	for line: Array in _lines:
		if elapsed >= float(line[0]) and elapsed < float(line[0]) + maxf(3.6, String(line[1]).length() * 0.065):
			shown = line[1]
	_text.text = shown
