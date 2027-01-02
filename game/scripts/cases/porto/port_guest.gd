## Porto Amaro dentro do Vale de Alkor: monta a cidade e abre e fecha o caso.
extends "res://scripts/cases/case_guest.gd"

const PortMap := preload("res://scripts/cases/porto/port_map.gd")
const PortCase := preload("res://scripts/cases/porto/port_case.gd")
const Texts := preload("res://scripts/cases/porto/port_texts.gd")
const Locations := preload("res://scripts/world/locations.gd")
const NightTexts := preload("res://scripts/cases/porto/port_night_texts.gd")
## Segundos de estrada até a notícia.
const NEWS_AFTER := 75.0
const PORTO := "case_04_porto_amaro"

var town: PortMap
var _news := 0.0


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


func set_phase(phase: int, before: int, state: State) -> void:
	var had := case != null
	if is_open(phase, state):
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()
	if phase == Campaign.Phase.ROAD and had and before == Campaign.Phase.DAWN and state.solved.has(PORTO):
		_news = NEWS_AFTER


## Nico conta pelo rádio, minutos depois, no que deu.
func _process(delta: float) -> void:
	var run: Node = world.run
	if _news <= 0.0 or run == null or run.radio == null or run.radio.speaking:
		return
	_news -= delta
	if _news <= 0.0:
		var line := NightTexts.radio(run.campaign.state.endings.get(PORTO, {}))
		run.radio.say(line[0], line[1], "", hash(line[0]))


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
