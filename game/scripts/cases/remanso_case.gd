## Caso 5 — A Mulher de Branco. Chegar de mãos vazias, achar o que carregar,
## ouvir a cidade, fechar a ficha, voltar ao volante, fugir dela dentro do
## casarão, abrir o quarto de costura e decidir o que fazer com Helena.
## O anfitrião decide tudo; só a direção roda no computador de quem dirige.
extends "res://scripts/cases/sheet_case.gd"

const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const Story := preload("res://scripts/cases/remanso_story.gd")
const Threat := preload("res://scripts/cases/remanso_threat.gd")
const Drive := preload("res://scripts/cases/remanso_drive.gd")
const Rules := preload("res://scripts/cases/remanso_drive_rules.gd")
const Scenes := preload("res://scripts/cases/remanso_scenes.gd")
const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const HeroModel := preload("res://scripts/hero_model.gd")

enum CarPhase { BROKEN, GONE, RETURNED, DRIVING, ARRIVED }
enum Choice { NONE, FREE, BIND }

const CASE_ID := "case_05_mulher_de_branco"
const CASE_TITLE := "A Mulher de Branco"
const CASE_LOCATION := "Remanso Fundo"
const IRON := 3
const SALT := 4
const LAMP := 6
const RECORDER := 10
## Índice das cargas de sal em `supplies`.
const S_SALT := 1
const SALT_CHARGES := 3
const SALT_SECONDS := 12.0
const RETURN_STAGE := 2
const CAR_REACH := 3.2
## Onde quem não resistiu acorda, e o quanto machucado.
const WAKES_AT := Vector3(-20.5, 0.1, 15)
const TRANCE_DAMAGE := 40
## A parede cai com três golpes de ferro ou oito de mão.
const WALL_STRENGTH := 3.0
const WALL_BY_HAND := 0.375
const GIRLS := {"clara": Vector3(-30.8, 0.04, 21.4), "ines": Vector3(-29.6, 0.04, 21.6)}
const HELENA_AT := Vector3(-27.6, 0.04, 20.2)
## Item na bancada: espaço na mochila, modelo e nome.
const ITEMS := {
	"lanterna": [LAMP, "flashlight", "uma lanterna"], "ferro": [IRON, "iron_bar", "a barra de ferro"],
	"sal": [SALT, "ritual_salt", "o sal"], "gravador": [RECORDER, "tape_recorder", "o gravador"], "radios": [0, "", "os rádios"],
}
const ITEM_NAMES := {LAMP: "lanterna", IRON: "barra de ferro", SALT: "sal", RECORDER: "gravador"}
const ARRIVAL_NOTICE := "O motor morreu diante do casarão. A cidade fica ao norte, a pé."
const CAR_GONE_NOTICE := "Na volta, o Maverick não está onde ficou."
const GRABBED_NOTICE := "A porta bate. As travas descem sozinhas."
const ESCAPED_NOTICE := "Você saiu do carro. Para o casarão."
const TRANCE_NOTICE := "Você acorda dentro do casarão, sem lembrar de ter entrado."
const PARTNER_TAKEN := "Rádio: “Ela está no carro comigo. Ache o quarto!”"
const WALL_NOTICE := "A parede caiu. O ar lá dentro cheira a roupa molhada."
const RADIO_WALL := "Rádio: “Achei! Atrás do reboco novo. Vem direto para o corredor.”"
const ROOM_NOTICE := "Ela para na porta. Olha as duas camas, e não entende."
const CHASE_NOTICE := "Ela entrou atrás de você. Achem o quarto que a cidade fechou."
const HIT_NOTICE := "Os dedos dela atravessam o casaco. Frio até o osso."
const VOICE_LINES := [
	"Uma voz bem perto: “Você me leva para casa?”",
	"Uma voz bem perto: “Viu as minhas meninas?”",
	"Uma voz bem perto: “Não faça barulho. Elas dormem.”",
]
const SOLVED := [
	"Ela tem nome. A cidade finge não lembrar.",
	"Um motor liga sozinho, longe, para o norte.",
	"A ficha fecha. Há um quarto no térreo que ninguém vê.",
]
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\n[E] examina, pega, conversa e bate · Q: equipamento · F lanterna\nClique usa o item · ferro: espanta e quebra · sal: linha no chão\nTab/J dossiê e ficha · Esc abrir ou fechar este menu\n\nAo volante: W acelera, S freia, A/D viram"
const VICTORY_FREE := "Helena ouviu a verdade que a cidade negou. Saiu do quarto com uma filha em cada mão."
const VICTORY_BIND := "O círculo de sal fechou e o quarto foi emparedado outra vez. Remanso Fundo guarda o segredo."
const DEFEAT := "Os caçadores não voltaram. Há um carro parado diante do casarão, de porta aberta."
const DEFEAT_SOLO := "O caçador não voltou. Há um carro parado diante do casarão, de porta aberta."

