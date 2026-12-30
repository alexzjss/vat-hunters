## Os sustos do fantasma, um método por nome do perfil. Cada um olha a cena e
## devolve um plano, ou {} se não cabe agora. A criatura sempre vai até o lugar
## antes de agir: todo sinal tem causa real.
##
## Plano: {go, place?, act?, sound?, show?}. "go" é onde ela precisa estar; "act"
## mexe no cenário; "sound" é {kind, at}; "show" é {clip, seconds, face, to?, speed?,
## hold?}. "hold" é o quanto a mais ele aguenta ser encarado, para o gesto terminar.
extends RefCounted

const Stage := preload("res://scripts/ai/stage_props.gd")
const BEHIND := 0.35

var stage: Stage
var rng: RandomNumberGenerator
var preys: Array[Dictionary] = []
## Lugar da criatura agora.
var at := Vector3.ZERO
## Cômodo -> vezes que a dupla passou; de habits.gd.
var habit_door := -1


func plan(id: StringName, prey: Dictionary) -> Dictionary:
	return call(id, prey) if has_method(id) else {}


# --- consultas ---

func _ahead(prey: Dictionary, spot: Vector3) -> float:
	var offset := spot - (prey.at as Vector3)
	offset.y = 0.0
	return (prey.ahead as Vector3).dot(offset.normalized())


func _hidden_from_all(spot: Vector3) -> bool:
	return preys.all(func(prey: Dictionary) -> bool:
		return _ahead(prey, spot) < BEHIND or not stage.clear(prey.at, spot))


func _near(list: Array[Dictionary], from: Vector3, reach: float, test: Callable) -> int:
	var fits: Array[int] = []
	for i in range(list.size()):
		if (list[i].at as Vector3).distance_to(from) <= reach and test.call(i):
			fits.append(i)
	return -1 if fits.is_empty() else fits[rng.randi_range(0, fits.size() - 1)]


func _partner(prey: Dictionary) -> Dictionary:
	for other in preys:
		if other.id != prey.id:
			return other
	return {}


func _door_side(door: int, away_from: Vector3) -> Vector3:
	var along: Vector2 = stage.doors[door].along
	var side := Vector3(-along.y, 0, along.x) * 0.8
	var one: Vector3 = stage.doors[door].at + side
	var two: Vector3 = stage.doors[door].at - side
	return one if one.distance_to(away_from) > two.distance_to(away_from) else two


func _look(from: Vector3, to: Vector3) -> Vector3:
	return Vector3(to.x - from.x, 0, to.z - from.z).normalized()


# --- procurando num cômodo ---

func door_behind(prey: Dictionary) -> Dictionary:
	var door := _near(stage.doors, prey.at, 7.0, func(i: int) -> bool:
		return stage.doors[i].open and _hidden_from_all(stage.doors[i].at))
	if door < 0:
		return {}
	return {"go": _door_side(door, prey.at), "sound": {"kind": &"slam", "at": stage.doors[door].at},
		"act": func() -> void: stage.set_door(door, false)}


func window_figure(prey: Dictionary) -> Dictionary:
	for window in stage.windows:
		var gap: float = (window.inside as Vector3).distance_to(prey.at)
		if gap < 6.5 and stage.room_of(window.inside) == stage.room_of(prey.at) and _ahead(prey, window.inside) > -0.2:
			return {"go": window.outside, "show": {"clip": &"idle", "seconds": 5.0, "hold": 1.2, "face": _look(window.outside, window.inside), "glass": true}}
	return {}


func drawer_open(prey: Dictionary) -> Dictionary:
	return _shift(prey, 0.35, 9.0, &"wood")


func furniture_moved(prey: Dictionary) -> Dictionary:
	return _shift(prey, 1.3, 14.0, &"drag")


func _shift(prey: Dictionary, amount: float, reach: float, sound: StringName) -> Dictionary:
	var index := _near(stage.furniture, prey.at, reach, func(i: int) -> bool:
		var spot: Vector3 = stage.furniture[i].at
		return spot.distance_to(prey.at) > 2.5 and _hidden_from_all(spot) and spot.distance_to(stage.furniture[i].home) < 0.1)
	if index < 0:
		return {}
	var room: Rect2 = stage.rooms[stage.room_of(stage.furniture[index].at)].rect
	var middle := Vector3(room.get_center().x, 0, room.get_center().y)
	var spot: Vector3 = stage.furniture[index].at
	return {"go": spot, "sound": {"kind": sound, "at": spot}, "act": func() -> void:
		stage.furniture[index].at = spot.move_toward(middle, amount)
		stage.changed.emit(&"furniture", index)}


