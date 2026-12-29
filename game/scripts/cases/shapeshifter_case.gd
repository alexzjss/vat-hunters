## Caso 4 — Sem Rosto (Metamorfo). A criatura ocupa o lugar de um morador e o
## original fica escondido. A foto revela os olhos brancos; só a prata, na frente
## do original vivo, acaba com a cópia.
extends "res://scripts/cases/hunt_case.gd"

const TownMap := preload("res://scripts/cases/town_map.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const Prints := preload("res://scripts/creatures/metamorfo_prints.gd")
const ShedSkin := preload("res://scripts/creatures/metamorfo_skin.gd")
const Reflection := preload("res://scripts/creatures/metamorfo_reflection.gd")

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

## Como a criatura aparece: vestida, sem rosto (vulto, desmascarada) ou sumida.
enum Look { DRESSED, FACELESS, HIDDEN }
## Anda entre os moradores, observa de longe, avança ou está fora de vista.
enum Mode { ROAM, WATCH, HUNT, GONE }
const STARE_DOT := 0.95
const STARE_SECONDS := 3.0
const STUDY_SECONDS := 5.0
const GONE_SECONDS := 4.0
const STRIDE := 0.7
## Tempo sem ser olhado até o pé voltar a ser o dele.
const RELAX_SECONDS := 4.0
const ISOLATED_GAP := 8.0
const CAPTURE_REST := 45.0
const UNTIE_SECONDS := 3.0
const STRUGGLE_SECONDS := 8.0
const VISIT_EVERY := 13.0
const VISIT_STAY := 3.0
const CELLS: Array[Vector3] = [Vector3(16, 0, -39), Vector3(16, 0, -52)]
const SIGNS := {
	"prints": {"name": "pegadas de dois tamanhos",
		"text": "Rastro — a sola de um sapato vira um pé descalço, maior, no meio do passo. Quem andava ali mudou de corpo andando."},
	"skin": {"name": "pele fresca",
		"text": "Pele fresca — morna, deixada onde ele largou um rosto. Quanto mais úmida, mais perto ele está."},
}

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
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\nClique fotografa ou golpeia · [E] investiga e solta\nOlhe os vidros, o chão e quem está atrás de você\nPreso: sozinho, segure E; em dupla, E bate na parede\nFoto: olhos brancos denunciam a cópia. Ferir gente tem preço\nTab/J dossiê de campo · Esc abrir ou fechar este menu"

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
var look := Look.DRESSED
## Caçadores amarrados: id -> cela.
var captured: Dictionary = {}
var captures := 0
var bound_progress := 0.0
var signs := {"prints": false, "skin": false}
var faceless: Body
var prints: Prints
var reflection: Reflection
var skins: Array[ShedSkin] = []
## Pontos onde o rastro muda de pé, com a idade.
var print_shifts: Array[Dictionary] = []
var _mode := Mode.ROAM
var _mode_time := 12.0
var _spot := Vector3.ZERO
var _pose := Body.Pose.IDLE
var _stare := 0.0
var _studied := 0.0
var _unseen := 0.0
var _unmask_left := 0.0
var _strike_left := 0.0
var _capture_rest := 0.0
var _grudge := 0
var _holding: Dictionary = {}
var _sent_hold := false
var _visit_wait := VISIT_EVERY
var _visit_left := 0.0
var _knock_wait := 0.0
var _last_print := Vector3.INF
var _print_side := 1
var _print_bare := false
var _figure_last := Vector3.ZERO
var _figure_speed := 0.0
var _resident_last: Array[Vector3] = []
var _resident_speed: Array[float] = []
var _was_bound := false
var _blackout: ColorRect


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
		_resident_last.append(POSTS[i])
		_resident_speed.append(0.0)
	for number in [1, 2]:
		var copy := Townsfolk.hunter_copy(number)
		copy.hide()
		add_child(copy)
		hunter_copies.append(copy)
	faceless = Body.new()
	faceless.name = "SemRosto"
	faceless.hide()
	add_child(faceless)
	faceless.add_photo_eyes()
	prints = Prints.new()
	add_child(prints)
	reflection = Reflection.new()
	add_child(reflection)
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
	_photo_camera.cull_mask &= ~Reflection.LAYER
	_photo.add_child(_photo_camera)
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blackout = ColorRect.new()
	_blackout.color = Color(0, 0, 0, 0)
	_blackout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_blackout)
	_blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
		if health[id] == 0 or captured.has(id):
			continue
		var hunter: Hunter = hunters[id]
		var eye := hunter.position + Vector3.UP * 1.65
		var offset := at + Vector3.UP * 1.3 - eye
		var forward := -(hunter.global_basis * hunter.head.basis).z
		if offset.length() < 26.0 and forward.dot(offset.normalized()) > 0.62 and _clear_line(eye, at + Vector3.UP * 1.3):
			return true
	return false


