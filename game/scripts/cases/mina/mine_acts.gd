## Os sustos do Wendigo, um método por nome do perfil. Como nos da B4, ele sempre vai até o lugar
## antes de agir. Clipes de copa (mine_brain.gd, ALOFT) são desenhados no alto do pinheiro.
extends "res://scripts/ai/scare_acts.gd"

const MineStage := preload("res://scripts/cases/mina/mine_stage.gd")


func _outside(prey: Dictionary) -> bool:
	return not MineStage.below(prey.at) and stage.room_of(prey.at) < 0


## Pinheiro entre `least` e `most` metros, à frente ou atrás da presa.
func _tree(prey: Dictionary, least: float, most: float, front: bool) -> Vector3:
	return (stage as MineStage).tree_where(rng, func(tree: Vector3) -> bool:
		var gap := tree.distance_to(prey.at)
		return gap > least and gap < most and (_ahead(prey, tree) > 0.72 if front else _ahead(prey, tree) < 0.2) and stage.clear(prey.at, tree))


func _sound_from_tree(prey: Dictionary, kind: StringName, least: float, most: float, front := false) -> Dictionary:
	if MineStage.below(prey.at):
		return {}
	var tree := _tree(prey, least, most, front)
	return {} if not tree.is_finite() else {"go": tree, "sound": {"kind": kind, "at": tree}}


# --- só se ouve ---

func snow_falls(prey: Dictionary) -> Dictionary:
	return _sound_from_tree(prey, &"snow", 5.0, 14.0, true)


func branch_cracks(prey: Dictionary) -> Dictionary:
	return _sound_from_tree(prey, &"branch", 6.0, 14.0)


func calls_dead(prey: Dictionary) -> Dictionary:
	return _sound_from_tree(prey, &"voice_anselmo", 14.0, 30.0)


func calls_pine(prey: Dictionary) -> Dictionary:
	return _sound_from_tree(prey, &"voice_pine", 14.0, 30.0)


func calls_partner(prey: Dictionary) -> Dictionary:
	return _sound_from_tree(prey, &"voice_partner", 12.0, 26.0)


func roof_steps(prey: Dictionary) -> Dictionary:
	if MineStage.below(prey.at) or stage.room_of(prey.at) < 0:
		return {}
	return {"go": prey.at + Vector3(0.1, 0, 0.1), "sound": {"kind": &"roof", "at": prey.at}, "quiet": true}


func tunnel_breath(prey: Dictionary) -> Dictionary:
	var behind: Vector3 = prey.at - prey.ahead * 6.0
	if not MineStage.below(prey.at) or not stage.clear(prey.at, behind):
		return {}
	return {"go": behind, "sound": {"kind": &"breath", "at": behind}}


func claws_on_rock(prey: Dictionary) -> Dictionary:
	if not MineStage.below(prey.at):
		return {}
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var gap := spot.distance_to(prey.at)
		if gap > 8.0 and gap < 18.0 and not stage.clear(prey.at, spot) and rng.randf() < 0.4:
			return {"go": spot, "sound": {"kind": &"claws", "at": spot}, "quiet": true}
	return {}


# --- se vê ---

func perched(prey: Dictionary) -> Dictionary:
	var tree := _tree(prey, 9.0, 17.0, true) if _outside(prey) else Vector3.INF
	if not tree.is_finite():
		return {}
	return {"go": tree, "show": {"clip": &"perch", "seconds": 6.0, "hold": 1.5, "face": _look(tree, prey.at)}}


func leaps_over(prey: Dictionary) -> Dictionary:
	if not _outside(prey):
		return {}
	var from := _tree(prey, 7.0, 15.0, true)
	if not from.is_finite():
		return {}
	var side: Vector3 = (prey.ahead as Vector3).cross(Vector3.UP)
	var to := (stage as MineStage).tree_where(rng, func(tree: Vector3) -> bool:
		var way := tree - from
		return way.length() > 5.0 and way.length() < 13.0 and absf(way.normalized().dot(side)) > 0.7 and tree.distance_to(prey.at) > 5.0)
	if not to.is_finite():
		return {}
	return {"go": from, "place": from, "show": {"clip": &"leap", "seconds": 1.5, "sure": true, "face": _look(from, to), "to": to, "speed": from.distance_to(to) / 1.15}}


func drops_ahead(prey: Dictionary) -> Dictionary:
	var tree := _tree(prey, 8.0, 13.0, true) if _outside(prey) else Vector3.INF
	if not tree.is_finite():
		return {}
	# Fora da saia de galhos, que chega a quatro metros do tronco.
	tree += _look(tree, prey.at) * 3.2
	return {"go": tree, "show": {"clip": &"drop", "seconds": 2.6, "sure": true, "face": _look(tree, prey.at)}}


## Uma vez por noite: longe, entre os troncos, ele se ergue por inteiro.
func stands_tall(prey: Dictionary) -> Dictionary:
	var tree := _tree(prey, 15.0, 22.0, true) if _outside(prey) else Vector3.INF
	if not tree.is_finite():
		return {}
	var spot := tree + _look(tree, prey.at).cross(Vector3.UP) * 4.4 + _look(tree, prey.at) * 1.2
	return {"go": spot, "show": {"clip": &"tall", "seconds": 7.5, "hold": 6.0, "face": _look(spot, prey.at)}}


func looks_at_hands(prey: Dictionary) -> Dictionary:
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		var gap := spot.distance_to(prey.at)
		if gap > 7.0 and gap < 18.0 and _ahead(prey, spot) > 0.7 and stage.clear(prey.at, spot):
			return {"go": spot, "show": {"clip": &"hands", "seconds": 6.0, "hold": 3.0, "face": _look(spot, prey.at)}}
	return {}


## Com fogo por perto, ele para no limite da luz e espera.
func edge_of_light(prey: Dictionary) -> Dictionary:
	var flame := (stage as MineStage).flame_at(prey.at)
	if flame.is_empty():
		return {}
	var spot: Vector3 = flame.at + prey.ahead * (float(flame.reach) + 2.2)
	if not stage.clear(prey.at, spot):
		return {}
	return {"go": spot, "show": {"clip": &"stare", "seconds": 7.0, "hold": 4.0, "face": _look(spot, prey.at)}}


func crosses_tunnel(prey: Dictionary) -> Dictionary:
	return beam_cross(prey) if MineStage.below(prey.at) else {}
