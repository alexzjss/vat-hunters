## Caso 7 — O Espantalho. Uma vila em festa, quatro espantalhos que caçam quando
## ninguém olha, um quinto que tenta ajudar e uma figueira para queimar.
## O anfitrião decide tudo. Roteiro em docs/casos/CASO_7_ESPANTALHO.md.
extends "res://scripts/cases/sheet_case.gd"

const VilaMap := preload("res://scripts/cases/vila_map.gd")
const Story := preload("res://scripts/cases/vila_story.gd")
const Threat := preload("res://scripts/cases/vila_threat.gd")
const Scenes := preload("res://scripts/cases/vila_scenes.gd")
const Figures := preload("res://scripts/creatures/vila_figures.gd")

const CASE_ID := "case_07_espantalho"
const CASE_TITLE := "O Espantalho"
const CASE_LOCATION := "Vila Restolho"
const EMF := 1
const SHOTGUN := 2
const IRON := 3
const SALT := 4
const FUEL := 5
const LAMP := 6
const SICKLE := 18
## [cartuchos na arma, linhas de sal, cargas de querosene, cartuchos no bolso].
const S_LOADED := 0
const S_SALT := 1
const S_FUEL := 2
const S_POCKET := 3
const SALT_CHARGES := 3
const FUEL_STOCK := 6
const SALT_SECONDS := 12.0
const RING_SECONDS := 12.0
const RING_RADIUS := 2.6
const POUR_SECONDS := 3.0
const LIGHT_SECONDS := 2.0
const BURN_SECONDS := 40.0
## Cortar as cordas do parceiro, com foice ou na mão, e soltar-se sozinho.
const CUT_SECONDS := 2.0
const UNTIE_SECONDS := 6.0
const STRUGGLE_SECONDS := 10.0
const VISIT_EVERY := 14.0
const VISIT_STAY := 4.0
## Depois da primeira captura, o aliado aparece para cortar.
const ALLY_RESCUE_SECONDS := 9.0
const ROOT_REACH := 2.6
const ITEM_INFO := {
	EMF: ["leitor EMF", "Reage a espantalho; todos dão a mesma leitura"],
	SHOTGUN: ["espingarda de sal", "Derruba por alguns segundos"],
	IRON: ["barra de ferro", "Derruba de perto"],
	SALT: ["sal grosso", "Linha no chão que não cruzam"],
	FUEL: ["galão de querosene e isqueiro", "Fogo: nas raízes ou em anel no chão"],
	LAMP: ["lanterna", "Ilumina o milharal"],
	SICKLE: ["foice", "Corta corda num instante e abre caminho"],
}
const ARRIVAL_NOTICE := "A festa está posta. Os itens estão no porta-malas."
const SCARE_NOTICE := "Palha roça a sua nuca. Quando você se vira, não há nada."
const BOUND_SOLO := "Cordas. Você está num poste, no meio do milho. Segure [E] para forçar, e pare quando ele vier."
const BOUND_DUO := "Cordas. Você está num poste, no meio do milho. O parceiro precisa cortar."
const PARTNER_BOUND := "Seu parceiro sumiu no milharal."
const ALLY_CUTS := "Ele chega, de cabeça baixa, e fica ali montando guarda. Quando você vê, as cordas estão cortadas."
const CUT_NOTICE := "As cordas caem."
const SOLVED := [
	"A vila sorri para vocês. Ninguém vai embora antes da fogueira.",
	"Ele tem nome. Em algum lugar do milharal, uma cabeça de saco se vira.",
	"A ficha fecha. No pomar, os figos caem de uma vez.",
]
const SOAKED := "A raiz bebe o querosene."
const SIEGE_NOTICE := "O fogo pega. Entre os troncos secos, o milho começa a se mexer."
const SMOTHER_NOTICE := "Uma raiz apagou. Encharquem de novo."
const NO_FUEL := "O galão está vazio. Há mais no porta-malas."
const NEED_FUEL := "Isso pede o galão de querosene, do porta-malas."
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\n[E] examina, conversa, aceita · segure [E]: cortar cordas, encharcar e acender\nQ: equipamento · F lanterna · R recarrega\nClique usa o item · sal: linha no chão · querosene: anel de fogo\nTab/J dossiê e ficha · Esc abrir ou fechar este menu"
const VICTORY := "A figueira queimou até a última raiz. Os cinco pararam onde estavam, e amanheceu. Na saída, a vila inteira olhava para o chão."
const DEFEAT := "Ao amanhecer há dois postes a mais no milharal de Restolho, e o carro dos forasteiros já não está na praça."
const DEFEAT_SOLO := "Ao amanhecer há um poste a mais no milharal de Restolho, e o carro do forasteiro já não está na praça."

