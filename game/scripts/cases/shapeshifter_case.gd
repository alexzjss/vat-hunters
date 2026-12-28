## Caso 4 — Sem Rosto (Metamorfo). A criatura ocupa o lugar de um morador e o
## original fica escondido. A foto revela os olhos brancos; só a prata, na frente
## do original vivo, acaba com a cópia.
extends "res://scripts/cases/hunt_case.gd"

const TownMap := preload("res://scripts/cases/town_map.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")

const CASE_ID := "case_04_porto_amaro"
const CASE_TITLE := "Sem Rosto"
const CASE_LOCATION := "Porto Amaro"

const EMF := 1
const SHOTGUN := 2
const LAMP := 6
const BLADE := 16
const CAMERA := 17
## Posições em supplies: [arma, filme, livre, bolso].
const S_LOADED := 0
const S_FILM := 1
const S_POCKET := 3

const FILM_STOCK := 8
const BLADE_RANGE := 2.4
const BLADE_PARTNER_DAMAGE := 30
const PHOTO_RANGE := 14.0
const CLAW_DAMAGE := 25
const MOB_DAMAGE := 10
const ALARM_AT := 3
const ALARM_SECONDS := 25.0
const WITNESS_RANGE := 9.0
const STALK_SPEED := 2.6
const CHASE_SPEED := 3.6
const ESCORT_SPEED := 3.3

## Moradores: nome, posto de trabalho e esconderijo do original.
const NAMES := ["Dona Lurdes", "Seu Baltazar", "Nico", "Delegada Moraes", "Irene"]
const POSTS: Array[Vector3] = [
	Vector3(12.6, 0, -7.0), Vector3(10.0, 0, -23.0), Vector3(-7.0, 0, 0.6),
	Vector3(-6.4, 0, -21.6), Vector3(-10.5, 0, -46.5),
]
const HIDES: Array[Vector3] = [
	Vector3(18.6, 0, -38.4), Vector3(19.0, 0, -45.6), Vector3(15.0, 0, -55.8),
	Vector3(19.2, 0, -52.0), Vector3(-15.0, 0, -52.0),
]

const STAGE_TITLES := ["Quem é essa gente?", "O que é isso?", "De onde veio?"]
const STAGE_PLACES := ["lanchonete e posto", "delegacia e beco do posto", "ala antiga do motel"]
const STAGE_OPENED := [
	"Alguém nesta rua está em dois lugares. A delegacia destrancou.",
	"Não é um homem. A chave da ala antiga do motel estava na gaveta.",
	"Ele nunca teve rosto. Achem o original e usem a prata na frente dele.",
]
const PROOFS := [
	{"name": "comanda da lanchonete",
		"text": "Lanchonete — comanda de hoje: o mesmo freguês pediu duas vezes, com um minuto de diferença, em mesas diferentes."},
	{"name": "bilhete amassado",
		"text": "Lanchonete — bilhete: “Se eu disser que sou eu, não acredite. Tira uma foto. Olha os olhos.”"},
	{"name": "registro do posto",
		"text": "Posto — a câmera registra um morador entrando às 23h10 e o mesmo morador já lá dentro desde as 23h."},
	{"name": "livro de ocorrências",
		"text": "Delegacia — ocorrências: em vinte anos, seis moradores juram ter se visto na rua. Todos hospedaram parentes no Caravela."},
	{"name": "foto antiga na parede",
		"text": "Delegacia — foto da festa da cidade: um menino ao fundo com os olhos completamente brancos."},
	{"name": "pele largada",
		"text": "Beco — uma pele inteira, morna, com impressões digitais que não são de ninguém. Ele troca quando ninguém olha."},
	{"name": "buraco na parede",
		"text": "Ala antiga — um buraco na altura dos olhos de uma criança, dando para o quarto 2. O reboco está gasto de tanto encostar."},
	{"name": "livro de hóspedes",
		"text": "Ala antiga — livro de hóspedes: nas margens, letra de criança imitando cada assinatura, cada vez melhor."},
	{"name": "diário do velho Caravela",
		"text": "Ala antiga — diário do pai de Baltazar: “Prata. E só morre se vir o rosto verdadeiro olhando para ele. Senão veste outro.”"},
]
const ITEM_INFO := {
	EMF: ["leitor EMF", "Aponta provas; não distingue gente"],
	SHOTGUN: ["espingarda de sal", "Espanta a criatura; machuca gente de verdade"],
	LAMP: ["lanterna", "Ilumina a rua e a ala antiga"],
	BLADE: ["lâmina de prata", "O único golpe que o fere. Cuidado em quem"],
	CAMERA: ["câmera instantânea", "Na foto, os olhos dele saem brancos"],
}
const VICTORY := "Ele olhou para o rosto verdadeiro e não soube qual vestir. A prata fez o resto."
const CLEAN_ENDING := "Porto Amaro amanhece com os mesmos cinco. No porão, um selo VF-17 numa gaiola vazia."
const DIRTY_ENDING := "Porto Amaro não vai esquecer quem vocês feriram. O relatório vai omitir."
const DEFEAT := "Na manhã seguinte, dois caçadores saem da cidade no Maverick. Não são vocês."
const DEFEAT_SOLO := "Na manhã seguinte, um caçador sai da cidade no Maverick. Não é você."
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\nClique fotografa ou golpeia · [E] investiga e solta o original\nFoto: olhos brancos denunciam a cópia. Ferir gente tem preço\nTab/J dossiê de campo · Esc abrir ou fechar este menu"