## Liga a cena da estrada antes do caso (o menu liga; os testes não).
var intro := false
var map: RemansoMap
var threat := Threat.new()
var woman: Node3D
var girls: Array[Node3D] = []
var scene: Scenes
var drive: Drive
var car_phase := CarPhase.BROKEN
var driver := 0
var taken: Array = []
var wall_damage := 0.0
var room_reached := false
var choice := Choice.NONE
## Só no anfitrião: círculos de sal e o tempo que falta a cada um.
var _salt_left: Array = []
var salts: Array = []
var _rings: Array[MeshInstance3D] = []
var _props: Dictionary = {}
var _missed_car := false
var _chase_told := false
var _sync_wait := 0.0
var _car_sounds: Array[AudioStreamPlayer3D] = []
var _cry: AudioStreamPlayer3D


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


## [arma (não há), linhas de sal, -, -]
func starting_supplies() -> Array:
	return [0, 0, 0, 0]


func item_name(slot: int) -> String:
	return ITEM_NAMES.get(slot, str(slot))


func _item_note(slot: int) -> String:
	return "Linhas: %d" % supplies[multiplayer.get_unique_id()][S_SALT] if slot == SALT else ""


func documents() -> Array:
	return Story.DOCUMENTS


func sheet_stages() -> Array:
	return Story.SHEET


func stage_titles() -> Array:
	return Story.STAGE_TITLES


func wall_open() -> bool:
	return wall_damage >= WALL_STRENGTH


func _chasing() -> bool:
	return investigation_done() and car_phase == CarPhase.ARRIVED and not room_reached


func _threat_position() -> Vector3:
	return woman.position if woman != null and woman.visible else Vector3(0, -100, 0)


func _pose_allowed(at: Vector3) -> bool:
	return RemansoMap.LIMITS.has_point(Vector2(at.x, at.z)) and at.y >= -1.0 and at.y <= 9.0


# --- montagem ---

func _build_case() -> void:
	map = RemansoMap.new()
	map.name = "Map"
	add_child(map)
	threat.rng.seed = case_seed + 5
	woman = Figures.helena()
	woman.name = "Helena"
	woman.hide()
	add_child(woman)
	for id: String in GIRLS:
		var girl := Figures.build(id)
		girl.position = GIRLS[id]
		girl.rotation.y = PI * 0.2
		girl.hide()
		add_child(girl)
		girls.append(girl)
	_build_items()
	_cry = Audio.spatial(self, Audio.clip("res://assets/audio/ghost.ogg"), -6.0, 45.0, Vector3.ZERO, &"Ghost")
	for entry: Array in [["menu_engine", -2.0], ["radio_am", -6.0]]:
		var clip := Audio.loop(Audio.clip("res://assets/audio/%s.ogg" % entry[0]))
		_car_sounds.append(Audio.spatial(self, clip, entry[1], 130.0, RemansoMap.CAR_RETURNS[1] + Vector3.UP, &"SFX", 14.0))