## Liga a cena da estrada antes do caso (o menu liga; os testes não).
var intro := false
var map: VilaMap
var threat := Threat.new()
## Quatro que caçam e, por último, Davi.
var figures: Array[Node3D] = []
var scene: Scenes
var accepted: Array = []
var marked: Dictionary = {}
## Capturado: id -> índice do poste.
var captured: Dictionary = {}
var captures := 0
var cut_progress := 0.0
var poured: Array = [false, false, false]
var burning: Array = [false, false, false]
var burn_time := 0.0
var siege := false
var finished := false
## Sal e fogo no chão: [x, y, z, raio, resto, é fogo].
var circles: Array = []
var straw: Array = []
var _holding: Dictionary = {}
var _hold_progress: Dictionary = {}
var _sent_hold := false
var _rescue_wait := -1.0
var _rescue_used := false
var _visit_wait := VISIT_EVERY
var _visit_left := 0.0
var _visitor := -1
var _ally_help := 6.0
var _sync_wait := 0.0
## Estado de cada boneco: 0 no poste, 1 andando, 2 caído, 3 guardando, 4 apontando.
var _modes := PackedInt32Array([0, 0, 0, 0, 0])
var _rings: Array[Node3D] = []
var _straw_labels: Array[Label3D] = []
var _lamp_cut := false
var _was_bound := false
var _noise: Dictionary = {}
var _photo_layer: CanvasLayer
var _photo_image: TextureRect
var _photo_caption: Label


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [EMF, SHOTGUN, IRON, SALT, FUEL, LAMP, SICKLE]


func starting_supplies() -> Array:
	return [0, 0, 0, 0]


func item_name(slot: int) -> String:
	return ITEM_INFO[slot][0] if ITEM_INFO.has(slot) else str(slot)


func item_hint(slot: int) -> String:
	return ITEM_INFO[slot][1] if ITEM_INFO.has(slot) else ""


func _item_note(slot: int) -> String:
	var items: Array = supplies[multiplayer.get_unique_id()]
	match slot:
		SHOTGUN: return "%d cartuchos de sal" % items[S_LOADED]
		SALT: return "Linhas: %d" % items[S_SALT]
		FUEL: return "Querosene: %d" % items[S_FUEL]
	return ""


func _refill(id: int, bag: Array) -> void:
	var items: Array = supplies[id]
	if SHOTGUN in bag:
		items[S_LOADED] = ShotgunAmmo.CHAMBER
		items[S_POCKET] = spare_shells()
	if SALT in bag:
		items[S_SALT] = SALT_CHARGES
	if FUEL in bag:
		# Nunca menos do que as três raízes pedem.
		items[S_FUEL] = maxi(4, stock(FUEL_STOCK))


func documents() -> Array:
	return Story.DOCUMENTS


func sheet_stages() -> Array:
	return Story.SHEET


func stage_titles() -> Array:
	return Story.STAGE_TITLES


func _pose_allowed(at: Vector3) -> bool:
	return VilaMap.LIMITS.has_point(Vector2(at.x, at.z)) and at.y >= -1.0 and at.y <= 4.0


func _threat_position() -> Vector3:
	var best := Vector3(0, -100, 0)
	var gap := INF
	for i in range(Threat.ENEMIES):
		if i < figures.size() and _modes[i] == 1:
			var distance := local_hunter.position.distance_to(figures[i].position)
			if distance < gap:
				gap = distance
				best = figures[i].position
	return best


## Todos dão a mesma leitura, o que caça e o que ajuda.
func _emf_distance(at: Vector3) -> float:
	var distance := INF
	for figure in figures:
		distance = minf(distance, at.distance_to(figure.position))
	return distance


## Sozinho, estar no poste ainda não é o fim: quem decide é a segunda captura.
func _team_lost() -> bool:
	return Array(peer_ids).all(func(peer: int) -> bool: return health[peer] == 0 or not _solo() and captured.has(peer))


# --- montagem ---

func _build_case() -> void:
	map = VilaMap.new()
	map.name = "Map"
	add_child(map)
	var homes: Array = VilaMap.HOMES
	threat.setup(homes, case_seed + 7)
	threat.observed = _observed
	threat.blocked = _blocked
	for i in range(5):
		var figure := Figures.build("davi" if i == Threat.ENEMIES else "espantalho_%d" % i)
		figure.position = _home(i) + Vector3.UP * 0.28
		figure.rotation.y = _home_yaw(i)
		add_child(figure)
		figures.append(figure)
	_noise = {
		"rustle": Audio.spatial(self, Audio.clip("res://assets/audio/straw.ogg"), -2.0, 30.0, Vector3.ZERO, &"Ghost"),
		"creak": Audio.spatial(self, Audio.clip("res://assets/audio/creak.ogg"), -4.0, 30.0, Vector3.ZERO, &"Ghost"),
		"knock": Audio.spatial(self, Audio.clip("res://assets/audio/knock.ogg"), 0.0, 30.0, Vector3.ZERO, &"SFX"),
	}
	# A cantiga sai do alto-falante da praça, baixa.
	var song := Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/cantiga.ogg")), -12.0, 45.0,
		Vector3(7, 3.0, -13.4), &"Ambience", 0.0, 9.0)
	song.autoplay = true
	if song.stream != null:
		song.play()


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	hud.resume_requested.connect(func() -> void: hud.visible = scene == null)
	_build_photo_view()
	if intro:
		_start_scene(Scenes.Kind.ARRIVAL)
	else:
		_show_notice(ARRIVAL_NOTICE)


