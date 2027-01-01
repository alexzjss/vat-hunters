## O Hospital São Lázaro dentro do Vale de Alkor: monta o prédio e o interior, abre e fecha o
## caso e escurece o dia para quem está dentro.
extends "res://scripts/cases/case_guest.gd"

const WardMap := preload("res://scripts/cases/hospital/ward_map.gd")
const WardCase := preload("res://scripts/cases/hospital/ward_case.gd")
const Texts := preload("res://scripts/cases/hospital/ward_texts.gd")
const NightTexts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
## Segundos de estrada até a notícia.
const NEWS_AFTER := 75.0
const HOSPITAL := "case_03_hospital_alagado"
## Quanto da luz de fora sobra em cada andar, de dia.
const INDOORS := [0.03, 0.42, 0.85]

var ward: WardMap
var _shade := 1.0
var _news := 0.0


func _init() -> void:
	id = HOSPITAL
	name = "WardGuest"


func build() -> void:
	world.places.hand_over(HOSPITAL)
	ward = WardMap.new()
	ward.name = "Ward"
	add_child(ward)
	ward.build()


func set_phase(phase: int, before: int, state: State) -> void:
	var had := case != null
	if is_open(phase, state):
		_mount()
		if case != null:
			case.set_phase(phase)
	else:
		_unmount()
	if phase == Campaign.Phase.ROAD and had and before == Campaign.Phase.DAWN and state.solved.has(HOSPITAL):
		_news = NEWS_AFTER


## Lia ou Amadeu contam pelo rádio, minutos depois, no que deu.
func _tell_news(delta: float) -> void:
	var run: Node = world.run
	if _news <= 0.0 or run == null or run.radio == null or run.radio.speaking:
		return
	_news -= delta
	if _news <= 0.0:
		var line := NightTexts.radio(run.campaign.state.endings.get(HOSPITAL, {}))
		var who := "Amadeu" if "Amadeu" in line else "Lia"
		run.radio.say(who, line, "", hash(who))


func _mount() -> void:
	if case != null or world.run == null:
		return
	case = WardCase.new()
	case.name = "WardCase"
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


## O ambiente é da B2 (day_cycle.gd): aqui só se baixa o que ela calculou, com a câmera dentro.
func _process(delta: float) -> void:
	_tell_news(delta)
	var eye := get_viewport().get_camera_3d()
	if eye == null or ward == null or world.run == null or world.run.cycle == null:
		return
	var cycle: Node = world.run.cycle
	ward.set_sky(_sky(cycle.hour))
	var level := ward.level_at(eye.global_position)
	var before := _shade
	_shade = 1.0 if level < 0 else INDOORS[level]
	if _shade == 1.0 and before == 1.0:
		return
	cycle._apply()
	var environment: Environment = cycle.environment
	environment.ambient_light_energy *= _shade
	environment.fog_light_energy *= _shade
	environment.background_energy_multiplier *= _shade
	cycle.sun.visible = level < 0


## Luz nas janelas: cheia de manhã e no meio do dia, pouca no fim da tarde, nada à noite.
static func _sky(hour: float) -> float:
	if hour < 6.0 or hour > 19.0:
		return 0.0
	if hour < 9.0:
		return remap(hour, 6.0, 9.0, 0.25, 0.9)
	return 1.0 if hour < 14.0 else clampf(remap(hour, 14.0, 18.6, 1.0, 0.12), 0.0, 1.0)
