## Personalidade de uma criatura: tudo o que muda de uma para outra. A base comum
## só lê daqui, então duas criaturas com perfis diferentes agem diferente.
extends RefCounted

enum Mood { CURIOUS, IRRITATED, FURIOUS, AFRAID }

var id := &""
## Quantas vezes ela é vista por noite, e o teto de cada ato.
var seen_min := 6
var seen_max := 9
var seen_per_act: Array[int] = [3, 3, 3]
## Silêncio garantido depois de um susto forte, e pausa entre sinais.
var silence := Vector2(60, 120)
var sign_gap := Vector2(30, 60)
## Sem ação da dupla, o ato avança sozinho depois disto.
var act_limit := 480.0
## Quem age cedo demais não pula o ato: ele dura ao menos isto.
var act_least := 150.0
## Aviso antes de um golpe que fere, por ato. Zero: não fere neste ato.
var warning: Array[float] = [0.0, 2.0, 0.7]
var hunt_seconds: Array[float] = [0.0, 25.0, 45.0]
var captures_per_act: Array[int] = [0, 1, 99]
var hit_damage := 40
## Com esta saúde ou menos, o próximo contato captura (hoje, o segundo golpe).
var capture_health := 60
var bluffs := 3
var walk_speed := 0.566
var hunt_speed := 3.3
var unseen_speed := 4.6
var strike_reach := 1.35
var warn_range := 2.6
## Sentidos.
var sight_lit := 26.0
var sight_dark := 9.0
var hear_run := 16.0
var hear_walk := 6.0
## Sal e ferro: tempo sumida; cada repetição do mesmo item rende menos.
var ward_seconds := Vector2(20, 40)
var ward_fade := 0.7
var recoil_mood := Mood.AFRAID
## O quanto cada acontecimento mexe com ela.
var anger := {&"took": 0.35, &"touched": 0.15, &"trespass": 0.02, &"noise": 0.01, &"hurt": 0.1}
var anger_decay := 1.0 / 240.0
## Peso de cada tipo de ação conforme o humor: sinal, mexer no lugar, aparecer, caçar.
var taste := {
	Mood.CURIOUS: {&"sign": 1.0, &"props": 0.6, &"seen": 1.0},
	Mood.IRRITATED: {&"sign": 0.7, &"props": 1.8, &"seen": 1.0},
	Mood.FURIOUS: {&"sign": 0.4, &"props": 1.0, &"seen": 1.6},
	Mood.AFRAID: {&"sign": 1.0, &"props": 0.3, &"seen": 0.0},
}
## Sustos: {id, when: situações, acts, seen, strong, props}. O nome é o método em scare_acts.gd.
var scares: Array[Dictionary] = []
var clips: Dictionary[StringName, StringName] = {}
