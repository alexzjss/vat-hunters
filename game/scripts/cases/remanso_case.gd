## Caso 5 — A Mulher de Branco. Por enquanto só a investigação: chegar de mãos
## vazias, achar a lanterna, ouvir a cidade, ler, grifar e fechar a ficha; com a
## segunda etapa o carro reaparece e leva quem chegar perto. A perseguição e o
## desfecho não existem, o carro só funciona no solo e o caso não está no menu.
extends "res://scripts/cases/hunt_case.gd"

const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const Story := preload("res://scripts/cases/remanso_story.gd")
const Drive := preload("res://scripts/cases/remanso_drive.gd")
const Rules := preload("res://scripts/cases/remanso_drive_rules.gd")

enum CarPhase { BROKEN, GONE, RETURNED, DRIVING, ARRIVED }

const CASE_TITLE := "A Mulher de Branco"
const CASE_LOCATION := "Remanso Fundo"
const LAMP := 6
const RETURN_STAGE := 2
const CAR_REACH := 3.2
## Onde quem não resistiu acorda, e o quanto machucado.
const WAKES_AT := Vector3(-20.5, 0.1, 15)
const TRANCE_DAMAGE := 40
const ARRIVAL_NOTICE := "O motor morreu diante do casarão. A cidade fica ao norte, a pé."
const CAR_GONE_NOTICE := "Na volta, o Maverick não está onde ficou."
const GRABBED_NOTICE := "A porta bate. As travas descem sozinhas."
const ESCAPED_NOTICE := "Você saiu do carro. O casarão está aberto."
const TRANCE_NOTICE := "Você acorda dentro do casarão, sem lembrar de ter entrado."
const SOLVED := [
	"Ela tem nome. A cidade finge não lembrar.",
	"Alguém chora do lado do casarão.",
	"A ficha fecha. Há um quarto no térreo que ninguém vê.",
]
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\nF lanterna (achem uma primeiro)\n[E] examina, grifa, guarda e conversa\nTab/J dossiê e ficha · Esc abrir ou fechar este menu"

var map: RemansoMap
var car_phase := CarPhase.BROKEN
var drive: Drive
var _missed_car := false


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


## Sem maleta: os itens estão pelo mapa.
func trunk_slots() -> Array:
	return []


func trunk_point() -> Vector3:
	return Vector3(0, -100, 0)


func spawn_point(index: int) -> Vector3:
	return RemansoMap.CAR_BROKEN + Vector3(-2.4 - index * 1.2, 0.05, 1.0)


func starting_supplies() -> Array:
	return [0, 0, 0, 0]


func item_name(slot: int) -> String:
	return "lanterna" if slot == LAMP else str(slot)


func documents() -> Array:
	return Story.DOCUMENTS


func sheet_stages() -> Array:
	return Story.SHEET


func stage_titles() -> Array:
	return Story.STAGE_TITLES


func _build_case() -> void:
	map = RemansoMap.new()
	map.name = "Map"
	add_child(map)
	_build_lamps()


func _after_ready() -> void:
	trunk_case.hide()
	for hunter: Hunter in hunters.values():
		hunter.rotation.y = 0.0
	hud.set_field_guide(FIELD_GUIDE)
	hud.resume_requested.connect(func() -> void: hud.visible = drive == null)
	_show_notice(ARRIVAL_NOTICE)


## Lanternas sobre a bancada da oficina.
func _build_lamps() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#2a2d31")
	dark.metallic = 0.7
	dark.roughness = 0.4
	for side: float in [-0.14, 0.14]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.035
		mesh.bottom_radius = 0.028
		mesh.height = 0.26
		var lamp := MeshInstance3D.new()
		lamp.mesh = mesh
		lamp.material_override = dark
		lamp.position = RemansoMap.ITEM_SPOTS.lanterna + Vector3(0, -0.05, side)
		lamp.rotation.x = PI * 0.5
		add_child(lamp)


func _pose_allowed(at: Vector3) -> bool:
	return RemansoMap.LIMITS.has_point(Vector2(at.x, at.z)) and at.y >= -1.0 and at.y <= 9.0


