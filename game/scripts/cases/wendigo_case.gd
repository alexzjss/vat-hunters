## Caso 2 — A Galeria Fechada (Wendigo). Três etapas de pistas, uma sobrevivente
## para tirar da despensa e uma criatura que só morre encharcada e em chamas.
extends "res://scripts/cases/hunt_case.gd"

const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const Scenes := preload("res://scripts/cinematics/wendigo_scenes.gd")
const NoraFigure := preload("res://scripts/creatures/nora_figure.gd")
const ARRIVAL_NOTICE := "Vale do Corvo. A estrada fechou atrás de vocês. Peguem até 3 itens na maleta."
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const WendigoBody := preload("res://scripts/creatures/wendigo_body.gd")
const Capture := preload("res://scripts/cases/wendigo_capture.gd")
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

const GAS_STOCK := 6
const FLARE_STOCK := 3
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
const CLAW_DAMAGE := 30
const STRIKE_WINDUP := 0.55
const NORA_SPEED := 3.2

const STAGE_TITLES := ["Quem sumiu?", "O que é isso?", "Onde ele come?"]
const STAGE_PLACES := ["Refeitório, enfermaria e alojamento", "Trilha na mata e cabana do rádio", "Galerias da mina"]
const STAGE_OPENED := [
	"Três sumidos, e uma voz que não é mais deles. A cerca da trilha cedeu.",
	"Não é bicho. É o que o consórcio lacrou em 1978. As tábuas da mina cederam.",
	"Nora está na despensa. Tirem-na de lá.",
]
## Nove provas, três por etapa, na ordem de WendigoMap.clue_points.
const PROOFS := [
	{"name": "lista do refeitório",
		"text": "Refeitório — lista de ponto: três nomes riscados a lápis em três semanas. O último, “N. Sarmento”, há duas noites."},
	{"name": "diário da enfermeira",
		"text": "Enfermaria — diário: “Juraram ouvir o Davi pedindo socorro na mata. O Davi estava morto na minha maca. A voz não soltava vapor no frio.”"},
	{"name": "gravação no rádio",
		"text": "Alojamento — fita do rádio: a voz de um sumido repete a mesma frase, igual em cada vez: “Tá quente aí? Deixa eu entrar.”"},
	{"name": "marcas de garra",
		"text": "Trilha — quatro sulcos a três metros do chão. O que fez isso estava em cima, olhando para baixo."},
	{"name": "varal de ossos",
		"text": "Trilha — ossos partidos ao meio e chupados. Nenhum foi cozido. Perto, a fogueira foi apagada com neve jogada de cima."},
	{"name": "relatório de 1978",
		"text": "Cabana do rádio — relatório VF-17: “Lacrar a galeria 3 com os cinco dentro. Parar a extração custa mais que a indenização.”"},
	{"name": "mapa da mina",
		"text": "Galeria oeste — mapa riscado a unha: 61 marcas, uma por dia, e um círculo no salão do fundo."},
	{"name": "crachá de Elias Crane",
		"text": "Vagonete — crachá “E. Crane, capataz”. No verso: “O frio não passa. A fome não passa. Só o fogo eu não aguento.”"},
	{"name": "casaco de Nora",
		"text": "Boca da despensa — o casaco vermelho de Nora, ainda morno. Ela está viva lá dentro."},
]
const VOICES := [
	"Uma voz na neve: “Aqui… me ajuda, eu não sinto as pernas.”",
	"Uma voz na neve: “Tá quente aí? Deixa eu entrar.”",
	"Uma voz na neve: “É a Nora. Vem sozinho.”",
]
const PARTNER_VOICE := "A voz do seu parceiro: “Ei! Aqui atrás, vem rápido!”"
const ITEM_INFO := {
	EMF: ["leitor EMF", "Aponta provas; o frio denuncia a criatura"],
	SHOTGUN: ["espingarda de sal", "Só atrasa; derruba-o dos galhos"],
	FUEL: ["gasolina e isqueiro", "Encharca, faz poças e acende fogueiras"],
	LAMP: ["lanterna", "Ilumina a neve e as galerias"],
	FLARE: ["sinalizadores", "Fogo no chão que o prende e o afasta"],
	FLARE_GUN: ["pistola sinalizadora", "Fogo à distância, dois tiros"],
	MOLOTOV: ["coquetéis incendiários", "Área em chamas por alguns segundos"],
}
const VICTORY := "Elias Crane ardeu até não sobrar fome. O Vale do Corvo ficou em silêncio."
const NORA_SAVED := "Nora Sarmento saiu viva. Ela lembra do selo VF-17 num caminhão, este mês."
const NORA_LOST := "Nora não saiu. O relatório vai dizer que ela se perdeu na nevasca."
const NORA_LEFT := "Nora foi achada na despensa pela equipe de resgate, tarde demais para falar."
const DEFEAT := "Os caçadores não voltaram. A neve cobriu o Maverick antes do amanhecer."
const DEFEAT_SOLO := "O caçador não voltou. A neve cobriu o Maverick antes do amanhecer."
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\nClique usa o item · gasolina: encharca de perto ou derrama no chão\n[E] acende fogueira ou poça (com o isqueiro) e investiga\nO fogo o afasta\nAgarrado: mire e ataque para ele largar · [E] grita · Ctrl anda sem barulho\nTab/J dossiê de campo · Esc abrir ou fechar este menu"

