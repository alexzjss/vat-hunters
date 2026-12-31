## O Vale de Alkor com a Fazenda e São Brás dentro. Sobre o mundo da B1 e a campanha da
## B2, sem mexer nelas: monta os dois lugares, entrega os caçadores à investigação da B3
## enquanto o caso está aberto e responde o que a campanha pergunta.
extends "res://scripts/world/campaign_world.gd"

const FarmMap := preload("res://scripts/cases/fazenda/farm_map.gd")
const VillageMap := preload("res://scripts/cases/fazenda/village_map.gd")
const FarmCase := preload("res://scripts/cases/fazenda/farm_case.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_texts.gd")
const NightTexts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Props := preload("res://scripts/cases/fazenda/farm_props.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const Builder := preload("res://scripts/world/builder.gd")
const FARM := "case_01_peao_sem_nome"
const CROSS_X := -520.0
## Segundos de estrada até Cida dar a notícia.
const NEWS_AFTER := 75.0

var farm: FarmMap
var village: VillageMap
var case: FarmCase
var props: Props
var _news := 0.0
var _cross := Vector3.ZERO


func _ready() -> void:
	super()
	if car == null:
		return
	places.hand_over(FARM)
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
	seats.camera.cull_mask &= ~Folk.PHOTO_LAYER


## A cruz da versão oficial, no acostamento entre a vila e a ponte.
func _build_cross() -> void:
	var road: PackedVector3Array = World.roads[0].points
	var best := 1
	for i in range(1, road.size() - 1):
		if absf(road[i].x - CROSS_X) < absf(road[best].x - CROSS_X):
			best = i
	var way := (road[best + 1] - road[best - 1]).normalized()
	var spot := road[best] + way.cross(Vector3.UP) * 5.2
	spot.y = World.height_at(spot.x, spot.z)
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


# --- o caso dentro do mundo ---

## Aberto de dia, à noite e no amanhecer; some na estrada.
func set_phase(phase: int, state: State) -> void:
	var before := _phase
	var had := case != null
	super(phase, state)
	if state.active_case == FARM and phase != Campaign.Phase.ROAD:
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
	super(delta)
	if _news <= 0.0 or run == null or run.radio == null or run.radio.speaking:
		return
	_news -= delta
	if _news <= 0.0:
		var line := NightTexts.radio(run.campaign.state.endings.get(FARM, {}))
		if not line.is_empty():
			run.radio.say("Cida, da venda", line, "", hash("Cida, da venda"))


func _mount() -> void:
	if case != null or run == null:
		return
	case = FarmCase.new()
	case.name = "FarmCase"
	case.world = self
	case.run = run
	case.peer_ids = peer_ids.duplicate()
	add_child(case)
	run.use_investigation(case.inv)
	case.after_link()


func _unmount() -> void:
	if case == null:
		return
	run.drop_investigation()
	case.leave()
	remove_child(case)
	case.queue_free()
	case = null


# --- o que a campanha pergunta ---

## Todas as áreas com nome e raio; a fazenda primeiro.
func case_areas(id: String) -> Array:
	return Locations.find(id).get("areas", [])


func stuck_lines(id: String) -> Array:
	return Texts.STUCK if id == FARM else []


func visited_places() -> Array:
	return visited.keys()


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
