## Caso 6 — A Lua do Curtume. Investigar a vila antes da lua alta, segurar o cerco
## na igreja, fundir a prata e acertar, no curtume, o lobo que mordeu.
## O anfitrião decide tudo. Roteiro em docs/casos/CASO_6_LOBISOMEM.md.
extends "res://scripts/cases/sheet_case.gd"

const LoboMap := preload("res://scripts/cases/lobo_map.gd")
const Story := preload("res://scripts/cases/lobo_story.gd")
const Threat := preload("res://scripts/cases/lobo_threat.gd")
const Scenes := preload("res://scripts/cases/lobo_scenes.gd")
const Figures := preload("res://scripts/creatures/curtume_figures.gd")

enum Phase { INVESTIGATE, SIEGE, HUNT, DONE }
enum Ending { NONE, CURED, KILLED }

const CASE_ID := "case_06_lobisomem"
const CASE_TITLE := "A Lua do Curtume"
const CASE_LOCATION := "Barro Preto"
const SHOTGUN := 2
const IRON := 3
const SALT := 4
const LAMP := 6
const UV := 7
const CHALK := 8
const ITEM_NAMES := {SHOTGUN: "a espingarda", IRON: "a barra de ferro", SALT: "o sal", LAMP: "a lanterna",
	UV: "a lanterna UV", CHALK: "o giz ritual"}
const ITEM_HINTS := {SHOTGUN: "Sal atordoa. Com bala de prata, mata.", IRON: "Afasta por instantes.",
	SALT: "Linha no chão que a fera não atravessa.", LAMP: "Luz comum.", UV: "Mostra sangue lavado.",
	CHALK: "Sela uma entrada por um tempo."}
## Índice das cargas de sal em `supplies`.
const S_SALT := 1
const SALT_CHARGES := 3
const SALT_SECONDS := 14.0
## Segundos até a lua ficar no alto, a duração do cerco e a da caçada.
const MOONRISE := 900.0
const SIEGE_SECONDS := 90.0
const DAWN_SECONDS := 480.0
const SIEGE_RATE := 8.0
const CHALK_SECONDS := 14.0
const SALT_SEAL_SECONDS := 8.0
const BRACE := 25.0
const ARRIVAL_NOTICE := "Nenhuma janela se abre. A lua está nascendo atrás da serra."
const MOON_NOTICE := "A lua está quase no alto."
const SIEGE_NOTICE := "O sino toca. A vila se tranca; os sem casa estão na igreja."
const PULL_NOTICE := "Vocês correm para dentro da igreja e travam a porta."
const HUNT_NOTICE := "Silêncio. Dois uivos descem para o curtume."
const LATE_NOTICE := "O céu começa a clarear."
const BREACH_NOTICE := "A %s cede. Gritos lá dentro."
const HIT_NOTICE := "Garras. O casaco se abre e o sangue esquenta."
const BREATH_LINES := [
	"Algo respira bem atrás de você.",
	"Unhas riscam a madeira, perto.",
	"Um rosnado baixo, do lado de fora da luz.",
]
const SOLVED := [
	"Agora vocês sabem com o que lidam.",
	"A ficha confere. Há alguém na vila que sabe o que é.",
	"A ficha fecha. O sino pode tocar quando vocês quiserem.",
]
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\n[E] examina, pega, conversa, funde e escora · Q: equipamento · F lanterna\nClique usa o item · lanterna UV: sangue lavado · giz e sal: selam entradas\nferro: espanta · espingarda: sal atordoa, prata mata · R recarrega\nTab/J dossiê e ficha · Esc abrir ou fechar este menu"
const VICTORY_CURED := "O lobo velho caiu: era %s. %s acorda sem lembrar da noite, e ninguém na vila vai contar.\nNa forja, sob a cinza, um selo VF-17."
const VICTORY_KILLED := "A prata achou o lobo novo: era %s, que não sabia de nada. %s, que mordeu, sumiu na mata até a próxima lua.\nNa forja, sob a cinza, um selo VF-17."
const DEFEAT := "Os caçadores não voltaram. De manhã, a vila varre a rua e não fala no assunto."
const DEFEAT_DAWN := "A lua passou. A caçada terminou antes da sua, e Barro Preto tem um a menos."

