## Tomás: o cérebro da B4 com o que é dele. Ronda pelas copas, passa pelas bocas da mina, sente
## corpo quente, para na borda do fogo, arrasta quem pega e, na armadilha, hesita.
extends "res://scripts/ai/creature_brain.gd"

const MineStage := preload("res://scripts/cases/mina/mine_stage.gd")
const Captivity := preload("res://scripts/cases/mina/mine_captivity.gd")

## Clipes que se desenham no alto do pinheiro.
const ALOFT: Array[StringName] = [&"perch", &"leap", &"call"]
const LEASH := 46.0
const HEAT := 15.0
const DRAG_SPEED := 3.1
const RUSTLE := Vector2(14, 26)
const CROUCH := 2.4
const CREEP_IN := 1.25
const RUN_IN := 3.6
## Escoramentos da galeria, do fundo para a boca: cada um range quando ele passa.
const BEAMS := [49.0, 40.0, 31.0, 22.0]

## Chegou à isca sem ninguém disparar.
signal took_bait(kind: StringName, peer: int)
signal lure_over()

var tall_done := false
## Isca em curso: {phase, kind, at, peer, wait, beams, missing, sniffed}.
var lure: Dictionary = {}
var _rustle := 10.0
var _cower := 0.0
var _haul := false


func _here() -> MineStage:
	return stage as MineStage


# --- andar ---

func _move(to: Vector3, step: float) -> void:
	if MineStage.below(at) == MineStage.below(to):
		super(to, step)
		return
	var before := at
	at = _here().step(at, to, step)
	speed_now = maxf(speed_now, step)
	_face(at - before)


func _lurk(delta: float, preys: Array[Dictionary]) -> void:
	var free := preys.filter(func(prey: Dictionary) -> bool: return prey.free)
	if not free.is_empty() and mood() != Profile.Mood.AFRAID and free.all(func(prey: Dictionary) -> bool:
			return MineStage.below(at) != MineStage.below(prey.at) or at.distance_to(prey.at) > LEASH):
		# Longe de todos, ele simplesmente já está mais perto.
		at = _shadow(free[rng.randi_range(0, free.size() - 1)])
		_path.clear()
		_wander = 0.0
	super(delta, preys)
	# Passa por cima de alguém: a neve que cai tem dono.
	_rustle -= delta
	if _rustle <= 0.0:
		_rustle = rng.randf_range(RUSTLE.x, RUSTLE.y)
		if not MineStage.below(at) and free.any(func(prey: Dictionary) -> bool: return at.distance_to(prey.at) < 16.0):
			sounded.emit(&"snow", at)


## Fora da mina ele espera sobre um pinheiro, não no chão.
func _shadow(prey: Dictionary) -> Vector3:
	if not MineStage.below(prey.at):
		var tree := _here().tree_where(rng, func(spot: Vector3) -> bool:
			var gap := spot.distance_to(prey.at)
			return gap > 9.0 and gap < 20.0)
		if tree.is_finite():
			return tree
	return super(prey)


# --- sentidos ---

func sees(prey: Dictionary) -> bool:
	if super(prey):
		return true
	# Corpo quente e parado se sente no escuro.
	return prey.hidden < 0 and not prey.moving and at.distance_to(prey.at) < HEAT and stage.clear(at, prey.at)


func _chase(delta: float, preys: Array[Dictionary]) -> void:
	var prey := _prey(preys)
	var flame := {} if prey.is_empty() else _here().flame_at(prey.at)
	if flame.is_empty():
		_cower = 0.0
		super(delta, preys)
		return
	# Chama aberta: encolhe, depois espera no limite da luz.
	var edge: float = float(flame.reach) + 1.6
	if at.distance_to(flame.at) > edge + 0.4:
		clip = chase_clip()
		_walk(flame.at, profile.hunt_speed * delta)
		_hunt_left -= delta
		return
	if _cower <= 0.0:
		_cower = CROUCH + 0.01
		clip = &"fire"
		sounded.emit(&"afraid", at)
	elif _cower > 0.02:
		_cower = maxf(0.02, _cower - delta)
		if _cower <= 0.02:
			clip = &"stare"
	_face(flame.at - at)
	_hunt_left -= delta * 0.6
	if _hunt_left <= 0.0:
		_give_up()


func chase_clip() -> StringName:
	return &"run"


# --- arrasto ---

func grab(face: Vector3) -> void:
	super(face)
	timer = Captivity.DRAG_SECONDS
	_haul = true
	_path.clear()