# --- ações (só no anfitrião) ---

func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if captured.has(id):
		# Amarrado, só dá para fazer barulho.
		if kind == ACT_USE and not _solo() and _knock_wait <= 0.0 and outcome == 0:
			_knock_wait = 1.2
			_knock.rpc(captured[id])
		return
	super(id, kind, slot, aim)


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
		_grudge = id
		_send_state()
		return
	var trace := _aimed_sign(origin, aim)
	if not trace.is_empty():
		signs[trace] = true
		_notify(id, "Registrado: %s." % SIGNS[trace].name)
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
	if _hittable() and _aims_at_figure(origin, aim, fake_at, 12.0, 0.8):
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
	if _hittable() and _aims_at_figure(origin, aim, fake_at, BLADE_RANGE, 0.8):
		_spirit_hit.rpc(fake_at + Vector3.UP * 1.2, id)
		_unmask_left = 2.5
		_grudge = id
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
	if _hittable() and offset.length() < PHOTO_RANGE and aim.dot(offset.normalized()) > 0.92 and _clear_line(origin, fake_at + Vector3.UP * 1.5):
		identified = 10 + mimic if mimic > 0 else form
		_notify(id, "Na foto, os olhos saíram brancos.")
		# Ser visto é o que ele não suporta: foge e guarda quem o viu.
		_grudge = id
		_flee()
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
	_mode = Mode.ROAM
	_mode_time = 8.0


## Veste outro morador: o anterior volta ao posto, o novo vai para o esconderijo.
func _swap() -> void:
	var choices: Array[int] = []
	for i in range(NAMES.size()):
		if i != form and not observed(originals[i]):
			choices.append(i)
	if choices.is_empty():
		return
	_leave_skin.rpc(fake_at)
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
	_blackout.color.a = move_toward(_blackout.color.a, 0.0, delta * 0.6)
	_send_hold()
	if multiplayer.is_server():
		_update_server(delta)
	for shift in print_shifts:
		shift.age += delta
	_apply_figures()
	_animate_figures(delta)


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	_capture_rest = maxf(0.0, _capture_rest - delta)
	_knock_wait = maxf(0.0, _knock_wait - delta)
	_unmask_left = maxf(0.0, _unmask_left - delta)
	_strike_left = maxf(0.0, _strike_left - delta)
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
	changed = _update_captives(delta) or changed
	if captured.is_empty():
		_update_mimic(delta)
	else:
		mimic = Array(peer_ids).find(captured.keys()[0]) + 1
	_update_fake(delta)
	_update_prints(delta)
	# Na 1ª etapa ele também troca de cara: é assim que aprende a cidade.
	if not freed and captured.is_empty():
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
		_update_figures.rpc(fake_at, fake_yaw, form, mimic, PackedVector3Array(originals), look, _pose, bound_progress)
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
	if health.get(_guide, 0) == 0 or captured.has(_guide):
		for id in peer_ids:
			if health[id] > 0 and not captured.has(id):
				_guide = id
				break
	if captured.has(_guide):
		return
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
	if peer_ids.size() == 1 and not freed:
		# Sozinho: a voz de um morador pede ajuda de um canto escuro.
		if _mimic_wait <= 0.0 and _aggression() == 1:
			_mimic_wait = rng.randf_range(35.0, 55.0)
			var prey: Hunter = hunters[peer_ids[0]]
			var corner := _hidden_spot(prey.position, 8.0, 14.0)
			if corner.is_finite() and not observed(fake_at):
				_move_unseen(corner)
				_mode = Mode.HUNT
				_mode_time = 14.0
				_call_resident(corner)
		return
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


