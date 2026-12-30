## O fantasma: territorial e rancoroso. Avisa, expulsa e castiga. É a criatura de
## referência; a história (quem ele é) vem do caso.
extends "res://scripts/ai/creature_profile.gd"


func _init() -> void:
	id = &"ghost"
	clips = {&"idle": &"idle_guard", &"walk": &"walk", &"run": &"run", &"peek": &"peek_corner", &"stare": &"stare_back",
		&"bluff": &"bluff", &"strike": &"strike_arm", &"lunge": &"strike_lunge", &"over": &"strike_over",
		&"still": &"idle_still", &"slump": &"idle_slump", &"gap": &"peek_gap", &"door": &"door_open", &"hold_door": &"door_hold",
		&"back": &"recoil", &"salt": &"react_salt", &"iron": &"react_iron"}
	var all := [1, 2, 3]
	var early := [1, 2]
	scares = [
		# procurando num cômodo
		_scare(&"door_behind", [&"searching"], all, false, true, true),
		_scare(&"window_figure", [&"searching", &"calm"], early, true, true),
		_scare(&"drawer_open", [&"searching"], all, false, false, true),
		_scare(&"furniture_moved", [&"searching", &"moving"], all, false, false, true),
		# andando no escuro
		_scare(&"echo_steps", [&"moving"], all, false, false),
		_scare(&"beam_cross", [&"moving"], early, true, true),
		_scare(&"light_out", [&"moving", &"searching"], all, false, false, true),
		# separados
		_scare(&"partner_voice", [&"split"], early, false, false),
		_scare(&"behind_partner", [&"split", &"searching", &"moving"], early, true, true),
		_scare(&"door_between", [&"split", &"moving"], [2, 3], false, true, true),
		# escondidos
		_scare(&"pass_by_gap", [&"hiding"], [2, 3], true, true),
		_scare(&"hand_on_door", [&"hiding"], [2, 3], false, true),
		_scare(&"nothing_happens", [&"hiding", &"calm"], all, false, false),
		# parados ou relaxados
		_scare(&"seated_next_room", [&"calm", &"searching"], early, true, true),
		_scare(&"chair_taken", [&"calm"], early, false, false, true),
		_scare(&"breath_near", [&"calm", &"searching"], all, false, false),
		# mexendo no que é dele
		_scare(&"corner_back_turned", [&"touching"], early, true, true),
		_scare(&"object_returns", [&"touching", &"searching"], [2, 3], false, false, true),
		_scare(&"shelf_shakes", [&"touching", &"searching"], all, false, true, true),
		# fugindo
		_scare(&"ahead_on_route", [&"fleeing", &"moving"], [2, 3], true, true),
	]


func _scare(name: StringName, when: Array, acts: Array, seen: bool, strong: bool, props := false) -> Dictionary:
	return {"id": name, "when": when, "acts": acts, "seen": seen, "strong": strong, "props": props}
