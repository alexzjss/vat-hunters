## Alguém que anda pela noite da mina: Nora ou Davi. O anfitrião move no palco da criatura; os dois
## computadores desenham a figura que o mapa deu.
extends RefCounted

const MineStage := preload("res://scripts/cases/mina/mine_stage.gd")

var stage: MineStage
var at := Vector3.ZERO
var yaw := 0.0
var moving := false
var _path := PackedVector3Array()
var _again := 0.0


## Um passo até `to`; devolve true quando chegou a `close` metros.
func go(to: Vector3, speed: float, close: float, delta: float) -> bool:
	moving = false
	if MineStage.below(at) == MineStage.below(to) and at.distance_to(to) <= close:
		return true
	_again -= delta
	if _again <= 0.0 or _path.is_empty():
		_again = 0.4
		_path = stage.path(at, to)
	while _path.size() > 1 and at.distance_to(_path[0]) < 0.3:
		_path.remove_at(0)
	var next := stage.step(at, _path[0], speed * delta)
	var way := next - at
	if way.length() < 4.0 and way.length() > 0.0001:
		yaw = atan2(-way.x, -way.z)
	at = next
	moving = true
	return false


func face(to: Vector3) -> void:
	var way := to - at
	if Vector2(way.x, way.z).length() > 0.05:
		yaw = atan2(-way.x, -way.z)