func dragging() -> bool:
	return state == State.GRAB and timer < Captivity.DRAG_SECONDS - 1.1


func tick(delta: float, preys: Array[Dictionary]) -> void:
	if not lure.is_empty():
		_tick_lure(delta, preys)
		return
	if state == State.GRAB:
		timer -= delta
		speed_now = 0.0
		if dragging():
			clip = &"drag"
			_walk(stage.lair, DRAG_SPEED * delta)
			clip = &"drag"
		if timer <= 0.0:
			at = stage.lair
			vanish(12.0)
		return
	super(delta, preys)


func _perform(delta: float, preys: Array[Dictionary]) -> void:
	super(delta, preys)
	if clip == &"tall":
		tall_done = true


## Lá no alto só o nota quem levanta a cabeça.
func seen_by(prey: Dictionary) -> bool:
	if state == State.SHOW and _show.get("clip", &"") in ALOFT and float(prey.get("tilt", 1.0)) < 0.22:
		return false
	return super(prey)


## Empoleirado enquanto ninguém o nota, quando o susto é na copa.
func rest_clip() -> StringName:
	return &"perch" if state == State.SHOW and _show.get("clip", &"") in ALOFT else super()


# --- a armadilha ---

func begin_lure(bait: Dictionary) -> void:
	vanish()
	at = _here().mine(0.0, 64.0)
	lure = {"phase": "come", "kind": bait.kind, "peer": bait.peer, "at": bait.at, "wait": rng.randf_range(3.0, 6.0), "beams": [], "missing": 0.0, "sniffed": false}
	sounded.emit(&"claws", at)


func end_lure() -> void:
	lure = {}
	vanish(10.0)
	lure_over.emit()


## Quantos escoramentos ele já passou.
func beams_passed() -> int:
	return 0 if lure.is_empty() else (lure.beams as Array).size()


func _tick_lure(delta: float, _preys: Array[Dictionary]) -> void:
	if frozen > 0.0:
		frozen -= delta
		return
	if not (_here().flame_at(at)).is_empty():
		# Fogo no caminho: ele não entra.
		sounded.emit(&"afraid", at)
		end_lure()
		return
	# Sem isca não há por que ficar.
	lure.missing = 0.0 if lure.get("present", true) else float(lure.missing) + delta
	if lure.missing > 2.5:
		end_lure()
		return
	lure.wait -= delta
	var eager: bool = lure.kind == &"davi"
	match String(lure.phase):
		"come":
			if lure.wait <= 0.0:
				lure.phase = "enter"
				shown = true
				clip = &"creep"
		"enter":
			clip = &"creep"
			_move(_here().mine(0.0, 53.5), CREEP_IN * 1.4 * delta)
			if MineStage.depth(at) < 53.8:
				lure.phase = "hesitate"
				lure.wait = {&"davi": 0.0, &"meat": 2.0, &"nora": 7.0}.get(lure.kind, 4.5)
				clip = &"hands"
				_face(Vector3(0, 0, 1))
				sounded.emit(&"hesitate", at)
		"hesitate":
			if lure.wait <= 0.0:
				lure.phase = "cross"
				sounded.emit(&"rage" if eager else &"breath", at)
		"sniff":
			clip = &"sniff"
			if lure.wait <= 0.0:
				lure.phase = "cross"
		"cross":
			clip = &"run" if eager else &"creep"
			_move(Vector3(lure.at.x, 0, lure.at.z), (RUN_IN if eager else CREEP_IN) * delta)
			for beam: float in BEAMS:
				if MineStage.depth(at) < beam and not beam in lure.beams:
					lure.beams.append(beam)
					sounded.emit(&"beam", _here().mine(0.0, beam))
			if not eager and not lure.sniffed and MineStage.depth(at) < 38.0:
				lure.sniffed = true
				lure.phase = "sniff"
				lure.wait = 3.0
				sounded.emit(&"nudge", at)
			if at.distance_to(Vector3(lure.at.x, at.y, lure.at.z)) < 1.5:
				var kind: StringName = lure.kind
				var peer: int = lure.peer
				lure = {}
				state = State.LURK
				took_bait.emit(kind, peer)
				if state == State.LURK:
					vanish(8.0)
					lure_over.emit()


## Queimado, mas vivo: foge por onde veio.
func scorch() -> void:
	lure = {}
	shown = true
	state = State.LURK
	repel(&"fire")
	lure_over.emit()