func _build_items() -> void:
	for key: String in ITEMS:
		var holder := Node3D.new()
		holder.position = RemansoMap.ITEM_SPOTS[key] if RemansoMap.ITEM_SPOTS.has(key) else Vector3.ZERO
		add_child(holder)
		_props[key] = holder
		var asset: String = ITEMS[key][1]
		var model: Node3D = HeroModel.load_model("equipment/" + asset) if asset != "" else null
		if model != null:
			holder.add_child(model)
		else:
			# Sem modelo (rádios): duas caixas escuras de antena curta.
			var skin := StandardMaterial3D.new()
			skin.albedo_color = Color("#23262a")
			skin.metallic = 0.6
			skin.roughness = 0.45
			for side: float in [-0.1, 0.1]:
				for part: Array in [[Vector3(0.07, 0.16, 0.05), Vector3(0, 0, side)], [Vector3(0.012, 0.11, 0.012), Vector3(0.02, 0.13, side)]]:
					var box := BoxMesh.new()
					box.size = part[0]
					var node := MeshInstance3D.new()
					node.mesh = box
					node.material_override = skin
					node.position = part[1]
					holder.add_child(node)


func _after_ready() -> void:
	trunk_case.hide()
	for hunter: Hunter in hunters.values():
		hunter.rotation.y = 0.0
	hud.set_field_guide(FIELD_GUIDE)
	hud.resume_requested.connect(func() -> void: hud.visible = drive == null and scene == null)
	if intro:
		_start_scene(Scenes.Kind.ARRIVAL)
	else:
		_show_notice(ARRIVAL_NOTICE)


# --- mira ---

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


func _aimed_item(id: int, origin: Vector3, aim: Vector3) -> String:
	for key: String in ITEMS:
		if RemansoMap.ITEM_SPOTS.has(key) and _available(id, key) and _aims_at(origin, aim, RemansoMap.ITEM_SPOTS[key], 2.8, 0.55):
			return key
	return ""


## Há lanterna para cada um; o resto é um só, e o sal pode ser reabastecido.
func _available(id: int, key: String) -> bool:
	if key == "lanterna":
		return not LAMP in loadout[id]
	if key == "sal":
		return not key in taken or (SALT in loadout[id] and supplies[id][S_SALT] < SALT_CHARGES)
	return not key in taken


func _aimed_person(origin: Vector3, aim: Vector3) -> String:
	for id: String in Story.NPCS:
		var at: Vector3 = RemansoMap.NPC_SPOTS[id][0]
		if _aims_at(origin, aim, at + Vector3.UP * 1.45, 3.2, 0.6):
			return id
	return ""


func _aims_at_wall(origin: Vector3, aim: Vector3) -> bool:
	if wall_open():
		return false
	for x: float in [-30.6, -28.5, -26.4]:
		if _aims_at(origin, aim, Vector3(x, 1.4, 16.9), 2.6, 1.15):
			return true
	return false


func _aims_at_woman(origin: Vector3, aim: Vector3, distance := 3.0) -> bool:
	return woman.visible and _aims_at(origin, aim, woman.position + Vector3.UP * 1.3, distance, 0.9)


func _case_prompt() -> String:
	if scene != null or drive != null:
		return ""
	var id := multiplayer.get_unique_id()
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Examinar: %s" % Story.DOCUMENTS[clue].name
	var item := _aimed_item(id, origin, aim)
	if item != "":
		return "[E] Pegar %s" % ITEMS[item][2]
	if room_reached and choice == Choice.NONE:
		var lines := PackedStringArray()
		if _aims_at_woman(origin, aim, 5.0):
			lines.append("[E] Contar a verdade a Helena (a queixa e o laudo)")
		if kit == SALT:
			lines.append("[Clique] Fechar o círculo de sal e prendê-la")
		return "\n".join(lines)
	if _aims_at_wall(origin, aim):
		return "[E] Bater na parede" if kit != IRON else "[Clique] Golpear a parede com o ferro"
	return "[E] Conversar" if _aimed_person(origin, aim) != "" else ""


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if scene != null or choice != Choice.NONE or id == driver:
		return
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	if kind == ACT_USE:
		_use(id, origin, aim)
	elif kind == ACT_ATTACK:
		match slot:
			IRON: _swing(id, origin, aim)
			SALT: _pour_salt(id, aim)
			RECORDER: _listen(id)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		if read_document(id, clue):
			_send_state()
		return
	var item := _aimed_item(id, origin, aim)
	if item != "":
		_take(id, item)
		return
	if room_reached:
		if _aims_at_woman(origin, aim, 5.0):
			_finish(Choice.FREE)
		return
	if _aims_at_wall(origin, aim):
		_strike_wall(id, WALL_BY_HAND)
		return
	var person := _aimed_person(origin, aim)
	if person != "":
		_notify(id, Story.NPCS[person][current_stage() - 1])