func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	for i in range(map.clue_points.size()):
		if _aims_at(origin, aim, map.clue_points[i], 2.8, 0.55):
			var offset := map.clue_points[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


func _aims_at_lamp(origin: Vector3, aim: Vector3) -> bool:
	return _aims_at(origin, aim, RemansoMap.ITEM_SPOTS.lanterna, 2.8, 0.7)


func _aimed_person(origin: Vector3, aim: Vector3) -> String:
	for id: String in Story.NPCS:
		var at: Vector3 = RemansoMap.NPC_SPOTS[id][0]
		if _aims_at(origin, aim, at + Vector3.UP * 1.45, 3.2, 0.6):
			return id
	return ""


func _case_prompt() -> String:
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Examinar: %s" % Story.DOCUMENTS[clue].name
	if _aims_at_lamp(origin, aim) and not LAMP in loadout[multiplayer.get_unique_id()]:
		return "[E] Pegar uma lanterna"
	return "[E] Conversar" if _aimed_person(origin, aim) != "" else ""


func _case_action(id: int, kind: int, _slot: int, aim: Vector3) -> void:
	if kind != ACT_USE:
		return
	var origin: Vector3 = (hunters[id] as Hunter).head.global_position
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		if read_document(id, clue):
			_send_state()
		return
	if _aims_at_lamp(origin, aim) and not LAMP in loadout[id]:
		loadout[id] = (loadout[id] as Array) + [LAMP]
		_play_gesture.rpc(id, &"pickup")
		_notify(id, "Lanterna. Pilhas novas, por enquanto.")
		_send_state()
		return
	var person := _aimed_person(origin, aim)
	if person != "":
		_notify(id, Story.NPCS[person][current_stage() - 1])


func _update_case(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	match car_phase:
		CarPhase.BROKEN:
			if hunters.values().any(func(hunter: Hunter) -> bool: return hunter.position.z < -62.0):
				_set_car_phase(CarPhase.GONE)
		CarPhase.GONE:
			# O carro ainda não tem rede: em dupla ele não volta.
			if _solo() and stage_done(RETURN_STAGE) and _unseen(RemansoMap.CAR_RETURNS[1]):
				_set_car_phase(CarPhase.RETURNED)
		CarPhase.RETURNED:
			if not local_hunter.downed and local_hunter.position.distance_to(map.car.position) < CAR_REACH:
				_start_drive()


## Verdadeiro se ninguém está perto nem olhando para o ponto.
func _unseen(at: Vector3) -> bool:
	for hunter: Hunter in hunters.values():
		var offset := at - hunter.position
		offset.y = 0.0
		if offset.length() < 12.0:
			return false
		if offset.length() < 70.0 and (-hunter.global_basis.z).dot(offset.normalized()) > 0.0:
			return false
	return true


func _set_car_phase(phase: CarPhase) -> void:
	car_phase = phase
	_show_car()
	_send_state()


## Ao volante e depois dele, quem move o carro é a direção.
func _show_car() -> void:
	if car_phase == CarPhase.GONE and map.car.visible:
		map.set_car(RemansoMap.CAR_BROKEN, 0.0, false)
	elif car_phase == CarPhase.RETURNED:
		map.set_car(RemansoMap.CAR_RETURNS[1], 0.0, true)


func _case_state() -> Dictionary:
	return {"car": car_phase}


func _apply_case_state(state: Dictionary) -> void:
	car_phase = state.get("car", CarPhase.BROKEN)
	_show_car()


func _update_hud() -> void:
	super()
	# O aviso do sumiço só aparece para quem volta e vê a vaga vazia.
	if car_phase == CarPhase.GONE and not _missed_car and local_hunter.position.distance_to(RemansoMap.CAR_BROKEN) < 14.0:
		_missed_car = true
		_show_notice(CAR_GONE_NOTICE)


# --- volante ---

func _start_drive() -> void:
	_stop_revive()
	hud.reader.hide()
	hud.set_journal_open(false)
	hud.set_pause_open(false)
	hud.hide()
	_sync_cursor()
	_seat_hunter(true)
	drive = Drive.new()
	drive.rules.x = map.car.position.x
	drive.rules.z = map.car.position.z
	add_child(drive)
	drive.finished.connect(_end_drive)
	drive.start(map)
	_set_car_phase(CarPhase.DRIVING)
	_show_notice(GRABBED_NOTICE)


## Tira o caçador de cena enquanto ele está no carro.
func _seat_hunter(seated: bool) -> void:
	local_hunter.visible = not seated
	local_hunter.process_mode = Node.PROCESS_MODE_DISABLED if seated else Node.PROCESS_MODE_INHERIT
	for shape: CollisionShape3D in local_hunter.find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred(&"disabled", seated)


func _end_drive(escaped: bool) -> void:
	_seat_hunter(false)
	local_hunter.position = map.car.position + Vector3(-2.4, 0.05, 0) if escaped else WAKES_AT
	local_hunter.rotation.y = PI * 0.5
	local_hunter.velocity = Vector3.ZERO
	local_hunter.camera.make_current()
	drive.finish()
	drive = null
	hud.show()
	_set_car_phase(CarPhase.ARRIVED)
	_show_notice(ESCAPED_NOTICE if escaped else TRANCE_NOTICE)
	if not escaped:
		damage(multiplayer.get_unique_id(), TRANCE_DAMAGE)


## Ao volante só o menu do Esc continua valendo aqui.
func _input(event: InputEvent) -> void:
	if drive == null:
		super(event)
	elif event.is_action_pressed("ui_cancel"):
		var open := not pause_menu.visible
		hud.visible = open
		_set_pause_open(open)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if drive == null:
		super(event)


func _stage_solved(stage: int) -> void:
	_notify_all(SOLVED[stage - 1])


func _case_journal() -> Array:
	var goal := "Quem é a mulher da estrada? Leiam, grifem e preencham a ficha."
	if investigation_done():
		goal = "A ficha confere. O resto do caso ainda não foi construído."
	return ["DIÁRIO DE CAMPO\n%s • %s\n\n%s" % [CASE_TITLE, CASE_LOCATION, goal], "", "", goal]
