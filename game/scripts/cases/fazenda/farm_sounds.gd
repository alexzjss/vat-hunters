## O som da casa: o ar parado dentro dela, vento em cada entrada aberta, fogo, gelo que
## pinga, o varal e a madeira que assenta. Só no computador de quem ouve.
extends Node3D

const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Audio := preload("res://scripts/case_audio.gd")
const FOLDER := "res://assets/audio/fazenda/"
const SETTLE := Vector2(16, 38)
const QUIET := -60.0

var case: Node3D
var map: Map
var _air: AudioStreamPlayer
var _loops: Dictionary = {}
var _wait := 12.0


func _ready() -> void:
	name = "Sounds"
	map = case.map
	_air = AudioStreamPlayer.new()
	_air.stream = Audio.loop(Audio.clip(FOLDER + "house_air.ogg"))
	_air.bus = &"Ambience"
	_air.volume_db = QUIET
	add_child(_air)
	if _air.stream != null:
		_air.play()
	_loop("fire", "hearth", map.at(3, -7.2, 0.5, Map.FLOOR), 16.0)
	_loop("thaw", "thaw", map.at(3, -6.3, 0.3, Map.FLOOR), 9.0)
	_loop("sheet", "sheet", map.at(-16.7, -5.0, 1.4), 22.0)
	for id: String in ["front", "kitchen_out", "sala_1", "sala_2", "dining", "office"]:
		var spot: Array = Map.DOORS[id] if Map.DOORS.has(id) else Map.WINDOWS[id]
		_loop(id, "wind_gap", map.at(spot[0], spot[1], 1.5, Map.FLOOR), 14.0)


func _loop(id: String, file: String, at: Vector3, reach: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Audio.loop(Audio.clip(FOLDER + file + ".ogg"))
	player.volume_db = QUIET
	player.max_distance = reach
	player.unit_size = 3.0
	player.bus = &"Ambience"
	add_child(player)
	player.global_position = at
	_loops[id] = player


## Aproxima o volume e para de tocar o que não se ouve.
func _toward(id: String, goal: float, delta: float) -> void:
	var player: AudioStreamPlayer3D = _loops[id]
	player.volume_db = move_toward(player.volume_db, goal, delta * 40.0)
	if player.volume_db > QUIET + 1.0 and not player.playing and player.stream != null:
		# Cada fresta começa em outro ponto da rajada.
		player.play(randf() * player.stream.get_length() * 0.8)
	elif player.volume_db <= QUIET + 1.0 and player.playing:
		player.stop()


func _process(delta: float) -> void:
	var here: Vector3 = case.local_hunter.global_position
	var room := map.room_at(here)
	var night: Node = case.night
	var past: bool = night != null and night.memory.inside
	_air.volume_db = move_toward(_air.volume_db, -14.0 if not room.is_empty() and not past else QUIET, delta * 30.0)
	_toward("fire", QUIET if past or not case.props.lit() else 0.0, delta)
	_toward("thaw", -4.0 if night != null and night.state.laid and night.state.lit and not past else QUIET, delta)
	_toward("sheet", -10.0 if not past else QUIET, delta)
	var open: Array = night.entries_open() if night != null and not past else []
	for id: String in ["front", "kitchen_out", "sala_1", "sala_2", "dining", "office"]:
		_toward(id, -3.0 if id in open else QUIET, delta)
	_wait -= delta
	if _wait > 0.0 or room.is_empty() or past or night != null and night.busy_near():
		return
	_wait = randf_range(SETTLE.x, SETTLE.y)
	# Madeira velha estala longe de quem passa, baixo: não se confunde com passo nem porta.
	var far := Map.ROOMS.keys().filter(func(id: String) -> bool: return id != room)
	var player := AudioStreamPlayer3D.new()
	player.stream = Audio.clip(FOLDER + "settle_%d.ogg" % randi_range(1, 3))
	player.volume_db = -13.0
	player.max_distance = 18.0
	player.pitch_scale = randf_range(0.85, 1.1)
	player.bus = &"Ambience"
	add_child(player)
	player.global_position = map.middle(far[randi() % far.size()], 2.4)
	player.finished.connect(player.queue_free)
	player.play()
