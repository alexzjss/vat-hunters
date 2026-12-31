## O Wendigo: fome com memória de gente. Ronda por cima, chama com a voz dos outros, arrasta quem
## fica só, hesita como o homem que foi e tem pavor de fogo (docs/secoes/B4.md, seção 5).
extends "res://scripts/ai/creature_profile.gd"


func _init() -> void:
	id = &"wendigo"
	clips = {&"idle": &"idle_guard", &"strike": &"strike_arm", &"lunge": &"strike_lunge", &"over": &"strike_over", &"still": &"sniff",
		&"slump": &"cower", &"door": &"door_open", &"back": &"recoil", &"salt": &"cower", &"iron": &"cower", &"fire": &"cower",
		&"float": &"run", &"stare": &"idle_still"}
	# Um sinal por minuto, mais ou menos (escolha do Alex). As investidas seguem raras: mine_hunt.gd.
	silence = Vector2(30, 60)
	sign_gap = Vector2(18, 38)
	hunt_speed = 3.7
	unseen_speed = 5.2
	walk_speed = 0.806
	strike_reach = 1.5
	warn_range = 2.9
	# Corpo quente se sente de longe; no escuro ele enxerga pouco.
	sight_dark = 8.0
	sight_lit = 24.0
	anger = {&"took": 0.3, &"touched": 0.1, &"trespass": 0.02, &"noise": 0.02, &"hurt": 0.18}
	var all := [1, 2, 3]
	var early := [1, 2]
	scares = [
		_scare(&"snow_falls", [&"moving", &"calm"], all, false, false),
		_scare(&"branch_cracks", [&"moving", &"calm"], all, false, false),
		_scare(&"calls_dead", [&"moving", &"calm", &"searching"], early, false, false),
		_scare(&"calls_pine", [&"moving", &"calm"], all, false, false),
		_scare(&"calls_partner", [&"split"], all, false, true),
		_scare(&"roof_steps", [&"searching", &"calm", &"hiding"], early, false, true),
		_scare(&"perched", [&"moving", &"calm", &"split"], early, true, true),
		_scare(&"leaps_over", [&"moving", &"split"], early, true, true),
		_scare(&"drops_ahead", [&"moving"], [2], true, true),
		_scare(&"stands_tall", [&"moving", &"calm"], [2, 3], true, true),
		_scare(&"looks_at_hands", [&"moving", &"searching", &"calm"], [2, 3], true, false),
		_scare(&"edge_of_light", [&"calm", &"moving"], [2, 3], true, false),
		_scare(&"tunnel_breath", [&"moving", &"searching", &"calm"], all, false, false),
		_scare(&"claws_on_rock", [&"moving", &"searching"], all, false, true),
		_scare(&"crosses_tunnel", [&"moving", &"searching"], early, true, true),
	]


func _scare(name: StringName, when: Array, acts: Array, seen: bool, strong: bool, props := false) -> Dictionary:
	return {"id": name, "when": when, "acts": acts, "seen": seen, "strong": strong, "props": props}