func _build_photo_view() -> void:
	_photo_layer = CanvasLayer.new()
	_photo_layer.layer = hud.layer + 1
	add_child(_photo_layer)
	_photo_image = TextureRect.new()
	_photo_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_layer.add_child(_photo_image)
	_photo_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_image.anchor_left = 0.14
	_photo_image.anchor_right = 0.86
	_photo_image.anchor_top = 0.04
	_photo_image.anchor_bottom = 0.72
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.72)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_layer.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_layer.move_child(veil, 0)
	# O que está escrito no verso, embaixo do retrato.
	_photo_caption = Label.new()
	_photo_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_photo_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_photo_caption.add_theme_font_size_override("font_size", 20)
	_photo_caption.add_theme_color_override("font_color", Color("#e6dcc4"))
	_photo_layer.add_child(_photo_caption)
	_photo_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_caption.anchor_left = 0.14
	_photo_caption.anchor_right = 0.86
	_photo_caption.anchor_top = 0.75
	_photo_caption.anchor_bottom = 0.92
	_photo_layer.hide()


@rpc("authority", "call_remote", "reliable")
func _show_document(index: int) -> void:
	super(index)
	var docs := documents()
	if index < 0 or index >= docs.size() or not docs[index].has("photo") or hud.reader_document != index:
		return
	_photo_image.texture = map._texture("res://assets/ui/vila_foto_%d.jpg" % int(docs[index].photo))
	_photo_caption.text = "%s\n%s" % [docs[index].title, docs[index].text]
	_photo_layer.visible = _photo_image.texture != null


func _home(i: int) -> Vector3:
	return VilaMap.ALLY_HOME if i == Threat.ENEMIES else VilaMap.HOMES[i]


## No poste, todos de frente para a vila.
func _home_yaw(_i: int) -> float:
	return PI


# --- o que se vê ---

## Algum caçador de pé e solto tem o ponto na tela e sem parede no meio.
func _observed(at: Vector3) -> bool:
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if health[id] == 0 or captured.has(id):
			continue
		var eye := hunter.head.global_position
		var to := at + Vector3.UP * 1.5 - eye
		var distance := to.length()
		if distance > 34.0:
			continue
		if (-hunter.head.global_basis.z).dot(to / distance) < 0.5:
			continue
		# O raio para antes do próprio poste.
		var flat := Vector3(to.x, 0, to.z).normalized()
		if _clear_line(eye, at + Vector3.UP * 1.6 - flat * 0.4):
			return true
	return false


func _blocked(from: Vector3, to: Vector3) -> bool:
	return not _clear_line(Vector3(from.x, 1.0, from.z), Vector3(to.x, 1.0, to.z))


func _targets() -> Array:
	var targets := []
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if health[id] == 0 or captured.has(id):
			continue
		var back := hunter.global_basis.z
		targets.append({"id": id, "at": hunter.position, "back": Vector3(back.x, 0, back.z).normalized(),
			"marked": marked.has(id), "dark": not hunter.lamp.visible})
	return targets


# --- mira e prompts ---

