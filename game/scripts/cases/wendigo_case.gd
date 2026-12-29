## Caso 2 — A Galeria Fechada (Wendigo). Quatro etapas de ficha, uma galeria a
## escolher, uma sobrevivente para escoltar e uma criatura que só morre
## encharcada e em chamas.
extends "res://scripts/cases/hunt_case.gd"

const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const Story := preload("res://scripts/cases/wendigo_story.gd")
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const WendigoBody := preload("res://scripts/creatures/wendigo_body.gd")
const Flare := preload("res://scripts/flare.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")

const CASE_ID := "case_02_galeria_fechada"
const CASE_TITLE := "A Galeria Fechada"
const CASE_LOCATION := "Vale do Corvo"

const EMF := 1
const SHOTGUN := 2
const FUEL := 5
const LAMP := 6
const FLARE := 9
const FLARE_GUN := 11
const MOLOTOV := 12
## Posições em supplies: [arma, gasolina, sinalizadores, bolso, pistola, coquetéis].
const S_LOADED := 0
const S_GAS := 1
const S_FLARES := 2
const S_POCKET := 3
const S_GUN := 4
const S_MOLOTOV := 5

const GAS_STOCK := 5
const FLARE_STOCK := 2
const GUN_STOCK := 2
const MOLOTOV_STOCK := 2
const SOAK_SECONDS := 25.0
const SOAK_RANGE := 3.4
const PUDDLE_RADIUS := 1.5
const PUDDLE_BURN := 12.0
const MOLOTOV_RADIUS := 2.6
const MOLOTOV_BURN := 9.0
const CAMPFIRE_RADIUS := 4.0
const FLARE_RADIUS := 4.5
const CLAW_DAMAGE := 35
const STRIKE_WINDUP := 0.55
const NORA_SPEED := 3.2
## Anel de gasolina riscado no chão (a defesa de área): custa o dobro.
const RING_RADIUS := 3.0
const RING_COST := 2
const RING_BURN := 18.0
## Segundos que Nora aguenta longe do fogo, e quanto leva para se aquecer.
const NORA_COLD_SECONDS := 22.0
const NORA_WARM_SECONDS := 5.0
const COLLAPSE_DAMAGE := 20
## Descanso entre golpes por etapa: antes da terceira ele só assusta.
const STRIKE_REST := [7.0, 7.0, 7.0, 3.8]
const ESCORT_REST := 2.0
const LEVEL_WAIT := 9.0

const STAGE_OPENED := [
	"Alguma coisa cedeu na cerca do lado leste.",
	"A porteira da trilha rangeu ao longe.",
	"Tábuas estalaram na boca da mina.",
	"No fundo da mina, o guincho do elevador deu um tranco.",
]
const VOICES := [
	"Uma voz na neve: “Aqui… me ajuda, eu não sinto as pernas.”",
	"Uma voz na neve: “Tá quente aí? Deixa eu entrar.”",
	"Uma voz na neve: “É a Nora. Vem sozinho.”",
]
const PARTNER_VOICE := "A voz do seu parceiro: “Ei! Aqui atrás, vem rápido!”"
const ITEM_INFO := {
	EMF: ["leitor EMF", "Reage ao que não é natural"],
	SHOTGUN: ["espingarda de sal", "Só atrasa; derruba-o dos galhos"],
	FUEL: ["gasolina e isqueiro", "Encharca e faz poças; mirando no chão, risca um anel"],
	LAMP: ["lanterna", "Ilumina a neve e as galerias"],
	FLARE: ["sinalizadores", "Fogo no chão que o prende e o afasta"],
	FLARE_GUN: ["pistola sinalizadora", "Fogo à distância, dois tiros"],
	MOLOTOV: ["coquetéis incendiários", "Área em chamas por alguns segundos"],
}
const VICTORY := "Elias Crane ardeu até não sobrar fome. O Vale do Corvo ficou em silêncio."
const NORA_SAVED := "Nora Sarmento saiu viva. Ela lembra do selo VF-17 num caminhão, este mês."
const NORA_LOST := "Nora não saiu. O relatório vai dizer que ela se perdeu na nevasca."
const DEFEAT := "Os caçadores não voltaram. A neve cobriu o Maverick antes do amanhecer."
const DEFEAT_SOLO := "O caçador não voltou. A neve cobriu o Maverick antes do amanhecer."
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\nClique usa o item · gasolina: encharca de perto ou derrama;\nmirando no chão aos pés, risca um anel\n[E] examina, grifa e guarda · [E] acende fogo\nTab/J dossiê e ficha · Esc abrir ou fechar este menu"

var map: WendigoMap
var creature: Node3D
var body: WendigoBody
var ai := WendigoAI.new()
var campfires: Array = [true, false, false, false, false, false, false, false, false]
## Galerias de baixo: 0 fechada · 1 aberta · 2 desabada.
var galleries: Array = [0, 0, 0]
var nora_warmth := 1.0
var _level_wait := 0.0
## Estalos na mata, só na tela de quem ouve: nunca dizem onde ele está.
var _creak_wait := 8.0
## 0 presa · 1 seguindo · 2 a salvo · -1 morta.
var nora_state := 0
var nora_hp := 2
var nora: Node3D
var nora_guide := 0
var soaked_left := 0.0
var puddles: Dictionary = {}
var patches: Dictionary = {}
var flares: Dictionary = {}
var _sequence := 0
var _strike_left := 0.0
var _strike_target := 0
var _attack_wait := 0.0
var _voice_wait := 24.0
var _sync_wait := 0.0
var _snapshot := Vector3.ZERO
var _last_at := Vector3.ZERO
var _speed := 0.0
var _strike_pose := 0.0
var _perched := true
var _voice_player: AudioStreamPlayer3D
var _screech_player: AudioStreamPlayer3D
var _burning_left := 0.0


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [EMF, SHOTGUN, FUEL, LAMP, FLARE, FLARE_GUN, MOLOTOV]