func _take(id: int, key: String) -> void:
	var slot: int = ITEMS[key][0]
	if slot != 0 and not slot in loadout[id]:
		if (loadout[id] as Array).size() >= loadout_limit():
			_notify(id, "Mãos cheias.")
			return
		loadout[id] = (loadout[id] as Array) + [slot]
	if key != "lanterna" and not key in taken:
		taken.append(key)
	if key == "sal":
		supplies[id][S_SALT] = SALT_CHARGES
	_play_gesture.rpc(id, &"pickup")
	if key == "radios":
		_notify_all("Rádios PX: se vocês se separarem, o outro ouve.")
	else:
		_notify(id, "Pegou %s." % ITEMS[key][2])
	_send_state()


func _swing(id: int, origin: Vector3, aim: Vector3) -> void:
	cooldown[id] = 0.8
	_play_attack.rpc(id, IRON)
	if _aims_at_woman(origin, aim, 2.8):
		threat.repel(creature_rest(Threat.IRON_REST))
		_spirit_hit.rpc(woman.position + Vector3.UP * 1.2, id)
		_push_woman()
		_notify(id, "O ferro passa por dentro dela. Ela se desfaz, por enquanto.")
	elif _aims_at_wall(origin, aim):
		_strike_wall(id, 1.0)


func _strike_wall(id: int, force: float) -> void:
	if wall_open():
		return
	if not investigation_done():
		_notify(id, "Reboco novo demais para esta casa. Ainda não sabem o que há atrás.")
		return
	wall_damage += force
	if wall_open():
		_notify_all(WALL_NOTICE)
		# Depois do aviso geral, para não ser coberto por ele.
		if driver != 0 and driver != id and "radios" in taken:
			_notify(driver, RADIO_WALL)
	else:
		_notify(id, "O reboco racha.")
	_send_state()


func _pour_salt(id: int, aim: Vector3) -> void:
	if room_reached:
		_finish(Choice.BIND)
		return
	if supplies[id][S_SALT] <= 0:
		_notify(id, "O saco está vazio. Há mais no armazém.")
		return
	cooldown[id] = 1.0
	supplies[id][S_SALT] -= 1
	var ahead := Vector3(aim.x, 0, aim.z).normalized() * 1.6
	salts.append((hunters[id] as Hunter).position + ahead)
	_salt_left.append(SALT_SECONDS)
	_play_attack.rpc(id, SALT)
	_send_state()


## O gravador ouve o que está atrás da parede.
func _listen(id: int) -> void:
	cooldown[id] = 3.0
	var hunter: Hunter = hunters[id]
	var near := Threat.in_house(hunter.position) and hunter.position.distance_to(RemansoMap.ITEM_SPOTS.gravador) > 1.0
	var gap := hunter.position.distance_to(Vector3(-28.5, 0, 17))
	if not near or gap > 14.0:
		_notify(id, "Só chiado.")
	elif gap > 6.0:
		_notify(id, "Na fita: um sussurro fraco, de algum lugar da casa.")
	else:
		_notify(id, "Na fita: duas vozes de menina, do outro lado do reboco.")


# --- progresso ---

func _stage_solved(stage: int) -> void:
	_notify_all(SOLVED[stage - 1])
	threat.wait = minf(threat.wait, 6.0)


func _update_case(delta: float) -> void:
	_step_drive_sync(delta)
	if not multiplayer.is_server() or scene != null or choice != Choice.NONE:
		return
	_update_car()
	for i in range(_salt_left.size() - 1, -1, -1):
		_salt_left[i] -= delta
		if _salt_left[i] <= 0.0:
			_salt_left.remove_at(i)
			salts.remove_at(i)
			_send_state()
	if not room_reached and wall_open() and hunters.values().any(_in_room):
		room_reached = true
		threat.mode = Threat.Mode.STALK
		threat.position = HELENA_AT
		_notify_all(ROOM_NOTICE)
		_send_state()
	if not room_reached:
		_update_woman(delta)
	_sync_wait -= delta
	if _sync_wait <= 0.0:
		_sync_wait = 0.07
		_push_woman()