# --- cérebro (só no anfitrião) ---

## Etapa 1 infiltra e observa; etapa 2 estuda, chama e isola; etapa 3 e original
## solto chegam por trás e capturam. Sempre foge de quem o encara demais.
func _update_fake(delta: float) -> void:
	_flee_left = maxf(0.0, _flee_left - delta)
	_mode_time -= delta
	var before := fake_at
	_unseen = 0.0 if observed(fake_at) else _unseen + delta
	# Conferindo a cela: quem o move é a visita.
	if _visit_left > 0.0:
		return
	look = Look.DRESSED
	_pose = Body.Pose.WALK
	if _mode == Mode.GONE:
		look = Look.HIDDEN
		if _mode_time <= 0.0:
			_reappear()
		return
	if _flee_left > 0.0:
		var away := POSTS[form] if not freed else TownMap.TOWN_POINTS[5 if originals[form].z > -30.0 else 0]
		fake_at = _walk(fake_at, away, CHASE_SPEED * creature_pace() * delta)
	else:
		var target := _prey()
		if mimic > 0 and peer_ids.size() == 2 and _free_hunter(peer_ids[2 - mimic]):
			target = peer_ids[2 - mimic]
		if target == 0:
			return
		var hunter: Hunter = hunters[target]
		var at := Vector3(hunter.position.x, 0, hunter.position.z)
		if _aggression() >= 2 or mimic > 0:
			_hunt(delta, target, at)
		elif _mode == Mode.WATCH:
			_watch(delta, hunter, at)
		elif _mode == Mode.HUNT:
			_lure(delta, target, at)
		else:
			_roam(delta, at)
		var facing := at - fake_at
		if (_mode != Mode.ROAM or _aggression() >= 2) and facing.length() > 0.1:
			fake_yaw = atan2(-facing.x, -facing.z)
	var motion := fake_at - before
	if motion.length() > 0.002:
		fake_yaw = atan2(-motion.x, -motion.z)
	elif _pose == Body.Pose.WALK:
		_pose = Body.Pose.IDLE
	if _strike_left > 0.0:
		look = Look.FACELESS
		_pose = Body.Pose.GRAB
	elif _unmask_left > 0.0:
		look = Look.FACELESS
		_pose = Body.Pose.UNMASK


## Vive a vida de quem copia e, de tempos em tempos, vai olhar um caçador.
func _roam(delta: float, prey_at: Vector3) -> void:
	if _mode_time > 0.0:
		var home: Vector3 = POSTS[form]
		# Vai e volta do posto até a calçada, como quem tem uma rotina.
		var walk_to := home if fmod(_mode_time, 14.0) > 7.0 else Vector3(signf(home.x) * 4.6, 0, home.z)
		fake_at = _walk(fake_at, walk_to, 1.3 * creature_pace() * delta)
		return
	var spot := _hidden_spot(prey_at, 9.0, 18.0)
	if not spot.is_finite():
		_mode_time = 3.0
		return
	_spot = spot
	_mode = Mode.WATCH
	_mode_time = 22.0
	_studied = 0.0


## O vulto: parado, sem rosto, na borda da visão. Encarado, some e deixa marca.
func _watch(delta: float, prey: Hunter, prey_at: Vector3) -> void:
	if fake_at.distance_to(_spot) > 0.4:
		fake_at = _walk(fake_at, _spot, STALK_SPEED * creature_pace() * delta)
		return
	look = Look.FACELESS
	_pose = Body.Pose.WATCH
	if _stared(fake_at):
		_vanish()
		return
	_studied += delta
	var done := _studied >= STUDY_SECONDS
	if done or _mode_time <= 0.0 or prey_at.distance_to(fake_at) < 4.0:
		_mode = Mode.ROAM
		_mode_time = rng.randf_range(10.0, 18.0)
		if done and _aggression() >= 1:
			# Aprendeu o bastante: agora quer a presa sozinha.
			_mimic_wait = minf(_mimic_wait, 1.0)


