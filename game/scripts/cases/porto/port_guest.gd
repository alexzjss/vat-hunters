## Porto Amaro dentro do Vale de Alkor: monta a cidade e abre e fecha o caso.
extends "res://scripts/cases/case_guest.gd"

const PortMap := preload("res://scripts/cases/porto/port_map.gd")
const PortCase := preload("res://scripts/cases/porto/port_case.gd")
const Texts := preload("res://scripts/cases/porto/port_texts.gd")
const Locations := preload("res://scripts/world/locations.gd")
const PORTO := "case_04_porto_amaro"

var town: PortMap


func _init() -> void:
	id = PORTO
	name = "PortGuest"


func build() -> void:
	world.places.hand_over(PORTO)
	town = PortMap.new()
	town.name = "Town"
	town.position = Locations.find(PORTO).center * Vector3(1, 0, 1)
	add_child(town)
	town.build()


func set_phase(phase: int, _before: int, state: State) -> void:
	if is_open(phase, state):
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()


func _mount() -> void:
	if case != null or world.run == null:
		return
	case = PortCase.new()
	case.name = "PortCase"
	case.guest = self
	case.world = world
	case.run = world.run
	case.peer_ids = world.peer_ids.duplicate()
	add_child(case)
	world.run.use_investigation(case.inv)
	case.after_link()


func _unmount() -> void:
	if case == null:
		return
	world.run.drop_investigation()
	case.leave()
	remove_child(case)
	case.queue_free()
	case = null


func stuck_lines() -> Array:
	return Texts.STUCK
