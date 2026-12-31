## Ernesto: o fantasma da B4 com o que é desta casa. Usa a escada, fica preso no covil
## enquanto o sal segura, e para diante da lareira acesa.
extends "res://scripts/ai/creature_brain.gd"

const FarmStage := preload("res://scripts/cases/fazenda/farm_stage.gd")
## Mais longe que isto de todos, ele simplesmente já está mais perto.
const LEASH := 34.0
const GAZE_SECONDS := 3.2

## Parou diante do fogo.
signal stopped_by_fire()

var _gaze := 0.0


## A passagem entre os andares: quem chega a uma ponta da escada sai na outra.
func _move(to: Vector3, step: float) -> void:
	var up := FarmStage.upstairs(at)
	if FarmStage.upstairs(to) != up:
		var here := FarmStage.LANDING if up else FarmStage.STAIR_TOP
		if at.distance_to(here) < 0.35:
			at = FarmStage.STAIR_TOP if up else FarmStage.LANDING
			return
		to = here
	super(to, step)


func sees(prey: Dictionary) -> bool:
	if FarmStage.upstairs(at) != FarmStage.upstairs(prey.at):
		# Vê quem foge pela escada.
		var up := FarmStage.upstairs(prey.at)
		return prey.hidden < 0 and (prey.at as Vector3).distance_to(FarmStage.LANDING if up else FarmStage.STAIR_TOP) < 3.0 \
			and at.distance_to(FarmStage.STAIR_TOP if up else FarmStage.LANDING) < 6.0
	return super(prey)


func _lurk(delta: float, preys: Array[Dictionary]) -> void:
	var free := preys.filter(func(prey: Dictionary) -> bool: return prey.free)
	if not free.is_empty() and mood() != Profile.Mood.AFRAID and free.all(func(prey: Dictionary) -> bool: return at.distance_to(prey.at) > LEASH):
		at = _shadow(free[rng.randi_range(0, free.size() - 1)])
		_path.clear()
		_wander = 0.0
	super(delta, preys)


func _chase(delta: float, preys: Array[Dictionary]) -> void:
	var here := stage as FarmStage
	if here.fire and act < 3 and at.distance_to(FarmStage.HEARTH) < FarmStage.FIRE_REACH and stage.clear(at, FarmStage.HEARTH):
		if _gaze <= 0.0:
			_gaze = GAZE_SECONDS
			stopped_by_fire.emit()
		_gaze -= delta
		clip = &"still"
		_face(FarmStage.HEARTH - at)
		if _gaze <= 0.0:
			_give_up()
		return
	_gaze = 0.0
	super(delta, preys)
