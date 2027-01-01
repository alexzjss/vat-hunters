## Os sustos do Cabeça-Crua, um método por nome do perfil. Tudo sai de um ralo, de um cano ou de
## um ponto escuro onde ele de fato está.
extends "res://scripts/ai/scare_acts.gd"

const WardStage := preload("res://scripts/cases/hospital/ward_stage.gd")


func _here() -> WardStage:
	return stage as WardStage


## Ponto da malha que serve, ou INF.
func _point(test: Callable) -> Vector3:
	var fits: Array[Vector3] = []
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		if not _here().lit_at(spot) and test.call(spot):
			fits.append(spot)
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


func _drain(prey: Dictionary, least: float, most: float, test := Callable()) -> Vector3:
	var fits := _here().drains.filter(func(spot: Vector3) -> bool:
		var gap := spot.distance_to(prey.at)
		return gap > least and gap < most and not _here().lit_at(spot) and (not test.is_valid() or test.call(spot)))
	return Vector3.INF if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


func _sound(at_spot: Vector3, kind: StringName) -> Dictionary:
	return {} if not at_spot.is_finite() else {"go": at_spot, "sound": {"kind": kind, "at": at_spot}}


# --- só se ouve ---

func drain_laugh(prey: Dictionary) -> Dictionary:
	return _sound(_drain(prey, 3.0, 18.0), &"laugh")


func drain_breath(prey: Dictionary) -> Dictionary:
	return _sound(_drain(prey, 0.5, 7.0), &"breath")


func pipe_tap(prey: Dictionary) -> Dictionary:
	return _sound(_point(func(spot: Vector3) -> bool: return spot.distance_to(prey.at) > 5.0 and spot.distance_to(prey.at) < 16.0 and not stage.clear(prey.at, spot)), &"tap")


func three_beats(prey: Dictionary) -> Dictionary:
	return _sound(_point(func(spot: Vector3) -> bool: return spot.distance_to(prey.at) > 9.0 and spot.distance_to(prey.at) < 26.0 and not stage.clear(prey.at, spot)), &"three")


func ripple(prey: Dictionary) -> Dictionary:
	if _here().depth(prey.at) < 0.08:
		return {}
	var behind: Vector3 = prey.at - prey.ahead * rng.randf_range(4.0, 7.0)
	return _sound(behind if stage.clear(prey.at, behind) and not _here().lit_at(behind) else Vector3.INF, &"splash")


func barefoot(prey: Dictionary) -> Dictionary:
	return _sound(_point(func(spot: Vector3) -> bool: return spot.distance_to(prey.at) > 5.0 and spot.distance_to(prey.at) < 13.0 and _ahead(prey, spot) < 0.0), &"steps")


# --- se vê ---

## Quatro dedos seguram a grade do ralo, por dentro, e escorregam.
func drain_fingers(prey: Dictionary) -> Dictionary:
	var hole := _drain(prey, 2.0, 7.0, func(spot: Vector3) -> bool: return _ahead(prey, spot) > 0.6 and stage.clear(prey.at, spot) and _here().depth(spot) < 0.2)
	if not hole.is_finite():
		return {}
	return {"go": hole, "show": {"clip": &"fingers", "seconds": 4.0, "hold": 3.0, "face": _look(hole, prey.at)}}


func _ahead_of(prey: Dictionary, least: float, most: float) -> Vector3:
	return _point(func(spot: Vector3) -> bool:
		var gap := spot.distance_to(prey.at)
		return gap > least and gap < most and _ahead(prey, spot) > 0.7 and stage.clear(prey.at, spot))


func peeks(prey: Dictionary) -> Dictionary:
	var spot := _ahead_of(prey, 7.0, 16.0)
	return {} if not spot.is_finite() else {"go": spot, "show": {"clip": &"peek", "seconds": 3.5, "hold": 1.0, "face": _look(spot, prey.at)}}


func stands_there(prey: Dictionary) -> Dictionary:
	var spot := _ahead_of(prey, 9.0, 22.0)
	return {} if not spot.is_finite() else {"go": spot, "show": {"clip": &"stare", "seconds": 6.0, "hold": 3.0, "face": _look(spot, prey.at)}}


## De costas, contando baixinho para ninguém.
func back_turned(prey: Dictionary) -> Dictionary:
	var spot := _ahead_of(prey, 6.0, 14.0)
	return {} if not spot.is_finite() else {"go": spot, "show": {"clip": &"count", "seconds": 6.0, "hold": 3.0, "face": -_look(spot, prey.at)}}


func crosses(prey: Dictionary) -> Dictionary:
	var from := _ahead_of(prey, 6.0, 16.0)
	if not from.is_finite():
		return {}
	var side: Vector3 = (prey.ahead as Vector3).cross(Vector3.UP)
	var to := _point(func(spot: Vector3) -> bool:
		var way := spot - from
		return way.length() > 2.5 and way.length() < 9.0 and absf(way.normalized().dot(side)) > 0.6 and stage.clear(from, spot) and spot.distance_to(prey.at) > 4.5)
	if not to.is_finite():
		return {}
	return {"go": from, "place": from, "show": {"clip": &"run", "seconds": 3.0, "sure": true, "face": _look(from, to), "to": to, "speed": 5.2}}
