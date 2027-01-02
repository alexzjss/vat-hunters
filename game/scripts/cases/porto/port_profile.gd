## O Metamorfo de Porto Amaro: manipulador e calculista. Mostra-se com o rosto dos outros, mistura-se
## e acusa; a forma sem rosto só aparece quando ele ataca (docs/secoes/C4_METAMORFO.md, 8).
extends "res://scripts/ai/creature_profile.gd"


func _init() -> void:
	id = &"metamorfo"
	# Um sinal por minuto, mais ou menos, como o Alex pediu na Mina.
	silence = Vector2(28, 52)
	sign_gap = Vector2(14, 30)
	seen_min = 6
	seen_max = 9
	hunt_speed = 3.5
	unseen_speed = 7.0
	walk_speed = 1.1
	strike_reach = 1.45
	warn_range = 2.7
	warning = [0.0, 1.7, 0.8]
	hunt_seconds = [0.0, 20.0, 34.0]
	sight_lit = 24.0
	sight_dark = 7.0
	ward_seconds = Vector2(18, 32)
	anger = {&"took": 0.3, &"touched": 0.1, &"trespass": 0.01, &"noise": 0.01, &"hurt": 0.15}
	var all := [1, 2, 3]
	var early := [1, 2]
	scares = [
		_scare(&"greets", [&"moving", &"calm", &"searching"], early, false, false),
		_scare(&"rehearses", [&"moving", &"calm", &"searching"], all, false, false),
		_scare(&"glass_breaks", [&"moving", &"calm", &"split"], [2], false, false),
		_scare(&"same_steps", [&"moving", &"split"], all, false, false),
		_scare(&"chair_drags", [&"searching", &"calm"], all, false, false),
		_scare(&"shutter_light", [&"moving", &"calm", &"split"], all, false, true),
		_scare(&"at_the_window", [&"moving", &"calm", &"searching"], early, true, true),
		_scare(&"end_of_street", [&"moving", &"calm", &"split"], early, true, false),
		_scare(&"two_places", [&"moving", &"calm"], early, true, true),
		_scare(&"double", [&"moving", &"calm", &"split"], [1, 2], true, true),
		_scare(&"double_again", [&"moving", &"calm", &"split"], [1, 2], true, true),
		_scare(&"faceless", [&"moving", &"calm", &"searching"], [2, 3], true, true),
		_scare(&"greets_again", [&"moving", &"calm", &"searching", &"split"], all, false, false),
		_scare(&"glass_again", [&"moving", &"calm", &"split"], [2, 3], false, false),
		_scare(&"chair_again", [&"searching", &"calm", &"moving"], all, false, false),
		_scare(&"shutter_again", [&"moving", &"calm", &"split"], [2, 3], false, true),
		_scare(&"window_again", [&"moving", &"calm", &"searching", &"split"], early, true, true),
		_scare(&"street_again", [&"moving", &"calm", &"split"], [1, 2, 3], true, false),
		_scare(&"turns_away", [&"moving", &"calm"], [2, 3], true, false),
	]


func _scare(name: StringName, when: Array, acts: Array, seen: bool, strong: bool) -> Dictionary:
	return {"id": name, "when": when, "acts": acts, "seen": seen, "strong": strong, "props": false}