func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	for i in range(map.clue_points.size()):
		if _aims_at(origin, aim, map.clue_points[i], 2.8, 0.5):
			var offset := map.clue_points[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


func _aimed_person(origin: Vector3, aim: Vector3) -> String:
	for id: String in VilaMap.NPC_SPOTS:
		var at: Vector3 = VilaMap.NPC_SPOTS[id][0]
		if _aims_at(origin, aim, at + Vector3.UP * 1.45, 3.2, 0.6):
			return id
	return ""


func _aimed_offer(origin: Vector3, aim: Vector3) -> String:
	for id: String in VilaMap.OFFER_SPOTS:
		if not id in accepted and _aims_at(origin, aim, VilaMap.OFFER_SPOTS[id], 2.8, 0.6):
			return id
	return ""


## Raiz que dá para encharcar ou acender agora; -1 se nenhuma.
func _aimed_root(origin: Vector3, aim: Vector3) -> int:
	if not investigation_done() or finished:
		return -1
	for i in range(VilaMap.ROOTS.size()):
		if not burning[i] and _aims_at(origin, aim, VilaMap.ROOTS[i] + Vector3.UP * 0.2, ROOT_REACH, 1.0):
			return i
	return -1


## Acender só depois das três molhadas; durante o cerco, cada raiz por si.
func _can_light(root: int) -> bool:
	return poured[root] and (siege or poured.all(func(wet: bool) -> bool: return wet))


func _aimed_captive(id: int, origin: Vector3, aim: Vector3) -> int:
	for other: int in captured:
		if other != id and _aims_at(origin, aim, (hunters[other] as Hunter).position + Vector3.UP * 0.8, 2.6, 0.9):
			return other
	return 0


func _case_prompt() -> String:
	if scene != null:
		return ""
	var id := multiplayer.get_unique_id()
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	if captured.has(id):
		return "Segure [E] para forçar as cordas" if _solo() else "Presos os pulsos. Chame o parceiro."
	if _aimed_captive(id, origin, aim) != 0:
		return "Segure [E] para cortar as cordas"
	var root := _aimed_root(origin, aim)
	if root >= 0:
		if _can_light(root):
			return "Segure [E] para acender"
		if poured[root]:
			return "Raiz encharcada. Faltam as outras."
		return "Segure [E] para encharcar a raiz" if FUEL in loadout[id] else NEED_FUEL
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Examinar: %s" % Story.DOCUMENTS[clue].name
	var offer := _aimed_offer(origin, aim)
	if offer != "":
		return "[E] %s" % Story.OFFERS[offer].label
	return "[E] Conversar" if _aimed_person(origin, aim) != "" else ""


func _case_progress() -> float:
	var id := multiplayer.get_unique_id()
	var value: float = _hold_progress.get(id, 0.0)
	return value if value > 0.0 else -1.0


func _case_journal() -> Array:
	var goal := "O que a vila faz com quem vem de fora? Leiam, grifem e preencham a ficha."
	if outcome != 0:
		goal = _result_text(outcome == 1)
	elif captured.has(multiplayer.get_unique_id()):
		goal = "Soltem-se."
	elif finished:
		goal = "Amanhece."
	elif siege:
		goal = "Não deixem o fogo apagar."
	elif investigation_done():
		goal = "Queimem a figueira do pomar velho, raiz por raiz."
	return ["DIÁRIO DE CAMPO\n%s • %s\n\n%s" % [CASE_TITLE, CASE_LOCATION, goal], "", "", goal]


func _result_text(won: bool) -> String:
	if won:
		return VICTORY
	return DEFEAT_SOLO if _solo() else DEFEAT


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if scene != null or finished or captured.has(id):
		return
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	if kind == ACT_USE:
		_use(id, origin, aim)
	elif kind == ACT_ATTACK:
		match slot:
			SHOTGUN: _shoot(id, origin, aim)
			IRON: _swing(id, origin, aim, IRON, 2.8)
			SICKLE: _swing(id, origin, aim, SICKLE, 2.4)
			SALT: _pour_salt(id, aim)
			FUEL: _fire_ring(id)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	# Cordas e raízes são de segurar: ver _update_holds.
	if _aimed_captive(id, origin, aim) != 0 or _aimed_root(origin, aim) >= 0:
		return
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		if read_document(id, clue):
			_send_state()
		return
	var offer := _aimed_offer(origin, aim)
	if offer != "":
		accepted.append(offer)
		marked[id] = true
		_play_gesture.rpc(id, &"pickup")
		_notify(id, Story.OFFERS[offer].heard)
		_send_state()
		return
	var person := _aimed_person(origin, aim)
	if person != "":
		_notify(id, Story.NPCS[person][current_stage() - 1])


## Qual dos cinco está na mira, dentro do alcance; -1 se nenhum.
func _aimed_figure(origin: Vector3, aim: Vector3, reach: float) -> int:
	for i in range(figures.size()):
		if _aims_at(origin, aim, figures[i].position + Vector3.UP * 1.3, reach, 0.8):
			return i
	return -1


func _strike(id: int, index: int) -> void:
	var at := figures[index].position + Vector3.UP * 1.3
	if index == Threat.ENEMIES:
		# O aliado. Nada avisa que era ele.
		if threat.ally == Threat.Ally.GUARD or threat.ally == Threat.Ally.POINT:
			_spirit_hit.rpc(at, id)
			threat.hurt_ally()
			_rescue_used = _rescue_used or _rescue_wait >= 0.0
			_rescue_wait = -1.0
			_push_figures()
	elif threat.walkers[index].mode == Threat.Mode.WALK:
		_spirit_hit.rpc(at, id)
		threat.stun(index, creature_rest(Threat.CLIMAX_STUN if siege else Threat.STUN_SECONDS))
		_push_figures()


func _shoot(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_LOADED] <= 0:
		_notify(id, ShotgunAmmo.DRY_NOTICE if items[S_POCKET] == 0 else "Arma vazia. [R] recarrega.")
		_play_gesture.rpc(id, &"dry")
		return
	items[S_LOADED] -= 1
	cooldown[id] = 0.85
	_play_attack.rpc(id, SHOTGUN)
	var target := _aimed_figure(origin, aim, 14.0)
	if target >= 0:
		_strike(id, target)
	_send_state()


func _swing(id: int, origin: Vector3, aim: Vector3, slot: int, reach: float) -> void:
	cooldown[id] = 0.8
	_play_attack.rpc(id, slot)
	var target := _aimed_figure(origin, aim, reach)
	if target >= 0:
		_strike(id, target)


func _pour_salt(id: int, aim: Vector3) -> void:
	if supplies[id][S_SALT] <= 0:
		_notify(id, "O saco está vazio. Há mais no porta-malas.")
		return
	cooldown[id] = 1.0
	supplies[id][S_SALT] -= 1
	var at: Vector3 = (hunters[id] as Hunter).position + Vector3(aim.x, 0, aim.z).normalized() * 1.6
	circles.append([at.x, 0.0, at.z, Threat.SALT_RADIUS, SALT_SECONDS, false])
	_play_attack.rpc(id, SALT)
	_send_state()


## Raízes que ainda pedem querosene.
func _roots_left() -> int:
	var left := 0
	for i in range(3):
		if not poured[i] and not burning[i]:
			left += 1
	return left


func _fire_ring(id: int) -> void:
	var items: Array = supplies[id]
	if items[S_FUEL] <= 0:
		_notify(id, NO_FUEL)
		return
	# A reserva das raízes não se gasta sem querer.
	var spare := 0
	for peer in peer_ids:
		if FUEL in loadout[peer]:
			spare += int(supplies[peer][S_FUEL])
	if investigation_done() and spare <= _roots_left():
		_notify(id, "O que resta é a conta das raízes.")
		return
	cooldown[id] = 1.5
	items[S_FUEL] -= 1
	var at: Vector3 = (hunters[id] as Hunter).position
	circles.append([at.x, 0.0, at.z, RING_RADIUS, RING_SECONDS, true])
	_play_gesture.rpc(id, &"gas")
	_send_state()


# --- segurar E: cordas e raízes ---

## Cada peer avisa quando começa ou para de segurar E.
func _send_hold() -> void:
	var held := outcome == 0 and scene == null and not finished and Input.is_action_pressed("interact") \
		and not local_hunter.downed and not _has_overlay()
	if held == _sent_hold:
		return
	_sent_hold = held
	if multiplayer.is_server():
		_holding[1] = held
	else:
		_request_hold.rpc_id(1, held)


@rpc("any_peer", "call_remote", "reliable")
func _request_hold(held: bool) -> void:
	if multiplayer.is_server() and hunters.has(multiplayer.get_remote_sender_id()):
		_holding[multiplayer.get_remote_sender_id()] = held


func _update_holds(delta: float) -> void:
	var progress := {}
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if not _holding.get(id, false) or health[id] == 0:
			continue
		if captured.has(id):
			# Só quem está sozinho se solta.
			if _solo():
				progress[id] = _hold_progress.get(id, 0.0) + delta / STRUGGLE_SECONDS
				if _visit_left > 0.0:
					if _hold_progress.get(id, 0.0) > 0.0:
						_notify(id, "Ele viu. As cordas apertam de novo.")
					progress[id] = 0.0
				elif progress[id] >= 1.0:
					progress.erase(id)
					_release(id, CUT_NOTICE)
			continue
		var origin := hunter.head.global_position
		var aim := -hunter.head.global_basis.z
		var other := _aimed_captive(id, origin, aim)
		if other != 0:
			var seconds := CUT_SECONDS if SICKLE in loadout[id] else UNTIE_SECONDS
			progress[id] = _hold_progress.get(id, 0.0) + delta / seconds
			if progress[id] >= 1.0:
				progress.erase(id)
				_release(other, CUT_NOTICE)
			continue
		var root := _aimed_root(origin, aim)
		if root < 0:
			continue
		if _can_light(root):
			progress[id] = _hold_progress.get(id, 0.0) + delta / LIGHT_SECONDS
			if progress[id] >= 1.0:
				progress.erase(id)
				_light(root)
		elif not poured[root] and FUEL in loadout[id]:
			if supplies[id][S_FUEL] <= 0:
				_holding[id] = false
				_notify(id, NO_FUEL)
				continue
			progress[id] = _hold_progress.get(id, 0.0) + delta / POUR_SECONDS
			if progress[id] >= 1.0:
				progress.erase(id)
				supplies[id][S_FUEL] -= 1
				poured[root] = true
				_holding[id] = false
				_play_gesture.rpc(id, &"gas")
				_notify(id, SOAKED)
				_send_state()
	if progress != _hold_progress:
		_sync_progress.rpc(progress)


@rpc("authority", "call_local", "unreliable_ordered")
func _sync_progress(progress: Dictionary) -> void:
	_hold_progress = progress


func _light(root: int) -> void:
	if siege:
		burning[root] = true
	else:
		siege = true
		burning = [true, true, true]
		_ally_help = 8.0
		threat.begin_climax(VilaMap.SIEGE_STARTS)
		_notify_all(SIEGE_NOTICE)
	_send_state()


# --- progresso e ameaça ---

func _document_found(_id: int, _index: int) -> void:
	pass


func _stage_solved(stage: int) -> void:
	_notify_all(SOLVED[stage - 1])
	for walker in threat.walkers:
		walker.wait = minf(walker.wait, 7.0)


func _sheet_failed(_id: int) -> void:
	_play_noise.rpc("creak", local_hunter.position)
	for walker in threat.walkers:
		walker.wait = minf(walker.wait, 2.0)


@rpc("authority", "call_local", "reliable")
func _play_noise(which: String, at: Vector3) -> void:
	var player: AudioStreamPlayer3D = _noise.get(which)
	if player != null and player.stream != null:
		player.position = at + Vector3.UP
		player.play()


func _update_case(delta: float) -> void:
	_send_hold()
	_update_ally_darkness()
	if not multiplayer.is_server() or scene != null or finished:
		return
	_update_holds(delta)
	_update_circles(delta)
	if siege:
		_update_siege(delta)
	else:
		_update_hunt(delta)
		_update_ally(delta)
	_update_captives(delta)
	_sync_wait -= delta
	if _sync_wait <= 0.0:
		_sync_wait = 0.1
		_push_figures()


func _circle_list() -> Array:
	return circles.map(func(c: Array) -> Vector4: return Vector4(c[0], c[1], c[2], c[3]))


func _update_circles(delta: float) -> void:
	for i in range(circles.size() - 1, -1, -1):
		circles[i][4] -= delta
		if circles[i][4] <= 0.0:
			circles.remove_at(i)
			_send_state()


func _update_hunt(delta: float) -> void:
	var stage := current_stage()
	# Com alguém no poste, um deles vigia; os outros esperam.
	if _solo() and not captured.is_empty():
		return
	var before := threat.walkers.map(func(w: Dictionary) -> int: return w.mode)
	var events := threat.advance(delta, stage, _targets(), _circle_list(), creature_pace())
	for i in range(Threat.ENEMIES):
		if before[i] != threat.walkers[i].mode and threat.walkers[i].mode == Threat.Mode.WALK:
			_play_noise.rpc("rustle", threat.walkers[i].at)
	if events.scared != 0:
		_notify(events.scared, SCARE_NOTICE)
		_play_noise.rpc("creak", (hunters[events.scared] as Hunter).position)
	if events.caught != 0:
		_capture(events.caught)


func _unread_clues() -> Array:
	var stage := current_stage()
	var clues := []
	for i in range(Story.DOCUMENTS.size()):
		var at_stage: int = Story.DOCUMENTS[i].stage
		if not found_docs.has(i) and at_stage != 0 and at_stage <= stage:
			clues.append(VilaMap.PROOF_SPOTS[i])
	return clues


func _update_ally(delta: float) -> void:
	if _rescue_wait >= 0.0 or threat.ally == Threat.Ally.FREE:
		return
	var at := threat.ally_at
	match threat.advance_ally(delta, _targets(), _unread_clues()):
		"guard":
			_play_noise.rpc("knock", threat.ally_at)
		"point":
			_play_noise.rpc("rustle", threat.ally_at)
		"left":
			_leave_straw.rpc(at, straw.size() % Story.STRAW_WORDS.size())


## Ele apaga a lanterna de quem chega perto: no escuro os outros procuram menos.
func _update_ally_darkness() -> void:
	if figures.size() < 5:
		return
	var near: bool = (_modes[4] == 3 or _modes[4] == 4) and local_hunter.position.distance_to(figures[4].position) < 6.0
	if near and not _lamp_cut and local_hunter.lamp.visible:
		_set_flashlight(false)
	_lamp_cut = near


@rpc("authority", "call_local", "reliable")
func _leave_straw(at: Vector3, word: int) -> void:
	straw.append([at, word])
	var label := Label3D.new()
	label.text = Story.STRAW_WORDS[word]
	label.font_size = 96
	label.pixel_size = 0.0042
	label.modulate = Color("#c8a85c")
	label.outline_modulate = Color("#3a2a14")
	label.outline_size = 14
	label.double_sided = false
	label.shaded = true
	label.position = Vector3(at.x, 0.04, at.z)
	label.rotation = Vector3(-PI * 0.5, fposmod(at.x * 3.0, 1.0) - 0.5, 0)
	add_child(label)
	_straw_labels.append(label)
	# Só os últimos riscos ficam.
	if _straw_labels.size() > 4:
		_straw_labels.pop_front().queue_free()


func _update_siege(delta: float) -> void:
	var lit := burning.filter(func(on: bool) -> bool: return on).size()
	burn_time += delta * lit / 3.0
	if burn_time >= BURN_SECONDS:
		_finish()
		return
	var reached := threat.advance_climax(delta, VilaMap.ROOTS, burning, _circle_list(), creature_pace())
	if reached >= 0 and burning[reached]:
		burning[reached] = false
		poured[reached] = false
		_play_noise.rpc("creak", VilaMap.ROOTS[reached])
		_notify_all(SMOTHER_NOTICE)
		_send_state()
	# O quinto segura um dos outros, se não levou sal.
	if threat.ally == Threat.Ally.FREE:
		return
	_ally_help -= delta
	if _ally_help > 0.0:
		return
	var closest := -1
	var gap := 7.0
	for i in range(Threat.ENEMIES):
		if threat.walkers[i].mode == Threat.Mode.WALK and threat.walkers[i].at.distance_to(VilaMap.FIG_AT) - 3.0 < gap:
			gap = threat.walkers[i].at.distance_to(VilaMap.FIG_AT) - 3.0
			closest = i
	if threat.ally == Threat.Ally.HIDDEN and threat.ally_wait > 30.0:
		# Ferido: fica de fora até passar.
		threat.ally_wait -= delta
		return
	if closest >= 0:
		threat.ally = Threat.Ally.GUARD
		threat.ally_at = threat.walkers[closest].at + Vector3(0.9, 0, 0.4)
		threat.ally_point = threat.walkers[closest].at
		threat.stun(closest, 7.0)
		_ally_help = 13.0


func _finish() -> void:
	if finished:
		return
	finished = true
	_send_state()
	_play_ending.rpc()


@rpc("authority", "call_local", "reliable")
func _play_ending() -> void:
	finished = true
	_start_scene(Scenes.Kind.DAWN)


# --- o poste ---

func _capture(id: int) -> void:
	if captured.has(id) or health[id] == 0 or outcome != 0:
		return
	captures += 1
	var post := 0
	if captured.values().has(0):
		post = 1
	captured[id] = post
	_holding[id] = false
	_stop_reviving(id)
	if _solo() and captures >= 2 or _team_lost():
		outcome = -1
	else:
		_visit_wait = VISIT_EVERY * 0.5
		_visit_left = 0.0
		if not _rescue_used:
			_rescue_wait = ALLY_RESCUE_SECONDS
		for other in peer_ids:
			if other == id:
				_notify(other, BOUND_SOLO if _solo() else BOUND_DUO)
			else:
				_notify(other, PARTNER_BOUND)
	_play_noise.rpc("creak", VilaMap.BIND_POSTS[post])
	_send_state()


func _release(id: int, message: String) -> void:
	if not captured.has(id):
		return
	captured.erase(id)
	_end_visit()
	_holding[id] = false
	_notify(id, message)
	_send_state()


func _end_visit() -> void:
	if _visitor >= 0:
		threat.stun(_visitor, 0.0)
	_visitor = -1
	_visit_left = 0.0


func _update_captives(delta: float) -> void:
	# Na primeira captura de todas, o quinto vem fingindo montar guarda.
	if _rescue_wait >= 0.0:
		if captured.is_empty():
			_rescue_wait = -1.0
		else:
			var id: int = captured.keys()[0]
			var post: Vector3 = VilaMap.BIND_POSTS[captured[id]]
			_rescue_wait -= delta
			if _rescue_wait < 3.0:
				threat.ally = Threat.Ally.FREE
				threat.ally_at = post + Vector3(1.1, 0, 0.7)
				threat.ally_point = post
				_end_visit()
				_visit_wait = 5.0
			if _rescue_wait <= 0.0:
				_rescue_wait = -1.0
				_rescue_used = true
				_release(id, ALLY_CUTS)
				threat.ally = Threat.Ally.GUARD
				threat.ally_left = 5.0
	if captured.is_empty() or not _solo() or _rescue_wait >= 0.0 and _rescue_wait < 3.0:
		return
	var id: int = captured.keys()[0]
	var post: Vector3 = VilaMap.BIND_POSTS[captured[id]]
	if _visit_left > 0.0:
		_visit_left -= delta
		if _visit_left <= 0.0:
			_end_visit()
			_visit_wait = VISIT_EVERY
		return
	_visit_wait -= delta
	if _visit_wait <= 0.0:
		_visitor = 0
		_visit_left = VISIT_STAY
		var walker := threat.walkers[_visitor]
		walker.mode = Threat.Mode.WALK
		walker.at = post + Vector3(0.4, 0, 2.6)
		walker.prey = id
		_play_noise.rpc("rustle", walker.at)


# --- bonecos ---

func _push_figures() -> void:
	var at := PackedVector3Array()
	var face := PackedVector3Array()
	var modes := PackedInt32Array()
	for i in range(Threat.ENEMIES):
		var walker := threat.walkers[i]
		var prey: Vector3 = walker.at + Vector3.BACK
		if hunters.has(walker.prey):
			prey = (hunters[walker.prey] as Hunter).position
		if siege:
			prey = VilaMap.FIG_AT
		at.append(walker.at)
		face.append(prey)
		modes.append(int(walker.mode))
	var guard := 0
	match threat.ally:
		Threat.Ally.GUARD, Threat.Ally.FREE: guard = 3
		Threat.Ally.POINT: guard = 4
	at.append(threat.ally_at if guard != 0 else VilaMap.ALLY_HOME)
	face.append(threat.ally_point)
	modes.append(guard)
	_sync_figures.rpc(at, face, modes)


@rpc("authority", "call_local", "unreliable_ordered")
func _sync_figures(at: PackedVector3Array, face: PackedVector3Array, modes: PackedInt32Array) -> void:
	if at.size() != figures.size() or modes.size() != figures.size():
		return
	_modes = modes
	for i in range(figures.size()):
		var figure := figures[i]
		var mode := modes[i]
		var spot := at[i]
		figure.rotation = Vector3(0, _home_yaw(i), 0)
		if mode == 0:
			spot = _home(i) + Vector3.UP * 0.28
		else:
			var to := face[i] - spot
			if Vector2(to.x, to.z).length() > 0.1:
				figure.rotation.y = atan2(-to.x, -to.z)
		figure.position = spot
		match mode:
			1: Figures.pose(figure, Figures.Pose.REACH)
			2:
				figure.rotation.x = 1.35
				figure.position.y = 0.25
				Figures.pose(figure, Figures.Pose.HUNG)
			3: Figures.pose(figure, Figures.Pose.REACH if siege else Figures.Pose.HUNG)
			4: Figures.pose(figure, Figures.Pose.POINT)
			_: Figures.pose(figure, Figures.Pose.HUNG)


# --- cenas ---

func _start_scene(kind: Scenes.Kind) -> void:
	_stop_revive()
	hud.reader.hide()
	hud.set_journal_open(false)
	hud.hide()
	_photo_layer.hide()
	for figure in figures:
		figure.hide()
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, true)
	var car := map.get_node_or_null("maverick_v8_gt") as Node3D
	if car != null:
		car.hide()
	scene = Scenes.new()
	scene.kind = kind
	add_child(scene)
	if kind == Scenes.Kind.DAWN:
		scene.light(map)
		map.tree_fire.visible = false
		for flames in map.root_fires:
			flames.visible = false
	scene.build(false, maxi(0, peer_ids.find(multiplayer.get_unique_id())), not _solo())
	scene.skip.held.connect(_end_scene)


