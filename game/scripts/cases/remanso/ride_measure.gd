## PROVA DA ESTRADA (C5). O que se mede enquanto se dirige: tempo de volta, tempo de resposta,
## saídas da pista com pergunta aberta e sem, e o custo do quadro. F5 mostra; ao sair, grava em
## user://estrada_medidas.txt.
extends Node

const World := preload("res://scripts/world/world_data.gd")

var replies: Array[float] = []
var silences := 0
var laps: Array[float] = []
## Saídas da pista e segundos ao volante: [sem pergunta, com pergunta].
var exits := [0, 0]
var driven := [0.0, 0.0]
var frames := PackedFloat32Array()
var draws := 0
var triangles := 0
var notes: PackedStringArray = []

var _ride: Node3D
var _open := 0
var _since := -1.0
var _off := false
var _lap := 0
var _lap_time := 0.0
var _clock := 0.0


func watch(ride: Node3D) -> void:
	_ride = ride


func opened(question: Dictionary) -> void:
	var token: int = question.get("token", 0)
	if token == _open:
		return
	if _open != 0 and token == 0 and _since >= 0.0:
		silences += 1
	_open = token
	_since = _clock if token != 0 else -1.0


func answered() -> void:
	if _since >= 0.0:
		replies.append(_clock - _since)
	_since = -1.0


func note(text: String) -> void:
	notes.append("%.0f s: %s" % [_clock, text])


func _physics_process(delta: float) -> void:
	if _ride == null or _ride.world.car == null:
		return
	_clock += delta
	var car: RigidBody3D = _ride.world.car
	_lap_time += delta
	if _ride.lap != _lap:
		_lap = _ride.lap
		laps.append(_lap_time)
		note("volta %d em %.0f s" % [_lap, _lap_time])
		_lap_time = 0.0
	if _ride.world.seats.peers[0] != _ride.me() or absf(car.speed) < 2.0 or _ride.phase not in [_ride.Phase.IDLE, _ride.Phase.WARN, _ride.Phase.TALK]:
		return
	var which := 1 if _open != 0 else 0
	driven[which] += delta
	var off := World.road_distance(car.global_position.x, car.global_position.z) > World.ROAD_HALF + 0.9
	if off and not _off:
		exits[which] += 1
	_off = off


func _process(delta: float) -> void:
	if frames.size() < 200000:
		frames.append(delta * 1000.0)
	draws = maxi(draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	triangles = maxi(triangles, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))


static func _median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]


func report() -> String:
	var sorted := frames.duplicate()
	sorted.sort()
	var lines := PackedStringArray()
	lines.append("Voltas: %s" % ", ".join(laps.map(func(t: float) -> String: return "%.0f s" % t)))
	lines.append("Respostas: %d, mediana %.1f s, maior %.1f s; silêncios: %d" % [replies.size(), _median(replies), replies.max() if not replies.is_empty() else 0.0, silences])
	lines.append("Saídas da pista: %d em %.0f s sem pergunta; %d em %.0f s com pergunta" % [exits[0], driven[0], exits[1], driven[1]])
	if not sorted.is_empty():
		lines.append("Quadro: mediana %.1f ms, 99%% abaixo de %.1f ms; até %d desenhos e %.2f milhões de triângulos" % [sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)], draws, triangles / 1e6])
	lines.append_array(notes)
	return "\n".join(lines)


func _exit_tree() -> void:
	var file := FileAccess.open("user://estrada_medidas.txt", FileAccess.WRITE)
	if file != null:
		file.store_string(report())
