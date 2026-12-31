## A captura desta casa: quem é pego acorda do lado de fora, na noite da geada, e dali
## não entra. A forma dele ronda só o terreiro.
extends "res://scripts/ai/captivity.gd"


func _pick(score: Callable) -> Vector3:
	var best := stage.memory_start
	var most := -INF
	for spot: Vector3 in stage.get(&"yard"):
		var value: float = score.call(spot)
		if value > most:
			most = value
			best = spot
	return best


func _far_from(at: Vector3) -> Vector3:
	return _pick(func(spot: Vector3) -> float: return minf(spot.distance_to(at), 14.0) + rng.randf() * 3.0)


func _near(at: Vector3) -> Vector3:
	return _pick(func(spot: Vector3) -> float: return -spot.distance_to(at))


func _any() -> Vector3:
	return _pick(func(_spot: Vector3) -> float: return rng.randf())


# --- a captura que perde a noite também se vê: o fim só vem depois do agarrão ---

var _doomed := 0.0


func begin(alone: bool) -> void:
	super(alone)
	_doomed = 0.0


func take(prey: Dictionary, hunters: Array[Dictionary]) -> void:
	var real := [solo, limit]
	solo = true
	limit = 1000
	super(prey, hunters)
	solo = real[0]
	limit = real[1]
	if count >= limit or not solo and hunters.all(func(other: Dictionary) -> bool: return not other.free):
		_doomed = GRAB_SECONDS


func tick(delta: float, hunters: Array[Dictionary]) -> void:
	if _doomed <= 0.0:
		super(delta, hunters)
		return
	_doomed -= delta
	for one: Dictionary in held.values():
		one.left = maxf(0.05, one.left - delta)
	if _doomed <= 0.0:
		lost.emit()
