## O diretor da B4 com as regras desta noite: a copa, o arrasto, a isca na galeria e, na terceira
## noite, Davi mudado.
extends "res://scripts/ai/hunt_director.gd"

const MineStage := preload("res://scripts/cases/mina/mine_stage.gd")
const MineBrain := preload("res://scripts/cases/mina/mine_brain.gd")
const MineActs := preload("res://scripts/cases/mina/mine_acts.gd")
const MineCaptivity := preload("res://scripts/cases/mina/mine_captivity.gd")
const WendigoProfile := preload("res://scripts/cases/mina/wendigo_profile.gd")
## Davi investe de tempos em tempos, nunca junto com Tomás.
const DAVI_GAP := Vector2(45, 80)

var seated: Dictionary = {}
## Davi mudado (creature_brain.gd), só na terceira noite.
var davi: Brain
var _davi_wait := 60.0
var _tall_used := false


func _init() -> void:
	brain = MineBrain.new()
	captivity = MineCaptivity.new()
	acts = MineActs.new()
	brain.ending = [[&"hands", 5.0], [&"banish_dissolve", 6.0]]
	steps = {&"mine_entered": 2, &"dynamite": 2, &"charge": 3, &"nora_out": 3}


func begin(which: int, conclusions: Dictionary = {}, evidence: Array = []) -> void:
	var here := stage as MineStage
	super(which, conclusions, evidence.map(func(proof: Dictionary) -> Dictionary:
		return proof.merged({"place": here.to_stage(proof.place)}, true) if proof.get("place") is Vector3 else proof))
	davi = null
	_tall_used = false


## Davi terminou de mudar: menor, mais lento, sem copas.
func join_davi(at: Vector3) -> void:
	var small := WendigoProfile.new()
	small.hunt_speed = 3.3
	small.hit_damage = 30
	davi = join(small, at)
	_davi_wait = rng.randf_range(DAVI_GAP.x, DAVI_GAP.y)


func _free() -> Array[Dictionary]:
	return super().filter(func(prey: Dictionary) -> bool: return not seated.has(prey.id))


func lured() -> bool:
	return not (brain as MineBrain).lure.is_empty()


## A armadilha está pronta e há isca: ele vem.
func may_lure() -> bool:
	return act == 3 and not (over or truce or lured() or brain.busy() or brain.hunting() or captivity.someone_inside() or brain.mood() == Profile.Mood.AFRAID and brain.fear > 0.6)


func tick(delta: float) -> void:
	if not over and lured():
		clock += delta
		stage.tick(delta)
		captivity.tick(delta, hunters)
		brain.tick(delta, hunters)
		return
	super(delta)
	if over:
		return
	_carry_off()
	if davi != null:
		_davi_wait -= delta
		if _davi_wait <= 0.0:
			_davi_wait = rng.randf_range(DAVI_GAP.x, DAVI_GAP.y)
			var prey := _closest(davi.at)
			if may_join() and not prey.is_empty():
				davi.hunt(prey.id)


## Quem é arrastado vai atrás dele, preso pelo tornozelo.
func _carry_off() -> void:
	for prey in hunters:
		if captivity.phase_of(prey.id) != Captivity.Phase.GRAB:
			continue
		var by := davi if davi != null and davi.state == Brain.State.GRAB else brain
		if by == brain and not (brain as MineBrain).dragging():
			continue
		var gap: Vector3 = prey.at - by.at
		if gap.length() > 4.0:
			prey.at = by.at + Vector3(sin(by.yaw), 0, cos(by.yaw)) * 1.5
		elif gap.length() > 1.5:
			prey.at = by.at + gap.normalized() * 1.5


## Fogo ou sal nele. No meio do arrasto, ele larga quem levava.
func ward(item: StringName, from: Vector3, reach: float) -> bool:
	var had: Array[Dictionary] = hunters.filter(func(prey: Dictionary) -> bool: return captivity.phase_of(prey.id) == Captivity.Phase.GRAB)
	var spot := brain.at
	if not super(item, from, reach):
		return false
	for prey in had:
		(captivity as MineCaptivity).drop(prey, spot)
	return true


## De pé por inteiro, só uma vez por noite, e nunca antes do segundo ato.
func _try_scare() -> void:
	super()
	if not _pending.is_empty() and _pending.scare.id == &"stands_tall":
		if _tall_used:
			_pending = {}
			brain.vanish()
			scares.gap_left = 5.0
		_tall_used = true
