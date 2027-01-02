## O Vale de Alkor com Remanso Fundo dentro, só para o lançador deste caso. O terreno próprio é
## escrito na memória antes de o mundo montar; o jogo publicado continua igual.
extends "res://scripts/cases/alkor_world.gd"

const Paths := preload("res://scripts/cases/remanso/fundo_ground.gd")
const Ride := preload("res://scripts/cases/remanso/ride.gd")
const FundoGuest := preload("res://scripts/cases/remanso/fundo_guest.gd")

## Raio, em volta da vaga, em que se encerra o dia ou se recua. Fora dele, ESPAÇO é só o freio de mão.
const PARK_REACH := 14.0

## A carona, só durante a noite deste caso.
var ride: Ride
## O que muda a cada volta (ride_blocks.gd).
var blocks: Node3D


func _ready() -> void:
	Paths.ready()
	super()
	if car == null:
		return
	var guest: Guest = FundoGuest.new()
	guest.world = self
	guests.append(guest)
	add_child(guest)
	guest.build()


## Com o caso aberto, o "lugar" em que a campanha age é a vaga da cidade, e não o circuito inteiro.
func case_place(id: String) -> Dictionary:
	var place := super(id)
	if run == null or run.campaign == null or id != FundoGuest.REMANSO or case == null or run.scene != null:
		return place
	var phase: int = run.campaign.phase
	if phase == Campaign.Phase.DAY or phase == Campaign.Phase.NIGHT and case.night != null and case.night.settled:
		place = place.duplicate()
		place.center = (place.parking as Transform3D).origin
		place.radius = PARK_REACH
		place.areas = [{"name": place.name, "center": place.center, "radius": PARK_REACH}]
	return place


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


## Levado por ela, o carro é dela até a água; num acidente comum, vale a regra da B1.
func _recover() -> void:
	var at := car.global_position
	if ride != null and not ride.idle and Paths.World.water_level_at(at.x, at.z) > at.y + 0.5:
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