## Depois de chamar, espera no escuro e só avança se não estiver sendo visto.
func _lure(delta: float, target: int, prey_at: Vector3) -> void:
	var gap := fake_at.distance_to(prey_at)
	if _mode_time <= 0.0:
		_mode = Mode.ROAM
		_mode_time = rng.randf_range(8.0, 14.0)
		return
	if gap > 6.0:
		_pose = Body.Pose.IDLE
		return
	_pose = Body.Pose.STALK
	if not observed(fake_at) and gap > 1.3:
		fake_at = _walk(fake_at, prey_at, STALK_SPEED * creature_pace() * delta)
	if gap <= 1.5 and _attack_wait <= 0.0:
		_claw(target)


## Chega por trás: só anda quando ninguém olha. Encurralado, arranha.
func _hunt(delta: float, target: int, prey_at: Vector3) -> void:
	_mode = Mode.HUNT
	var gap := fake_at.distance_to(prey_at)
	var seen := observed(fake_at)
	_stare = _stare + delta if seen and _stared(fake_at) else maxf(0.0, _stare - delta)
	if not seen:
		var hunter: Hunter = hunters[target]
		var behind := prey_at + Vector3(hunter.global_basis.z.x, 0, hunter.global_basis.z.z) * 2.0
		var goal := behind if gap > 4.0 else prey_at
		if gap > 1.3:
			fake_at = _walk(fake_at, goal, (CHASE_SPEED if freed else STALK_SPEED) * creature_pace() * delta)
		# Sem ninguém olhando, o rosto escorrega.
		if mimic == 0 and gap < 7.0:
			look = Look.FACELESS
		_pose = Body.Pose.STALK if gap < 7.0 else Body.Pose.WALK
	else:
		_pose = Body.Pose.IDLE
		if _stare >= STARE_SECONDS and gap > 3.0:
			_stare = 0.0
			_vanish()
			return
	if gap <= 1.5 and _attack_wait <= 0.0:
		# Só toma o lugar de alguém na 3ª etapa ou com o original solto.
		if not seen and _aggression() >= 2 and _can_capture(target):
			_capture(target)
		else:
			_claw(target)


func _claw(target: int) -> void:
	_attack_wait = creature_rest(2.4)
	_strike_left = 0.9
	_telegraph.rpc(fake_at)
	creature_damage(target, CLAW_DAMAGE)
	_flee_left = 2.5


func _vanish() -> void:
	# A marca: os dois pés descalços de onde ele estava olhando.
	_mark.rpc(fake_at, fake_yaw)
	_mode = Mode.GONE
	_mode_time = GONE_SECONDS
	look = Look.HIDDEN


func _reappear() -> void:
	var target := _prey()
	if target != 0:
		var spot := _hidden_spot((hunters[target] as Hunter).position, 7.0, 16.0)
		if spot.is_finite():
			_move_unseen(spot)
	_mode = Mode.ROAM
	_mode_time = rng.randf_range(6.0, 12.0)


func _move_unseen(to: Vector3) -> void:
	fake_at = to
	_last_print = to


## Ponto da malha a essa distância que ninguém está vendo, ou INF.
func _hidden_spot(around: Vector3, near: float, far: float) -> Vector3:
	var choices: Array[Vector3] = []
	for point: Vector3 in TownMap.TOWN_POINTS:
		var gap := Vector2(point.x - around.x, point.z - around.z).length()
		var shut: bool = (not doors[1] and point.x > 7.0 and point.z < -36.0) or (not doors[0] and point.x < -7.5 and absf(point.z + 24.0) < 4.0)
		if not shut and gap >= near and gap <= far and not observed(point):
			choices.append(point)
	if choices.is_empty():
		return Vector3.INF
	return choices[rng.randi_range(0, choices.size() - 1)]