var map: TownMap
var clues: Array = [false, false, false, false, false, false, false, false, false]
var doors: Array = [false, false]
var form := 0
## O original já foi solto: a cópia não troca mais e passa a caçar.
var freed := false
var identified := -1
var harmed := false
var suspicion := 0
var alarm_left := 0.0
var fake_at := Vector3.ZERO
var fake_yaw := 0.0
## Número do caçador imitado (1 ou 2), ou 0.
var mimic := 0
var originals: Array[Vector3] = []
var residents: Array[Node3D] = []
var copies: Array[Node3D] = []
var hunter_copies: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var graph := AStar3D.new()
var _seen_clues := {}
var _swap_wait := 45.0
var _mimic_wait := 40.0
var _mimic_left := 0.0
var _scatter_wait := 14.0
var _attack_wait := 0.0
var _mob_wait := 0.0
var _flee_left := 0.0
var _guide := 0
var _sync_wait := 0.0
var _photo: SubViewport
var _photo_camera: Camera3D
var _photo_frame: PanelContainer
var _photo_left := 0.0
var _flash: ColorRect
var _voice: AudioStreamPlayer3D


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [EMF, SHOTGUN, LAMP, BLADE, CAMERA]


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
		CAMERA: return "Filme: %d" % items[S_FILM]
	return ""


func _build_case() -> void:
	map = TownMap.new()
	map.name = "Map"
	add_child(map)
	rng.seed = case_seed + 23
	for i in range(TownMap.TOWN_POINTS.size()):
		graph.add_point(i, TownMap.TOWN_POINTS[i])
	for link: Array in TownMap.TOWN_LINKS:
		graph.connect_points(link[0], link[1])
	for i in range(NAMES.size()):
		var resident := Townsfolk.build(i, false)
		resident.name = "Morador%d" % i
		add_child(resident)
		residents.append(resident)
		var copy := Townsfolk.build(i, true)
		add_child(copy)
		copies.append(copy)
		originals.append(POSTS[i])
	for number in [1, 2]:
		var copy := Townsfolk.hunter_copy(number)
		copy.hide()
		add_child(copy)
		hunter_copies.append(copy)
	form = rng.randi_range(0, NAMES.size() - 1)
	originals[form] = HIDES[form]
	fake_at = POSTS[form]
	_voice = Audio.spatial(self, Audio.clip("res://assets/audio/ghost.ogg"), -6.0, 24.0, Vector3.ZERO, &"Voice")
	_apply_figures()


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	local_hunter.camera.cull_mask &= ~Townsfolk.PHOTO_LAYER
	_build_photo()
	_show_notice("Porto Amaro. Cinco moradores acordados; um deles não é quem diz. Peguem até 3 itens.")


