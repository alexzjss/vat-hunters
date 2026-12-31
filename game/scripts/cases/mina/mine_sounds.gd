## O som do lugar: vento nos pinheiros, gerador, fogões, o ar parado e a goteira da mina, os
## respiros, e o que estala ao longe. Só no computador de quem ouve.
extends Node3D

const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Audio := preload("res://scripts/case_audio.gd")
const FOLDER := "res://assets/audio/mina/"
const SETTLE := Vector2(22, 55)
const QUIET := -60.0

var case: Node3D
var map: Map
var _air: AudioStreamPlayer
var _pines: AudioStreamPlayer
var _drip: AudioStreamPlayer
var _loops: Dictionary = {}
var _wait := 20.0


func _ready() -> void:
	name = "Sounds"
	map = case.map
	_air = _wide("mine_air")
	_pines = _wide("pine_wind")
	_drip = _wide("drip")
	_loop("generator", FOLDER + "generator", map.spot(26, -72, 0.8), 46.0)
	for entry: Array in [["refeitorio", 2.4, -3.5], ["alojamento", 4.9, -2.6], ["enfermaria", -3.8, -2.4], ["chefe", 3.4, -2.3], ["cabana", 1.4, -1.4]]:
		_loop("stove_" + entry[0], "res://assets/audio/fazenda/hearth", map.at(entry[0], entry[1], 0.6, entry[2]), 10.0)
	for id: String in Map.Tunnels.LAIRS:
		_loop("vent_" + id, FOLDER + "vent", map.vent(id, 0.6), 17.0)


func _wide(file: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = Audio.loop(Audio.clip(FOLDER + file + ".ogg"))
	player.volume_db = QUIET
	player.bus = &"Ambience"
	add_child(player)
	return player


func _loop(id: String, path: String, at: Vector3, reach: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Audio.loop(Audio.clip(path + ".ogg"))
	player.volume_db = QUIET
	player.max_distance = reach
	player.unit_size = 4.0
	player.bus = &"Ambience"
	add_child(player)
	player.global_position = at
	_loops[id] = player


## Aproxima o volume e para de tocar o que não se ouve.
func _toward(player: Node, goal: float, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, goal, delta * 26.0)
	if player.volume_db > QUIET + 1.0 and not player.playing and player.stream != null:
		player.play(randf() * player.stream.get_length() * 0.8)
	elif player.volume_db <= QUIET + 1.0 and player.playing:
		player.stop()


func _process(delta: float) -> void:
	var here: Vector3 = case.local_hunter.global_position
	var under := map.tunnels.depth_at(here + Vector3.UP * 1.6)
	var inside := map.inside(here)
	_toward(_air, lerpf(QUIET, -10.0, sqrt(under)), delta)
	_toward(_drip, -17.0 if under > 0.8 else QUIET, delta)
	_toward(_pines, QUIET if under > 0.6 else (-25.0 if not inside.is_empty() else -15.0), delta)
	var night: Node = case.night
	for id: String in _loops:
		var player: AudioStreamPlayer3D = _loops[id]
		var goal := QUIET
		if player.global_position.distance_to(here) < player.max_distance + 3.0:
			goal = -3.0 if id == "generator" else -8.0
			# De noite só o fogão do refeitório continua aceso, enquanto houver lenha.
			if id.begins_with("stove_") and night != null and (id != "stove_refeitorio" or night.state.stove <= 0.0):
				goal = QUIET
			if id == "generator" and night != null:
				goal = QUIET
		_toward(player, goal, delta)
	_wait -= delta
	if _wait > 0.0 or night != null and night.busy_near():
		return
	_wait = randf_range(SETTLE.x, SETTLE.y)
	# Longe e baixo: não se confunde com ele, que sempre soa perto e tem dono.
	var away := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(22, 34)
	var file := "beam_%d" % randi_range(1, 3) if under > 0.5 else ("snow_fall_%d" % randi_range(1, 3) if here.z < map.global_position.z + 40.0 else "")
	if file.is_empty() or not inside.is_empty():
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = Audio.clip(FOLDER + file + ".ogg")
	player.volume_db = -14.0
	player.max_distance = 48.0
	player.unit_size = 6.0
	player.pitch_scale = randf_range(0.85, 1.05)
	player.bus = &"Ambience"
	add_child(player)
	player.global_position = here + away
	player.finished.connect(player.queue_free)
	player.play()