var map: WendigoMap
var creature: Node3D
var body: WendigoBody
var ai := WendigoAI.new()
var capture: Capture
var _pose := &""
var clues: Array = [false, false, false, false, false, false, false, false, false]
var campfires: Array = [true, true, false, false]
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
var _perched := true
var _airborne := false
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


func _build_case() -> void:
	map = WendigoMap.new()
	map.name = "Map"
	add_child(map)
	ai.setup(WendigoMap.NAV_POINTS, WendigoMap.NAV_LINKS, WendigoMap.PERCHES, case_seed)
	for z in WendigoMap.GATE_Z:
		ai.set_barrier(z, false)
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
	capture = Capture.new()
	capture.name = "Capture"
	capture.case = self
	add_child(capture)
	nora = NoraFigure.new()
	nora.name = "Nora"
	nora.position = Vector3(5.2, 0, -101.8)
	nora.rotation.y = PI
	add_child(nora)


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	for hunter: Hunter in hunters.values():
		hunter.can_sneak = true
	for i in range(campfires.size()):
		map.set_campfire(i, campfires[i])
	_show_notice(ARRIVAL_NOTICE)


# --- cenas ---

func _intro_cine() -> Node3D:
	var scene := Scenes.new()
	scene.kind = Scenes.Kind.ARRIVAL
	scene.map = map
	return scene


func _has_ending() -> bool:
	return true


func _ending_data() -> Dictionary:
	return {"saved": nora_state > 0}


func _ending_cine(data: Dictionary) -> Node3D:
	var scene := Scenes.new()
	scene.kind = Scenes.Kind.SAVED if data.saved else Scenes.Kind.EMPTY
	scene.map = map
	return scene


func _parked_nodes() -> Array:
	return super() + [nora, creature]


func _after_intro() -> void:
	map.road_block.show()
	_show_notice(ARRIVAL_NOTICE)


# --- progresso ---

func stage_count(stage: int) -> int:
	var count := 0
	for i in range((stage - 1) * 3, stage * 3):
		count += 1 if clues[i] else 0
	return count


func current_stage() -> int:
	for stage in [1, 2]:
		if stage_count(stage) < 3:
			return stage
	return 3


## Todas as provas reunidas: só agora o fogo mata.
func solved() -> bool:
	return clues.all(func(found: bool) -> bool: return found)


func _aggression() -> int:
	if stage_count(2) == 3 or nora_state == 1 or nora_state == 2:
		return 2
	return 1 if stage_count(1) == 3 else 0


func _clue_targets() -> Array[Vector3]:
	return map.clue_points


