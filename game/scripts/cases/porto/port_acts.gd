## Os sustos do Metamorfo, um método por nome do perfil. `form` no plano diz com que corpo ele se
## mostra: "self", o nome de um morador ou "hunter", que repete um caçador (port_echo.gd).
extends "res://scripts/ai/scare_acts.gd"

const PortStage := preload("res://scripts/cases/porto/port_stage.gd")

## O rosto do dia, e os que ele já pode usar.
var face := "lurdes"
var faces: Array = []
## Há o que repetir perto daqui? Preenchido pelo diretor: func(prey) -> Dictionary.
var echo := Callable()


func _here() -> PortStage:
	return stage as PortStage


func _any_face() -> String:
	return face if faces.is_empty() else String(faces[rng.randi_range(0, faces.size() - 1)])


## Ponto à vista, à frente, entre `least` e `most` metros, na mesma margem.
func _in_view(prey: Dictionary, least: float, most: float, front := 0.6) -> Vector3:
	return _here().spot_where(rng, func(spot: Vector3) -> bool:
		var gap := spot.distance_to(prey.at)
		return gap > least and gap < most and _here().bank(spot) == _here().bank(prey.at) and _ahead(prey, spot) > front and stage.clear(prey.at, spot))


func _out_of_view(prey: Dictionary, least: float, most: float) -> Vector3:
	return _here().spot_where(rng, func(spot: Vector3) -> bool:
		var gap := spot.distance_to(prey.at)
		return gap > least and gap < most and _here().bank(spot) == _here().bank(prey.at) and not stage.clear(prey.at, spot))


func _sound(prey: Dictionary, kind: StringName, least: float, most: float) -> Dictionary:
	var spot := _out_of_view(prey, least, most)
	return {} if not spot.is_finite() else {"go": spot, "sound": {"kind": kind, "at": spot}}


# --- só se ouve ---

func greets(prey: Dictionary) -> Dictionary:
	return _sound(prey, &"voice_copy", 6.0, 18.0)


## Ele treina no covil: só quem está perto dali ouve.
func rehearses(prey: Dictionary) -> Dictionary:
	if (prey.at as Vector3).distance_to(stage.lair) > 34.0 or _here().in_lair(prey.at):
		return {}
	return {"go": stage.lair, "sound": {"kind": &"voice_rehearse", "at": stage.lair}}


func glass_breaks(prey: Dictionary) -> Dictionary:
	var plan_now := _sound(prey, &"glass", 10.0, 30.0)
	if not plan_now.is_empty():
		plan_now["crime"] = true
	return plan_now


func same_steps(prey: Dictionary) -> Dictionary:
	return echo_steps(prey)


func chair_drags(prey: Dictionary) -> Dictionary:
	return _sound(prey, &"chair", 5.0, 16.0)


func shutter_light(prey: Dictionary) -> Dictionary:
	return _sound(prey, &"shutter", 5.0, 15.0)


# --- se vê ---

## Alguém da cidade parado atrás de uma vidraça, entre as cortinas, olhando.
func at_the_window(prey: Dictionary) -> Dictionary:
	for window in stage.windows:
		var gap: float = (window.outside as Vector3).distance_to(prey.at)
		if gap > 5.0 and gap < 22.0 and stage.room_of(prey.at) < 0 and _ahead(prey, window.outside) > 0.3 and stage.clear(prey.at, window.outside):
			return {"go": window.inside, "form": _any_face(), "show": {"clip": &"idle", "seconds": 6.5, "hold": 2.0, "face": _look(window.inside, window.outside), "glass": true}}
	return {}


## No fim da rua, de costas. Depois se vira.
func end_of_street(prey: Dictionary) -> Dictionary:
	var spot := _in_view(prey, 14.0, 26.0, 0.75)
	if stage.room_of(prey.at) >= 0 or not spot.is_finite():
		return {}
	return {"go": spot, "form": _any_face(), "show": {"clip": &"back_turned", "seconds": 7.5, "hold": 4.0, "face": _look(prey.at, spot)}}


## A mesma pessoa que a dupla viu de dia, atravessando onde não podia estar.
func two_places(prey: Dictionary) -> Dictionary:
	var plan_now := beam_cross(prey)
	if not plan_now.is_empty():
		plan_now["form"] = face
	return plan_now


func double(prey: Dictionary) -> Dictionary:
	return echo.call(prey) if echo.is_valid() else {}


func double_again(prey: Dictionary) -> Dictionary:
	return double(prey)


# Os mesmos gestos numa segunda vez da noite, em outro lugar e com outro rosto.

func greets_again(prey: Dictionary) -> Dictionary:
	return greets(prey)


func glass_again(prey: Dictionary) -> Dictionary:
	return glass_breaks(prey)


func chair_again(prey: Dictionary) -> Dictionary:
	return chair_drags(prey)


func shutter_again(prey: Dictionary) -> Dictionary:
	return shutter_light(prey)


func window_again(prey: Dictionary) -> Dictionary:
	return at_the_window(prey)


func street_again(prey: Dictionary) -> Dictionary:
	return end_of_street(prey)


func faceless(prey: Dictionary) -> Dictionary:
	var spot := _in_view(prey, 7.0, 16.0)
	if not spot.is_finite():
		return {}
	return {"go": spot, "form": "self", "show": {"clip": &"watch", "seconds": 5.5, "hold": 2.5, "face": _look(spot, prey.at)}}


func turns_away(prey: Dictionary) -> Dictionary:
	var spot := _in_view(prey, 8.0, 18.0)
	if not spot.is_finite():
		return {}
	return {"go": spot, "form": _any_face(), "show": {"clip": &"hides_face", "seconds": 5.0, "hold": 2.0, "face": _look(prey.at, spot)}}
