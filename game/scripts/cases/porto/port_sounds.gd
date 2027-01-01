## O som do lugar: o ar da praça, do porto e do covil, a balsa, o portão e o que estala ao longe. Só
## no computador de quem ouve.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Audio := preload("res://scripts/case_audio.gd")
const FOLDER := "res://assets/audio/porto/"
const QUIET := -60.0
const SETTLE := Vector2(20, 50)

var case: Node3D
var map: Map
var _airs: Dictionary = {}
var _raft: AudioStreamPlayer3D
var _wait := 16.0
var _gate := true


func _ready() -> void:
	name = "Sounds"
	map = case.map
	for file: String in ["square_air", "port_air", "masts", "lair_air"]:
		var player := AudioStreamPlayer.new()
		player.stream = Audio.loop(Audio.clip(FOLDER + file + ".ogg"))
		player.volume_db = QUIET
		player.bus = &"Ambience"
		add_child(player)
		_airs[file] = player
	_raft = AudioStreamPlayer3D.new()
	_raft.stream = Audio.loop(Audio.clip(FOLDER + "raft.ogg"))
	_raft.volume_db = QUIET
	_raft.max_distance = 60.0
	_raft.unit_size = 7.0
	_raft.bus = &"SFX"
	add_child(_raft)


func _toward(player: Node, goal: float, delta: float) -> void:
	player.volume_db = move_toward(player.volume_db, goal, delta * 26.0)
	if player.volume_db > QUIET + 1.0 and not player.playing and player.stream != null:
		player.play(randf() * player.stream.get_length() * 0.8)
	elif player.volume_db <= QUIET + 1.0 and player.playing:
		player.stop()


func _process(delta: float) -> void:
	var here: Vector3 = case.local_hunter.global_position
	var x := here.x - map.global_position.x
	var z := here.z - map.global_position.z
	var far := maxf(absf(x), absf(z)) > 190.0
	var indoors := map.inside(here)
	# Da praça ao cais o mar sobe aos poucos.
	var sea := clampf(remap(x, map.channel(z) - 40.0, 95.0, 0.0, 1.0), 0.0, 1.0)
	var muffled := -9.0 if indoors != "" else 0.0
	_toward(_airs.square_air, QUIET if far else lerpf(-11.0, -20.0, sea) + muffled, delta)
	_toward(_airs.port_air, QUIET if far else lerpf(-26.0, -9.0, sea) + muffled, delta)
	_toward(_airs.masts, QUIET if far or sea < 0.35 else lerpf(-30.0, -17.0, sea) + muffled, delta)
	var night: Node = case.night
	_toward(_airs.lair_air, -11.0 if night != null and night.stage.in_lair(night.stage.to_stage(here)) else QUIET, delta)
	var tide: Node = case.tide
	_raft.global_position = map.raft.global_position
	_toward(_raft, 0.0 if tide != null and tide.share != tide.goal else QUIET, delta)
	var open: bool = tide == null or tide.gate
	if open and not _gate:
		_play("gate", map.gate_handle(), 4.0, 130.0)
	_gate = open
	_wait -= delta
	if _wait > 0.0 or far:
		return
	_wait = randf_range(SETTLE.x, SETTLE.y)
	_play("settle_%d" % randi_range(1, 3), here + Vector3(randf_range(-1, 1), 0.15, randf_range(-1, 1)).normalized() * randf_range(12, 22), -12.0, 50.0, &"Ambience")


func _play(file: String, at: Vector3, volume: float, reach: float, bus := &"SFX") -> void:
	var clip := Audio.clip(FOLDER + file + ".ogg")
	if clip == null:
		return
	var player := Audio.spatial(self, clip, volume, reach, to_local(at), bus)
	player.pitch_scale = randf_range(0.9, 1.05)
	player.finished.connect(player.queue_free)
	player.play()