## Liga a cena da estrada antes do caso (o menu liga; os testes não).
var intro := false
var story: Story
var map: LoboMap
var threat := Threat.new()
var scene: Scenes
var phase := Phase.INVESTIGATE
var night := 0.0
var siege_left := SIEGE_SECONDS
var hunt_left := DAWN_SECONDS
var integrity: Array = [100.0, 100.0, 100.0]
var seal: Array = [0.0, 0.0, 0.0]
var lost: Array = []
var pieces: Array = []
var forged := 0
var rounds := 0
var ending := Ending.NONE
var salts: Array = []
## Quem está com a lanterna UV acesa (só o anfitrião confia nisto).
var uv_on: Dictionary = {}
var _salt_left: Array = []
var _rings: Array[MeshInstance3D] = []
## A fera da vila (sem marca) e, na caçada, os dois do curtume.
var stalker: Node3D
var elder_wolf: Node3D
var young_wolf: Node3D
var beasts: Array = []
var _howl: AudioStreamPlayer3D
var _stare := 0.0
var _sync_wait := 0.0
var _state_wait := 0.0
var _moon_warned := false
var _dawn_warned := false
var _uv_sent := false
var _shown_phase := Phase.INVESTIGATE


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [SHOTGUN, IRON, SALT, LAMP, UV, CHALK]


## [cartuchos de sal na arma, linhas de sal, -, bolso]
func starting_supplies() -> Array:
	return [ShotgunAmmo.CHAMBER, SALT_CHARGES, 0, spare_shells()]


func item_name(slot: int) -> String:
	return ITEM_NAMES.get(slot, str(slot))


func item_hint(slot: int) -> String:
	return ITEM_HINTS.get(slot, "")


func _item_note(slot: int) -> String:
	if slot == SALT:
		return "Linhas: %d" % supplies[multiplayer.get_unique_id()][S_SALT]
	if slot == SHOTGUN and rounds > 0:
		return "Prata: %d" % rounds
	return ""


func documents() -> Array:
	return story.documents if story != null else []


func sheet_stages() -> Array:
	return story.sheet


func stage_titles() -> Array:
	return Story.STAGE_TITLES


func _threat_position() -> Vector3:
	var at := local_hunter.position
	var best := Vector3(0, -100, 0)
	for wolf: Node3D in [stalker, elder_wolf, young_wolf]:
		if wolf != null and wolf.visible and wolf.position.distance_to(at) < best.distance_to(at):
			best = wolf.position
	return best


func _pose_allowed(at: Vector3) -> bool:
	return LoboMap.LIMITS.has_point(Vector2(at.x, at.z)) and absf(at.y) <= 4.0


func _refill(id: int, bag: Array) -> void:
	var items: Array = supplies[id]
	if SALT in bag:
		items[S_SALT] = SALT_CHARGES
	if SHOTGUN in bag:
		items[0] = ShotgunAmmo.CHAMBER
		items[3] = spare_shells()


# --- montagem ---

func _build_case() -> void:
	story = Story.new(case_seed)
	map = LoboMap.new()
	map.name = "Map"
	add_child(map)
	threat.rng.seed = case_seed + 6
	stalker = Figures.wolf()
	elder_wolf = Figures.wolf(story.elder)
	young_wolf = Figures.wolf(story.young)
	for wolf: Node3D in [stalker, elder_wolf, young_wolf]:
		wolf.hide()
		add_child(wolf)
	_howl = Audio.spatial(self, Audio.clip("res://assets/audio/ghost.ogg"), -4.0, 80.0, Vector3.ZERO, &"Ghost")


func _after_ready() -> void:
	for hunter: Hunter in hunters.values():
		hunter.rotation.y = 0.0
	for i in range(map.OPENINGS.size()):
		map.set_opening(i, 0.0, false)
	map.set_church_locked(false)
	hud.set_field_guide(FIELD_GUIDE)
	hud.resume_requested.connect(func() -> void: hud.visible = scene == null)
	if intro:
		_start_scene(Scenes.Kind.ARRIVAL)
	else:
		_show_notice(ARRIVAL_NOTICE)