func starting_supplies() -> Array:
	return [0, 0, 0, 0, 0, 0]


func item_name(slot: int) -> String:
	return ITEM_INFO[slot][0] if ITEM_INFO.has(slot) else str(slot)


func item_hint(slot: int) -> String:
	return ITEM_INFO[slot][1] if ITEM_INFO.has(slot) else ""


func _item_note(slot: int) -> String:
	var items: Array = supplies[multiplayer.get_unique_id()]
	match slot:
		SHOTGUN: return "%d cartuchos de sal" % items[S_LOADED]
		FUEL: return "Gasolina: %d" % items[S_GAS]
		FLARE: return "Sinalizadores: %d" % items[S_FLARES]
		FLARE_GUN: return "Cargas: %d" % items[S_GUN]
		MOLOTOV: return "Coquetéis: %d" % items[S_MOLOTOV]
	return ""


func documents() -> Array:
	return Story.DOCUMENTS


func sheet_stages() -> Array:
	return Story.SHEET


func stage_titles() -> Array:
	return Story.STAGE_TITLES


func _build_case() -> void:
	map = WendigoMap.new()
	map.name = "Map"
	add_child(map)
	ai.setup(WendigoMap.NAV_POINTS, WendigoMap.NAV_LINKS, WendigoMap.PERCHES, case_seed)
	_sync_barriers()
	creature = Node3D.new()
	creature.name = "Wendigo"
	creature.position = WendigoMap.PERCHES[4]
	_snapshot = creature.position
	_last_at = creature.position
	add_child(creature)
	body = WendigoBody.new()
	creature.add_child(body)
	_voice_player = Audio.spatial(self, Audio.clip("res://assets/audio/ghost.ogg"), -3.0, 30.0, Vector3.ZERO, &"Voice")
	_screech_player = Audio.spatial(creature, Audio.clip("res://assets/audio/ghost.ogg"), 1.0, 34.0,
		Vector3.UP * 2.0, &"Ghost", 3.0, 7.0)
	nora = _build_nora()
	nora.position = WendigoMap.NORA_AT
	add_child(nora)


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	for i in range(campfires.size()):
		map.set_campfire(i, campfires[i])
	_show_notice("Vale do Corvo. A estrada fechou atrás de vocês. Peguem até %d itens na maleta." % loadout_limit())


func _build_nora() -> Node3D:
	var figure := Node3D.new()
	figure.name = "Nora"
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("#4f5a66")
	coat.roughness = 0.9
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#a98570")
	skin.roughness = 0.7
	for part: Array in [[Vector3(0, 1.1, 0), 0.22, 0.75, coat], [Vector3(-0.11, 0.42, 0), 0.09, 0.85, coat],
			[Vector3(0.11, 0.42, 0), 0.09, 0.85, coat], [Vector3(0, 1.62, 0), 0.13, 0.27, skin]]:
		var mesh := CapsuleMesh.new()
		mesh.radius = part[1]
		mesh.height = part[2]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = part[0]
		node.material_override = part[3]
		figure.add_child(node)
	return figure


# --- progresso ---

func _stage_solved(stage: int) -> void:
	_notify_all(STAGE_OPENED[stage - 1])
	_sync_barriers()


func _document_found(id: int, index: int) -> void:
	if found_docs.size() == 1:
		ai.timer = 4.0
	if Story.DOCUMENTS[index].get("key", false):
		_screech.rpc(0.5)
		if current_stage() >= 2 and ai.state == WendigoAI.State.CANOPY:
			ai.perch = ai._perch_near((hunters[id] as Hunter).position)


func _sheet_failed(_id: int) -> void:
	_screech.rpc(0.8)
	if current_stage() >= 2:
		ai.drop()


func _sync_barriers() -> void:
	for i in range(3):
		ai.set_region(WendigoMap.CLOSED_REGIONS[i], stage_done(i + 1))
	for i in range(3):
		ai.set_region(Rect2(WendigoMap.DOOR_X[i] - 3.0, -173.0, 6.0, 16.0), galleries[i] == 1)


## 0 observa · 1 desce de vez em quando · 2 caça sem parar.
func _aggression() -> int:
	if nora_state != 0 or current_stage() >= 4:
		return 2
	return 0 if current_stage() == 1 else 1


## Encharcar e acender só mata com a ficha fechada e Nora fora do caminho.
func _can_die() -> bool:
	return investigation_done() and (nora_state == 2 or nora_state < 0)


func _height() -> float:
	return creature.position.y - WendigoMap.floor_height(creature.position)


static func _flat(at: Vector3) -> Vector3:
	return Vector3(at.x, 0, at.z)