func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	var targets := _clue_targets()
	for i in range(targets.size()):
		if not clues[i] and _aims_at(origin, aim, targets[i], 3.0, 0.7):
			var offset := targets[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


func _aimed_campfire(origin: Vector3, aim: Vector3) -> int:
	for i in range(WendigoMap.CAMPFIRES.size()):
		if _aims_at(origin, aim, WendigoMap.CAMPFIRES[i] + Vector3.UP * 0.3, 3.2, 0.9):
			return i
	return -1


func _aimed_puddle(origin: Vector3, aim: Vector3) -> int:
	for id: int in puddles:
		var puddle: Dictionary = puddles[id]
		if puddle.burn <= 0.0 and _aims_at(origin, aim, puddle.at + Vector3.UP * 0.1, 3.0, 1.0):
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
	if _captive(id):
		capture.captive_action(id, kind, slot, aim)
		return
	if kind == ACT_ATTACK and slot in [SHOTGUN, FLARE_GUN]:
		capture.alert()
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
		var stage := clue / 3 + 1
		if stage > current_stage():
			_notify(id, "Isto ainda não faz sentido. Fechem a etapa anterior.")
			return
		clues[clue] = true
		if stage_count(stage) == 3:
			_notify_all(STAGE_OPENED[stage - 1])
			if stage == 1:
				ai.drop()
		else:
			_notify(id, "Registrado: %s (%d/3 — %s)" % [PROOFS[clue].name, stage_count(stage), STAGE_TITLES[stage - 1]])
		_send_state()
		return
	if _aims_at_nora(origin, aim):
		if not (clues[6] and clues[7] and clues[8]):
			_notify(id, "A gaiola está travada. Entendam primeiro o que há aqui embaixo.")
			return
		nora_state = 1
		nora_guide = id
		_notify_all("Nora: “Ele imita a gente… não respondam.” Levem-na até o carro.")
		ai.aggression = 2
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
			creature.position.y = 0.0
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
	items[S_GAS] -= 1
	cooldown[id] = 0.9
	_play_pour.rpc(id)
	var hunter: Hunter = hunters[id]
	if ai.grounded_state() and creature.position.distance_to(hunter.position) <= SOAK_RANGE \
			and _creature_in_sight(origin, aim, SOAK_RANGE + 2.0, 1.1):
		soaked_left = SOAK_SECONDS
		ai.flee(hunter.position, 2.5)
		_notify_all("Ele está encharcado! Fogo, antes que a neve lave.")
	else:
		var flat := Vector3(aim.x, 0, aim.z).normalized() if Vector2(aim.x, aim.z).length() > 0.05 else -hunter.global_basis.z
		var at := Vector3(hunter.position.x, 0.02, hunter.position.z) + flat * 1.8
		_sequence += 1
		_spawn_puddle.rpc(_sequence, at)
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
		creature.position.y = 0.0
		if not _ignite_creature():
			ai.stun(2.5)
	for puddle_id: int in puddles.keys():
		if (puddles[puddle_id].at as Vector3).distance_to(end) < PUDDLE_RADIUS:
			_ignite_puddle(puddle_id)
	_send_state()


## Fogo tocou a criatura. Devolve true se ela estava encharcada.
func _ignite_creature() -> bool:
	if soaked_left <= 0.0:
		return false
	soaked_left = 0.0
	_burn_creature.rpc()
	if solved():
		outcome = 1
		if nora_state == 1:
			nora_state = 2
		_send_state()
	else:
		ai.flee(creature.position, 25.0)
		_notify_all("Ele ardeu e fugiu. Algo ainda o segura aqui: falta entender onde ele guarda a fome.")
		_send_state()
	return true


func _ignite_puddle(id: int) -> void:
	if puddles.has(id) and puddles[id].burn <= 0.0:
		_light_puddle.rpc(id)


# --- atualização ---

func _update_case(delta: float) -> void:
	map.follow(local_hunter.camera.global_position)
	_burning_left = maxf(0.0, _burning_left - delta)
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
	capture.step(delta)
	if multiplayer.is_server():
		_update_server(delta)
	else:
		creature.position = creature.position.lerp(_snapshot, 1.0 - exp(-13.0 * delta))
	_animate(delta)


func _fires() -> Array[Dictionary]:
	var fires: Array[Dictionary] = []
	for i in range(campfires.size()):
		if campfires[i]:
			fires.append({"at": WendigoMap.CAMPFIRES[i], "radius": CAMPFIRE_RADIUS, "campfire": i})
	for flare: Flare in flares.values():
		if flare.burning:
			fires.append({"at": Vector3(flare.position.x, 0, flare.position.z), "radius": FLARE_RADIUS, "campfire": -1})
	for patch: Dictionary in patches.values():
		fires.append({"at": patch.at, "radius": MOLOTOV_RADIUS, "campfire": -1})
	for puddle: Dictionary in puddles.values():
		if puddle.burn > 0.0:
			fires.append({"at": puddle.at, "radius": PUDDLE_RADIUS, "campfire": -1})
	return fires


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	soaked_left = maxf(0.0, soaked_left - delta)
	_step_projectiles(delta)
	if outcome != 0:
		return
	for number in [1, 2]:
		ai.set_barrier(WendigoMap.GATE_Z[number - 1], _gate_open(number))
	ai.aggression = _aggression()
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if capture.is_free(id):
			preys.append({"at": (hunters[id] as Hunter).position, "id": id})
	if nora_state == 1:
		preys.append({"at": nora.position, "id": -1})
	var fires := _fires()
	ai.pace = creature_pace()
	if not capture.driving():
		creature.position = ai.advance(delta, creature.position, preys, fires)
	else:
		ai.timer -= delta
		ai.cue = WendigoAI.Cue.NONE
	if ai.cue == WendigoAI.Cue.DROP:
		_screech.rpc(0.6)
	elif ai.cue == WendigoAI.Cue.SNUFF:
		campfires[ai.snuffed] = false
		_notify_all("Neve cai de cima. A fogueira apagou.")
		_send_state()
	_touch_fire()
	capture.server_step(delta, fires)
	if outcome != 0:
		return
	if capture.driving():
		_strike_left = 0.0
	else:
		_strike(delta, preys, fires)
	_update_nora(delta)
	_voices(delta)
	_sync_wait += delta
	if _sync_wait >= 0.08:
		_sync_wait = 0.0
		_update_creature.rpc(creature.position, ai.state == WendigoAI.State.CANOPY)
		_perched = ai.state == WendigoAI.State.CANOPY
		var pose := _server_pose()
		if pose != _pose:
			_set_pose.rpc(pose)


## Encharcado, qualquer chama em que encoste o acende; poças seguem o mesmo fogo.
func _touch_fire() -> void:
	var feet := Vector3(creature.position.x, 0, creature.position.z)
	for flare: Flare in flares.values():
		if not flare.burning:
			continue
		for id: int in puddles.keys():
			if Vector2(flare.position.x - puddles[id].at.x, flare.position.z - puddles[id].at.z).length() < PUDDLE_RADIUS:
				_ignite_puddle(id)
		if creature.position.y < 1.0 and flare.global_position.distance_to(feet) < 2.0:
			_ignite_creature()
	if creature.position.y >= 1.0:
		return
	for patch: Dictionary in patches.values():
		if feet.distance_to(patch.at) < MOLOTOV_RADIUS:
			if not _ignite_creature() and ai.state != WendigoAI.State.FLEE:
				ai.flee(patch.at, 6.0)
	for id: int in puddles.keys():
		var puddle: Dictionary = puddles[id]
		if feet.distance_to(puddle.at) < PUDDLE_RADIUS:
			if puddle.burn > 0.0:
				_ignite_creature()
			else:
				# Pisou na poça: fica encharcado.
				soaked_left = SOAK_SECONDS
				_splash.rpc(id)
				_notify_all("Ele pisou na gasolina. Acendam!")


func _strike(delta: float, preys: Array[Dictionary], fires: Array[Dictionary]) -> void:
	if not ai.grounded_state() or ai.state == WendigoAI.State.FLEE or ai.state == WendigoAI.State.STUNNED:
		_strike_left = 0.0
		return
	var feet := Vector3(creature.position.x, 0, creature.position.z)
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left > 0.0:
			return
		for prey in preys:
			if int(prey.id) == _strike_target and feet.distance_to(prey.at) < WendigoAI.STRIKE_RANGE + 0.3:
				_attack_wait = creature_rest(1.8)
				if _strike_target < 0:
					_hurt_nora()
				else:
					creature_damage(_strike_target, CLAW_DAMAGE)
				ai.flee(prey.at, 4.0 if _aggression() < 2 else 2.0)
		return
	if _attack_wait > 0.0:
		return
	for prey in preys:
		var at: Vector3 = prey.at
		if feet.distance_to(at) > WendigoAI.STRIKE_RANGE:
			continue
		if fires.any(func(fire: Dictionary) -> bool: return at.distance_to(fire.at) < fire.radius):
			continue
		if not _clear_line(feet + Vector3.UP * 1.2, at + Vector3.UP * 1.2):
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


func _update_nora(delta: float) -> void:
	if nora_state != 1:
		return
	if not capture.is_free(nora_guide):
		for id in peer_ids:
			if capture.is_free(id):
				nora_guide = id
				break
	var guide: Hunter = hunters[nora_guide]
	var target := Vector3(guide.position.x, 0, guide.position.z)
	if nora.position.distance_to(target) > 1.8:
		var next := target
		var first := ai.graph.get_closest_point(nora.position)
		var last := ai.graph.get_closest_point(target)
		if first >= 0 and last >= 0 and first != last and not _clear_line(nora.position + Vector3.UP, target + Vector3.UP):
			var path := ai.graph.get_point_path(first, last)
			var index := 0
			while index < path.size() - 1 and nora.position.distance_to(path[index]) < 0.7:
				index += 1
			if not path.is_empty():
				next = path[index]
		var before := nora.position
		nora.position = nora.position.move_toward(next, NORA_SPEED * delta)
		var motion := nora.position - before
		if not motion.is_zero_approx():
			nora.rotation.y = atan2(-motion.x, -motion.z)
		_move_nora.rpc(nora.position, nora.rotation.y)
	var trunk := trunk_point()
	if Vector2(nora.position.x - trunk.x, nora.position.z - trunk.z).length() < 5.0:
		nora_state = 2
		_notify_all("Nora entrou no Maverick e trancou as portas. Agora terminem isto.")
		_send_state()


func _voices(delta: float) -> void:
	_voice_wait -= delta
	if _voice_wait > 0.0:
		return
	_voice_wait = ai.rng.randf_range(20.0, 38.0)
	var alive: Array = peer_ids.duplicate()
	alive = alive.filter(func(id: int) -> bool: return health[id] > 0)
	if alive.is_empty() or solved() and ai.aggression >= 2 and ai.grounded_state() and creature.position.z < -66.0:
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
	var mode := _pose
	if _burning_left > 0.0 and outcome == 1:
		mode = &"dead"
	var vaulting := mode == &"" and creature.position.y > 2.0 \
			and motion.length() > 3.0 * maxf(delta, 0.0001) and motion.length() < 2.0
	if vaulting:
		mode = &"vault"
		body.rise = clampf(motion.y / maxf(delta, 0.0001) / 2.5, -1.0, 1.0)
	elif mode == &"" and creature.position.y > 2.0:
		mode = &"perch"
	if vaulting != _airborne:
		_airborne = vaulting
		# O galho que o soltou ou o recebeu treme e despeja neve.
		if outcome == 0 and creature.position.y > 2.0:
			capture.branch_shake(creature.position)
	body.animate(delta, _speed, mode)
	body.visible = outcome == 0 or _burning_left > 0.0


func _threat_position() -> Vector3:
	return creature.position + Vector3.UP * 1.4


func _emf_distance(at: Vector3) -> float:
	var stage := current_stage()
	var distance := INF
	for i in range((stage - 1) * 3, stage * 3):
		if not clues[i]:
			distance = minf(distance, at.distance_to(_clue_targets()[i]) * 0.8)
	return distance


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


func _gate_open(number: int) -> bool:
	return stage_count(number) == 3 or capture.gate_forced(number)


## Na dupla, preso ou derrubado não age; sozinho, a gaiola ainda não é o fim.
func _team_lost() -> bool:
	return Array(peer_ids).all(func(id: int) -> bool:
		return health[id] == 0 or (not _solo() and (hunters[id] as Hunter).captive == &"caged"))


func _case_progress() -> float:
	return capture.progress()


func _server_pose() -> StringName:
	var pose := capture.pose()
	if pose != &"":
		return pose
	if ai.state == WendigoAI.State.STUNNED:
		return &"stunned"
	if ai.state == WendigoAI.State.FLEE:
		return &"flee"
	return &""


@rpc("authority", "call_local", "reliable")
func _set_pose(pose: StringName) -> void:
	_pose = pose


func _case_state() -> Dictionary:
	return {"capture": capture.state(), "clues": clues, "fires": campfires, "nora": nora_state, "nora_at": nora.position, "soaked": soaked_left}


func _apply_case_state(state: Dictionary) -> void:
	var found: Array = state.clues
	for i in range(found.size()):
		if found[i] and not _seen_clues.has(i):
			_seen_clues[i] = true
			hud.flag_clue()
	clues = found.duplicate()
	campfires = (state.fires as Array).duplicate()
	for i in range(campfires.size()):
		map.set_campfire(i, campfires[i])
	capture.apply_state(state.capture)
	for number in [1, 2]:
		map.set_gate(number, _gate_open(number))
	nora_state = state.nora
	if not multiplayer.is_server():
		nora.position = state.nora_at
		soaked_left = state.soaked
	nora.visible = nora_state >= 0 and nora_state != 2
	map.cage.visible = nora_state == 0

var _seen_clues := {}


func _case_prompt() -> String:
	var held := capture.prompt()
	if not held.is_empty():
		return held
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Registrar " + PROOFS[clue].name
	if _aims_at_nora(origin, aim):
		return "[E] Soltar Nora"
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	if _aimed_puddle(origin, aim) != 0:
		return "[E] Acender a poça" if FUEL in bag else "Poça de gasolina. Falta o isqueiro."
	var fire := _aimed_campfire(origin, aim)
	if fire >= 0 and not campfires[fire]:
		return "[E] Acender a fogueira" if FUEL in bag else "Fogueira apagada. Falta o isqueiro."
	return ""


func _case_journal() -> Array:
	var notes := PackedStringArray()
	if outcome == 0 and not solved():
		notes.append("Objetivo: %s (%s)." % [STAGE_TITLES[current_stage() - 1], STAGE_PLACES[current_stage() - 1]])
	for i in range(PROOFS.size()):
		if clues[i]:
			notes.append(PROOFS[i].text)
	var deduction := PackedStringArray()
	for stage in range(1, 4):
		if stage > current_stage():
			deduction.append("ETAPA %d — trancada" % stage)
			continue
		deduction.append("ETAPA %d — %s  (%d/3)" % [stage, STAGE_TITLES[stage - 1].to_upper(), stage_count(stage)])
	var ritual := "Ainda não sabemos como matá-lo. O fogo o afasta."
	if solved():
		ritual = "Encharquem-no com gasolina (de perto, ou faça-o pisar numa poça) e acendam: sinalizador, pistola ou coquetel."
	if nora_state == 1:
		ritual += "\nLevem Nora até o Maverick."
	if outcome != 0:
		ritual = _result_text(outcome == 1)
	var transcript := "DIÁRIO DE CAMPO\n%s • %s\n\n%s\n\n%s\n\n%s" % [CASE_TITLE, CASE_LOCATION,
		"\n\n".join(notes), "\n".join(deduction), ritual]
	return [transcript, "\n\n".join(notes) if not notes.is_empty() else "Nenhuma pista registrada.",
		"\n".join(deduction), ritual]


func _result_text(won: bool) -> String:
	if not won:
		return DEFEAT_SOLO if _solo() else DEFEAT
	var fate := NORA_LEFT
	if nora_state > 0:
		fate = NORA_SAVED
	elif nora_state < 0:
		fate = NORA_LOST
	return VICTORY + "\n" + fate


# --- projéteis (simulados no anfitrião) ---

func _step_projectiles(delta: float) -> void:
	for id: int in flares.keys():
		var flare: Flare = flares[id]
		if flare.has_meta(&"molotov"):
			var falling := flare.velocity.y
			flare.server_step(delta, get_world_3d())
			# Estoura no primeiro impacto.
			if flare.age > Flare.IGNITE_DELAY and (flare.resting or (falling < 0.0 and flare.velocity.y >= 0.0) or flare.position.y < 0.12):
				_break_molotov.rpc(id, Vector3(flare.position.x, 0.02, flare.position.z))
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
	if pitch < 1.0:
		body.play(&"scream")
	if outcome == 0 and _screech_player.stream != null:
		_screech_player.pitch_scale = pitch
		_screech_player.play()


@rpc("authority", "call_local", "reliable")
func _telegraph() -> void:
	body.play(&"strike")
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
func _spawn_puddle(id: int, at: Vector3) -> void:
	var stain := ItemFx.gas_stains(self, at, Vector2(1.0, 1.0))
	puddles[id] = {"at": at, "burn": 0.0, "node": stain}


@rpc("authority", "call_local", "reliable")
func _light_puddle(id: int) -> void:
	if not puddles.has(id):
		return
	var puddle: Dictionary = puddles[id]
	_drop_visual(puddle)
	puddle.burn = PUDDLE_BURN
	puddle.node = ItemFx.ritual_fire(self, puddle.at, Vector2(0.9, 0.9))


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
	flare.ground = func(_x: float, _z: float) -> float: return 0.0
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