## Instantânea: uma câmera à parte que enxerga a camada dos olhos brancos.
func _build_photo() -> void:
	_photo = SubViewport.new()
	_photo.size = Vector2i(384, 320)
	_photo.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_photo.world_3d = get_viewport().world_3d
	add_child(_photo)
	_photo_camera = Camera3D.new()
	_photo_camera.fov = 30.0
	_photo.add_child(_photo_camera)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_frame = PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#e6dfcc")
	paper.set_content_margin_all(12)
	paper.content_margin_bottom = 38
	_photo_frame.add_theme_stylebox_override(&"panel", paper)
	_photo_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = _photo.get_texture()
	picture.custom_minimum_size = Vector2(288, 240)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_photo_frame.add_child(picture)
	layer.add_child(_photo_frame)
	_photo_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 36)
	_photo_frame.rotation = 0.04
	_photo_frame.hide()


# --- progresso ---

func stage_count(stage: int) -> int:
	var count := 0
	for i in range((stage - 1) * 3, stage * 3):
		count += 1 if clues[i] else 0
	return count


func current_stage() -> int:
	if not doors[0]:
		return 1
	return 3 if doors[1] else 2


func solved() -> bool:
	return clues.all(func(found: bool) -> bool: return found)


func _aggression() -> int:
	return 2 if freed else current_stage() - 1


func _clue_targets() -> Array[Vector3]:
	return map.clue_points


func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var targets := _clue_targets()
	for i in range(targets.size()):
		if not clues[i] and _aims_at(origin, aim, targets[i], 3.0, 0.7):
			return i
	return -1


func _fake_position() -> Vector3:
	return fake_at


func _aims_at_figure(origin: Vector3, aim: Vector3, at: Vector3, reach: float, radius := 0.65) -> bool:
	for height: float in [1.2, 1.65, 0.6]:
		if _aims_at(origin, aim, at + Vector3.UP * height, reach, radius):
			return true
	return false


## Morador verdadeiro na mira, ou -1.
func _aimed_resident(origin: Vector3, aim: Vector3, reach: float) -> int:
	for i in range(NAMES.size()):
		if _aims_at_figure(origin, aim, originals[i], reach):
			return i
	return -1


## O original certo está solto, perto e olhando para a cópia.
func _witnessed() -> bool:
	return freed and originals[form].distance_to(fake_at) <= WITNESS_RANGE \
		and _clear_line(originals[form] + Vector3.UP * 1.5, fake_at + Vector3.UP * 1.5)


## Alguém olhando para este ponto, sem parede no caminho.
func observed(at: Vector3) -> bool:
	for id in peer_ids:
		if health[id] == 0:
			continue
		var hunter: Hunter = hunters[id]
		var eye := hunter.position + Vector3.UP * 1.65
		var offset := at + Vector3.UP * 1.3 - eye
		var forward := -(hunter.global_basis * hunter.head.basis).z
		if offset.length() < 26.0 and forward.dot(offset.normalized()) > 0.62 and _clear_line(eye, at + Vector3.UP * 1.3):
			return true
	return false


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	var origin: Vector3 = (hunters[id] as Hunter).head.global_position
	if kind == ACT_ATTACK:
		match slot:
			SHOTGUN: _shoot(id, origin, aim)
			BLADE: _stab(id, origin, aim)
			CAMERA: _snap(id, origin, aim)
	elif kind == ACT_USE:
		_use(id, origin, aim)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		var stage := clue / 3 + 1
		if stage > current_stage():
			_notify(id, "Isto ainda não faz sentido. Fechem a etapa anterior.")
			return
		clues[clue] = true
		_notify(id, "Registrado: %s (%d/3 — %s)" % [PROOFS[clue].name, stage_count(stage), STAGE_TITLES[stage - 1]])
		for number in [1, 2]:
			if not doors[number - 1] and stage_count(number) == 3:
				doors[number - 1] = true
				_notify_all(STAGE_OPENED[number - 1])
		if solved():
			_notify_all(STAGE_OPENED[2])
		_send_state()
		return
	if not freed and _aims_at_figure(origin, aim, originals[form], 3.0, 0.8) and originals[form] == HIDES[form]:
		if current_stage() < 3:
			_notify(id, "%s está amarrado e não reage. Descubram primeiro com o que estão lidando." % NAMES[form])
			return
		freed = true
		_guide = id
		_notify_all("%s: “Ele tem a minha cara. Me leva até ele. Ele não aguenta me ver.”" % NAMES[form])
		_send_state()