## Algum caçador com o centro da visão nele.
func _stared(at: Vector3) -> bool:
	for id in peer_ids:
		if health[id] == 0 or captured.has(id):
			continue
		var hunter: Hunter = hunters[id]
		var eye := hunter.position + Vector3.UP * 1.65
		var offset := at + Vector3.UP * 1.3 - eye
		var forward := -(hunter.global_basis * hunter.head.basis).z
		if offset.length() < 26.0 and forward.dot(offset.normalized()) > STARE_DOT and _clear_line(eye, at + Vector3.UP * 1.3):
			return true
	return false


func _hittable() -> bool:
	return look != Look.HIDDEN


func _free_hunter(id: int) -> bool:
	return health[id] > 0 and not captured.has(id)


## Quem o viu ou apontou o erro; senão, quem está mais longe de companhia.
func _prey() -> int:
	if health.has(_grudge) and _free_hunter(_grudge):
		return _grudge
	if peer_ids.size() == 2 and _free_hunter(peer_ids[0]) and _free_hunter(peer_ids[1]):
		var first: Vector3 = (hunters[peer_ids[0]] as Hunter).position
		var second: Vector3 = (hunters[peer_ids[1]] as Hunter).position
		if first.distance_to(second) > ISOLATED_GAP:
			return peer_ids[0] if fake_at.distance_to(first) < fake_at.distance_to(second) else peer_ids[1]
	return _nearest_hunter(fake_at)


func _nearest_hunter(at: Vector3) -> int:
	var best := 0
	var gap := INF
	for id in peer_ids:
		var distance: float = at.distance_to((hunters[id] as Hunter).position)
		if _free_hunter(id) and distance < gap:
			gap = distance
			best = id
	return best


# --- captura ---

func _can_capture(id: int) -> bool:
	if _capture_rest > 0.0 or not _free_hunter(id) or not captured.is_empty() and _solo():
		return false
	for other in peer_ids:
		if other != id and _free_hunter(other):
			if (hunters[other] as Hunter).position.distance_to((hunters[id] as Hunter).position) < ISOLATED_GAP:
				return false
	return true


## Ele toma o lugar: o caçador acorda amarrado e a cara dele sai andando.
func _capture(id: int) -> void:
	var from := fake_at
	var cell: Vector3 = CELLS[0] if originals[form].distance_to(CELLS[0]) > originals[form].distance_to(CELLS[1]) else CELLS[1]
	captures += 1
	captured[id] = cell
	bound_progress = 0.0
	_visit_wait = VISIT_EVERY
	_holding.clear()
	_stop_reviving(id)
	_leave_skin.rpc((hunters[id] as Hunter).position)
	_drag_trail(from, cell)
	_telegraph.rpc(from)
	mimic = Array(peer_ids).find(id) + 1
	_attack_wait = creature_rest(4.0)
	_move_unseen(TownMap.WING_DOOR + Vector3(-2.0, 0, 0))
	_mode = Mode.GONE
	_mode_time = 3.0
	look = Look.HIDDEN
	if _solo() and captures >= 2:
		outcome = -1
	_check_overrun()
	for other in peer_ids:
		if other == id:
			_notify(other, "Algo te segura por trás. Ele está com a sua cara." + (" Segure [E] e pare quando ele vier." if _solo() else " Bata na parede com [E]."))
		else:
			_notify(other, "Seu parceiro sumiu. Alguma coisa com a cara dele está na rua.")
	_send_state()


## Ele andou até a cela levando alguém: o chão guarda o caminho.
func _drag_trail(from: Vector3, to: Vector3) -> void:
	var path := graph.get_point_path(graph.get_closest_point(from), graph.get_closest_point(to))
	var points := PackedVector3Array([Vector3(from.x, 0, from.z)])
	points.append_array(path)
	points.append(to)
	var side := 1
	for i in range(points.size() - 1):
		var segment := points[i + 1] - points[i]
		if segment.length() < 0.1:
			continue
		var yaw := atan2(-segment.x, -segment.z)
		for step in range(int(segment.length() / STRIDE)):
			side = -side
			_print.rpc(points[i] + segment.normalized() * STRIDE * step, yaw, side, true)


