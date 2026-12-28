## Sons dos itens: cache dos clipes e players descartáveis (locais ou posicionais).
extends RefCounted

const Audio := preload("res://scripts/case_audio.gd")
const DIR := "res://assets/audio/items/%s.ogg"

static var _clips: Dictionary = {}


static func clip(name: String) -> AudioStreamOggVorbis:
	if not _clips.has(name):
		_clips[name] = Audio.clip(DIR % name)
	return _clips[name]


static func looped(name: String) -> AudioStreamOggVorbis:
	return Audio.loop(clip(name))


## Som sem posição (ações do próprio jogador).
static func play(parent: Node, name: String, volume := 0.0, pitch := 1.0, delay := 0.0) -> AudioStreamPlayer:
	var stream := clip(name)
	if stream == null or not parent.is_inside_tree():
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	player.pitch_scale = pitch
	player.bus = &"SFX"
	parent.add_child(player)
	_start(player, delay)
	return player


## Som posicional (parceiro e mundo).
static func play_at(parent: Node3D, name: String, at := Vector3.ZERO, volume := 0.0, reach := 18.0,
		pitch := 1.0, delay := 0.0) -> AudioStreamPlayer3D:
	var stream := clip(name)
	if stream == null or not parent.is_inside_tree():
		return null
	var player := Audio.spatial(parent, stream, volume, reach, at)
	player.pitch_scale = pitch
	_start(player, delay)
	return player


static func _start(player: Node, delay: float) -> void:
	player.finished.connect(player.queue_free)
	if delay <= 0.0:
		player.play()
		return
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = delay
	timer.autostart = true
	timer.timeout.connect(player.play)
	timer.timeout.connect(timer.queue_free)
	player.add_child(timer)