func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	for i in range(map.clue_points.size()):
		if _aims_at(origin, aim, map.clue_points[i], 3.0, 0.6):
			var offset := map.clue_points[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


func _aimed_lift(origin: Vector3, aim: Vector3) -> int:
	if _aims_at(origin, aim, WendigoMap.LIFT_UP, 3.0, 0.7):
		return 1
	return 2 if _aims_at(origin, aim, WendigoMap.LIFT_DOWN, 3.0, 0.7) else 0


func _aimed_gallery(origin: Vector3, aim: Vector3) -> int:
	for i in range(3):
		if galleries[i] == 0 and _aims_at(origin, aim, Vector3(WendigoMap.DOOR_X[i], 1.4, WendigoMap.DOOR_Z + 0.25), 3.4, 1.6):
			return i
	return -1


func _aimed_campfire(origin: Vector3, aim: Vector3) -> int:
	for i in range(WendigoMap.CAMPFIRES.size()):
		if _aims_at(origin, aim, WendigoMap.CAMPFIRES[i] + Vector3.UP * 0.3, 3.2, 0.9):
			return i
	return -1


func _aimed_puddle(origin: Vector3, aim: Vector3) -> int:
	for id: int in puddles:
		var puddle: Dictionary = puddles[id]
		if puddle.burn > 0.0:
			continue
		# O anel em volta acende olhando para o chão, de dentro ou de perto dele.
		if puddle.radius > PUDDLE_RADIUS:
			if aim.y < -0.45 and _flat(origin).distance_to(_flat(puddle.at)) < puddle.radius + 1.5:
				return id
		elif _aims_at(origin, aim, puddle.at + Vector3.UP * 0.1, 3.0, 1.0):
			return id
	return 0


func _aims_at_nora(origin: Vector3, aim: Vector3) -> bool:
	return nora_state == 0 and _aims_at(origin, aim, nora.position + Vector3.UP * 1.1, 3.2, 1.0)


func _creature_in_sight(origin: Vector3, aim: Vector3, distance: float, radius := 0.8) -> bool:
	for height: float in [1.5, 2.3, 0.7]:
		if _aims_at(origin, aim, creature.position + Vector3.UP * height, distance, radius):
			return true
	return false


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	var items: Array = supplies[id]
	match kind:
		ACT_ATTACK:
			match slot:
				SHOTGUN: _shoot(id, origin, aim, items)
				FUEL: _pour(id, origin, aim, items)
				FLARE: _throw(id, origin, aim, items, S_FLARES, false)
				MOLOTOV: _throw(id, origin, aim, items, S_MOLOTOV, true)
				FLARE_GUN: _fire_gun(id, origin, aim, items)
		ACT_USE:
			_use(id, origin, aim)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var has_lighter: bool = FUEL in loadout[id]
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		if read_document(id, clue):
			_send_state()
		return
	var lift := _aimed_lift(origin, aim)
	if lift != 0:
		_ride(id, lift == 1)
		return
	var gallery := _aimed_gallery(origin, aim)
	if gallery >= 0:
		_break_in(gallery)
		return
	if _aims_at_nora(origin, aim):
		nora_state = 1
		nora_guide = id
		nora_warmth = 1.0
		ai.aggression = 2
		_notify_all("Nora: “Ele imita a gente… não respondam.” Levem-na até o carro, sem sair do calor por muito tempo.")
		_screech.rpc(1.2)
		_send_state()
		return
	var puddle := _aimed_puddle(origin, aim)
	var fire := _aimed_campfire(origin, aim)
	if puddle != 0 or (fire >= 0 and not campfires[fire]):
		if not has_lighter:
			_notify(id, "Sem isqueiro. Ele vem junto com a gasolina.")
			return
		if puddle != 0:
			_ignite_puddle(puddle)
		else:
			campfires[fire] = true
			_play_gesture.rpc(id, &"gas")
			_notify(id, "Fogueira acesa. Ele não entra na luz, mas sabe onde vocês estão.")
			_send_state()


## Elevador: leva quem está na plataforma (e Nora, se estiver junto).
func _ride(id: int, down: bool) -> void:
	if not investigation_done():
		_notify(id, "A alavanca não se move. O guincho está travado.")
		return
	var from := WendigoMap.LIFT_UP if down else WendigoMap.LIFT_DOWN
	var to := WendigoMap.ARRIVE_DOWN if down else WendigoMap.ARRIVE_UP
	var seat := 0
	for peer in peer_ids:
		var hunter: Hunter = hunters[peer]
		if peer != id and hunter.position.distance_to(from) > 5.0:
			continue
		var at := to + Vector3(seat * 1.1 - 0.5, 0, 0)
		seat += 1
		hunter.position = at
		if peer != multiplayer.get_unique_id():
			_warp.rpc_id(peer, at)
		_notify(peer, "O elevador range e desce." if down else "O elevador range e sobe.")
	if nora_state == 1 and nora.position.distance_to(from) < 7.0:
		nora.position = to + Vector3(0, -0.05, -1.5 if down else 1.5)
		_move_nora.rpc(nora.position, nora.rotation.y)


func _break_in(gallery: int) -> void:
	var opened := gallery == WendigoMap.RIGHT_DOOR
	galleries[gallery] = 1 if opened else 2
	_sync_barriers()
	if opened:
		_notify_all("As tábuas cedem. Lá dentro, alguém chora baixo.")
	else:
		_notify_all("O teto vem abaixo! Algo grita do outro lado da mina.")
		_screech.rpc(0.7)
		for peer in peer_ids:
			var hunter: Hunter = hunters[peer]
			if _flat(hunter.position).distance_to(Vector3(WendigoMap.DOOR_X[gallery], 0, WendigoMap.DOOR_Z)) < 4.5:
				damage(peer, COLLAPSE_DAMAGE)
		creature.position = Vector3(-14, 0, -153)
		ai.state = WendigoAI.State.HUNT
		ai.hunt_left = 20.0
		_attack_wait = 3.0
	_send_state()


@rpc("authority", "call_remote", "reliable")
func _warp(at: Vector3) -> void:
	local_hunter.position = at
	local_hunter.velocity = Vector3.ZERO


func _shoot(id: int, origin: Vector3, aim: Vector3, items: Array) -> void:
	if items[S_LOADED] <= 0:
		_notify(id, ShotgunAmmo.DRY_NOTICE if items[S_POCKET] == 0 else "Arma vazia. [R] recarrega.")
		_play_gesture.rpc(id, &"dry")
		return
	items[S_LOADED] -= 1
	cooldown[id] = 0.85
	_play_attack.rpc(id, SHOTGUN)
	if _creature_in_sight(origin, aim, 12.0 if ai.grounded_state() else 16.0, 0.9):
		_spirit_hit.rpc(creature.position + Vector3.UP * 1.5, id)
		if ai.state == WendigoAI.State.CANOPY:
			creature.position.y = WendigoMap.floor_height(creature.position)
			ai.stun(2.5)
			_notify(id, "O sal o derrubou do galho. Agora é fogo!")
		else:
			ai.flee(hunters[id].position, 5.0)
			_notify(id, "O sal só o atrasou.")
	_send_state()


## De perto e na mira, encharca a criatura; senão deixa uma poça no chão.
func _pour(id: int, origin: Vector3, aim: Vector3, items: Array) -> void:
	if items[S_GAS] <= 0:
		_notify(id, "Acabou a gasolina. Há mais no porta-malas.")
		return
	var hunter: Hunter = hunters[id]
	var feet := Vector3(hunter.position.x, WendigoMap.floor_height(hunter.position) + 0.02, hunter.position.z)
	var ring := aim.y < -0.8
	if ring and items[S_GAS] < RING_COST:
		_notify(id, "Não há gasolina para um anel inteiro.")
		return
	items[S_GAS] -= RING_COST if ring else 1
	cooldown[id] = 0.9
	_play_pour.rpc(id)
	if ring:
		_sequence += 1
		_spawn_puddle.rpc(_sequence, feet, RING_RADIUS)
	elif ai.grounded_state() and _flat(creature.position).distance_to(_flat(hunter.position)) <= SOAK_RANGE \
			and _creature_in_sight(origin, aim, SOAK_RANGE + 2.0, 1.1):
		soaked_left = SOAK_SECONDS
		ai.flee(hunter.position, 2.5)
		_notify_all("Ele está encharcado! Fogo, antes que a neve lave.")
	else:
		var flat := Vector3(aim.x, 0, aim.z).normalized() if Vector2(aim.x, aim.z).length() > 0.05 else -hunter.global_basis.z
		var at := feet + flat * 1.8
		at.y = WendigoMap.floor_height(at) + 0.02
		_sequence += 1
		_spawn_puddle.rpc(_sequence, at, PUDDLE_RADIUS)
	_send_state()


func _throw(id: int, origin: Vector3, aim: Vector3, items: Array, stock: int, molotov: bool) -> void:
	if items[stock] <= 0:
		_notify(id, "Acabaram. Há mais no porta-malas.")
		return
	items[stock] -= 1
	cooldown[id] = 0.9
	_sequence += 1
	_spawn_projectile.rpc(_sequence, id, origin + aim * 0.42 - Vector3.UP * 0.08, aim * 11.5 + Vector3.UP * 2.4, molotov)
	_play_throw.rpc(id, MOLOTOV if molotov else FLARE)
	_send_state()


func _fire_gun(id: int, origin: Vector3, aim: Vector3, items: Array) -> void:
	if items[S_GUN] <= 0:
		_notify(id, "Pistola sem cargas. Há mais no porta-malas.")
		return
	items[S_GUN] -= 1
	cooldown[id] = 1.2
	var hit := _creature_in_sight(origin, aim, 30.0, 1.0)
	var end := origin + aim * 30.0
	if hit:
		end = creature.position + Vector3.UP * 1.5
	else:
		var query := PhysicsRayQueryParameters3D.create(origin, end, 1)
		var wall := get_world_3d().direct_space_state.intersect_ray(query)
		if not wall.is_empty():
			end = wall.position
	_play_gun.rpc(id, origin + aim * 0.5 - Vector3.UP * 0.15, end)
	if hit:
		_spirit_hit.rpc(end, id)
		creature.position.y = WendigoMap.floor_height(creature.position)
		if not _ignite_creature():
			ai.stun(2.5)
	for puddle_id: int in puddles.keys():
		if (puddles[puddle_id].at as Vector3).distance_to(end) < float(puddles[puddle_id].radius):
			_ignite_puddle(puddle_id)
	_send_state()


## Fogo tocou a criatura. Devolve true se ela estava encharcada.
func _ignite_creature() -> bool:
	if soaked_left <= 0.0:
		return false
	soaked_left = 0.0
	_burn_creature.rpc()
	if _can_die():
		outcome = 1
		_send_state()
	else:
		ai.flee(creature.position, 20.0)
		_notify_all("Ele ardeu, rolou na neve e fugiu para o escuro.")
		_send_state()
	return true


func _ignite_puddle(id: int) -> void:
	if puddles.has(id) and puddles[id].burn <= 0.0:
		_light_puddle.rpc(id)


# --- atualização ---

func _update_case(delta: float) -> void:
	map.follow(local_hunter.camera.global_position)
	_woods(delta)
	_burning_left = maxf(0.0, _burning_left - delta)
	_strike_pose = maxf(0.0, _strike_pose - delta * 2.0)
	for id: int in puddles.keys():
		var puddle: Dictionary = puddles[id]
		if puddle.burn > 0.0:
			puddle.burn -= delta
			if puddle.burn <= 0.0:
				_drop_visual(puddle)
				puddles.erase(id)
	for id: int in patches.keys():
		patches[id].left -= delta
		if patches[id].left <= 0.0:
			_drop_visual(patches[id])
			patches.erase(id)
	if multiplayer.is_server():
		_update_server(delta)
	else:
		creature.position = creature.position.lerp(_snapshot, 1.0 - exp(-13.0 * delta))
	_animate(delta)


func _woods(delta: float) -> void:
	_creak_wait -= delta
	if _creak_wait > 0.0 or outcome != 0:
		return
	_creak_wait = randf_range(6.0, 16.0)
	if WendigoMap.inside_mine(local_hunter.position):
		return
	var angle := randf() * TAU
	var clip: String = ["creak", "owl", "step_2", "creak"].pick_random()
	var noise := Audio.spatial(self, Audio.clip("res://assets/audio/%s.ogg" % clip), randf_range(-6.0, 0.0), 22.0,
		local_hunter.position + Vector3(cos(angle), 0.3, sin(angle)) * randf_range(7.0, 15.0), &"Ambience")
	if noise.stream != null:
		noise.pitch_scale = randf_range(0.55, 0.9)
		noise.finished.connect(noise.queue_free)
		noise.play()


func _fires() -> Array[Dictionary]:
	var fires: Array[Dictionary] = []
	for i in range(campfires.size()):
		if campfires[i]:
			fires.append({"at": _flat(WendigoMap.CAMPFIRES[i]), "radius": CAMPFIRE_RADIUS, "campfire": i})
	for flare: Flare in flares.values():
		if flare.burning:
			fires.append({"at": Vector3(flare.position.x, 0, flare.position.z), "radius": FLARE_RADIUS, "campfire": -1})
	for patch: Dictionary in patches.values():
		fires.append({"at": _flat(patch.at), "radius": MOLOTOV_RADIUS, "campfire": -1})
	for puddle: Dictionary in puddles.values():
		if puddle.burn > 0.0:
			fires.append({"at": _flat(puddle.at), "radius": puddle.radius, "campfire": -1})
	return fires


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	soaked_left = maxf(0.0, soaked_left - delta)
	_step_projectiles(delta)
	if outcome != 0:
		return
	ai.aggression = _aggression()
	# Antes do primeiro documento, nada acontece.
	if found_docs.is_empty():
		return
	var lower := WendigoMap.is_lower(creature.position)
	var preys: Array[Dictionary] = []
	var elsewhere := false
	for id in peer_ids:
		if health[id] == 0:
			continue
		var at: Vector3 = (hunters[id] as Hunter).position
		if WendigoMap.is_lower(at) == lower:
			preys.append({"at": _flat(at), "id": id})
		else:
			elsewhere = true
	if nora_state == 1 and WendigoMap.is_lower(nora.position) == lower:
		preys.append({"at": _flat(nora.position), "id": -1})
	# Ninguém no andar dele: depois de um tempo ele acha outro caminho.
	_level_wait = _level_wait + delta if preys.is_empty() and elsewhere else 0.0
	if _level_wait >= LEVEL_WAIT:
		_level_wait = 0.0
		creature.position = Vector3(0, 0, -68) if lower else Vector3(-14, 0, -153)
		ai.state = WendigoAI.State.HUNT
		ai.hunt_left = 14.0
		_screech.rpc(0.6)
	var fires := _fires()
	ai.pace = creature_pace()
	creature.position = ai.advance(delta, creature.position, preys, fires)
	if ai.grounded_state():
		creature.position.y = WendigoMap.floor_height(creature.position)
	if ai.cue == WendigoAI.Cue.DROP:
		_screech.rpc(0.6)
	elif ai.cue == WendigoAI.Cue.SNUFF:
		campfires[ai.snuffed] = false
		_notify_all("Neve cai de cima. A fogueira apagou.")
		_send_state()
	_touch_fire()
	_strike(delta, preys, fires)
	_update_nora(delta, fires)
	_voices(delta)
	_sync_wait += delta
	if _sync_wait >= 0.08:
		_sync_wait = 0.0
		_update_creature.rpc(creature.position, ai.state == WendigoAI.State.CANOPY)
		_perched = ai.state == WendigoAI.State.CANOPY


## Encharcado, qualquer chama em que encoste o acende; poças seguem o mesmo fogo.
func _touch_fire() -> void:
	var feet := _flat(creature.position)
	var low := _height() < 1.0
	for flare: Flare in flares.values():
		if not flare.burning:
			continue
		for id: int in puddles.keys():
			if _flat(flare.position).distance_to(_flat(puddles[id].at)) < float(puddles[id].radius):
				_ignite_puddle(id)
		if low and _flat(flare.position).distance_to(feet) < 2.0:
			_ignite_creature()
	if not low:
		return
	for patch: Dictionary in patches.values():
		if feet.distance_to(_flat(patch.at)) < MOLOTOV_RADIUS:
			if not _ignite_creature() and ai.state != WendigoAI.State.FLEE:
				ai.flee(patch.at, 6.0)
	for id: int in puddles.keys():
		var puddle: Dictionary = puddles[id]
		var gap: float = feet.distance_to(_flat(puddle.at))
		if puddle.burn > 0.0:
			if gap < puddle.radius:
				_ignite_creature()
		# Pisou na poça (ou cruzou o anel apagado): fica encharcado.
		elif gap < puddle.radius and (puddle.radius <= PUDDLE_RADIUS or gap > puddle.radius - 0.7):
			soaked_left = SOAK_SECONDS
			_splash.rpc(id)
			_notify_all("Ele pisou na gasolina. Acendam!")


func _strike(delta: float, preys: Array[Dictionary], fires: Array[Dictionary]) -> void:
	if not ai.grounded_state() or ai.state == WendigoAI.State.FLEE or ai.state == WendigoAI.State.STUNNED:
		_strike_left = 0.0
		return
	var feet := _flat(creature.position)
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left > 0.0:
			return
		for prey in preys:
			if int(prey.id) == _strike_target and feet.distance_to(prey.at) < WendigoAI.STRIKE_RANGE + 0.3:
				_attack_wait = creature_rest(ESCORT_REST if nora_state != 0 else STRIKE_REST[current_stage() - 1])
				if _strike_target < 0:
					_hurt_nora()
				elif current_stage() < 3:
					# Ainda está brincando: passa raspando e some.
					_notify(_strike_target, "Algo passou raspando por vocês e sumiu nas copas.")
				else:
					creature_damage(_strike_target, CLAW_DAMAGE)
				ai.flee(prey.at, 6.0 if nora_state == 0 else 2.0)
		return
	if _attack_wait > 0.0:
		return
	for prey in preys:
		var at: Vector3 = prey.at
		if feet.distance_to(at) > WendigoAI.STRIKE_RANGE:
			continue
		if fires.any(func(fire: Dictionary) -> bool: return at.distance_to(fire.at) < fire.radius):
			continue
		var lift_height := WendigoMap.floor_height(at) + 1.2
		if not _clear_line(Vector3(feet.x, lift_height, feet.z), Vector3(at.x, lift_height, at.z)):
			continue
		_strike_left = STRIKE_WINDUP
		_strike_target = int(prey.id)
		_telegraph.rpc()
		return


func _hurt_nora() -> void:
	nora_hp -= 1
	if nora_hp <= 0:
		nora_state = -1
		_notify_all("Nora parou de gritar.")
	else:
		_notify_all("Nora foi atingida! Mais um golpe e ela não levanta.")
	_send_state()


func _update_nora(delta: float, fires: Array[Dictionary]) -> void:
	if nora_state != 1:
		return
	if health.get(nora_guide, 0) == 0:
		for id in peer_ids:
			if health[id] > 0:
				nora_guide = id
				break
	# O frio: longe do fogo ela esfria, para e precisa de calor ao lado.
	var at_flat := _flat(nora.position)
	var warm := fires.any(func(fire: Dictionary) -> bool: return at_flat.distance_to(fire.at) < fire.radius + 0.4)
	var before_warmth := nora_warmth
	nora_warmth = clampf(nora_warmth + delta / (NORA_WARM_SECONDS if warm else -NORA_COLD_SECONDS), 0.0, 1.0)
	if nora_warmth < 0.3 and before_warmth >= 0.3:
		_notify_all("Nora está tremendo demais. Acendam alguma coisa perto dela.")
	if nora_warmth <= 0.0:
		return
	var guide: Hunter = hunters[nora_guide]
	var target := _flat(guide.position)
	if WendigoMap.is_lower(target) != WendigoMap.is_lower(nora.position):
		# O guia mudou de andar: ela espera na plataforma do elevador.
		var lever := WendigoMap.LIFT_DOWN if WendigoMap.is_lower(nora.position) else WendigoMap.LIFT_UP
		target = Vector3(0, 0, lever.z - 1.0)
	var flat := _flat(nora.position)
	if flat.distance_to(target) > 1.8:
		var next := target
		var first := ai.graph.get_closest_point(flat)
		var last := ai.graph.get_closest_point(target)
		if first >= 0 and last >= 0 and first != last \
				and not _clear_line(nora.position + Vector3.UP, target + Vector3.UP * (WendigoMap.floor_height(target) + 1.0)):
			var path := ai.graph.get_point_path(first, last)
			var index := 0
			while index < path.size() - 1 and flat.distance_to(_flat(path[index])) < 0.7:
				index += 1
			if not path.is_empty():
				next = _flat(path[index])
		var moved := flat.move_toward(next, NORA_SPEED * delta)
		var motion := moved - flat
		nora.position = Vector3(moved.x, WendigoMap.floor_height(moved), moved.z)
		if not motion.is_zero_approx():
			nora.rotation.y = atan2(-motion.x, -motion.z)
		_move_nora.rpc(nora.position, nora.rotation.y)
	var trunk := trunk_point()
	if Vector2(nora.position.x - trunk.x, nora.position.z - trunk.z).length() < 5.0:
		nora_state = 2
		_notify_all("Nora entrou no Maverick e trancou as portas. Ele vem vindo.")
		ai.drop()
		_screech.rpc(0.9)
		_send_state()


func _voices(delta: float) -> void:
	_voice_wait -= delta
	if _voice_wait > 0.0:
		return
	_voice_wait = ai.rng.randf_range(20.0, 38.0)
	var alive: Array = peer_ids.duplicate()
	alive = alive.filter(func(id: int) -> bool: return health[id] > 0)
	if alive.is_empty() or ai.grounded_state() and WendigoMap.inside_mine(creature.position):
		return
	var id: int = alive[ai.rng.randi_range(0, alive.size() - 1)]
	var line: String = VOICES[ai.rng.randi_range(0, VOICES.size() - 1)]
	if peer_ids.size() > 1 and ai.rng.randf() < 0.5:
		line = PARTNER_VOICE
	var pitch := 1.35 if line != VOICES[1] else 0.9
	if id == multiplayer.get_unique_id():
		_hear_voice(creature.position, line, pitch)
	else:
		_hear_voice.rpc_id(id, creature.position, line, pitch)


func _animate(delta: float) -> void:
	var motion := creature.position - _last_at
	_last_at = creature.position
	_speed = lerpf(_speed, minf(Vector2(motion.x, motion.z).length() / maxf(delta, 0.0001), 6.0), 1.0 - exp(-8.0 * delta))
	if Vector2(motion.x, motion.z).length() > 0.005:
		creature.rotation.y = rotate_toward(creature.rotation.y, atan2(-motion.x, -motion.z), 7.0 * delta)
	var perched := _height() > 2.0
	body.animate(delta, _speed, perched, _strike_pose)
	body.visible = outcome == 0 or _burning_left > 0.0


func _threat_position() -> Vector3:
	return creature.position + Vector3.UP * 1.4


func _emf_distance(at: Vector3) -> float:
	return at.distance_to(creature.position) * 0.7


func _pose_allowed(at: Vector3) -> bool:
	return absf(at.x) <= 72.0 and at.z >= -180.0 and at.z <= 34.0 and absf(at.y) <= 6.0


# --- suprimentos, estado e HUD ---

func _refill(id: int, bag: Array) -> void:
	var items: Array = supplies[id]
	if SHOTGUN in bag:
		items[S_LOADED] = ShotgunAmmo.CHAMBER
		items[S_POCKET] = spare_shells()
	if FUEL in bag:
		items[S_GAS] = stock(GAS_STOCK)
	if FLARE in bag:
		items[S_FLARES] = stock(FLARE_STOCK)
	if FLARE_GUN in bag:
		items[S_GUN] = stock(GUN_STOCK)
	if MOLOTOV in bag:
		items[S_MOLOTOV] = stock(MOLOTOV_STOCK)


func _case_state() -> Dictionary:
	return {"fires": campfires, "nora": nora_state, "nora_at": nora.position, "soaked": soaked_left,
		"galleries": galleries}


func _apply_case_state(state: Dictionary) -> void:
	campfires = (state.fires as Array).duplicate()
	for i in range(campfires.size()):
		map.set_campfire(i, campfires[i])
	for number in [1, 2, 3]:
		map.set_gate(number, stage_done(number))
	var rooms: Array = state.galleries
	for i in range(3):
		if rooms[i] == 1:
			map.open_gallery(i)
		elif rooms[i] == 2 and not _collapsed.has(i):
			_collapsed[i] = true
			map.collapse_gallery(i)
	galleries = rooms.duplicate()
	nora_state = state.nora
	if not multiplayer.is_server():
		nora.position = state.nora_at
		soaked_left = state.soaked
	nora.visible = nora_state >= 0 and nora_state != 2
	map.cage.visible = nora_state == 0

var _collapsed := {}


func _case_prompt() -> String:
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	if _aimed_clue(origin, aim) >= 0:
		return "[E] Examinar"
	if _aimed_lift(origin, aim) != 0:
		return "[E] Puxar a alavanca"
	if _aimed_gallery(origin, aim) >= 0:
		return "[E] Arrancar as tábuas"
	if _aims_at_nora(origin, aim):
		return "[E] Soltar Nora"
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	if _aimed_puddle(origin, aim) != 0:
		return "[E] Acender a gasolina" if FUEL in bag else "Gasolina no chão. Falta o isqueiro."
	var fire := _aimed_campfire(origin, aim)
	if fire >= 0 and not campfires[fire]:
		return "[E] Acender a fogueira" if FUEL in bag else "Fogueira apagada. Falta o isqueiro."
	return ""


## O diário registra só o que foi visto e o que há para fazer, sem concluir.
func _case_journal() -> Array:
	var goal := "Três pessoas sumiram em três noites. Leiam, grifem e preencham a ficha."
	if investigation_done():
		goal = "A ficha confere. O elevador no fundo da mina desce ao nível lacrado."
	if nora_state == 1:
		goal = "Levem Nora até o Maverick. Longe do fogo ela não aguenta o frio."
	elif nora_state != 0:
		goal = "Encharquem-no com gasolina (de perto, ou faça-o pisar nela) e acendam."
	if outcome != 0:
		goal = _result_text(outcome == 1)
	var transcript := "DIÁRIO DE CAMPO\n%s • %s\n\n%s" % [CASE_TITLE, CASE_LOCATION, goal]
	return [transcript, "", "", goal]


func _result_text(won: bool) -> String:
	if not won:
		return DEFEAT_SOLO if _solo() else DEFEAT
	return VICTORY + "\n" + (NORA_SAVED if nora_state > 0 else NORA_LOST)


# --- projéteis (simulados no anfitrião) ---

func _step_projectiles(delta: float) -> void:
	for id: int in flares.keys():
		var flare: Flare = flares[id]
		if flare.has_meta(&"molotov"):
			var falling := flare.velocity.y
			flare.server_step(delta, get_world_3d())
			# Estoura no primeiro impacto.
			if flare.age > Flare.IGNITE_DELAY and (flare.resting or (falling < 0.0 and flare.velocity.y >= 0.0) or flare.position.y - WendigoMap.floor_height(flare.position) < 0.12):
				_break_molotov.rpc(id, Vector3(flare.position.x, WendigoMap.floor_height(flare.position) + 0.02, flare.position.z))
				continue
		else:
			flare.server_step(delta, get_world_3d())
		_move_projectile.rpc(id, flare.position, flare.velocity, flare.resting)
		if flare.burning and flare.age >= Flare.BURN_SECONDS:
			_extinguish.rpc(id)


func _drop_visual(entry: Dictionary) -> void:
	if entry.has("node") and is_instance_valid(entry.node):
		entry.node.queue_free()


# --- RPCs ---

@rpc("authority", "call_remote", "unreliable_ordered")
func _update_creature(at: Vector3, perched: bool) -> void:
	_snapshot = at
	_perched = perched


@rpc("authority", "call_remote", "unreliable_ordered")
func _move_nora(at: Vector3, yaw: float) -> void:
	nora.position = at
	nora.rotation.y = yaw


@rpc("authority", "call_local", "reliable")
func _screech(pitch: float) -> void:
	if outcome == 0 and _screech_player.stream != null:
		_screech_player.pitch_scale = pitch
		_screech_player.play()


@rpc("authority", "call_local", "reliable")
func _telegraph() -> void:
	_strike_pose = 1.0
	_screech(0.75)


@rpc("authority", "call_remote", "reliable")
func _hear_voice(at: Vector3, line: String, pitch: float) -> void:
	if outcome != 0:
		return
	_show_notice(line)
	_voice_player.position = at
	if _voice_player.stream != null:
		_voice_player.pitch_scale = pitch
		_voice_player.play()


@rpc("authority", "call_local", "reliable")
func _burn_creature() -> void:
	_burning_left = 4.0
	var fire := ItemFx.ritual_fire(creature, Vector3.UP * 0.4, Vector2(0.4, 0.4))
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(fire):
			fire.queue_free())
	_screech(1.5)


