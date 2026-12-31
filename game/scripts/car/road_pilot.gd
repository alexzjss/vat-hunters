## Motorista automático: segue uma sequência de pontos. Serve aos testes de tempo de
## trecho e, depois, aos outros carros da estrada.
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")

var path := PackedVector3Array()
var index := 0
var top_speed := 17.0


## Junta trechos de estrada (índices em World.roads) na ordem de `stops`.
static func route(stops: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(stops.size() - 1):
		for road: Dictionary in World.roads:
			if road.from == stops[i] and road.to == stops[i + 1]:
				out.append_array(road.points)
			elif road.to == stops[i] and road.from == stops[i + 1]:
				var back: PackedVector3Array = (road.points as PackedVector3Array).duplicate()
				back.reverse()
				out.append_array(back)
	return out


func done() -> bool:
	return index >= path.size() - 3


func drive(car: Node3D) -> void:
	var at: Vector3 = car.global_position
	while index < path.size() - 1 and Vector2(path[index].x - at.x, path[index].z - at.z).length() < maxf(5.0, car.speed * 0.55):
		index += 1
	var local := car.to_local(path[index])
	car.steer = clampf(atan2(local.x, -local.z) * 2.6, -1.0, 1.0)
	# Olha à frente e freia para a curva mais fechada.
	var wanted := top_speed
	var grip := 3.6 if car.surface == World.Surface.ASPHALT else 2.4
	for step in range(0, 14):
		var i := index + step * 2
		if i + 8 >= path.size():
			break
		var a := Vector2(path[i + 4].x - path[i].x, path[i + 4].z - path[i].z)
		var b := Vector2(path[i + 8].x - path[i + 4].x, path[i + 8].z - path[i + 4].z)
		var bend := absf(a.angle_to(b)) / maxf(1.0, a.length())
		var safe := sqrt(grip / maxf(bend, 0.0001))
		wanted = minf(wanted, sqrt(safe * safe + 2.0 * 2.2 * step * 8.0))
	car.handbrake = false
	car.throttle = clampf((wanted - car.speed) * 0.7, 0.0, 1.0)
	car.brake = clampf((car.speed - wanted - 0.6) * 0.4, 0.0, 1.0)