func _shoot(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_LOADED] <= 0:
		_notify(id, ShotgunAmmo.DRY_NOTICE if items[S_POCKET] == 0 else "Arma vazia. [R] recarrega.")
		_play_gesture.rpc(id, &"dry")
		return
	items[S_LOADED] -= 1
	cooldown[id] = 0.85
	_play_attack.rpc(id, SHOTGUN)
	if _aims_at_figure(origin, aim, fake_at, 12.0, 0.8):
		_spirit_hit.rpc(fake_at + Vector3.UP * 1.2, id)
		_flee()
		_notify(id, "O sal só o espantou. Gente de verdade não foge assim.")
	else:
		var hit := _aimed_resident(origin, aim, 10.0)
		if hit >= 0:
			_harm(hit)
	_send_state()


func _stab(id: int, origin: Vector3, aim: Vector3) -> void:
	cooldown[id] = 0.9
	_play_blade.rpc(id)
	for other in peer_ids:
		if other != id and health[other] > 0 and _aims_at_figure(origin, aim, (hunters[other] as Hunter).position, BLADE_RANGE):
			_notify(id, "Era o seu parceiro de verdade!")
			damage(other, BLADE_PARTNER_DAMAGE)
			return
	if _aims_at_figure(origin, aim, fake_at, BLADE_RANGE, 0.8):
		_spirit_hit.rpc(fake_at + Vector3.UP * 1.2, id)
		if mimic == 0 and solved() and _witnessed():
			outcome = 1
		elif not freed:
			_notify_all("Ele riu com a sua cara e vestiu outra. Sem o original olhando, a prata não basta.")
			_flee()
			_swap()
		else:
			_notify(id, "Ele precisa estar vendo o rosto verdadeiro." if solved() else "Ainda há algo sobre ele que não sabemos.")
			_flee()
	else:
		var hit := _aimed_resident(origin, aim, BLADE_RANGE)
		if hit < 0:
			return
		_harm(hit)
	_send_state()


func _snap(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_FILM] <= 0:
		_notify(id, "Acabou o filme. Há mais no porta-malas.")
		return
	items[S_FILM] -= 1
	cooldown[id] = 1.4
	_play_flash.rpc(id)
	var offset := fake_at + Vector3.UP * 1.5 - origin
	if offset.length() < PHOTO_RANGE and aim.dot(offset.normalized()) > 0.92 and _clear_line(origin, fake_at + Vector3.UP * 1.5):
		identified = 10 + mimic if mimic > 0 else form
		_notify(id, "Na foto, os olhos saíram brancos.")
	else:
		var resident := _aimed_resident(origin, aim, PHOTO_RANGE)
		if resident >= 0:
			_notify(id, "%s não gostou do flash. Os olhos saíram normais." % NAMES[resident])
			_suspect(1)
	_send_state()


func _harm(resident: int) -> void:
	harmed = true
	_notify_all("%s grita de dor. Era gente de verdade." % NAMES[resident])
	_suspect(2)


## A cópia aponta o dedo; a cidade tranca as portas e parte para cima.
func _suspect(amount: int) -> void:
	suspicion += amount
	if suspicion >= ALARM_AT and alarm_left <= 0.0:
		suspicion = 0
		alarm_left = ALARM_SECONDS
		_notify_all("“Foram eles! Fecha tudo!” A cidade se voltou contra vocês.")


func _flee() -> void:
	mimic = 0
	_mimic_left = 0.0
	_flee_left = 6.0


## Veste outro morador: o anterior volta ao posto, o novo vai para o esconderijo.
func _swap() -> void:
	var choices: Array[int] = []
	for i in range(NAMES.size()):
		if i != form and not observed(originals[i]):
			choices.append(i)
	if choices.is_empty():
		return
	originals[form] = POSTS[form]
	form = choices[rng.randi_range(0, choices.size() - 1)]
	originals[form] = HIDES[form]
	fake_at = POSTS[form]
	identified = -1
	_swap_wait = rng.randf_range(50.0, 75.0)


# --- atualização ---

