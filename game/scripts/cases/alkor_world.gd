## O Vale de Alkor com os casos novos dentro. Sobre o mundo da B1 e a campanha da B2, sem
## mexer nelas: cada caso é um hóspede (`case_guest.gd`), e aqui só se passa a ele o que o
## mundo sabe. Para pôr outro caso, acrescente o hóspede em GUESTS e o id em CASES, no
## `main.gd`.
extends "res://scripts/world/campaign_world.gd"

const Guest := preload("res://scripts/cases/case_guest.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const GUESTS: Array[Script] = [
	preload("res://scripts/cases/fazenda/farm_guest.gd"),
	preload("res://scripts/cases/mina/mine_guest.gd"),
	preload("res://scripts/cases/hospital/ward_guest.gd"),
	preload("res://scripts/cases/porto/port_guest.gd"),
]

var guests: Array[Guest] = []
## A caçada aberta, de qualquer caso; nula na estrada.
var case: Node:
	get:
		for guest in guests:
			if guest.case != null:
				return guest.case
		return null


func _ready() -> void:
	super()
	if car == null:
		return
	for script in GUESTS:
		var guest: Guest = script.new()
		guest.world = self
		guests.append(guest)
		add_child(guest)
		guest.build()
	seats.camera.cull_mask &= ~Folk.PHOTO_LAYER


func guest_of(id: String) -> Guest:
	for guest in guests:
		if guest.id == id:
			return guest
	return null


## O que a mochila da B3 usa, antes de o caçador entrar em cena.
func _outfit(hunter: Hunter) -> void:
	hunter.equipment_slots = Equipment.ITEM_ASSETS.size()
	hunter.flare_enabled = true


func _embody(peer: int) -> void:
	super(peer)
	if peer == _me:
		(hunters[peer] as Hunter).camera.cull_mask &= ~Folk.PHOTO_LAYER


func add_person(peer: int) -> void:
	if hunters.has(peer):
		return
	super(peer)
	if case != null:
		case.welcome(peer)


func remove_person(peer: int) -> void:
	if case != null:
		case.farewell(peer)
	super(peer)


func set_phase(phase: int, state: State) -> void:
	var before := _phase
	super(phase, state)
	for guest in guests:
		guest.set_phase(phase, before, state)


func stuck_lines(id: String) -> Array:
	var guest := guest_of(id)
	return guest.stuck_lines() if guest != null else []


# --- quem fica com o teclado ---

func _case_busy() -> bool:
	return case != null and case.has_overlay()


## O caçador a pé já gira pelo próprio script; aqui só a cabeça de quem está sentado.
func look(motion: Vector2) -> void:
	if seats.seat_of(_me) >= 0 and not _case_busy():
		seats.turn(motion)


func _offer() -> void:
	if case != null and seats.seat_of(_me) < 0 and case.wants_key():
		offer = {}
		return
	super()


func _unhandled_input(event: InputEvent) -> void:
	# De mãos livres num caso, a lanterna é da mochila.
	if _case_busy() or case != null and seats.seat_of(_me) < 0 and event.is_action_pressed("flashlight"):
		return
	super(event)