# --- andando no escuro ---

func echo_steps(prey: Dictionary) -> Dictionary:
	var behind: Vector3 = prey.at - prey.ahead * 5.0
	if not prey.moving or not stage.clear(prey.at, behind):
		return {}
	return {"go": behind, "sound": {"kind": &"steps", "at": behind}}


func beam_cross(prey: Dictionary) -> Dictionary:
	var ahead: Vector3 = prey.ahead
	var side := ahead.cross(Vector3.UP)
	for reach: float in [13.0, 10.0, 8.0, 6.5]:
		for turn: float in [1.0, -1.0]:
			var middle: Vector3 = prey.at + ahead * reach
			# Num corredor ou cômodo pequeno a travessia é mais curta.
			var half := 2.6 if reach > 7.0 else 1.7
			var from := middle + side * half * turn
			var to := middle - side * half * turn
			if stage.clear(prey.at, middle) and stage.clear(from, to):
				return {"go": from, "place": middle, "show": {"clip": &"walk", "seconds": 3.4, "hold": 1.5, "face": _look(from, to), "to": to, "speed": 1.7}}
	return {}


func light_out(prey: Dictionary) -> Dictionary:
	var index := _near(stage.lights, prey.at, 11.0, func(i: int) -> bool:
		return stage.lights[i].on and stage.clear(prey.at, stage.lights[i].at) and _ahead(prey, stage.lights[i].at) > 0.2)
	if index < 0:
		return {}
	var spot: Vector3 = stage.lights[index].at
	return {"go": Vector3(spot.x, 0, spot.z), "sound": {"kind": &"flame", "at": spot},
		"act": func() -> void: stage.set_light(index, false)}


# --- separados ---

func partner_voice(prey: Dictionary) -> Dictionary:
	var other := _partner(prey)
	if other.is_empty():
		return {}
	for i in range(stage.rooms.size()):
		var center: Vector2 = (stage.rooms[i].rect as Rect2).get_center()
		var spot := Vector3(center.x, 0, center.y)
		var gap := spot.distance_to(prey.at)
		if gap > 6.0 and gap < 16.0 and spot.distance_to(other.at) > 10.0 and not stage.clear(prey.at, spot):
			return {"go": spot, "sound": {"kind": &"voice", "at": spot}}
	return {}


func behind_partner(prey: Dictionary) -> Dictionary:
	var other := _partner(prey)
	if other.is_empty():
		return {}
	var spot: Vector3 = other.at - other.ahead * 2.4
	if spot.distance_to(prey.at) < 5.0 or not stage.clear(prey.at, spot) or _ahead(prey, spot) < 0.45 or not stage.clear(other.at, spot):
		return {}
	return {"go": spot, "show": {"clip": &"idle", "seconds": 5.0, "face": _look(spot, other.at)}}


func door_between(prey: Dictionary) -> Dictionary:
	var other := _partner(prey)
	if other.is_empty():
		return {}
	for i in range(stage.doors.size()):
		var door := stage.doors[i]
		if not door.open or not stage.may_hold(i, prey.at) or not stage.may_hold(i, other.at):
			continue
		var gap: float = (door.at as Vector3).distance_to(prey.at)
		if gap > 1.4 and gap < 6.0 and stage.room_of(prey.at) != stage.room_of(other.at) \
				and stage.clear(prey.at, door.at) and (other.at as Vector3).distance_to(door.at) > 1.4:
			var seconds := rng.randf_range(15.0, 30.0)
			return {"go": _door_side(i, prey.at), "sound": {"kind": &"slam", "at": door.at},
				"act": func() -> void: stage.set_door(i, false, seconds)}
	return {}


# --- escondidos ---

