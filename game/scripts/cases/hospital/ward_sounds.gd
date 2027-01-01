## O som do lugar: o ar de cada andar, a água nos passos, o gerador, e o que estala ao longe. Só no
## computador de quem ouve.
extends Node3D

const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Audio := preload("res://scripts/case_audio.gd")
const FOLDER := "res://assets/audio/hospital/"
const QUIET := -60.0
const SETTLE := Vector2(18, 48)
## Dali para baixo o passo é no molhado, e não n'água.
const WET := 0.07
const FAST := 2.6

var case: Node3D
var map: Map
var _airs: Array[AudioStreamPlayer] = []
var _engine: AudioStreamPlayer3D
var _dry: Dictionary = {}
var _wade: Array[AudioStreamOggVorbis] = []
var _run: Array[AudioStreamOggVorbis] = []
var _last: Dictionary = {}
var _wait := 14.0


func _ready() -> void:
	name = "Sounds"
	map = case.map
	for file: String in ["under_air", "ground_air", "shelter_air"]:
		var player := AudioStreamPlayer.new()
		player.stream = Audio.loop(Audio.clip(FOLDER + file + ".ogg"))
		player.volume_db = QUIET
		player.bus = &"Ambience"
		add_child(player)
		_airs.append(player)
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = Audio.loop(Audio.clip("res://assets/audio/mina/generator.ogg"))
	_engine.volume_db = QUIET
	_engine.max_distance = 30.0
	_engine.unit_size = 4.0
	_engine.bus = &"Ambience"
	add_child(_engine)
	_engine.global_position = map.at("power", 1.8, 1.0, 2.4)
	for i in range(4):
		_take(_wade, "wade_%d" % (i + 1))
	for i in range(3):
		_take(_run, "run_%d" % (i + 1))


func _take(to: Array[AudioStreamOggVorbis], file: String) -> void:
	var clip := Audio.clip(FOLDER + file + ".ogg") as AudioStreamOggVorbis
	if clip != null:
		to.append(clip)


func _toward(player: Node, goal: float, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, goal, delta * 30.0)
	if player.volume_db > QUIET + 1.0 and not player.playing and player.stream != null:
		player.play(randf() * player.stream.get_length() * 0.8)
	elif player.volume_db <= QUIET + 1.0 and player.playing:
		player.stop()


func _process(delta: float) -> void:
	var here: Vector3 = case.local_hunter.global_position
	var level := map.level_at(here)
	var night: Node = case.night
	for i in range(3):
		_toward(_airs[i], [-9.0, -13.0, -15.0][i] if i == level else QUIET, delta)
	_toward(_engine, -4.0 if level >= 1 and (night == null or night.state.power and night.state.tubs.phase != "won") else QUIET, delta)
	_soak(delta)
	_wait -= delta
	if _wait > 0.0 or level < 0 or night != null and night.busy_near():
		return
	_wait = randf_range(SETTLE.x, SETTLE.y)
	# O prédio que assenta: longe, grave, e nunca uma batida, que é dele.
	var player := Audio.spatial(self, Audio.clip(FOLDER + "settle_%d.ogg" % randi_range(1, 3)), -12.0, 50.0,
		here + Vector3(randf_range(-1, 1), 0.15, randf_range(-1, 1)).normalized() * randf_range(14, 24), &"Ambience")
	player.pitch_scale = randf_range(0.8, 1.05)
	player.finished.connect(player.queue_free)
	player.play()


## Quem pisa na água soa na água.
func _soak(delta: float) -> void:
	for id: int in case.hunters:
		var hunter: Node3D = case.hunters[id]
		if not _dry.has(id):
			_dry[id] = hunter.steps
		var pace: float = (hunter.global_position - (_last.get(id, hunter.global_position) as Vector3)).length() / maxf(delta, 0.001)
		_last[id] = hunter.global_position
		var wanted: Array[AudioStreamOggVorbis] = _dry[id]
		if map.depth_at(hunter.global_position) > WET:
			wanted = _run if pace > FAST else _wade
		if hunter.steps != wanted:
			hunter.steps = wanted
			hunter.step = 0


func leave() -> void:
	for id: int in _dry:
		if case.hunters.has(id):
			case.hunters[id].steps = _dry[id]
			case.hunters[id].step = 0
