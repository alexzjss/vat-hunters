## Cérebro da Sombra do Silêncio (Caso 3). A criatura é cega: caça só pelo som.
## O anfitrião alimenta eventos de ruído (passos, tiros, isca sonora) e conduz
## a posição; os clientes recebem pose e visibilidade por RPC.
extends RefCounted

enum State { LURK, INVESTIGATE, CHARGE }
enum Cue { NONE, GROWL, ROAR, LOST }

## Limiar de audição: intensidade mínima (já com distância aplicada) para investigar.
const HEARING_FLOOR := 0.055
const LOCK_STRENGTH := 0.30
const LURK_SPEED := 1.7
const INVESTIGATE_SPEED := 3.35
const CHARGE_SPEED := 4.6
const MEMORY_SECONDS := 5.5
const ARRIVE := 1.15
const WANDER_PAUSE := Vector2(2.5, 7.0)
const EARLY_DISTANCE := 8.0
const MID_DISTANCE := 3.8
const STALKING_COVER: Array[Vector3] = [
	Vector3(-31, 0, 9), Vector3(-21, 0, 9), Vector3(-31, 0, 19), Vector3(-21, 0, 19),
	Vector3(20, 0, -5), Vector3(30, 0, -5), Vector3(20, 0, 3), Vector3(30, 0, 3),
	Vector3(18, 0, -39), Vector3(30, 0, -39), Vector3(-8, 0, -39), Vector3(8, 0, -39),
	Vector3(-32, 0, 36), Vector3(32, 0, 36), Vector3(-34, 0, -18), Vector3(34, 0, -18),
]

var state := State.LURK
var cue := Cue.NONE
var focus := Vector3.ZERO
var focus_strength := 0.0
var focus_left := 0.0
var wander_at := Vector3.ZERO
var wander_pause := 1.0
var has_wander := false
var threat_level := 0
var hidden := true
var attack_enabled := false
var stalk_clock := 0.8
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 9773


## Registra um ruído neste instante. `strength` já deve vir atenuada pela
## distância até a criatura. Ruídos contínuos (isca, corrida) chegam todo tick.
func hear(at: Vector3, strength: float) -> void:
	if strength < HEARING_FLOOR:
		return
	hidden = false
	if strength >= focus_strength or focus_left <= 0.0:
		focus = at
		focus_strength = strength
		focus_left = MEMORY_SECONDS


## Avança a criatura. `hunter_close` é a distância do caçador mais próximo que
## ainda emite ruído suficiente para ser percebido (INF quando nenhum).
## Devolve a nova posição em XZ; o caso ajusta a altura ao relevo.
func advance(delta: float, at: Vector3, hunter_close: float, hunter_at: Vector3) -> Vector3:
	cue = Cue.NONE
	focus_left = maxf(0.0, focus_left - delta)
	if focus_left <= 0.0:
		focus_strength = 0.0
	var flat := Vector3(at.x, 0, at.z)
	match state:
		State.LURK:
			if focus_left > 0.0:
				state = State.INVESTIGATE
				hidden = false
				cue = Cue.GROWL
				return at
			if threat_level >= 2:
				hidden = false
				return _wander(delta, at, flat)
			stalk_clock -= delta
			var at_cover := has_wander and flat.distance_to(Vector3(wander_at.x, 0, wander_at.z)) < 1.2
			if hidden and stalk_clock <= 0.0 and at_cover:
				hidden = false
				stalk_clock = rng.randf_range(2.2, 4.0)
				cue = Cue.GROWL
			elif not hidden and stalk_clock <= 0.0:
				hidden = true
				stalk_clock = rng.randf_range(5.0, 9.0)
				has_wander = false
			if not has_wander:
				wander_at = _cover_spot(at, hunter_at)
				has_wander = true
			return at.move_toward(Vector3(wander_at.x, at.y, wander_at.z), LURK_SPEED * delta)
		State.INVESTIGATE:
			if focus_left <= 0.0:
				state = State.LURK
				has_wander = false
				cue = Cue.LOST
				return at
			# Caçador próximo ainda barulhento vira alvo de investida somente depois
			# de a investigação revelar o corpo e abrir a etapa agressiva do caso.
			if threat_level >= 2 and hunter_close < 4.6 and focus_strength >= LOCK_STRENGTH:
				charge()
				return at
			var goal := Vector3(focus.x, at.y, focus.z)
			var gap := flat.distance_to(Vector3(goal.x, 0, goal.z))
			if threat_level == 0 and gap < EARLY_DISTANCE:
				var away := (flat - Vector3(goal.x, 0, goal.z)).normalized()
				if away.is_zero_approx():
					away = Vector3.RIGHT
				return at.move_toward(at + away * (EARLY_DISTANCE - gap), INVESTIGATE_SPEED * delta)
			if threat_level == 1 and gap < MID_DISTANCE:
				return at
			if gap <= ARRIVE and focus_left < MEMORY_SECONDS * 0.55:
				# Chegou à fonte e ela parou: perde o rastro.
				focus_left = minf(focus_left, 0.9)
				return at
			return at.move_toward(goal, INVESTIGATE_SPEED * delta)
		State.CHARGE:
			if focus_left <= 0.0 or focus_strength < HEARING_FLOOR:
				state = State.INVESTIGATE
				return at
			var prey := Vector3(hunter_at.x, at.y, hunter_at.z)
			if not is_zero_approx(hunter_close) and hunter_close < 14.0 and focus_strength >= LOCK_STRENGTH * 0.4:
				return at.move_toward(prey, CHARGE_SPEED * delta)
			state = State.INVESTIGATE
			return at
	return at


func _wander(delta: float, at: Vector3, flat: Vector3) -> Vector3:
	if not has_wander or flat.distance_to(Vector3(wander_at.x, 0, wander_at.z)) < 1.4:
		wander_pause -= delta
		if wander_pause <= 0.0:
			wander_pause = rng.randf_range(WANDER_PAUSE.x, WANDER_PAUSE.y)
			wander_at = at + Vector3(rng.randf_range(-26, 26), 0, rng.randf_range(-26, 26))
			wander_at.x = clampf(wander_at.x, -34.0, 34.0)
			wander_at.z = clampf(wander_at.z, -52.0, 42.0)
			has_wander = true
		return at
	return at.move_toward(Vector3(wander_at.x, at.y, wander_at.z), LURK_SPEED * delta)


func _cover_spot(at: Vector3, hunter_at: Vector3) -> Vector3:
	var choices: Array[Vector3] = []
	for spot: Vector3 in STALKING_COVER:
		var gap := Vector2(spot.x - hunter_at.x, spot.z - hunter_at.z).length()
		if gap >= EARLY_DISTANCE * 0.8 and gap <= 22.0:
			choices.append(spot)
	if choices.is_empty():
		choices = STALKING_COVER.duplicate()
	return choices[rng.randi_range(0, choices.size() - 1)]


var windup := 0.0
var lunging := false


func shown() -> bool:
	return not hidden


func vanish(rest := 0.0) -> void:
	scatter(rest)


func strike() -> void:
	scatter()


func charge() -> void:
	attack_enabled = true
	state = State.CHARGE
	hidden = false
	cue = Cue.ROAR
	if focus_left <= 0.0:
		focus_left = MEMORY_SECONDS
		focus_strength = LOCK_STRENGTH


func scatter(rest := 3.0) -> void:
	# Disperso por sal: recua para longe e esquece o foco por um instante.
	hidden = true
	attack_enabled = false
	state = State.LURK
	focus_left = 0.0
	focus_strength = 0.0
	has_wander = false
	wander_pause = rest
	stalk_clock = maxf(rest, 2.0)