# --- lanterna UV ---

func _sync_hands() -> void:
	super()
	_set_uv()


func _set_uv() -> void:
	if local_hunter == null or local_hunter.equipment_view == null:
		return
	var on := kit == UV and not local_hunter.downed
	local_hunter.uv_lamp.visible = on
	local_hunter.equipment_view.set_uv_flashlight(on)
	if on == _uv_sent:
		return
	_uv_sent = on
	if multiplayer.is_server():
		uv_on[1] = on
		if peer_ids.size() > 1:
			_show_uv.rpc(1, on)
	else:
		_request_uv.rpc_id(1, on)


@rpc("any_peer", "call_remote", "reliable")
func _request_uv(on: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and hunters.has(id):
		uv_on[id] = on
		(hunters[id] as Hunter).uv_lamp.visible = on


@rpc("authority", "call_remote", "reliable")
func _show_uv(id: int, on: bool) -> void:
	(hunters[id] as Hunter).uv_lamp.visible = on


## Cada mancha só aparece dentro do facho de alguma lanterna UV acesa.
func _reveal_traces() -> void:
	for entry: Dictionary in map.uv_traces:
		var shown := false
		for hunter: Hunter in hunters.values():
			if not hunter.uv_lamp.visible or hunter.downed:
				continue
			var offset: Vector3 = entry.at - hunter.head.global_position
			if offset.length() < 8.0 and (-hunter.head.global_basis.z).dot(offset.normalized()) > 0.86:
				shown = true
		(entry.node as Node3D).visible = shown


# --- mira ---

func _aimed_clue(id: int, origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	for i in range(map.clue_points.size()):
		if i in Story.UV_DOCUMENTS and not uv_on.get(id, false):
			continue
		if _aims_at(origin, aim, map.clue_points[i], 2.8, 0.55):
			var offset := map.clue_points[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


func _aimed_silver(origin: Vector3, aim: Vector3) -> int:
	for i in range(map.SILVER_SPOTS.size()):
		if not i in pieces and _aims_at(origin, aim, map.SILVER_SPOTS[i], 2.6, 0.45):
			return i
	return -1


func _aimed_person(origin: Vector3, aim: Vector3) -> String:
	for id: String in map.npcs:
		var figure: Node3D = map.npcs[id]
		if figure.visible and _aims_at(origin, aim, figure.position + Vector3.UP * (Figures.HEIGHTS[id] * 0.82), 3.2, 0.55):
			return id
	return ""


## Abertura da igreja sob a mira, vista de dentro.
func _aimed_opening(origin: Vector3, aim: Vector3) -> int:
	if not LoboMap.CHURCH.has_point(Vector2(origin.x, origin.z)):
		return -1
	for i in range(map.OPENINGS.size()):
		var at: Vector3 = map.OPENINGS[i].at
		var inward := (Vector3(0, 0, -61) - at).normalized() * 0.45
		if _aims_at(origin, aim, at + inward + Vector3.UP * 1.4, 3.6, 1.2):
			return i
	return -1


func _aims_at_bell(origin: Vector3, aim: Vector3) -> bool:
	return phase == Phase.INVESTIGATE and _aims_at(origin, aim, LoboMap.BELL_AT, 3.0, 0.6)


func _aims_at_forge(origin: Vector3, aim: Vector3) -> bool:
	return _aims_at(origin, aim, LoboMap.FORGE_AT, 2.8, 0.8)


## O lobo do curtume na linha da mira: 1 o velho, 2 o novo, 0 nenhum.
func _aimed_beast(origin: Vector3, aim: Vector3, reach := 24.0) -> int:
	var best := 0
	var depth := INF
	var wolves := [elder_wolf, young_wolf]
	for i in range(2):
		var wolf: Node3D = wolves[i]
		if wolf.visible and _aims_at(origin, aim, wolf.position + Vector3.UP * 1.25, reach, 0.75):
			var gap := origin.distance_to(wolf.position)
			if gap < depth:
				depth = gap
				best = i + 1
	return best


func _case_prompt() -> String:
	if scene != null:
		return ""
	var id := multiplayer.get_unique_id()
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var clue := _aimed_clue(id, origin, aim)
	if clue >= 0:
		return "[E] Examinar: %s" % story.documents[clue].name
	var silver := _aimed_silver(origin, aim)
	if silver >= 0:
		return "[E] Pegar %s" % LoboMap.SILVER_NAMES[silver]
	if _aims_at_forge(origin, aim):
		return "[E] Fundir a prata" if pieces.size() > forged else "[E] Forja: falta prata"
	if _aims_at_bell(origin, aim) and investigation_done():
		return "[E] Tocar o sino"
	if phase == Phase.SIEGE:
		var opening := _aimed_opening(origin, aim)
		if opening >= 0:
			if kit == CHALK:
				return "[Clique] Riscar giz na %s" % map.OPENINGS[opening].name
			if kit == SALT:
				return "[Clique] Sal na %s" % map.OPENINGS[opening].name
			return "[E] Escorar a %s" % map.OPENINGS[opening].name
	return "[E] Conversar" if _aimed_person(origin, aim) != "" else ""


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if scene != null or ending != Ending.NONE:
		return
	var origin: Vector3 = (hunters[id] as Hunter).head.global_position
	if kind == ACT_USE:
		_use(id, origin, aim)
	elif kind == ACT_ATTACK:
		match slot:
			SHOTGUN: _shoot(id, origin, aim)
			IRON: _swing(id, origin, aim)
			SALT: _pour_salt(id, origin, aim)
			CHALK: _chalk_seal(id, origin, aim)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var clue := _aimed_clue(id, origin, aim)
	if clue >= 0:
		if read_document(id, clue):
			_send_state()
		return
	var silver := _aimed_silver(origin, aim)
	if silver >= 0:
		pieces.append(silver)
		_play_gesture.rpc(id, &"pickup")
		_notify_all("Prata recolhida: %s." % LoboMap.SILVER_NAMES[silver])
		_send_state()
		return
	if _aims_at_forge(origin, aim):
		if pieces.size() > forged:
			rounds += pieces.size() - forged
			forged = pieces.size()
			_play_gesture.rpc(id, &"pickup")
			_notify_all("A prata escorre no molde. Balas de prata: %d." % rounds)
			_send_state()
		return
	if _aims_at_bell(origin, aim) and investigation_done():
		_begin_siege()
		return
	if phase == Phase.SIEGE:
		var opening := _aimed_opening(origin, aim)
		if opening >= 0:
			if cooldown[id] <= 0.0 and integrity[opening] < 100.0:
				cooldown[id] = 1.5
				integrity[opening] = minf(100.0, integrity[opening] + BRACE)
				_play_gesture.rpc(id, &"pickup")
				_send_state()
			return
	var person := _aimed_person(origin, aim)
	if person != "":
		_notify(id, story.line(person, current_stage()))


func _shoot(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	var silver := phase == Phase.HUNT and rounds > 0
	if not silver and items[0] <= 0:
		_notify(id, ShotgunAmmo.DRY_NOTICE if items[3] == 0 else "Arma vazia. [R] recarrega.")
		_play_gesture.rpc(id, &"dry")
		return
	cooldown[id] = 0.9
	_play_attack.rpc(id, SHOTGUN)
	if silver:
		rounds -= 1
		var hit := _aimed_beast(origin, aim)
		if hit == 0:
			_notify(id, "A prata passou ao lado. Restam %d." % rounds)
			_send_state()
		else:
			_finish(Ending.CURED if hit == 1 else Ending.KILLED)
		return
	items[0] -= 1
	if phase == Phase.HUNT:
		var struck := _aimed_beast(origin, aim, 16.0)
		if struck != 0:
			beasts[struck - 1].stagger(4.0)
			_spirit_hit.rpc(((elder_wolf if struck == 1 else young_wolf) as Node3D).position + Vector3.UP * 1.4, id)
	elif phase == Phase.SIEGE:
		var opening := _aimed_opening(origin, aim)
		if opening >= 0 and opening == threat.opening and threat.at_opening:
			threat.leave_opening(creature_rest(5.0))
			_notify(id, "O sal a acerta pela fresta. Ela larga a %s." % map.OPENINGS[opening].name)
	elif stalker.visible and _aims_at(origin, aim, stalker.position + Vector3.UP * 1.3, 18.0, 0.9):
		threat.repel(creature_rest(20.0))
		_spirit_hit.rpc(stalker.position + Vector3.UP * 1.4, id)
	_send_state()


func _swing(id: int, origin: Vector3, aim: Vector3) -> void:
	cooldown[id] = 0.8
	_play_attack.rpc(id, IRON)
	if phase == Phase.HUNT:
		var struck := _aimed_beast(origin, aim, 2.8)
		if struck != 0:
			beasts[struck - 1].stagger(3.0)
	elif phase == Phase.SIEGE:
		var opening := _aimed_opening(origin, aim)
		if opening >= 0 and opening == threat.opening and threat.at_opening:
			threat.leave_opening(creature_rest(5.0))
	elif stalker.visible and _aims_at(origin, aim, stalker.position + Vector3.UP * 1.3, 2.8, 0.9):
		threat.repel(creature_rest(25.0))


func _pour_salt(id: int, origin: Vector3, aim: Vector3) -> void:
	if supplies[id][S_SALT] <= 0:
		_notify(id, "O saco está vazio. Há mais no porta-malas.")
		return
	cooldown[id] = 1.0
	supplies[id][S_SALT] -= 1
	_play_attack.rpc(id, SALT)
	var opening := _aimed_opening(origin, aim) if phase == Phase.SIEGE else -1
	if opening >= 0:
		seal[opening] = maxf(seal[opening], SALT_SEAL_SECONDS)
	else:
		var ahead := Vector3(aim.x, 0, aim.z).normalized() * 1.6
		salts.append((hunters[id] as Hunter).position * Vector3(1, 0, 1) + ahead)
		_salt_left.append(SALT_SECONDS)
	_send_state()


func _chalk_seal(id: int, origin: Vector3, aim: Vector3) -> void:
	var opening := _aimed_opening(origin, aim)
	if opening < 0 or phase != Phase.SIEGE:
		_notify(id, "O giz pede uma soleira.")
		return
	cooldown[id] = 2.5
	seal[opening] = CHALK_SECONDS
	_chalk_gesture.rpc(id)
	_send_state()


@rpc("authority", "call_local", "reliable")
func _chalk_gesture(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.play_chalk()
	else:
		hunter.play_gesture(&"chalk")


# --- progresso e fases ---

func _stage_solved(stage: int) -> void:
	_notify_all(SOLVED[stage - 1])
	threat.wait = minf(threat.wait, 6.0)


func _begin_siege() -> void:
	if phase != Phase.INVESTIGATE:
		return
	phase = Phase.SIEGE
	siege_left = SIEGE_SECONDS
	integrity = [100.0, 100.0, 100.0]
	threat.start_siege()
	_howl_at.rpc(threat.position, 0.55)
	_notify_all(SIEGE_NOTICE)
	for i in range(peer_ids.size()):
		var id := peer_ids[i]
		var at: Vector3 = (hunters[id] as Hunter).position
		if not LoboMap.CHURCH.grow(-0.6).has_point(Vector2(at.x, at.z)):
			_warp.rpc(id, Vector3(-0.8 + i * 1.6, 0.06, -60.5))
			_notify(id, PULL_NOTICE)
	_send_state()


## A posição é de cada jogador; só o começo do cerco o leva para dentro.
@rpc("authority", "call_local", "reliable")
func _warp(id: int, at: Vector3) -> void:
	var hunter: Hunter = hunters[id]
	hunter.position = at
	hunter.velocity = Vector3.ZERO


func _update_siege(delta: float) -> void:
	siege_left -= delta
	var pace := creature_pace()
	threat.siege(delta, pace)
	for i in range(3):
		seal[i] = maxf(0.0, seal[i] - delta)
	var at := threat.opening
	if threat.at_opening:
		if seal[at] > 0.0:
			if seal[at] < CHALK_SECONDS - 3.0:
				threat.leave_opening(1.0)
		else:
			integrity[at] = maxf(0.0, integrity[at] - SIEGE_RATE * pace * delta)
			if integrity[at] <= 0.0:
				_breach(at)
	if siege_left <= 0.0:
		_begin_hunt()


func _breach(opening: int) -> void:
	for refugee: String in LoboMap.REFUGEES:
		if not refugee in lost:
			lost.append(refugee)
			break
	integrity[opening] = 35.0
	_howl_at.rpc(map.OPENINGS[opening].outside, 0.8)
	_notify_all(BREACH_NOTICE % map.OPENINGS[opening].name)
	for id in peer_ids:
		if health[id] > 0 and (hunters[id] as Hunter).position.distance_to(map.OPENINGS[opening].at) < 4.0:
			creature_damage(id, Threat.SIEGE_DAMAGE)
			_notify(id, HIT_NOTICE)
	threat.leave_opening(creature_rest(5.0))
	_send_state()


func _begin_hunt() -> void:
	phase = Phase.HUNT
	hunt_left = DAWN_SECONDS
	seal = [0.0, 0.0, 0.0]
	threat.repel(9999.0)
	var spots := [Vector3(-19, 0, -67), Vector3(-25, 0, -69)]
	if threat.rng.randf() < 0.5:
		spots.reverse()
	beasts = [Threat.Beast.new(spots[0]), Threat.Beast.new(spots[1])]
	_howl_at.rpc(Vector3(-22, 0, -66), 0.65)
	_notify_all(HUNT_NOTICE)
	_send_state()


func _update_hunt(delta: float) -> void:
	hunt_left -= delta
	var targets := _targets()
	for beast in beasts:
		var touched: int = beast.advance(delta, targets, salts, threat.rng, creature_pace())
		if touched != 0:
			beast.rest = creature_rest(beast.rest)
			creature_damage(touched, Threat.HUNT_DAMAGE)
			_notify(touched, HIT_NOTICE)
	if not _dawn_warned and hunt_left < 90.0:
		_dawn_warned = true
		_notify_all(LATE_NOTICE)
	if hunt_left <= 0.0 and outcome == 0:
		outcome = -1
		_send_state()


func _targets() -> Array:
	var targets := []
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if health[id] > 0:
			var back := hunter.global_basis.z
			targets.append({"id": id, "at": hunter.position * Vector3(1, 0, 1), "back": Vector3(back.x, 0, back.z).normalized()})
	return targets


func _update_stalker(delta: float) -> void:
	var before := threat.mode
	var targets := _targets()
	var touched := threat.stalk(delta, current_stage() if not found_docs.is_empty() else 0, targets, salts, creature_pace()) \
		if not found_docs.is_empty() else 0
	# Encarado de longe, o vulto se desfaz.
	_stare = _stare + delta if threat.mode == Threat.Mode.SIGN and _stared_at(threat.position) else 0.0
	if _stare > 0.8:
		threat.repel(threat.rng.randf_range(24.0, 40.0))
	if threat.mode != before:
		if threat.mode == Threat.Mode.BREATH:
			_notify_all(BREATH_LINES[threat.rng.randi() % BREATH_LINES.size()])
		if threat.mode != Threat.Mode.AWAY:
			_howl_at.rpc(threat.position, 0.7 if threat.mode == Threat.Mode.SIGN else 0.5)
	if touched != 0:
		threat.wait = creature_rest(threat.wait)
		creature_damage(touched, Threat.STALK_DAMAGE)
		_notify(touched, HIT_NOTICE)


func _stared_at(at: Vector3) -> bool:
	for hunter: Hunter in hunters.values():
		var offset: Vector3 = at + Vector3.UP * 1.4 - hunter.head.global_position
		if (-hunter.head.global_basis.z).dot(offset.normalized()) > 0.985:
			return true
	return false


func _update_case(delta: float) -> void:
	if scene == null:
		_reveal_traces()
		_show_sky()
	if not multiplayer.is_server() or scene != null or ending != Ending.NONE:
		return
	for i in range(_salt_left.size() - 1, -1, -1):
		_salt_left[i] -= delta
		if _salt_left[i] <= 0.0:
			_salt_left.remove_at(i)
			salts.remove_at(i)
			_send_state()
	match phase:
		Phase.INVESTIGATE:
			night += delta
			if not _moon_warned and night > MOONRISE - 90.0:
				_moon_warned = true
				_notify_all(MOON_NOTICE)
			if night >= MOONRISE:
				_begin_siege()
			else:
				_update_stalker(delta)
		Phase.SIEGE:
			_update_siege(delta)
		Phase.HUNT:
			_update_hunt(delta)
	if outcome != 0:
		return
	_sync_wait -= delta
	if _sync_wait <= 0.0:
		_sync_wait = 0.06
		_push_wolves()
	_state_wait -= delta
	if _state_wait <= 0.0:
		_state_wait = 0.5
		_send_state()


func _show_sky() -> void:
	if phase == Phase.HUNT or phase == Phase.DONE:
		map.set_moon(1.0, clampf(1.0 - hunt_left / DAWN_SECONDS, 0.001, 1.0))
	else:
		map.set_moon(clampf(night / MOONRISE, 0.0, 1.0) if phase == Phase.INVESTIGATE else 1.0, 0.0)


func _push_wolves() -> void:
	var at := [threat.position, Vector3.ZERO, Vector3.ZERO]
	var shown := [phase == Phase.SIEGE or (phase == Phase.INVESTIGATE and threat.visible()), phase == Phase.HUNT, phase == Phase.HUNT]
	if phase == Phase.HUNT:
		at[1] = beasts[0].position
		at[2] = beasts[1].position
	var facing := []
	var people := _targets()
	for i in range(3):
		var look := 0.0
		var best := INF
		for target: Dictionary in people:
			var offset: Vector3 = target.at - at[i]
			if offset.length() < best:
				best = offset.length()
				look = atan2(-offset.x, -offset.z)
		if phase == Phase.SIEGE and i == 0:
			var toward: Vector3 = Vector3(0, 0, -61) - at[0]
			look = atan2(-toward.x, -toward.z)
		facing.append(look)
	_sync_wolves.rpc(at, facing, shown)


@rpc("authority", "call_local", "unreliable_ordered")
func _sync_wolves(at: Array, facing: Array, shown: Array) -> void:
	var wolves := [stalker, elder_wolf, young_wolf]
	for i in range(3):
		var wolf: Node3D = wolves[i]
		wolf.position = at[i]
		wolf.rotation.y = facing[i]
		wolf.visible = shown[i] and scene == null


@rpc("authority", "call_local", "reliable")
func _howl_at(at: Vector3, pitch: float) -> void:
	_howl.position = at + Vector3.UP * 1.5
	_howl.pitch_scale = pitch
	if _howl.stream != null:
		_howl.play()


# --- final e cenas ---

func _finish(picked: Ending) -> void:
	if ending != Ending.NONE:
		return
	ending = picked
	phase = Phase.DONE
	_send_state()
	_play_ending.rpc(picked)


@rpc("authority", "call_local", "reliable")
func _play_ending(picked: Ending) -> void:
	ending = picked
	_start_scene(Scenes.Kind.CURED if picked == Ending.CURED else Scenes.Kind.KILLED)


func _start_scene(kind: Scenes.Kind) -> void:
	_stop_revive()
	hud.reader.hide()
	hud.set_journal_open(false)
	hud.hide()
	_show_parked_car(false)
	for wolf: Node3D in [stalker, elder_wolf, young_wolf]:
		wolf.hide()
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, true)
	scene = Scenes.new()
	scene.kind = kind
	scene.bitten = story.young
	add_child(scene)
	if kind != Scenes.Kind.ARRIVAL:
		scene.light(map)
	scene.build(false, maxi(0, peer_ids.find(multiplayer.get_unique_id())), not _solo())
	scene.skip.held.connect(_end_scene)


func _show_parked_car(shown: bool) -> void:
	var parked := map.get_node_or_null("maverick_v8_gt") as Node3D
	if parked != null:
		parked.visible = shown
	trunk_case.visible = shown


## Tira o caçador de cena enquanto dura o filme.
func _seat_hunter(hunter: Hunter, seated: bool) -> void:
	hunter.visible = not seated
	hunter.process_mode = Node.PROCESS_MODE_DISABLED if seated else Node.PROCESS_MODE_INHERIT


func _end_scene() -> void:
	if scene == null:
		return
	var arrival := scene.kind == Scenes.Kind.ARRIVAL
	remove_child(scene)
	scene.queue_free()
	scene = null
	hud.show()
	_show_parked_car(true)
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, false)
	local_hunter.camera.make_current()
	_sync_cursor()
	if arrival:
		_show_notice(ARRIVAL_NOTICE)
	elif multiplayer.is_server() and outcome == 0:
		outcome = 1
		_send_state()


func _end_intro() -> void:
	if scene != null and scene.kind == Scenes.Kind.ARRIVAL:
		_end_scene()


func _process(delta: float) -> void:
	super(delta)
	map.follow(local_hunter.camera.global_position)
	# Os moradores respiram e viram a cabeça.
	for figure: Node3D in map.npcs.values():
		if figure.visible and figure.has_meta(&"rig"):
			figure.get_meta(&"rig").animate(delta, 0.0)
	if scene != null:
		scene.advance(scene.elapsed + delta)
		if scene.elapsed >= scene.duration():
			_end_scene()


func _input(event: InputEvent) -> void:
	if scene == null:
		super(event)


func _unhandled_input(event: InputEvent) -> void:
	if scene == null:
		super(event)


# --- estado ---

func _case_state() -> Dictionary:
	return {"phase": phase, "night": night, "siege": siege_left, "hunt": hunt_left, "integrity": integrity, "seal": seal,
		"lost": lost, "pieces": pieces, "forged": forged, "rounds": rounds, "ending": ending, "salts": salts}


func _apply_case_state(state: Dictionary) -> void:
	phase = state.get("phase", Phase.INVESTIGATE)
	night = state.get("night", 0.0)
	siege_left = state.get("siege", SIEGE_SECONDS)
	hunt_left = state.get("hunt", DAWN_SECONDS)
	integrity = state.get("integrity", [100.0, 100.0, 100.0])
	seal = state.get("seal", [0.0, 0.0, 0.0])
	lost = state.get("lost", [])
	pieces = state.get("pieces", [])
	forged = state.get("forged", 0)
	rounds = state.get("rounds", 0)
	ending = state.get("ending", Ending.NONE)
	salts = state.get("salts", [])
	for i in range(3):
		map.set_opening(i, integrity[i] if phase == Phase.SIEGE else 0.0, phase == Phase.SIEGE and seal[i] > 0.0)
	if _shown_phase != phase:
		_shown_phase = phase
		map.set_church_locked(phase == Phase.SIEGE)
		# No cerco os oito somem: cada um se tranca onde ninguém vê.
		for id: String in Story.ids():
			(map.npcs[id] as Node3D).visible = phase == Phase.INVESTIGATE
	for refugee: String in lost:
		(map.npcs[refugee] as Node3D).hide()
	for i in range(map.silver_nodes.size()):
		map.silver_nodes[i].visible = not i in pieces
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


func _case_journal() -> Array:
	var goal := "Há um lobo em Barro Preto. Leiam, grifem e preencham a ficha antes da lua alta."
	if outcome != 0:
		goal = _result_text(outcome == 1)
	elif ending != Ending.NONE:
		goal = "Amanhece."
	elif phase == Phase.SIEGE:
		goal = "Segurem a porta e as duas janelas da igreja."
	elif phase == Phase.HUNT:
		goal = "Os dois estão no curtume. Prata na forja; acertem quem mordeu."
	elif investigation_done():
		goal = "A ficha confere. Há prata pela vila, e o sino está na frente da igreja."
	var tally := "Prata achada: %d · balas: %d" % [pieces.size(), rounds]
	return ["DIÁRIO DE CAMPO\n%s • %s\n\n%s\n\n%s" % [CASE_TITLE, CASE_LOCATION, goal, tally], "", "", goal]


func _result_text(won: bool) -> String:
	if not won:
		return DEFEAT_DAWN if hunt_left <= 0.0 else DEFEAT
	var elder := story.name_of(story.elder)
	var young := story.name_of(story.young)
	if ending == Ending.KILLED:
		return VICTORY_KILLED % [young, elder]
	return VICTORY_CURED % [elder, young]
