## As cenas de estrada do Caso 5, sobre o Maverick da chegada: a mulher de branco
## na curva (e o motor morrendo) e a volta ao amanhecer, com os acenos.
extends "res://scripts/cinematics/arrival.gd"

const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const Dawn := preload("res://scripts/cinematics/dawn_return.gd")

enum Kind { ARRIVAL, FREED, BOUND }

const SECONDS := 16.0
const WAY_IN: Array[Vector2] = [
	Vector2(0.8, 98), Vector2(0.8, 76), Vector2(2.3, 66), Vector2(2.3, 58), Vector2(1.2, 44), Vector2(1.8, 20),
]
const WAY_OUT: Array[Vector2] = [Vector2(-1.2, 30), Vector2(-1.2, 52), Vector2(0.0, 66), Vector2(1.0, 92)]
const LINES := {
	Kind.ARRIVAL: [
		[1.0, "PARCEIRO", "Três horas de estrada e nem um posto."],
		[5.2, "PARCEIRO", "Você viu? Aquela mulher, de branco, no meio da pista."],
		[8.6, "PARCEIRO", "Não para. Não para o carro."],
		[11.6, "", "O motor tosse. O farol morre."],
	],
	Kind.FREED: [
		[1.0, "", "O carro pega de primeira."],
		[5.0, "RÁDIO", "“…boa viagem. Obrigada por nos levarem para casa.”"],
		[9.4, "", "Na curva, três silhuetas acenam."],
	],
	Kind.BOUND: [
		[1.0, "", "O carro pega de primeira."],
		[5.0, "RÁDIO", "“…você me leva para casa?”"],
		[9.4, "", "Na curva, uma mulher de branco, sozinha, no meio da pista."],
	],
}

var kind := Kind.ARRIVAL
var _figures: Node3D


func duration() -> float:
	return SECONDS


func _path() -> Array[Vector2]:
	return WAY_IN if kind == Kind.ARRIVAL else WAY_OUT


func _build_extras() -> void:
	figure = Node3D.new()
	add_child(figure)
	_figures = figure
	var cast := {"mulher": Vector3(0.0, 0, 62)}
	if kind == Kind.FREED:
		# Adiante de onde o carro para, para ficarem à vista o trajeto todo.
		cast = {"mulher": Vector3(3.4, 0, 98), "clara": Vector3(4.2, 0, 97), "ines": Vector3(2.7, 0, 96.6)}
	elif kind == Kind.BOUND:
		cast = {"mulher": Vector3(1.0, 0, 99)}
	for id: String in cast:
		var one := Figures.build(id)
		one.position = cast[id]
		# De frente para quem vem.
		one.rotation.y = PI if kind == Kind.ARRIVAL else 0.0
		figure.add_child(one)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#cfd8ff")
	glow.light_energy = 0.8
	glow.omni_range = 7.0
	glow.position = cast.values()[0] + Vector3(1.0, 2.0, 0)
	figure.add_child(glow)


## Amanhece sobre o mapa do caso.
func light(map: Node3D) -> void:
	var dawn := Dawn.new()
	dawn.light(map)
	dawn.free()


func advance(at: float) -> void:
	elapsed = at
	var t := clampf(elapsed / (SECONDS - 2.0), 0.0, 1.0)
	_place_car(smoothstep(0.0, 1.0, t) * _lengths[_lengths.size() - 1])
	var dying := kind == Kind.ARRIVAL and elapsed > 11.0
	for beam in _beams:
		var flicker := clampf(absf(sin(elapsed * 21.0) * sin(elapsed * 7.3)) * 1.8 - 0.4, 0.0, 1.0)
		beam.light_energy = BEAM_ENERGY * (flicker * clampf((14.0 - elapsed) / 2.0, 0.0, 1.0) if dying else (0.15 if kind != Kind.ARRIVAL else 1.0))
	if kind == Kind.FREED:
		# O aceno.
		for i in range(figure.get_child_count() - 1):
			(figure.get_child(i) as Node3D).rotation.z = sin(elapsed * 4.0 + i * 1.7) * 0.09
	if _engine != null:
		_engine.pitch_scale = 0.55 if dying else 0.9
		_engine.volume_db = -60.0 if dying and elapsed > 13.5 else -10.0
	if _static != null:
		_static.volume_db = -10.0 if elapsed > 5.0 else -60.0
	var seen := figure.get_child(0) as Node3D
	var gaze := smoothstep(2.6, 4.2, elapsed) - smoothstep(9.6, 11.0, elapsed)
	if kind != Kind.ARRIVAL:
		gaze = smoothstep(8.4, 9.8, elapsed)
	_watch(seen.global_position + Vector3.UP * 1.3, gaze)
	_subtitle(LINES[kind], 3.2)
	_fade_edges()


func _place_car(distance: float) -> void:
	var path := _path()
	var i := 1
	while i < path.size() - 1 and _lengths[i] < distance:
		i += 1
	var from := path[i - 1]
	var to := path[i]
	var at := from.lerp(to, clampf(inverse_lerp(_lengths[i - 1], _lengths[i], distance), 0.0, 1.0))
	var heading := (to - from).normalized()
	car.position = Vector3(at.x, 0.02 + sin(elapsed * 17.0) * 0.004, at.y)
	var yaw := atan2(-heading.x, -heading.y)
	car.rotation.y = yaw if elapsed <= 0.0 else lerp_angle(car.rotation.y, yaw, 0.08)