## Tira o caçador de cena enquanto ele está numa cena.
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
	for figure in figures:
		figure.show()
	for hunter: Hunter in hunters.values():
		_seat_hunter(hunter, false)
	var car := map.get_node_or_null("maverick_v8_gt") as Node3D
	if car != null:
		car.show()
	local_hunter.camera.make_current()
	_sync_cursor()
	if arrival:
		_show_notice(ARRIVAL_NOTICE)
	elif multiplayer.is_server() and outcome == 0:
		outcome = 1
		_send_state()


func _process(delta: float) -> void:
	super(delta)
	if _photo_layer.visible and not hud.reader.visible:
		_photo_layer.hide()
	if scene != null:
		scene.advance(scene.elapsed + delta)
		if scene.elapsed >= scene.duration():
			_end_scene()


# --- estado ---

func _case_state() -> Dictionary:
	return {"accepted": accepted, "marked": marked, "captured": captured, "poured": poured, "burning": burning,
		"siege": siege, "finished": finished, "circles": circles}


func _apply_case_state(state: Dictionary) -> void:
	accepted = state.get("accepted", [])
	marked = state.get("marked", {})
	poured = state.get("poured", [false, false, false])
	burning = state.get("burning", [false, false, false])
	siege = state.get("siege", false)
	finished = state.get("finished", false)
	circles = state.get("circles", [])
	_apply_captured(state.get("captured", {}))
	for i in range(3):
		map.root_wet[i].visible = poured[i] or burning[i]
		map.root_fires[i].visible = burning[i] and scene == null
	map.tree_fire.visible = siege and scene == null
	_show_circles()
	# O fim do anfitrião vale para quem ainda está assistindo.
	if outcome != 0 and scene != null:
		_end_scene()