func _update_case(delta: float) -> void:
	_photo_left = maxf(0.0, _photo_left - delta)
	_photo_frame.visible = _photo_left > 0.0 and outcome == 0
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 3.0)
	map.set_alarm(alarm_left > 0.0)
	if multiplayer.is_server():
		_update_server(delta)
	_apply_figures()


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	if outcome != 0:
		return
	var changed := false
	if alarm_left > 0.0:
		alarm_left = maxf(0.0, alarm_left - delta)
		_mob(delta)
		changed = alarm_left == 0.0
	else:
		for i in range(NAMES.size()):
			if i != form:
				originals[i] = originals[i].move_toward(POSTS[i], 2.0 * delta)
	_update_escort(delta)
	_update_mimic(delta)
	_update_fake(delta)
	if not freed and _aggression() >= 1:
		_swap_wait -= delta
		if _swap_wait <= 0.0:
			_swap_wait = 6.0
			if mimic == 0 and not observed(fake_at):
				var before := form
				_swap()
				changed = changed or before != form
	_sync_wait += delta
	if _sync_wait >= 0.1:
		_sync_wait = 0.0
		_update_figures.rpc(fake_at, fake_yaw, form, mimic, PackedVector3Array(originals))
	if changed:
		_send_state()


func _mob(delta: float) -> void:
	_mob_wait = maxf(0.0, _mob_wait - delta)
	for i in range(NAMES.size()):
		if i == form:
			continue
		var target := _nearest_hunter(originals[i])
		if target == 0:
			continue
		var at: Vector3 = (hunters[target] as Hunter).position
		if originals[i].distance_to(at) < 14.0:
			originals[i] = _walk(originals[i], at, 1.7 * delta)
			if originals[i].distance_to(at) < 1.4 and _mob_wait <= 0.0 and _aggression() >= 1:
				_mob_wait = 2.5
				creature_damage(target, MOB_DAMAGE)


func _update_escort(delta: float) -> void:
	if not freed:
		return
	if health.get(_guide, 0) == 0:
		for id in peer_ids:
			if health[id] > 0:
				_guide = id
				break
	var target: Vector3 = (hunters[_guide] as Hunter).position
	target.y = 0.0
	if originals[form].distance_to(target) > 1.8:
		originals[form] = _walk(originals[form], target, ESCORT_SPEED * delta)


func _update_mimic(delta: float) -> void:
	if _aggression() == 0:
		return
	if mimic > 0:
		_mimic_left -= delta
		if _mimic_left <= 0.0:
			mimic = 0
			fake_at = originals[form] if freed else POSTS[form]
		return
	_mimic_wait -= delta
	if peer_ids.size() == 2:
		if _mimic_wait > 0.0:
			return
		_mimic_wait = rng.randf_range(45.0, 70.0)
		var index := rng.randi_range(0, 1)
		var victim: Hunter = hunters[peer_ids[index]]
		var partner: Hunter = hunters[peer_ids[1 - index]]
		if victim.position.distance_to(partner.position) < 15.0 or observed(fake_at):
			return
		var behind := victim.global_basis.z
		var spot := graph.get_point_position(graph.get_closest_point(victim.position + behind * 8.0))
		if observed(spot):
			return
		mimic = 2 - index
		_mimic_left = 14.0
		fake_at = spot
		if peer_ids[index] == multiplayer.get_unique_id():
			_call_out(spot)
		else:
			_call_out.rpc_id(peer_ids[index], spot)
	elif freed:
		# Sozinho: enquanto você conduz o original, a cópia se mistura a ele.
		_scatter_wait -= delta
		if _scatter_wait <= 0.0 and originals[form].distance_to(fake_at) < 6.0:
			_scatter_wait = rng.randf_range(10.0, 18.0)
			var held := originals[form]
			originals[form] = fake_at
			fake_at = held
			_notify_all("Os dois agora falam juntos: “É ele. Não sou eu.”")