func pass_by_gap(prey: Dictionary) -> Dictionary:
	if prey.hidden < 0:
		return {}
	var front: Vector3 = stage.hides[prey.hidden].front
	var side: Vector3 = _look(stage.hides[prey.hidden].at, front).cross(Vector3.UP)
	for turn: float in [1.0, -1.0]:
		var from := front + side * 1.8 * turn
		var to := front - side * 1.8 * turn
		if stage.clear(from, to):
			return {"go": from, "place": front, "show": {"clip": &"walk", "seconds": 8.0, "face": _look(from, to), "to": to, "speed": 0.566, "pause": front}}
	return {}


func hand_on_door(prey: Dictionary) -> Dictionary:
	if prey.hidden < 0:
		return {}
	var front: Vector3 = stage.hides[prey.hidden].front
	return {"go": front, "sound": {"kind": &"hand", "at": stage.hides[prey.hidden].at}}


## Ele chega, espera e vai embora. O susto é o silêncio.
func nothing_happens(prey: Dictionary) -> Dictionary:
	return {"go": prey.at - prey.ahead * 3.0, "sound": {"kind": &"hush", "at": prey.at}, "quiet": true}


# --- parados ou relaxados ---

func seated_next_room(prey: Dictionary) -> Dictionary:
	for chair in stage.chairs:
		var spot: Vector3 = chair.at
		if stage.room_of(spot) != stage.room_of(prey.at) and spot.distance_to(prey.at) < 11.0 and not stage.clear(prey.at, spot):
			return {"go": spot, "show": {"clip": &"idle", "seconds": 12.0, "hold": 1.5, "face": chair.face, "seated": true}}
	return {}


func chair_taken(prey: Dictionary) -> Dictionary:
	for i in range(stage.chairs.size()):
		var spot: Vector3 = stage.chairs[i].at
		if spot.distance_to(prey.at) < 6.0 and stage.clear(prey.at, spot):
			return {"go": spot, "sound": {"kind": &"chair", "at": spot}, "act": func() -> void: stage.changed.emit(&"chair", i)}
	return {}


func breath_near(prey: Dictionary) -> Dictionary:
	var spot: Vector3 = prey.at - prey.ahead * 1.2
	return {"go": spot, "sound": {"kind": &"breath", "at": spot}} if stage.clear(prey.at, spot) else {}


# --- mexendo no que é dele ---

func corner_back_turned(prey: Dictionary) -> Dictionary:
	var room := stage.room_of(prey.at)
	if room < 0:
		return {}
	for corner: Vector3 in stage.rooms[room].corners:
		if corner.distance_to(prey.at) > 3.0 and stage.clear(prey.at, corner) and _ahead(prey, corner) < 0.5:
			var center: Vector2 = (stage.rooms[room].rect as Rect2).get_center()
			return {"go": corner, "show": {"clip": &"stare", "seconds": 6.4, "hold": 4.2, "face": -_look(corner, Vector3(center.x, 0, center.y))}}
	return {}


func object_returns(prey: Dictionary) -> Dictionary:
	for i in range(stage.own.size()):
		var thing := stage.own[i]
		if thing.holder == 0 and (thing.at as Vector3).distance_to(thing.home) > 1.0 and _hidden_from_all(thing.at) \
				and (thing.at as Vector3).distance_to(prey.at) < 14.0:
			return {"go": thing.at, "sound": {"kind": &"wood", "at": thing.home}, "act": func() -> void:
				stage.own[i].at = thing.home
				stage.changed.emit(&"own", i)}
	return {}


func shelf_shakes(prey: Dictionary) -> Dictionary:
	var index := _near(stage.furniture, prey.at, 5.0, func(i: int) -> bool: return stage.clear(prey.at, stage.furniture[i].at))
	if index < 0:
		return {}
	var spot: Vector3 = stage.furniture[index].at
	return {"go": spot, "sound": {"kind": &"rattle", "at": spot}, "act": func() -> void: stage.changed.emit(&"shake", index)}


# --- fugindo ---

## Adiante, na porta por onde a dupla sempre passa.
func ahead_on_route(prey: Dictionary) -> Dictionary:
	if habit_door < 0:
		return {}
	var spot := _door_side(habit_door, prey.at)
	if spot.distance_to(prey.at) < 5.0 or spot.distance_to(prey.at) > 16.0 or _ahead(prey, spot) < 0.3:
		return {}
	return {"go": spot, "show": {"clip": &"peek" if rng.randf() < 0.5 else &"gap", "seconds": 5.6, "face": _look(spot, prey.at)}}
