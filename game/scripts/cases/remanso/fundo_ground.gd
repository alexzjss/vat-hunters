## O chão do dia de Remanso Fundo: o circuito da prova da estrada (ride_ground.gd) mais a rua, a
## trilha e as clareiras. Escrito só na memória, antes de o mundo montar; quando a B1 entregar o
## terreno, este arquivo e o outro saem. Metros a partir do centro; x para leste, y para o norte.
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")

const CAR := Vector2(38, 21)
const STREET: Array[Vector2] = [Vector2(-64, 20), Vector2(128, 20)]
## [pontos, meia largura a menos que a da estrada]
const PATHS := [[[Vector2(-62, 20), Vector2(-98, 4), Vector2(-136, -14)], 2.0], [[Vector2(-56, 22), Vector2(-60, 48)], 2.2], [[Vector2(-143, -20), Vector2(-165, -20)], 1.2],
	[[Vector2(-60, 50), Vector2(-54, 57)], 2.4], [[Vector2(-64, 50), Vector2(-73, 55)], 2.4], [[Vector2(132, -73), Vector2(140, -73)], 0.8]]
## As pegadas, do portão à água.
const TRAIL: Array[Vector2] = [Vector2(-138, -26), Vector2(-118, -58), Vector2(-78, -82), Vector2(-34, -98), Vector2(8, -104), Vector2(36, -111.5)]
const CLEAR := [[Vector2(20, 20), 66.0], [Vector2(-62, 58), 22.0], [Vector2(-173, -20), 24.0], [Vector2(147, -73), 24.0], [Vector2(46, -102), 10.0], [Vector2(113, -102), 9.0], [Vector2(159, -90), 11.0]]

static var _done := false


static func ready() -> bool:
	if not Ground.ready():
		return false
	if _done:
		return true
	_done = true
	_lay(STREET, 0.0, true)
	for path: Array in PATHS:
		_lay(path[0], path[1], false)
	for i in range(TRAIL.size() - 1):
		_clear_line(TRAIL[i], TRAIL[i + 1], 4.0)
	for spot: Array in CLEAR:
		Ground._cells(Ground.world_point(spot[0]), spot[1], func(cell: int, p: Vector2) -> void:
			if p.distance_to(Ground.world_point(spot[0])) < spot[1]:
				World.ground[cell * 4 + 3] = 0)
	for place: Dictionary in World.layout.places:
		if place.id == Ground.PLACE:
			var park := Ground.world_point(CAR)
			place["park"] = [park.x, park.y]
	return true


## Pinta a terra batida; a rua também é aplainada.
static func _lay(points: Array, thin: float, level: bool) -> void:
	for i in range(points.size() - 1):
		var a := Ground.world_point(points[i])
		var b := Ground.world_point(points[i + 1])
		var from := World.height_at(a.x, a.y)
		var to := World.height_at(b.x, b.y)
		Ground._cells((a + b) * 0.5, a.distance_to(b) * 0.5 + 16.0, func(cell: int, p: Vector2) -> void:
			var foot := Geometry2D.get_closest_point_to_segment(p, a, b)
			var far := foot.distance_to(p)
			if far > 14.0:
				return
			if level:
				var want := lerpf(from, to, a.distance_to(foot) / a.distance_to(b))
				World.heights[cell] = lerpf(want, World.heights[cell], smoothstep(5.0, 14.0, far))
			if far < 6.0:
				World.ground[cell * 4 + 3] = 0
			if (far + thin) * 10.0 < World.ground[cell * 4]:
				World.ground[cell * 4] = int((far + thin) * 10.0)
				World.ground[cell * 4 + 1] = 128
				World.ground[cell * 4 + 2] = 0)


static func _clear_line(from: Vector2, to: Vector2, wide: float) -> void:
	var a := Ground.world_point(from)
	var b := Ground.world_point(to)
	Ground._cells((a + b) * 0.5, a.distance_to(b) * 0.5 + wide, func(cell: int, p: Vector2) -> void:
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < wide:
			World.ground[cell * 4 + 3] = 0)