func _apply_captured(now: Dictionary) -> void:
	captured = now.duplicate()
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		if captured.has(id):
			var post: Vector3 = VilaMap.BIND_POSTS[captured[id]]
			hunter.position = post + Vector3(0, 0.05, 0.45)
			if hunter.captive == &"":
				hunter.set_captive(&"caged")
				hunter.rotation.y = PI
		elif hunter.captive != &"":
			hunter.set_captive(&"")
			hunter.position += Vector3(0, 0, 0.7)
	var bound := captured.has(multiplayer.get_unique_id())
	if bound and not _was_bound:
		_set_flashlight(false)
		hud.reader.hide()
		hud.set_journal_open(false)
		_sync_cursor()
	_was_bound = bound


func _show_circles() -> void:
	while _rings.size() > 0:
		_rings.pop_back().queue_free()
	for circle: Array in circles:
		var holder := Node3D.new()
		holder.position = Vector3(circle[0], 0.04, circle[2])
		add_child(holder)
		if circle[5]:
			for i in range(8):
				var flames := map.fire(0.35)
				flames.position = Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * float(circle[3])
				if i % 3 != 0:
					flames.get_child(flames.get_child_count() - 1).free()
				holder.add_child(flames)
		else:
			var torus := TorusMesh.new()
			torus.inner_radius = float(circle[3]) - 0.09
			torus.outer_radius = circle[3]
			var ring := MeshInstance3D.new()
			ring.mesh = torus
			var skin := StandardMaterial3D.new()
			skin.albedo_color = Color("#d9d6cb")
			skin.roughness = 0.9
			ring.material_override = skin
			ring.scale.y = 0.35
			holder.add_child(ring)
		_rings.append(holder)


func _update_hud() -> void:
	super()
	if captured.has(multiplayer.get_unique_id()):
		local_hunter.equipment_view.visible = false


# --- entrada ---

func _input(event: InputEvent) -> void:
	if scene == null:
		super(event)


func _unhandled_input(event: InputEvent) -> void:
	if scene != null:
		return
	if captured.has(multiplayer.get_unique_id()):
		return
	super(event)
