## A Mina do Corvo dentro do Vale de Alkor: monta o lugar, abre e fecha a caçada e escurece o
## dia para quem está embaixo da terra.
extends "res://scripts/cases/case_guest.gd"

const Locations := preload("res://scripts/world/locations.gd")
const MineMap := preload("res://scripts/cases/mina/mine_map.gd")
const MineCase := preload("res://scripts/cases/mina/mine_case.gd")
const Texts := preload("res://scripts/cases/mina/mine_texts.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const NightTexts := preload("res://scripts/cases/mina/mine_night_texts.gd")
## Segundos de estrada até Beto dar a notícia.
const NEWS_AFTER := 75.0
const MINE := "case_02_galeria_fechada"
## Quanto da luz de fora sobra no fundo da mina, de dia.
const UNDERGROUND := 0.09

var mine: MineMap
var _shade := 0.0
var _news := 0.0


func _init() -> void:
	id = MINE
	name = "MineGuest"


func build() -> void:
	world.places.hand_over(MINE)
	mine = MineMap.new()
	mine.name = "Mine"
	mine.position = Locations.find(MINE).center
	add_child(mine)
	mine.build()
	mine.arrange(0, "engine")


func set_phase(phase: int, before: int, state: State) -> void:
	var had := case != null
	if is_open(phase, state):
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()
	if phase == Campaign.Phase.ROAD and had and before == Campaign.Phase.DAWN and state.solved.has(MINE):
		_news = NEWS_AFTER


## Beto conta pelo rádio, minutos depois, no que deu.
func _tell_news(delta: float) -> void:
	var run: Node = world.run
	if _news <= 0.0 or run == null or run.radio == null or run.radio.speaking:
		return
	_news -= delta
	if _news <= 0.0:
		var line := NightTexts.radio(run.campaign.state.endings.get(MINE, {}))
		if not line.is_empty():
			run.radio.say("Beto", line, "", hash("Beto"))


func _mount() -> void:
	if case != null or world.run == null:
		return
	case = MineCase.new()
	case.name = "MineCase"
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


## Embaixo da terra a luz do dia não chega. O ambiente é da B2 (day_cycle.gd): aqui só se baixa
## o que ela calculou, enquanto a câmera está na mina.
func _process(delta: float) -> void:
	_tell_news(delta)
	var eye := get_viewport().get_camera_3d()
	if eye == null or mine == null or world.run == null or world.run.cycle == null:
		return
	Dressing.bounce(world.run.cycle.mist_tint())
	var before := _shade
	_shade = move_toward(_shade, mine.tunnels.depth_at(eye.global_position), delta * 1.6)
	if _shade <= 0.0 and before <= 0.0:
		return
	var cycle: Node = world.run.cycle
	cycle._apply()
	var left := lerpf(1.0, UNDERGROUND, _shade)
	var environment: Environment = cycle.environment
	environment.ambient_light_energy *= left
	environment.fog_light_energy *= left
	environment.background_energy_multiplier *= left
