## Clipes de uma criatura: carrega a biblioteca feita no Blender, liga ao esqueleto
## do modelo e troca de um movimento a outro. Funciona sem o cache do editor.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const LIBRARY_DIR := "animations/"
const BLEND := 0.28

signal finished(clip: StringName)

var player: AnimationPlayer
var skeleton: Skeleton3D
var current := &""


## "looped" são os clipes que se repetem.
func bind(model: Node3D, library: String, looped: Array[StringName]) -> bool:
	for found: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		skeleton = found
		break
	var source := HeroModel.load_model(LIBRARY_DIR + library)
	if skeleton == null or source == null:
		if source != null:
			source.free()
		return false
	var origin: AnimationPlayer = null
	for found: AnimationPlayer in source.find_children("*", "AnimationPlayer", true, false):
		origin = found
	if origin == null:
		source.free()
		return false
	player = AnimationPlayer.new()
	player.name = "CreatureClips"
	model.add_child(player)
	player.root_node = player.get_path_to(model)
	var clips := AnimationLibrary.new()
	var base := String(model.get_path_to(skeleton))
	for clip_name in origin.get_animation_list():
		var clip: Animation = origin.get_animation(clip_name).duplicate(true)
		for track in range(clip.get_track_count() - 1, -1, -1):
			var bone := clip.track_get_path(track).get_concatenated_subnames()
			if skeleton.find_bone(bone) < 0:
				clip.remove_track(track)
			else:
				clip.track_set_path(track, NodePath(base + ":" + bone))
		clip.loop_mode = Animation.LOOP_LINEAR if StringName(clip_name) in looped else Animation.LOOP_NONE
		clips.add_animation(clip_name, clip)
	source.free()
	player.add_animation_library(&"", clips)
	player.animation_finished.connect(func(clip: StringName) -> void: finished.emit(clip))
	return true


func has(clip: StringName) -> bool:
	return player != null and player.has_animation(clip)


func length(clip: StringName) -> float:
	return player.get_animation(clip).length if has(clip) else 0.0


## "restart" recomeça um clipe que já está tocando.
func play(clip: StringName, blend := BLEND, speed := 1.0, restart := false) -> void:
	if not has(clip):
		return
	if clip == current and not restart:
		player.speed_scale = speed
		return
	current = clip
	player.speed_scale = speed
	player.play(clip, blend)
	if restart:
		player.seek(0.0, true)
