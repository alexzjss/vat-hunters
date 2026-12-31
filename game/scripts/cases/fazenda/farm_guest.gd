## A Fazenda e São Brás dentro do Vale de Alkor: monta os dois lugares, entrega os
## caçadores à investigação da B3 enquanto o caso está aberto e dá a notícia no rádio.
extends "res://scripts/cases/case_guest.gd"

const Terrain := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const FarmMap := preload("res://scripts/cases/fazenda/farm_map.gd")
const VillageMap := preload("res://scripts/cases/fazenda/village_map.gd")
const FarmCase := preload("res://scripts/cases/fazenda/farm_case.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_texts.gd")
const NightTexts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Props := preload("res://scripts/cases/fazenda/farm_props.gd")
const Builder := preload("res://scripts/world/builder.gd")
const FARM := "case_01_peao_sem_nome"
const CROSS_X := -520.0
## Segundos de estrada até Cida dar a notícia.
const NEWS_AFTER := 75.0

var farm: FarmMap
var village: VillageMap
var props: Props
var _news := 0.0
var _cross := Vector3.ZERO


func _init() -> void:
	id = FARM
	name = "FarmGuest"


func build() -> void:
	world.places.hand_over(FARM)
	var areas: Array = Locations.find(FARM).areas
	farm = FarmMap.new()
	farm.name = "Farm"
	farm.position = areas[0].center
	add_child(farm)
	village = VillageMap.new()
	village.name = "Village"
	village.position = areas[1].center
	add_child(village)
	farm.add_figures()
	props = Props.new()
	props.name = "Props"
	farm.add_child(props)
	props.build(farm)
	_build_cross()


## A cruz da versão oficial, no acostamento entre a vila e a ponte.
func _build_cross() -> void:
	var road: PackedVector3Array = Terrain.roads[0].points
	var best := 1
	for i in range(1, road.size() - 1):
		if absf(road[i].x - CROSS_X) < absf(road[best].x - CROSS_X):
			best = i
	var way := (road[best + 1] - road[best - 1]).normalized()
	var spot := road[best] + way.cross(Vector3.UP) * 5.2
	spot.y = Terrain.height_at(spot.x, spot.z)
	var b := Builder.new(self, Transform3D(Basis.looking_at(way.cross(Vector3.UP)), spot))
	b.reach = 220.0
	b.box(Vector3(0.12, 1.3, 0.08), Vector3(0, 0.6, 0), "wood")
	b.box(Vector3(0.75, 0.11, 0.07), Vector3(0, 0.92, 0), "wood", false)
	b.tube(0.05, 0.26, Vector3(0.42, 0.13, 0.12), "paint_green", false, Vector3.ZERO, 0.02, 10)
	for i in range(5):
		b.tube(0.05, 0.05, Vector3(-0.3 + 0.09 * i, 0.09, 0.16 + 0.05 * (i % 2)), "paint_cream" if i % 2 == 0 else "paint_red", false, Vector3.ZERO, 0.02, 7)
	b.finish()
	_cross = spot + Vector3(0, 0.6, 0)


func farm_cross() -> Vector3:
	return _cross


func set_phase(phase: int, before: int, state: State) -> void:
	var had := case != null
	if is_open(phase, state):
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()
	if case == null and state.endings.has(FARM):
		village.aftermath(state.endings[FARM])
	# Cida conta pelo rádio, minutos depois, no que deu.
	if phase == Campaign.Phase.ROAD and had and before == Campaign.Phase.DAWN and state.solved.has(FARM):
		_news = NEWS_AFTER


func _process(delta: float) -> void:
	var run: Node = world.run
	if _news <= 0.0 or run == null or run.radio == null or run.radio.speaking:
		return
	_news -= delta
	if _news <= 0.0:
		var line := NightTexts.radio(run.campaign.state.endings.get(FARM, {}))
		if not line.is_empty():
			run.radio.say("Cida, da venda", line, "", hash("Cida, da venda"))


func _mount() -> void:
	if case != null or world.run == null:
		return
	case = FarmCase.new()
	case.name = "FarmCase"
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