func _release(id: int, message: String) -> void:
	captured.erase(id)
	bound_progress = 0.0
	_visit_left = 0.0
	_capture_rest = CAPTURE_REST
	_attack_wait = 4.0
	mimic = 0
	_holding.clear()
	_vanish()
	_notify_all(message)
	_send_state()


func _update_captives(delta: float) -> bool:
	if captured.is_empty():
		return false
	var id: int = captured.keys()[0]
	var cell: Vector3 = captured[id]
	if _solo():
		_update_visit(delta, cell)
		if _holding.get(id, false):
			if _visit_left > 0.0 and fake_at.distance_to(cell) < 6.0:
				if bound_progress > 0.0:
					_notify(id, "Ele viu. As cordas apertam de novo.")
				bound_progress = 0.0
			else:
				bound_progress += delta / STRUGGLE_SECONDS
		if bound_progress >= 1.0:
			_release(id, "Você se soltou. Ele ainda está com a sua cara lá fora.")
			return true
		return false
	var helping := false
	for other in peer_ids:
		if other != id and _free_hunter(other) and _holding.get(other, false):
			helping = (hunters[other] as Hunter).position.distance_to(cell) <= REVIVE_DISTANCE + 0.4
	bound_progress = bound_progress + delta / UNTIE_SECONDS if helping else 0.0
	if bound_progress >= 1.0:
		_release(id, "Solto. Confiram o rosto de quem anda com vocês.")
		return true
	return false


## No solo ele volta para conferir a cela: os passos avisam antes.
func _update_visit(delta: float, cell: Vector3) -> void:
	_visit_wait -= delta
	if _visit_wait > 0.0:
		return
	var door := cell + Vector3(-1.6, 0, 0)
	if _visit_left <= 0.0:
		_visit_left = VISIT_STAY
		_telegraph.rpc(door)
	look = Look.DRESSED
	var before := fake_at
	fake_at = _walk(fake_at, door, CHASE_SPEED * delta)
	var motion := fake_at - before
	_pose = Body.Pose.WALK if motion.length() > 0.002 else Body.Pose.IDLE
	if motion.length() > 0.002:
		fake_yaw = atan2(-motion.x, -motion.z)
	if fake_at.distance_to(door) < 0.3:
		_visit_left -= delta
		var facing := cell - fake_at
		fake_yaw = atan2(-facing.x, -facing.z)
		if _visit_left <= 0.0:
			_visit_wait = VISIT_EVERY
			_move_unseen(TownMap.WING_DOOR + Vector3(-2.0, 0, 0))


## Os dois sem ação é o fim. No solo quem decide é a segunda captura.
func _check_overrun() -> void:
	if outcome == 0 and not _solo() and Array(peer_ids).all(func(peer: int) -> bool: return not _free_hunter(peer)):
		outcome = -1


func damage(id: int, amount: int) -> void:
	super(id, amount)
	if not captured.is_empty() and outcome == 0:
		_check_overrun()
		if outcome != 0:
			_send_state()


## Cada peer avisa quando começa ou para de segurar E numa corda.
func _send_hold() -> void:
	var id := multiplayer.get_unique_id()
	var held := outcome == 0 and Input.is_action_pressed("interact") and not local_hunter.downed \
		and (captured.has(id) and _solo() or _aimed_captive() != 0)
	if held == _sent_hold:
		return
	_sent_hold = held
	if multiplayer.is_server():
		_holding[1] = held
	else:
		_request_hold.rpc_id(1, held)


func _aimed_captive() -> int:
	var id := multiplayer.get_unique_id()
	if captured.has(id):
		return 0
	for other: int in captured:
		var cell: Vector3 = captured[other]
		if _aims_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z, cell + Vector3.UP * 0.5, REVIVE_DISTANCE + 0.4, 0.9):
			return other
	return 0


# --- rastros ---