func _in_room(hunter: Hunter) -> bool:
	return RemansoMap.SEWING_ROOM.has_point(Vector2(hunter.position.x, hunter.position.z)) and hunter.position.y < Threat.UPSTAIRS


func _update_woman(delta: float) -> void:
	var targets := []
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if health[id] > 0 and id != driver:
			var back := hunter.global_basis.z
			targets.append({"id": id, "at": hunter.position, "back": Vector3(back.x, 0, back.z).normalized()})
	var before := threat.mode
	var chasing := _chasing()
	var touched := threat.advance(delta, current_stage(), chasing, targets, salts, creature_pace())
	if chasing and threat.mode == Threat.Mode.CHASE and not _chase_told:
		_chase_told = true
		_notify_all(CHASE_NOTICE)
	if threat.mode != before:
		if threat.mode == Threat.Mode.VOICE:
			_notify_all(VOICE_LINES[threat.rng.randi() % VOICE_LINES.size()])
		if threat.mode != Threat.Mode.AWAY:
			_wail.rpc(threat.position)
	if touched != 0:
		threat.wait = creature_rest(threat.wait)
		creature_damage(touched, Threat.CHASE_DAMAGE if chasing else Threat.STALK_DAMAGE)
		_notify(touched, HIT_NOTICE)


func _push_woman() -> void:
	var shown := room_reached or threat.visible()
	var facing := woman.rotation.y
	for id in peer_ids:
		var offset: Vector3 = (hunters[id] as Hunter).position - threat.position
		if id != driver and offset.length() < 20.0:
			facing = atan2(-offset.x, -offset.z)
			break
	var drowned := room_reached or threat.mode in [Threat.Mode.STALK, Threat.Mode.CHASE]
	_sync_woman.rpc(threat.position, facing, shown, drowned)


@rpc("authority", "call_local", "unreliable_ordered")
func _sync_woman(at: Vector3, yaw: float, shown: bool, drowned: bool) -> void:
	Figures.set_drowned(woman, drowned)
	woman.position = at
	woman.rotation.y = yaw
	woman.visible = shown and scene == null


@rpc("authority", "call_local", "reliable")
func _wail(at: Vector3) -> void:
	_cry.position = at + Vector3.UP
	_cry.pitch_scale = 1.25
	if _cry.stream != null:
		_cry.play()


# --- o carro ---

func _update_car() -> void:
	match car_phase:
		CarPhase.BROKEN:
			if hunters.values().any(func(hunter: Hunter) -> bool: return hunter.position.z < -62.0):
				_set_car_phase(CarPhase.GONE)
		CarPhase.GONE:
			if stage_done(RETURN_STAGE) and _unseen(RemansoMap.CAR_RETURNS[1]):
				_set_car_phase(CarPhase.RETURNED)
		CarPhase.RETURNED:
			for id in peer_ids:
				if health[id] > 0 and (hunters[id] as Hunter).position.distance_to(map.car.position) < CAR_REACH:
					driver = id
					_board.rpc(id)
					_set_car_phase(CarPhase.DRIVING)
					_notify(id, GRABBED_NOTICE)
					for other in peer_ids:
						if other != id and "radios" in taken:
							_notify(other, PARTNER_TAKEN)
					return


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
	for player in _car_sounds:
		if car_phase == CarPhase.RETURNED and player.stream != null and not player.playing:
			player.play()
		elif car_phase != CarPhase.RETURNED:
			player.stop()


@rpc("authority", "call_local", "reliable")
func _board(id: int) -> void:
	driver = id
	if id == multiplayer.get_unique_id():
		_start_drive()
	else:
		_seat_hunter(hunters[id], true)


func _start_drive() -> void:
	_stop_revive()
	hud.reader.hide()
	hud.set_journal_open(false)
	hud.set_pause_open(false)
	hud.hide()
	_sync_cursor()
	_seat_hunter(local_hunter, true)
	drive = Drive.new()
	drive.rules.x = map.car.position.x
	drive.rules.z = map.car.position.z
	add_child(drive)
	drive.finished.connect(_drive_finished)
	drive.start(map)


