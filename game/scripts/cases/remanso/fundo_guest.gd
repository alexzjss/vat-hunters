## Remanso Fundo dentro do Vale de Alkor: monta o lugar e abre e fecha o caso. Ainda fora da lista
## do alkor_world.gd; quem o acrescenta é o fundo_world.gd, até a versão final ser aprovada.
extends "res://scripts/cases/case_guest.gd"

const FundoMap := preload("res://scripts/cases/remanso/fundo_map.gd")
const FundoCase := preload("res://scripts/cases/remanso/fundo_case.gd")
const Texts := preload("res://scripts/cases/remanso/fundo_texts.gd")
const REMANSO := "case_05_mulher_de_branco"

var town: FundoMap


func _init() -> void:
	id = REMANSO
	name = "FundoGuest"


func build() -> void:
	world.places.hand_over(REMANSO)
	town = FundoMap.new()
	town.name = "Town"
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
	case = FundoCase.new()
	case.name = "FundoCase"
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
