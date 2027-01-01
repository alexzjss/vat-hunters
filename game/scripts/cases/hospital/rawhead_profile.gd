## O Cabeça-Crua: uma criança que joga. Caça pelo som, conta batendo no cano, sai pelos ralos e
## arruma quem perde. Quem fica parado, ele não acha (docs/secoes/C3_CABECA_CRUA.md, 8 a 10).
extends "res://scripts/ai/creature_profile.gd"


func _init() -> void:
	id = &"rawhead"
	silence = Vector2(45, 80)
	sign_gap = Vector2(20, 40)
	seen_min = 6
	seen_max = 9
	hunt_speed = 3.2
	unseen_speed = 6.0
	walk_speed = 0.9
	strike_reach = 1.45
	warn_range = 2.5
	warning = [0.0, 1.5, 0.8]
	hunt_seconds = [0.0, 22.0, 34.0]
	sight_dark = 5.0
	sight_lit = 5.0
	# Dor, para ele, dura pouco.
	ward_seconds = Vector2(9, 15)
	anger = {&"took": 0.35, &"touched": 0.08, &"trespass": 0.01, &"noise": 0.02, &"hurt": 0.2}
	var all := [1, 2, 3]
	var early := [1, 2]
	scares = [
		_scare(&"drain_laugh", [&"moving", &"calm", &"searching"], all, false, false),
		_scare(&"pipe_tap", [&"moving", &"calm", &"searching"], all, false, false),
		_scare(&"ripple", [&"moving", &"calm", &"searching"], all, false, false),
		_scare(&"three_beats", [&"moving", &"calm"], early, false, false),
		_scare(&"drain_breath", [&"calm", &"searching"], all, false, true),
		_scare(&"barefoot", [&"moving", &"searching", &"split"], all, false, false),
		_scare(&"drain_fingers", [&"moving", &"calm", &"searching"], early, true, true),
		_scare(&"peeks", [&"moving", &"calm", &"split", &"searching"], early, true, true),
		_scare(&"crosses", [&"moving", &"calm", &"split"], all, true, true),
		_scare(&"back_turned", [&"moving", &"calm"], [2, 3], true, false),
		_scare(&"stands_there", [&"moving", &"calm", &"searching"], [2, 3], true, true),
	]


func _scare(name: StringName, when: Array, acts: Array, seen: bool, strong: bool) -> Dictionary:
	return {"id": name, "when": when, "acts": acts, "seen": seen, "strong": strong, "props": false}
