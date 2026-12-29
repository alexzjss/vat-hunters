extends "res://scripts/cinematics/arrival.gd"

## Base das cenas de abertura e de final dos casos de caçada: o Maverick da
## chegada sobre o mapa do próprio caso, em chão plano. Quem herda dá o caminho,
## as falas e o que acontece em volta.

var map: Node3D
var coop := false


func _ready() -> void:
	name = "CaseScene"


func _place_car(distance: float) -> void:
	var path := _path()
	var i := 1
	while i < path.size() - 1 and _lengths[i] < distance:
		i += 1
	var from := path[i - 1]
	var to := path[i]
	var at := from.lerp(to, clampf(inverse_lerp(_lengths[i - 1], _lengths[i], distance), 0.0, 1.0))
	var heading := (to - from).normalized()
	car.position = Vector3(at.x, 0.02 + sin(elapsed * 17.0) * 0.004, at.y)
	var yaw := atan2(-heading.x, -heading.y)
	car.rotation.y = yaw if elapsed <= 0.0 else lerp_angle(car.rotation.y, yaw, 0.08)


func _travelled(amount: float) -> void:
	_place_car(amount * _lengths[_lengths.size() - 1])


func _process(delta: float) -> void:
	advance(minf(duration(), elapsed + delta))


## Enquanto a cena roda, nada de diário, roda ou interação.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
