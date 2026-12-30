## Painel de depuração da área de teste: o que ele pensa e um mapa visto de cima.
extends CanvasLayer

const Profile := preload("res://scripts/ai/creature_profile.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const MOODS := ["curioso", "irritado", "furioso", "com medo"]
const STATES := ["ronda sem ser visto", "vai preparar algo", "aparece", "caça", "avisa o golpe", "golpeia",
	"procura escondido", "sumido", "acertou", "sente o sal", "agarra", "é banido", "grita", "bate na porta"]
const KEYS := "WASD andar   Shift correr   Ctrl devagar   F lanterna   Clique sal   V flash\nE porta, armário, objetos, covil; segure para acordar o parceiro\n1 2 3 ato   R ritual   G banir   N próxima noite   P parceiro\nB ele bate na porta   L vento   K sem silêncio   C golpe em você   Tab painel"

var lab: Node3D
var _text: Label
var _notice: Label
var _hint: Label
var _map: Control
var _shade: ColorRect
var _sheet: Control
var _sounds: Array[String] = []
var _notice_left := 0.0


func _ready() -> void:
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(0, 0, 0, 0)
	add_child(_shade)
	_sheet = Control.new()
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	var back := ColorRect.new()
	back.color = Color(0.03, 0.04, 0.05, 0.72)
	back.position = Vector2(12, 12)
	back.size = Vector2(372, 696)
	_sheet.add_child(back)
	_text = Label.new()
	_text.position = Vector2(24, 20)
	_text.add_theme_font_size_override("font_size", 14)
	_sheet.add_child(_text)
	_map = Control.new()
	_map.position = Vector2(24, 436)
	_map.size = Vector2(348, 262)
	_map.draw.connect(_draw_map)
	_sheet.add_child(_map)
	_notice = Label.new()
	_notice.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_notice.position = Vector2(430, 640)
	_notice.add_theme_font_size_override("font_size", 20)
	_notice.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(_notice)
	_hint = Label.new()
	_hint.position = Vector2(560, 420)
	_hint.add_theme_font_size_override("font_size", 18)
	add_child(_hint)
	var keys := Label.new()
	keys.text = KEYS
	keys.position = Vector2(800, 16)
	keys.add_theme_font_size_override("font_size", 13)
	keys.modulate.a = 0.6
	_sheet.add_child(keys)


func toggle() -> void:
	_sheet.visible = not _sheet.visible


func say(line: String) -> void:
	_notice.text = line
	_notice_left = 5.0


func heard(kind: StringName) -> void:
	_sounds.push_front(String(kind))
	_sounds.resize(mini(_sounds.size(), 3))


func flash(color: Color) -> void:
	_shade.color = color
	create_tween().tween_property(_shade, "color", Color(color, 0.0), 1.4)


func fade(dark: bool, wait := 0.0, time := 0.8) -> void:
	var tween := create_tween()
	tween.tween_interval(maxf(wait, 0.01))
	tween.tween_property(_shade, "color", Color(0, 0, 0, 0.97 if dark else 0.0), time)


func _process(delta: float) -> void:
	_notice_left -= delta
	_notice.visible = _notice_left > 0.0
	_hint.text = "[E] segurar: acordar" if lab.me.free and lab.body_near() else ""
	if not _sheet.visible:
		return
	if not lab.sync.is_host():
		_text.text = "CONVIDADO   ATO %d\nVocê: saúde %d   sal %d   frio %d%%\nSons: %s" % [lab.sync.view.act, lab.me.health,
			lab.sync.salt.get(lab.me.id, 0), roundi(lab.chill() * 100), ", ".join(_sounds)]
		_map.queue_redraw()
		return
	var director: Object = lab.director
	var brain: Brain = director.brain
	var scares: Object = director.scares
	var lines := PackedStringArray()
	lines.append("NOITE %d   ATO %d   %s" % [director.night, director.act, _time(director.clock)])
	lines.append("Ele: %s" % STATES[brain.state])
	lines.append("Humor: %s   (raiva %d%%, medo %d%%)" % [MOODS[brain.mood()], roundi(brain.anger * 100), roundi(brain.fear * 100)])
	lines.append("Visto: %d de %d nesta noite" % [scares.seen, scares.seen_goal])
	lines.append("Silêncio: %s   Próximo sinal: %s" % [_time(maxf(0, scares.silence_left)), _time(maxf(0, scares.gap_left))])
	lines.append("Próxima investida: %s" % (_time(maxf(0, director.hunt_wait)) if director.act > 1 else "só a partir do ato 2"))
	lines.append("Blefes: %d de %d   Capturas: %d" % [director.bluffs, brain.profile.bluffs, director.captivity.count])
	lines.append("Você: saúde %d   sal %d   frio %d%%" % [lab.me.health, lab.sync.salt.get(lab.me.id, 0), roundi(lab.chill() * 100)])
	lines.append("Sons: %s" % ", ".join(_sounds))
	lines.append("")
	lines.append("Já aprendeu:")
	for kind: Array in [["hide", "armário"], ["route", "porta"], ["item", "item"], ["alone", "sozinho"]]:
		var key: String = director.habits.strongest(kind[0])
		if key != "":
			lines.append("  %s %s (%.0f vezes)" % [kind[1], key, director.habits.times(kind[0], key)])
	lines.append("")
	lines.append("Últimos:")
	for line: Dictionary in scares.log_lines.slice(-6):
		lines.append("  %s  %s%s" % [_time(line.at), line.id, "  (visto)" if line.seen else ""])
	_text.text = "\n".join(lines)
	_map.queue_redraw()


func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _spot(at: Vector3) -> Vector2:
	return Vector2(at.x + 12.0, at.z + 11.0) * 10.0


func _draw_map() -> void:
	var stage: Object = lab.stage
	for room: int in stage.guarded:
		var rect: Rect2 = stage.rooms[room].rect
		_map.draw_rect(Rect2(_spot(Vector3(rect.position.x, 0, rect.position.y)), rect.size * 10.0), Color(0.6, 0.2, 0.1, 0.25))
	for wall: Array in stage.walls:
		_map.draw_line(_spot(Vector3(wall[0].x, 0, wall[0].y)), _spot(Vector3(wall[1].x, 0, wall[1].y)), Color("#b8b0a2"), 2.0)
	for door: Dictionary in stage.doors:
		var half := Vector3(door.along.x, 0, door.along.y) * 0.55
		var color := Color("#e06a4a") if door.held > 0.0 else Color("#d8a860")
		if not door.open:
			_map.draw_line(_spot(door.at - half), _spot(door.at + half), color, 3.0)
	for hide: Dictionary in stage.hides:
		_map.draw_rect(Rect2(_spot(hide.at) - Vector2(4, 4), Vector2(8, 8)), Color("#6f9a86"), false, 1.5)
	for thing: Dictionary in stage.own:
		_map.draw_circle(_spot(thing.at), 2.5, Color("#d89a4a"))
	_map.draw_circle(_spot(stage.lair), 6.0, Color(0.7, 0.15, 0.1, 0.5))
	for thing: Dictionary in stage.loose:
		if not thing.get("taken", false):
			_map.draw_circle(_spot(thing.at), 2.0, Color("#e8e2d2"))
	for prey: Dictionary in lab.director.hunters:
		var at := _spot(prey.at)
		var ahead := Vector2(prey.ahead.x, prey.ahead.z)
		var color := Color("#7fc0ff") if prey.id == 1 else Color("#9fe08f")
		_map.draw_colored_polygon(PackedVector2Array([at, at + ahead.rotated(0.45) * 34.0, at + ahead.rotated(-0.45) * 34.0]), Color(color, 0.16))
		_map.draw_circle(at, 4.0, color if prey.free else Color(color, 0.3))
	for peer: int in lab.sync.view.held:
		var one: Array = lab.sync.view.held[peer]
		_map.draw_rect(Rect2(_spot(one[2]) - Vector2(4, 3), Vector2(8, 6)), Color("#a9c4d8"))
		_map.draw_arc(_spot(one[3]), 4.5, 0, TAU, 12, Color("#b9a0ff"), 1.5)
	var where := _spot(lab.sync.view.at)
	if lab.sync.view.shown:
		_map.draw_circle(where, 5.5, Color("#ff5a48"))
	else:
		_map.draw_arc(where, 5.5, 0, TAU, 16, Color("#ff5a48"), 1.5)
