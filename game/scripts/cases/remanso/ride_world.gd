## PROVA DA ESTRADA (C5). O mundo da B1 com o circuito de Remanso Fundo e a carona. A
## autoridade é a mesma: o anfitrião decide, e quem está ao volante simula o carro. Ela só
## soma força aos comandos no computador que já manda nele.
extends "res://scripts/world/open_world.gd"

const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Ride := preload("res://scripts/cases/remanso/ride.gd")
const Blocks := preload("res://scripts/cases/remanso/ride_blocks.gd")

var ride: Ride
var blocks: Blocks


func setup(peers: PackedInt32Array, start := Ground.PLACE) -> bool:
	if not Ground.ready() or not super.setup(peers, start):
		return false
	roads_alive = false
	places.hand_over(Ground.PLACE)
	blocks = Blocks.new()
	add_child(blocks)
	blocks.build()
	ride = Ride.new()
	ride.name = "Ride"
	add_child(ride)
	ride.build(self)
	_begin_here()
	return true


## Entre a ponte e o casarão, de frente para a curva: uns 35 s até a primeira carona.
func _begin_here() -> void:
	var at := Ground.pose(Ground.mark(Ground.BRIDGE) + 150.0)
	terrain.collide_around([at.origin] as Array[Vector3], true)
	if DisplayServer.get_name() != "headless":
		forest.look_from(at.origin, true)
		undergrowth.look_from(at.origin, true)
	car.place(at.translated(Vector3(0, 0.15, 0)))
	_last_safe = car.global_transform
	for i in range(peer_ids.size()):
		_stand(peer_ids[i], i)


func _drive() -> void:
	super._drive()
	if ride != null:
		ride.steer(car)


func _apply_drive() -> void:
	var was := car.driving
	var pace := car.speed
	super._apply_drive()
	if ride != null and ride.holds_wheel():
		car.engine_on = true
	# Quem assume um carro andando o recebe andando.
	if car.driving and not was and absf(pace) > 1.0:
		car.linear_velocity = -car.global_basis.z * pace


func _offer() -> void:
	super._offer()
	if ride != null and not busy:
		ride.offer_to(_me)


func _interact(delta: float) -> void:
	if ride == null or not ride.interact(delta, offer):
		super._interact(delta)


## Dentro d'água é com ela; o resto continua com a B1.
func _recover() -> void:
	var at := car.global_position
	if ride != null and World.water_level_at(at.x, at.z) > at.y + 0.5:
		ride.plunge()
	else:
		super._recover()


## Para a carona, nos dois computadores e só no anfitrião: troca quem está em cada banco.
func seat_all(now: Array[int]) -> void:
	_next_seats(now)


func put_car(at: Transform3D) -> void:
	_tell(&"_move_car", [at])


@rpc("authority", "call_local", "reliable")
func _move_car(at: Transform3D) -> void:
	terrain.collide_around([at.origin] as Array[Vector3], true)
	car.place(at)


func put_person(peer: int, at: Vector3, yaw: float) -> void:
	_tell(&"_move_person", [peer, at, yaw])


@rpc("authority", "call_local", "reliable")
func _move_person(peer: int, at: Vector3, yaw: float) -> void:
	var hunter: Hunter = hunters[peer]
	hunter.global_position = at
	hunter.rotation.y = yaw
	hunter.velocity = Vector3.ZERO
	terrain.collide_around([at, car.global_position] as Array[Vector3], true)


func harm(amount: float) -> void:
	car.wear = minf(1.0, car.wear + amount)
	_broadcast()
