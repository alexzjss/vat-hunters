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

var state := State.LURK
var cue := Cue.NONE
var focus := Vector3.ZERO
var focus_strength := 0.0
var focus_left := 0.0
var wander_at := Vector3.ZERO
var wander_pause := 0.0
var has_wander := false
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
				cue = Cue.GROWL
				return at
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
		State.INVESTIGATE:
			if focus_left <= 0.0:
				state = State.LURK
				has_wander = false
				cue = Cue.LOST
				return at
			# Caçador próximo ainda barulhento vira alvo de investida.
			if hunter_close < 4.6 and focus_strength >= LOCK_STRENGTH:
				state = State.CHARGE
				cue = Cue.ROAR
				return at
			var goal := Vector3(focus.x, at.y, focus.z)
			if flat.distance_to(Vector3(goal.x, 0, goal.z)) <= ARRIVE and focus_left < MEMORY_SECONDS * 0.55:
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


var windup := 0.0
var lunging := false
var hidden := false


func shown() -> bool:
	return not hidden


func vanish(rest := 0.0) -> void:
	scatter(rest)


func strike() -> void:
	scatter()


func charge() -> void:
	state = State.CHARGE
	cue = Cue.ROAR
	if focus_left <= 0.0:
		focus_left = MEMORY_SECONDS
		focus_strength = LOCK_STRENGTH


func scatter(rest := 3.0) -> void:
	# Disperso por sal: recua para longe e esquece o foco por um instante.
	hidden = true
	state = State.LURK
	focus_left = 0.0
	focus_strength = 0.0
	has_wander = false
	wander_pause = rest