## Tira o caçador de cena enquanto ele está no carro ou numa cena.
func _seat_hunter(hunter: Hunter, seated: bool) -> void:
	hunter.visible = not seated
	hunter.process_mode = Node.PROCESS_MODE_DISABLED if seated else Node.PROCESS_MODE_INHERIT
	for shape: CollisionShape3D in hunter.find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred(&"disabled", seated)


func _step_drive_sync(delta: float) -> void:
	if drive == null:
		return
	_sync_wait -= delta
	if not multiplayer.is_server() and _sync_wait <= 0.0:
		_sync_wait = 0.05
		_sync_drive.rpc(drive.rules.x, drive.rules.z)
	elif multiplayer.is_server() and peer_ids.size() > 1:
		_sync_drive.rpc(drive.rules.x, drive.rules.z)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _sync_drive(x: float, z: float) -> void:
	if multiplayer.get_remote_sender_id() == driver and drive == null and is_finite(x) and is_finite(z):
		map.set_car(Vector3(x, 0, z), 0.0, true)


func _drive_finished(escaped: bool) -> void:
	if multiplayer.is_server():
		_apply_drive_end(1, escaped, map.car.position.x)
	else:
		_request_drive_end.rpc_id(1, escaped, map.car.position.x)


@rpc("any_peer", "call_remote", "reliable")
func _request_drive_end(escaped: bool, x: float) -> void:
	if multiplayer.is_server():
		_apply_drive_end(multiplayer.get_remote_sender_id(), escaped, x)


func _apply_drive_end(id: int, escaped: bool, x: float) -> void:
	if id != driver or car_phase != CarPhase.DRIVING or not is_finite(x):
		return
	_leave_car.rpc(id, escaped, clampf(x, -Rules.LANE_LIMIT, Rules.LANE_LIMIT))
	_set_car_phase(CarPhase.ARRIVED)
	threat.repel(Threat.CHASE_REST)
	_notify(id, ESCAPED_NOTICE if escaped else TRANCE_NOTICE)
	if not escaped:
		damage(id, TRANCE_DAMAGE)


@rpc("authority", "call_local", "reliable")
func _leave_car(id: int, escaped: bool, x: float) -> void:
	map.set_car(Vector3(x, 0, Rules.STOP_Z), 0.0, true)
	var hunter: Hunter = hunters[id]
	_seat_hunter(hunter, false)
	hunter.position = map.car.position + Vector3(-2.4, 0.05, 0) if escaped else WAKES_AT
	hunter.rotation.y = PI * 0.5
	hunter.velocity = Vector3.ZERO
	driver = 0
	if hunter != local_hunter or drive == null:
		return
	hunter.camera.make_current()
	drive.finish()
	drive = null
	hud.show()


# --- cenas ---

func _start_scene(kind: Scenes.Kind) -> void:
	_stop_revive()
	hud.reader.hide()
	hud.set_journal_open(false)
	hud.hide()
	map.car.hide()
	woman.hide()
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, true)
	scene = Scenes.new()
	scene.kind = kind
	add_child(scene)
	if kind != Scenes.Kind.ARRIVAL:
		scene.light(map)
	scene.build(false, maxi(0, peer_ids.find(multiplayer.get_unique_id())), not _solo())
	scene.skip.held.connect(_end_scene)


func _end_scene() -> void:
	if scene == null:
		return
	var arrival := scene.kind == Scenes.Kind.ARRIVAL
	remove_child(scene)
	scene.queue_free()
	scene = null
	hud.show()
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, false)
	local_hunter.camera.make_current()
	map.car.visible = car_phase != CarPhase.GONE
	_sync_cursor()
	if arrival:
		_show_notice(ARRIVAL_NOTICE)
	elif multiplayer.is_server() and outcome == 0:
		outcome = 1
		_send_state()


func _end_intro() -> void:
	if scene != null and scene.kind == Scenes.Kind.ARRIVAL:
		_end_scene()


func _finish(picked: Choice) -> void:
	if choice != Choice.NONE:
		return
	choice = picked
	_send_state()
	_play_ending.rpc(picked)