func _update_fake(delta: float) -> void:
	_flee_left = maxf(0.0, _flee_left - delta)
	var before := fake_at
	if _flee_left > 0.0:
		var away := POSTS[form] if not freed else TownMap.TOWN_POINTS[5 if originals[form].z > -30.0 else 0]
		fake_at = _walk(fake_at, away, CHASE_SPEED * creature_pace() * delta)
	else:
		var target := _nearest_hunter(fake_at)
		if target == 0:
			return
		var hunter: Hunter = hunters[target]
		var at := Vector3(hunter.position.x, 0, hunter.position.z)
		var gap := fake_at.distance_to(at)
		var hunting := freed or mimic > 0 or (_aggression() >= 1 and not observed(fake_at) and gap < 16.0)
		if hunting and gap > 1.3:
			fake_at = _walk(fake_at, at, (CHASE_SPEED if freed else STALK_SPEED) * creature_pace() * delta)
		elif not hunting and _aggression() == 0:
			fake_at = _walk(fake_at, POSTS[form], STALK_SPEED * creature_pace() * delta)
		if gap <= 1.5 and _aggression() >= 1 and _attack_wait <= 0.0 and (freed or not observed(fake_at)):
			_attack_wait = creature_rest(2.4)
			_telegraph.rpc(fake_at)
			creature_damage(target, CLAW_DAMAGE)
			_flee_left = 2.5
		var facing := at - fake_at
		if facing.length() > 0.1:
			fake_yaw = atan2(-facing.x, -facing.z)
	var motion := fake_at - before
	if motion.length() > 0.002:
		fake_yaw = atan2(-motion.x, -motion.z)


func _nearest_hunter(at: Vector3) -> int:
	var best := 0
	var gap := INF
	for id in peer_ids:
		var distance: float = at.distance_to((hunters[id] as Hunter).position)
		if health[id] > 0 and distance < gap:
			gap = distance
			best = id
	return best


## Passo no chão: em linha reta quando há visada, senão pela malha.
func _walk(at: Vector3, to: Vector3, step: float) -> Vector3:
	var goal := Vector3(to.x, 0, to.z)
	var next := goal
	if not _clear_line(at + Vector3.UP, goal + Vector3.UP):
		var first := graph.get_closest_point(at)
		var last := graph.get_closest_point(goal)
		if first != last:
			var path := graph.get_point_path(first, last)
			var index := 0
			while index < path.size() - 1 and at.distance_to(path[index]) < 0.6:
				index += 1
			if not path.is_empty():
				next = path[index]
		else:
			next = graph.get_point_position(first)
	return at.move_toward(next, step)


func _apply_figures() -> void:
	for i in range(NAMES.size()):
		var resident := residents[i]
		var motion := originals[i] - resident.position
		if Vector2(motion.x, motion.z).length() > 0.01:
			resident.rotation.y = atan2(-motion.x, -motion.z)
		elif originals[i] == POSTS[i]:
			# Parado no posto, olha para a rua.
			resident.rotation.y = -PI / 2.0 if POSTS[i].x > 0.0 else PI / 2.0
		resident.position = originals[i]
		copies[i].visible = i == form and mimic == 0
		copies[i].position = fake_at
		copies[i].rotation.y = fake_yaw
	for i in range(hunter_copies.size()):
		hunter_copies[i].visible = mimic == i + 1
		hunter_copies[i].position = fake_at
		hunter_copies[i].rotation.y = fake_yaw


## Só denuncia a criatura depois que ela se revela; senão a lanterna a entregaria.
func _threat_position() -> Vector3:
	return fake_at + Vector3.UP * 1.3 if map != null and (freed or alarm_left > 0.0) else Vector3(0, -100, 0)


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
	if CAMERA in bag:
		items[S_FILM] = stock(FILM_STOCK)


func _case_state() -> Dictionary:
	return {"clues": clues, "doors": doors, "form": form, "freed": freed, "identified": identified,
		"harmed": harmed, "alarm": alarm_left, "mimic": mimic, "fake": fake_at, "originals": PackedVector3Array(originals)}


func _apply_case_state(state: Dictionary) -> void:
	var found: Array = state.clues
	for i in range(found.size()):
		if found[i] and not _seen_clues.has(i):
			_seen_clues[i] = true
			hud.flag_clue()
	clues = found.duplicate()
	doors = (state.doors as Array).duplicate()
	form = state.form
	freed = state.freed
	identified = state.identified
	harmed = state.harmed
	mimic = state.mimic
	if not multiplayer.is_server():
		alarm_left = state.alarm
		fake_at = state.fake
		originals.assign(Array(state.originals))
	for number in [1, 2]:
		map.set_door(number, doors[number - 1])