@rpc("authority", "call_local", "reliable")
func _play_pour(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.pour()
	else:
		hunter.play_gesture(&"gas")


@rpc("authority", "call_local", "reliable")
func _play_throw(id: int, slot: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		if slot == FLARE:
			hunter.equipment_view.throw_flare()
		else:
			hunter.equipment_view.throw_bottle()
	else:
		hunter.play_gesture(&"flare")


@rpc("authority", "call_local", "reliable")
func _play_gun(id: int, from: Vector3, to: Vector3) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.fire_flare_gun()
	ItemAudio.play_at(self, "flare_strike", from, 2.0, 40.0, 0.7)
	var spark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	spark.mesh = mesh
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission = Color("#ff4a20")
	glow.emission_energy_multiplier = 5.0
	spark.material_override = glow
	var light := OmniLight3D.new()
	light.light_color = Color("#ff5a28")
	light.light_energy = 4.0
	light.omni_range = 7.0
	spark.add_child(light)
	spark.position = from
	add_child(spark)
	var tween := spark.create_tween()
	tween.tween_property(spark, "position", to, from.distance_to(to) / 45.0)
	tween.tween_interval(0.5)
	tween.tween_callback(spark.queue_free)


@rpc("authority", "call_local", "reliable")
func _spawn_puddle(id: int, at: Vector3, radius: float) -> void:
	var holder := Node3D.new()
	add_child(holder)
	if radius > PUDDLE_RADIUS:
		for i in range(16):
			var angle := i * TAU / 16.0
			ItemFx.gas_stains(holder, at + Vector3(cos(angle), 0, sin(angle)) * radius, Vector2(0.4, 0.4))
	else:
		ItemFx.gas_stains(holder, at, Vector2(1.0, 1.0))
	puddles[id] = {"at": at, "burn": 0.0, "radius": radius, "node": holder}


@rpc("authority", "call_local", "reliable")
func _light_puddle(id: int) -> void:
	if not puddles.has(id):
		return
	var puddle: Dictionary = puddles[id]
	_drop_visual(puddle)
	var holder := Node3D.new()
	add_child(holder)
	if puddle.radius > PUDDLE_RADIUS:
		puddle.burn = RING_BURN
		for i in range(7):
			var angle := i * TAU / 7.0
			ItemFx.ritual_fire(holder, puddle.at + Vector3(cos(angle), 0, sin(angle)) * float(puddle.radius), Vector2(0.7, 0.7))
	else:
		puddle.burn = PUDDLE_BURN
		ItemFx.ritual_fire(holder, puddle.at, Vector2(0.9, 0.9))
	puddle.node = holder


@rpc("authority", "call_local", "reliable")
func _splash(id: int) -> void:
	if puddles.has(id):
		_drop_visual(puddles[id])
		puddles.erase(id)


@rpc("authority", "call_local", "reliable")
func _spawn_projectile(number: int, thrower: int, at: Vector3, velocity: Vector3, molotov: bool) -> void:
	var flare := Flare.new()
	flare.flare_id = number
	flare.owner_id = thrower
	flare.ground = func(x: float, z: float) -> float: return WendigoMap.floor_height(Vector3(x, 0, z))
	flare.position = at
	flare.velocity = velocity
	if molotov:
		flare.set_meta(&"molotov", true)
	add_child(flare)
	flares[number] = flare


@rpc("authority", "call_remote", "unreliable_ordered")
func _move_projectile(number: int, at: Vector3, velocity: Vector3, resting: bool) -> void:
	var flare := flares.get(number) as Flare
	if flare != null:
		flare.position = at
		flare.velocity = velocity
		flare.resting = resting


@rpc("authority", "call_local", "reliable")
func _break_molotov(number: int, at: Vector3) -> void:
	var flare := flares.get(number) as Flare
	if flare != null:
		flare.queue_free()
		flares.erase(number)
	ItemAudio.play_at(self, "flare_bounce", at, 4.0, 30.0, 0.5)
	patches[number] = {"at": at, "left": MOLOTOV_BURN, "node": ItemFx.ritual_fire(self, at, Vector2(1.6, 1.6))}


@rpc("authority", "call_local", "reliable")
func _extinguish(number: int) -> void:
	var flare := flares.get(number) as Flare
	if flare != null:
		flare.extinguish()