@rpc("authority", "call_local", "reliable")
func _play_ending(picked: Choice) -> void:
	choice = picked
	_start_scene(Scenes.Kind.FREED if picked == Choice.FREE else Scenes.Kind.BOUND)


func _process(delta: float) -> void:
	super(delta)
	if scene != null:
		scene.advance(scene.elapsed + delta)
		if scene.elapsed >= scene.duration():
			_end_scene()


# --- estado ---

func _case_state() -> Dictionary:
	return {"car": car_phase, "driver": driver, "taken": taken, "wall": wall_damage, "room": room_reached,
		"salts": salts, "choice": choice}


func _apply_case_state(state: Dictionary) -> void:
	car_phase = state.get("car", CarPhase.BROKEN)
	driver = state.get("driver", 0)
	taken = state.get("taken", [])
	wall_damage = state.get("wall", 0.0)
	room_reached = state.get("room", false)
	salts = state.get("salts", [])
	choice = state.get("choice", Choice.NONE)
	_show_car()
	if wall_open() and map.sewing_wall.visible:
		map.open_sewing_room(true)
		for girl in girls:
			girl.show()
	for key: String in _props:
		(_props[key] as Node3D).visible = key == "lanterna" or not key in taken
	_show_salts()
	# O fim do anfitrião vale para quem ainda está assistindo.
	if outcome != 0 and scene != null:
		_end_scene()


func _show_salts() -> void:
	while _rings.size() > salts.size():
		_rings.pop_back().queue_free()
	while _rings.size() < salts.size():
		var torus := TorusMesh.new()
		torus.inner_radius = Threat.SALT_RADIUS - 0.09
		torus.outer_radius = Threat.SALT_RADIUS
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color("#d9d6cb")
		skin.roughness = 0.9
		ring.material_override = skin
		ring.scale.y = 0.35
		add_child(ring)
		_rings.append(ring)
	for i in range(salts.size()):
		_rings[i].position = salts[i] + Vector3.UP * 0.05


func _update_hud() -> void:
	super()
	# O aviso do sumiço só aparece para quem volta e vê a vaga vazia.
	if car_phase == CarPhase.GONE and not _missed_car and local_hunter.position.distance_to(RemansoMap.CAR_BROKEN) < 14.0:
		_missed_car = true
		_show_notice(CAR_GONE_NOTICE)


## Ao volante só o menu do Esc continua valendo aqui; nas cenas, nada.
func _input(event: InputEvent) -> void:
	if drive == null and scene == null:
		super(event)
	elif drive != null and event.is_action_pressed("ui_cancel"):
		var open := not pause_menu.visible
		hud.visible = open
		_set_pause_open(open)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if drive == null and scene == null:
		super(event)


func _case_journal() -> Array:
	var goal := "Quem é a mulher da estrada? Leiam, grifem e preencham a ficha."
	if choice != Choice.NONE or outcome != 0:
		goal = _result_text(outcome == 1) if outcome != 0 else "Amanhece."
	elif room_reached:
		goal = "Contem a verdade a ela, ou fechem o círculo de sal."
	elif wall_open():
		goal = "Entrem no quarto de costura."
	elif investigation_done() and car_phase == CarPhase.ARRIVED:
		goal = "Derrubem a parede do quarto que a cidade fechou."
	elif stage_done(RETURN_STAGE) and car_phase == CarPhase.RETURNED:
		goal = "Ouvem um motor ligado ao norte da cidade."
	elif investigation_done():
		goal = "A ficha confere. Procurem o carro."
	return ["DIÁRIO DE CAMPO\n%s • %s\n\n%s" % [CASE_TITLE, CASE_LOCATION, goal], "", "", goal]


## O carro fica onde quebrou, diante do casarão.
func _defeat_spot() -> Dictionary:
	return {"at": RemansoMap.CAR_BROKEN + Vector3.UP * 0.02, "yaw": PI, "hidden": [map.car, woman]}


func _result_text(won: bool) -> String:
	if not won:
		return DEFEAT_SOLO if _solo() else DEFEAT
	return VICTORY_BIND if choice == Choice.BIND else VICTORY_FREE