func _case_prompt() -> String:
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Registrar " + PROOFS[clue].name
	if not freed and originals[form] == HIDES[form] and _aims_at_figure(origin, aim, originals[form], 3.0, 0.8):
		return "[E] Soltar %s" % NAMES[form]
	var resident := _aimed_resident(origin, aim, 6.0)
	if resident >= 0:
		return NAMES[resident]
	if _aims_at_figure(origin, aim, fake_at, 6.0) and mimic == 0:
		return NAMES[form]
	return ""


func _case_journal() -> Array:
	var notes := PackedStringArray()
	if outcome == 0 and not solved():
		var stage := current_stage()
		notes.append("Objetivo: %s (%s)." % [STAGE_TITLES[stage - 1], STAGE_PLACES[stage - 1]])
	for i in range(PROOFS.size()):
		if clues[i]:
			notes.append(PROOFS[i].text)
	if identified >= 10:
		notes.append("Foto: olhos brancos em quem parecia um de nós.")
	elif identified >= 0:
		notes.append("Foto: os olhos de %s saíram brancos." % NAMES[identified])
	var deduction := PackedStringArray()
	for stage in range(1, 4):
		if stage > current_stage():
			deduction.append("ETAPA %d — trancada" % stage)
		else:
			deduction.append("ETAPA %d — %s  (%d/3)" % [stage, STAGE_TITLES[stage - 1].to_upper(), stage_count(stage)])
	var ritual := "Ainda não sabemos como acabar com ele. Fotografem antes de encostar em alguém."
	if solved():
		ritual = "Achem o original de quem ele copia, levem-no até a cópia e usem a prata com os dois se vendo."
	if outcome != 0:
		ritual = _result_text(outcome == 1)
	var transcript := "DIÁRIO DE CAMPO\n%s • %s\n\n%s\n\n%s\n\n%s" % [CASE_TITLE, CASE_LOCATION,
		"\n\n".join(notes), "\n".join(deduction), ritual]
	return [transcript, "\n\n".join(notes) if not notes.is_empty() else "Nenhuma pista registrada.",
		"\n".join(deduction), ritual]


func _result_text(won: bool) -> String:
	if not won:
		return DEFEAT_SOLO if _solo() else DEFEAT
	return VICTORY + "\n" + (DIRTY_ENDING if harmed else CLEAN_ENDING)


# --- RPCs ---

@rpc("authority", "call_remote", "unreliable_ordered")
func _update_figures(at: Vector3, yaw: float, shape: int, copied: int, spots: PackedVector3Array) -> void:
	fake_at = at
	fake_yaw = yaw
	form = shape
	mimic = copied
	originals.assign(Array(spots))


@rpc("authority", "call_remote", "reliable")
func _call_out(at: Vector3) -> void:
	_show_notice("A voz do seu parceiro: “Achei. Vem comigo.”")
	_voice.position = at + Vector3.UP * 1.6
	if _voice.stream != null:
		_voice.pitch_scale = 1.3
		_voice.play()


@rpc("authority", "call_local", "reliable")
func _telegraph(at: Vector3) -> void:
	_voice.position = at + Vector3.UP * 1.4
	if _voice.stream != null:
		_voice.pitch_scale = 0.7
		_voice.play()


@rpc("authority", "call_local", "reliable")
func _play_blade(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.slash()
	else:
		hunter.play_gesture(&"flare")


@rpc("authority", "call_local", "reliable")
func _play_flash(id: int) -> void:
	var hunter: Hunter = hunters[id]
	var eye := hunter.head.global_transform
	ItemAudio.play_at(self, "tape_clunk", eye.origin, 0.0, 16.0, 1.6)
	var light := OmniLight3D.new()
	light.position = eye.origin - eye.basis.z * 0.5
	light.light_energy = 0.6
	light.omni_range = 12.0
	add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.25)
	tween.tween_callback(light.queue_free)
	if hunter.is_local:
		_flash.color.a = 0.55
		_photo_camera.global_transform = hunter.camera.global_transform
		_photo.render_target_update_mode = SubViewport.UPDATE_ONCE
		_photo_left = 6.0
	else:
		hunter.play_gesture(&"pickup")
