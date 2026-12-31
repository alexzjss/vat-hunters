## O Vale de Alkor com a Mina do Corvo dentro, sobre o mundo da B1 e a campanha da B2. Serve ao
## lançador deste caso; no jogo publicado, os casos dividem um mundo só (a combinar com a C1).
extends "res://scripts/world/campaign_world.gd"

const MineMap := preload("res://scripts/cases/mina/mine_map.gd")
const MineCase := preload("res://scripts/cases/mina/mine_case.gd")
const Texts := preload("res://scripts/cases/mina/mine_texts.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const MINE := "case_02_galeria_fechada"
## Quanto da luz de fora sobra no fundo da mina, de dia.
const UNDERGROUND := 0.04

var mine: MineMap
var case: MineCase
var _shade := 0.0


func _ready() -> void:
	super()
	if car == null:
		return
	places.hand_over(MINE)
	mine = MineMap.new()
	mine.name = "Mine"
	mine.position = Locations.find(MINE).center
	add_child(mine)
	mine.build()
	mine.arrange(0, "engine")
	seats.camera.cull_mask &= ~Folk.PHOTO_LAYER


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
	super(phase, state)
	if state.active_case == MINE and phase != Campaign.Phase.ROAD:
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()


func _mount() -> void:
	if case != null or run == null:
		return
	case = MineCase.new()
	case.name = "MineCase"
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


func _process(delta: float) -> void:
	super(delta)
	_dim(delta)


## Embaixo da terra a luz do dia não chega. O ambiente é da B2 (day_cycle.gd): aqui só se baixa
## o que ela calculou, enquanto a câmera está na mina.
func _dim(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or mine == null or run == null or run.cycle == null:
		return
	var before := _shade
	_shade = move_toward(_shade, mine.tunnels.depth_at(eye.global_position), delta * 1.6)
	if _shade <= 0.0 and before <= 0.0:
		return
	var day: Node = run.cycle
	day._apply()
	var left := lerpf(1.0, UNDERGROUND, _shade)
	var environment: Environment = day.environment
	environment.ambient_light_energy *= left
	environment.fog_light_energy *= left
	environment.background_energy_multiplier *= left


# --- o que a campanha pergunta ---

func case_areas(id: String) -> Array:
	return Locations.find(id).get("areas", [])


func stuck_lines(id: String) -> Array:
	return Texts.STUCK if id == MINE else []


func _case_busy() -> bool:
	return case != null and case.has_overlay()


func look(motion: Vector2) -> void:
	if seats.seat_of(_me) >= 0 and not _case_busy():
		seats.turn(motion)


func _offer() -> void:
	if case != null and seats.seat_of(_me) < 0 and case.wants_key():
		offer = {}
		return
	super()


func _unhandled_input(event: InputEvent) -> void:
	if _case_busy() or case != null and seats.seat_of(_me) < 0 and event.is_action_pressed("flashlight"):
		return
	super(event)