func _update_prints(delta: float) -> void:
	if look == Look.HIDDEN or not _last_print.is_finite():
		_last_print = fake_at
		return
	var moved := fake_at - _last_print
	var gap := moved.length()
	if gap > 3.0:
		_last_print = fake_at
		return
	if gap < STRIDE:
		return
	_last_print = fake_at
	_print_side = -_print_side
	_print.rpc(fake_at, atan2(-moved.x, -moved.z), _print_side, look == Look.FACELESS or _unseen > RELAX_SECONDS)


## Prova nova ao alcance da mira: onde o pé muda, ou pele ainda fresca.
func _aimed_sign(origin: Vector3, aim: Vector3) -> String:
	if not signs.prints:
		for shift in print_shifts:
			if shift.age < prints.LIFE and _aims_at(origin, aim, shift.at + Vector3.UP * 0.05, 3.5, 0.6):
				return "prints"
	if not signs.skin:
		for skin in skins:
			if is_instance_valid(skin) and _aims_at(origin, aim, skin.position + Vector3.UP * 0.05, 3.0, 0.6):
				return "skin"
	return ""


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
		copies[i].visible = i == form and mimic == 0 and look == Look.DRESSED
		copies[i].position = fake_at
		copies[i].rotation.y = fake_yaw
	for i in range(hunter_copies.size()):
		hunter_copies[i].visible = mimic == i + 1 and look == Look.DRESSED
		hunter_copies[i].position = fake_at
		hunter_copies[i].rotation.y = fake_yaw
	faceless.visible = look == Look.FACELESS
	faceless.position = fake_at
	faceless.rotation.y = fake_yaw


func _animate_figures(delta: float) -> void:
	var moved := fake_at.distance_to(_figure_last)
	_figure_last = fake_at
	if moved < 1.0 and delta > 0.0:
		_figure_speed = lerpf(_figure_speed, moved / delta, 1.0 - exp(-8.0 * delta))
	faceless.pose = _pose as Body.Pose
	if faceless.visible:
		faceless.animate(delta, _figure_speed)
	# Moradores e cópias andam ou respiram parados.
	for i in range(NAMES.size()):
		var gone := residents[i].position.distance_to(_resident_last[i])
		_resident_last[i] = residents[i].position
		if gone < 1.0 and delta > 0.0:
			_resident_speed[i] = lerpf(_resident_speed[i], gone / delta, 1.0 - exp(-8.0 * delta))
		if residents[i].has_meta(&"rig"):
			(residents[i].get_meta(&"rig") as Townsfolk.Rig).animate(delta, _resident_speed[i])
		if copies[i].visible and copies[i].has_meta(&"rig"):
			(copies[i].get_meta(&"rig") as Townsfolk.Rig).animate(delta, _figure_speed)
	# A cópia de um caçador anda como ele, sem deslizar pela rua.
	for copy in hunter_copies:
		if copy.visible and copy.has_meta(&"animator"):
			var animator: Townsfolk.CharacterAnimator = copy.get_meta(&"animator")
			if animator.is_bound():
				animator.update_hunter(delta, clampf(_figure_speed / Hunter.SPEED, 0.0, 1.5), 0.0, false, false)
	reflection.advance(delta, local_hunter.camera, fake_at, fake_yaw,
		outcome == 0 and look != Look.HIDDEN and fake_at.distance_to(local_hunter.position) < 14.0,
		faceless.pose, _figure_speed)


## Só denuncia a criatura depois que ela se revela; senão a lanterna a entregaria.
func _threat_position() -> Vector3:
	var revealed := map != null and look != Look.HIDDEN and (freed or alarm_left > 0.0)
	return fake_at + Vector3.UP * 1.3 if revealed else Vector3(0, -100, 0)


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
		"harmed": harmed, "alarm": alarm_left, "mimic": mimic, "fake": fake_at, "originals": PackedVector3Array(originals),
		"captured": captured, "signs": signs, "look": look}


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
	signs = (state.signs as Dictionary).duplicate()
	_apply_captives(state.captured)
	if not multiplayer.is_server():
		look = state.look
		alarm_left = state.alarm
		fake_at = state.fake
		originals.assign(Array(state.originals))
	for number in [1, 2]:
		map.set_door(number, doors[number - 1])


## Amarrado: não anda nem usa nada, mas olha em volta.
func _apply_captives(now: Dictionary) -> void:
	captured = now.duplicate()
	var id := multiplayer.get_unique_id()
	var bound: bool = captured.has(id) and health[id] > 0
	for other: int in captured:
		var hunter: Hunter = hunters[other]
		hunter.position = captured[other] + Vector3.UP * 0.05
		hunter.velocity = Vector3.ZERO
		if not hunter.is_local:
			hunter.set_downed(true)
	if bound:
		local_hunter.head.position.y = 0.95
		_set_flashlight(false)
		if not _was_bound:
			_blackout.color.a = 1.0
			local_hunter.rotation.y = PI / 2.0
	local_hunter.set_physics_process(not bound)
	_was_bound = bound


func _update_hud() -> void:
	super()
	if captured.has(multiplayer.get_unique_id()):
		local_hunter.equipment_view.visible = false


func _case_prompt() -> String:
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	if captured.has(multiplayer.get_unique_id()):
		if _solo():
			return "Segure [E] para soltar as cordas (%d%%)" % int(bound_progress * 100.0)
		return "[E] Bater na parede"
	if _aimed_captive() != 0:
		return "Segure [E] para desamarrar (%d%%)" % int(bound_progress * 100.0)
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Registrar " + PROOFS[clue].name
	var trace := _aimed_sign(origin, aim)
	if not trace.is_empty():
		return "[E] Registrar " + SIGNS[trace].name
	if not freed and originals[form] == HIDES[form] and _aims_at_figure(origin, aim, originals[form], 3.0, 0.8):
		return "[E] Soltar %s" % NAMES[form]
	var resident := _aimed_resident(origin, aim, 6.0)
	if resident >= 0:
		return NAMES[resident]
	if look == Look.DRESSED and _aims_at_figure(origin, aim, fake_at, 6.0) and mimic == 0:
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
	for key: String in SIGNS:
		if signs[key]:
			notes.append(SIGNS[key].text)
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
func _update_figures(at: Vector3, yaw: float, shape: int, copied: int, spots: PackedVector3Array,
		shown: int, stance: int, progress: float) -> void:
	fake_at = at
	fake_yaw = yaw
	form = shape
	mimic = copied
	originals.assign(Array(spots))
	look = shown as Look
	_pose = stance as Body.Pose
	bound_progress = progress


@rpc("any_peer", "call_remote", "reliable")
func _request_hold(active: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and hunters.has(id):
		_holding[id] = active


@rpc("authority", "call_local", "unreliable_ordered")
func _print(at: Vector3, yaw: float, side: int, bare: bool) -> void:
	if bare != _print_bare:
		_print_bare = bare
		print_shifts.append({"at": Vector3(at.x, 0, at.z), "age": 0.0})
		if print_shifts.size() > 12:
			print_shifts.pop_front()
	prints.step_at(at, yaw, side, bare)


@rpc("authority", "call_local", "reliable")
func _mark(at: Vector3, yaw: float) -> void:
	for side: int in [-1, 1]:
		prints.step_at(at, yaw, side, true)


@rpc("authority", "call_local", "reliable")
func _leave_skin(at: Vector3) -> void:
	var skin := ShedSkin.new()
	skin.position = Vector3(at.x, 0.03, at.z)
	add_child(skin)
	skins.append(skin)
	skins.assign(skins.filter(func(item: Variant) -> bool: return is_instance_valid(item)))


@rpc("authority", "call_local", "reliable")
func _knock(cell: Vector3) -> void:
	ItemAudio.play_at(self, "tape_clunk", cell + Vector3.UP, 4.0, 40.0, 0.55)


func _call_resident(at: Vector3) -> void:
	_show_notice("Alguém chama do escuro: “Me ajuda aqui. Por favor.”")
	_voice.position = at + Vector3.UP * 1.6
	if _voice.stream != null:
		_voice.pitch_scale = 1.55
		_voice.play()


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
