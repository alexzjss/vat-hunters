## Caso 3 — O Cabeça-Crua (Rawhead). Religar o hospital ala por ala, ler os
## documentos, fechar a ficha e eletrocutá-lo na água da hidroterapia.
extends "res://scripts/cases/hunt_case.gd"

const HospitalMap := preload("res://scripts/cases/hospital_map.gd")
const RawheadAI := preload("res://scripts/creatures/rawhead_ai.gd")
const RawheadBody := preload("res://scripts/creatures/rawhead_body.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const WetMarks := preload("res://scripts/creatures/wet_marks.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")

const CASE_ID := "case_03_hospital_alagado"
const CASE_TITLE := "O Cabeça-Crua"
const CASE_LOCATION := "Hospital São Lázaro"

const EMF := 1
const SHOTGUN := 2
const LAMP := 6
const STUN := 13
const CABLE := 14
const FUSES := 15
## Posições em supplies: [arma, fusíveis, cargas de choque, bolso].
const S_LOADED := 0
const S_FUSES := 1
const S_STUN := 2
const S_POCKET := 3

const FUSE_STOCK := 4
const STUN_STOCK := 3
const STUN_RANGE := 3.0
const STUN_SECONDS := 4.5
const SELF_SHOCK := 15
const POOL_SHOCK := 60
const STRIKE_WINDUP := 0.6
## Afogamento: dano por mordida de tempo, soltura na etapa 2 e saída sozinho.
const DROWN_TICK := 0.5
const DROWN_DAMAGE := 6
const DROWN_SHORT := 2.0
const STRUGGLE_PRESSES := 10
const STRUGGLE_DAMAGE := 10
const GRAB_REST := 6.0
## Pegadas: quantos passos um pé molhado marca e por quanto tempo dá para farejar.
const WET_STEPS := 8
const STRIDE := 0.7
const PRINT_SCENT := 25.0
const SHEET_COOLDOWN := 30.0
const SHEET_WRONG := "Algo não fecha. E ele ouviu."
const CURRENT_SECONDS := 3.0
const LEVER_REST := 8.0
const BURN_WARNING := 3.0
## Alcance do barulho: parado, devagar (Ctrl), andando, correndo, tiro.
const NOISE_SNEAK := 3.0
const NOISE_WALK := 14.0
const NOISE_SPRINT := 30.0
const NOISE_SHOT := 45.0

const STAGE_TITLES := ["Quem sumiu?", "O que é isso?", "Onde ele dorme?"]
const STAGE_PLACES := ["recepção e ala oeste", "ala leste", "subsolo"]
const STAGE_GOALS := [
	"ligar o quadro da ala oeste e reunir as provas",
	"ligar o quadro da ala leste e reunir as provas",
	"ligar o quadro do subsolo e reunir as provas",
]
const STAGE_OPENED := [
	"A ala oeste respira de novo. A grade da ala leste destravou.",
	"Duas alas acesas. A grade da rampa para o subsolo destravou.",
	"Vocês sabem onde ele dorme e como acaba. Levem o cabo até a água.",
]
## Documentos na ordem de HospitalMap.clue_points (três por etapa); depois as
## pegadas dele (achadas no chão) e os papéis que não servem (extra_points).
const PROOFS := [
	{"name": "livro de ponto", "hand": "ledger",
		"text": "Recepção — livro de ponto: Abril. O. Prates, vigia, noite. C. Lemos, auxiliar, dia. J. Couto, pedreiro da reforma, entrada às 7h. Na margem: “Capacetes: o branco fica com o Prates, o amarelo foi entregue ao Couto, o azul com o encanador Bastos.”"},
	{"name": "prancheta da obra", "hand": "rough",
		"text": "Ala oeste — prancheta da obra: “Dia 3. O do capacete amarelo ouviu choro no ralo e desceu sozinho. A marmita ficou aqui. O Bastos jura que o viu às 17h, mas o Bastos saiu às 16h.”"},
	{"name": "fita do vigia", "hand": "print",
		"text": "Ala oeste — fita do vigia, transcrita: “Desliguei a caldeira às 2h40, como sempre. Foi aí que vi o capacete amarelo boiando na sala das banheiras. No gerador não tinha ninguém. A Célia só chegou às 6h.”"},
	{"name": "desenhos na parede",
		"text": "Ala leste — desenhos de criança: Onze folhas com o mesmo homem de cabeça sem pele, saindo de uma banheira. Embaixo, em letra torta, escreveram o Cabeça-Crua. Numa delas: “a Dona D. disse que ele ouve a gente”."},
	{"name": "diário sem capa", "hand": "diary",
		"text": "Ala leste — diário de 1964: “Eles não calam. Tentei a Cuca e riram. Tentei o Homem do Saco e o menino do leito 4 pediu para vê-lo. Hoje inventei outro e funcionou: mora no porão e vem buscar quem faz barulho na água. — D.”"},
	{"name": "prontuários", "hand": "ledger",
		"text": "Ala leste — prontuários de 1964: Enfermeira-chefe da noite: Dalva Nogueira. De dia, irmã Celeste. Onze crianças não dormem. Dizem que no escuro ele não as acha se ficarem quietas. Alta do leito 4: nunca assinada."},
	{"name": "armário arranhado", "hand": "rough",
		"text": "Subsolo — riscado por dentro do armário: “ELE NÃO MORA NO ARMÁRIO. ELE NÃO MORA NA CALDEIRA. É ONDE A GENTE TOMA BANHO.”"},
	{"name": "manual do gerador", "hand": "print",
		"text": "Gerador — manual, anotado à mão: “Sal e bala só espantam. Quem chega nele é a corrente do gerador, pela água. Aterramento rompido: NUNCA puxar a alavanca com alguém dentro da água.”"},
	{"name": "avental de Célia", "hand": "note",
		"text": "Hidroterapia — bilhete no avental de Célia: “A banheira do fundo está morna e nenhum cano quente chega nela. É lá que ele se deita quando ninguém faz barulho.”"},
	{"name": "pegadas molhadas",
		"text": "No chão — pegadas molhadas: Pés descalços e pequenos, de criança de uns oito anos. A passada entre um e outro é de um adulto. Vêm da água e voltam para ela."},
	{"name": "cardápio", "hand": "print",
		"text": "Cozinha — cardápio da semana: Segunda, sopa de legumes. Terça, arroz e frango. A nutricionista Marta pede que não se sirva banana no leito 7."},
	{"name": "cartaz de vacinação", "hand": "print",
		"text": "Ala leste — cartaz de vacinação: Campanha de 1964. Irmã Celeste aplica as doses das 14h às 16h. Tragam a caderneta."},
	{"name": "escala de limpeza", "hand": "ledger",
		"text": "Subsolo — escala de limpeza: Caldeira, Bastos, às segundas. Corredor, Lemos, às quartas. Banheiras: em branco desde março."},
]
const PRINTS_DOC := 9
const FIRST_EXTRA := 10
## Ficha: mesmas regras de grifo do piloto (case_sheet_rules.gd).
const SHEET: Array = [
	[
		{"id": "nome", "label": "Quem sumiu primeiro", "accept": ["couto"], "reject": ["prates", "lemos", "bastos", "célia"]},
		{"id": "lugar", "label": "Onde acharam o rastro dele", "accept": ["banheiras"], "reject": ["gerador", "ralo", "caldeira"]},
		{"id": "hora", "label": "A que horas", "accept": ["2h40"], "reject": ["16h", "17h", "6h", "7h"]},
	],
	[
		{"id": "quem", "label": "Quem o inventou", "accept": ["dalva", "nogueira"], "reject": ["celeste", "célia", "marta"]},
		{"id": "apelido", "label": "Que nome ele ganhou", "accept": ["cabeça-crua", "cabeça crua"], "reject": ["cuca", "saco"]},
		{"id": "atica", "label": "O que o atiça", "accept": ["barulho"], "reject": ["escuro", "luz"]},
	],
	[
		{"id": "dorme", "label": "Onde ele se deita", "accept": ["banheira do fundo"], "reject": ["armário", "caldeira"]},
		{"id": "mata", "label": "O que chega nele", "accept": ["corrente"], "reject": ["sal", "bala"]},
		{"id": "cuidado", "label": "O que não pode haver", "accept": ["dentro da água"], "reject": ["gerador", "sal"]},
	],
]
const ITEM_INFO := {
	EMF: ["leitor EMF", "Reage à criatura; o frio a denuncia"],
	SHOTGUN: ["espingarda de sal", "Só a espanta; o estrondo chama atenção"],
	LAMP: ["lanterna", "Ilumina, mas não espanta nada"],
	STUN: ["arma de choque", "Paralisa e faz soltar; não use dentro da água funda"],
	CABLE: ["cabo de força", "Leva a corrente do gerador até a água"],
	FUSES: ["fusíveis", "Religam os quadros das alas"],
}
const VICTORY := "O Cabeça-Crua parou de se mexer antes de a água parar de chiar.\nNinguém mais precisa acreditar nele. No quadro de força, um selo VF-17 colado este ano."
const DEFEAT := "A luz apagou ala por ala. O São Lázaro continua aberto para visitas."
const FIELD_GUIDE := "WASD mover · Shift correr · Ctrl andar sem barulho · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\n[E] lê documentos · grifem e preencham a Ficha no dossiê\nEle ouve a água; parado ou no estrado seco, não se ouve\nPego: choque nele ou luz na sala soltam · sozinho, aperte E\nCabo na água e alavanca do gerador matam\nTab/J dossiê de campo · Esc abrir ou fechar este menu"

var map: HospitalMap
var creature: Node3D
var body: RawheadBody
var ai := RawheadAI.new()
## Documentos já achados, grifos (documento -> palavras), respostas e folhas conferidas.
var clues: Array = []
var marks: Dictionary = {}
var answers: Dictionary = {}
var sheets: Array = [false, false, false]
var sheet_cooldown := 0.0
var held := 0
var struggle := 0
var wet: WetMarks
var powered: Array = [false, false, false]
var doors: Array = [false, false]
var cable_placed := false
var _seen_clues := {}
var _current_left := 0.0
var _lever_wait := 0.0
var _burn_wait := 55.0
var _burn_panel := -1
var _burn_left := 0.0
var _flicker_panel := -1
var _flicker_left := 0.0
var _strike_left := 0.0
var _strike_target := 0
var _strike_pose := 0.0
var _attack_wait := 0.0
var _held_for := 0.0
var _drown_clock := 0.0
var _cry_wait := 0.0
var _hush_left := 0.0
var _mode := RawheadBody.Mode.CRAWL
var _yaw := 0.0
var _wet_left: Dictionary = {}
var _stride_from: Dictionary = {}
var _foot: Dictionary = {}
## Pegadas de caçadores que ele pode farejar (só no anfitrião).
var _scent: Array[Dictionary] = []
var _ripple_run := 0.0
var _bubbles: CPUParticles3D
var _shush_player: AudioStreamPlayer3D
var _bubble_wait := 0.0
var _noise_at: Dictionary = {}
var _noise_clock := 0.0
var _sync_wait := 0.0
var _snapshot := Vector3.ZERO
var _last_at := Vector3.ZERO
var _speed := 0.0
var _hidden := false
var _screech_player: AudioStreamPlayer3D
var _pipe_player: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [EMF, SHOTGUN, LAMP, STUN, CABLE, FUSES]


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
		STUN: return "Cargas: %d" % items[S_STUN]
		FUSES: return "Fusíveis: %d" % items[S_FUSES]
	return ""


func _build_case() -> void:
	clues.resize(PROOFS.size())
	clues.fill(false)
	map = HospitalMap.new()
	map.name = "Map"
	add_child(map)
	wet = WetMarks.new()
	add_child(wet)
	ai.setup(case_seed)
	ai.room = HospitalMap.WARD_A
	creature = Node3D.new()
	creature.name = "Rawhead"
	creature.position = HospitalMap.DRAINS[HospitalMap.WARD_A]
	_snapshot = creature.position
	_last_at = creature.position
	add_child(creature)
	body = RawheadBody.new()
	creature.add_child(body)
	_screech_player = Audio.spatial(creature, Audio.clip("res://assets/audio/ghost.ogg"), 1.0, 30.0,
		Vector3.UP, &"Ghost", 3.0, 6.0)
	_pipe_player = Audio.spatial(self, Audio.clip("res://assets/audio/items/draw_liquid.ogg"), 6.0, 30.0,
		Vector3.ZERO, &"Ambience", 2.0, 6.0)
	_hum = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/power_hum.ogg")), -8.0, 22.0,
		Vector3(-12, 0, -42), &"Ambience")
	_shush_player = Audio.spatial(creature, _shush_clip(), 2.0, 26.0, Vector3.UP, &"Ghost", 3.0, 6.0)
	_bubbles = _bubble_emitter()
	add_child(_bubbles)


## O "shhh" feito em código: chiado que entra e sai devagar.
func _shush_clip() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 9
	var last := 0.0
	for i in range(rate):
		var t := float(i) / rate
		var white := noise.randf_range(-1.0, 1.0)
		# Diferença entre amostras: tira o grave e sobra o sopro.
		var hiss := (white - last) * 0.5
		last = white
		var envelope := minf(1.0, t / 0.12) * clampf((1.0 - t) / 0.45, 0.0, 1.0)
		data.encode_s16(i * 2, int(hiss * envelope * 26000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = data
	return clip


func _bubble_emitter() -> CPUParticles3D:
	var drop := SphereMesh.new()
	drop.radius = 0.025
	drop.height = 0.05
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.7, 0.82, 0.8, 0.55)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 0.1
	drop.material = skin
	var bubbles := CPUParticles3D.new()
	bubbles.mesh = drop
	bubbles.amount = 26
	bubbles.lifetime = 0.9
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bubbles.emission_box_extents = Vector3(0.45, 0.01, 0.45)
	bubbles.direction = Vector3.UP
	bubbles.spread = 8.0
	bubbles.gravity = Vector3.ZERO
	bubbles.initial_velocity_min = 0.05
	bubbles.initial_velocity_max = 0.2
	bubbles.scale_amount_min = 0.4
	bubbles.scale_amount_max = 1.6
	bubbles.emitting = false
	return bubbles


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	hud.enable_documents()
	hud.enable_sheet()
	hud.reader_toggled.connect(_sync_cursor)
	hud.mark_requested.connect(_send_mark)
	hud.document_requested.connect(_open_from_journal)
	hud.case_sheet.answer_requested.connect(_send_answer)
	hud.case_sheet.check_requested.connect(_send_check)
	_show_notice("Hospital São Lázaro. Sem energia e com água no porão. Peguem até 3 itens na maleta.")


# --- progresso ---

func stage_count(stage: int) -> int:
	var count := 0
	for i in range((stage - 1) * 3, stage * 3):
		count += 1 if clues[i] else 0
	return count


## A etapa avança quando a grade dela abre.
func current_stage() -> int:
	if not doors[0]:
		return 1
	return 3 if doors[1] else 2


func solved() -> bool:
	return sheets.all(func(done: bool) -> bool: return done)


func lit_rooms() -> Array:
	var lit := [false, false, false, false, false, false, false]
	for panel in range(powered.size()):
		if powered[panel]:
			for room: int in HospitalMap.PANEL_ROOMS[panel]:
				lit[room] = true
	return lit


func in_pool(at: Vector3) -> bool:
	return HospitalMap.room_of(at) == HospitalMap.POOL and at.y < HospitalMap.POOL_SURFACE and at.z < -34.6


## Submerso na piscina: só as ondulações o denunciam.
func submerged() -> bool:
	return ai.room == HospitalMap.POOL and _mode in [RawheadBody.Mode.CRAWL, RawheadBody.Mode.LURK,
		RawheadBody.Mode.REST, RawheadBody.Mode.HUSH, RawheadBody.Mode.SNIFF]


func _clue_targets() -> Array[Vector3]:
	return map.clue_points


## Ponto de cada documento fixo; as pegadas não têm um.
func _document_point(index: int) -> Vector3:
	if index < PRINTS_DOC:
		return map.clue_points[index]
	return map.extra_points[index - FIRST_EXTRA] if index >= FIRST_EXTRA else Vector3.INF


## Documento sob a mira, achado ou não (dá para reler no lugar).
func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	for i in range(PROOFS.size()):
		var at := _document_point(i)
		if at.is_finite() and _aims_at(origin, aim, at, 3.0, 0.7):
			return i
	return PRINTS_DOC if _aimed_print(origin, aim).is_finite() else -1


## A pegada pequena dele para onde se olha.
func _aimed_print(origin: Vector3, aim: Vector3) -> Vector3:
	if aim.y > -0.25:
		return Vector3.INF
	var floor_at := HospitalMap.floor_y(origin)
	var reach := (floor_at - origin.y) / aim.y
	var point := origin + aim * reach
	if reach > 3.5 or reach < 0.0:
		return Vector3.INF
	return wet.nearest(point, WetMarks.Kind.CHILD, 0.55)


func _aimed_panel(origin: Vector3, aim: Vector3) -> int:
	for i in range(HospitalMap.PANELS.size()):
		if _aims_at(origin, aim, HospitalMap.PANELS[i], 3.0, 0.7):
			return i
	return -1


func _aims_at_lever(origin: Vector3, aim: Vector3) -> bool:
	return _aims_at(origin, aim, HospitalMap.LEVER_AT, 3.0, 0.6)


func _aims_at_water(origin: Vector3, aim: Vector3) -> bool:
	return not cable_placed and _aims_at(origin, aim, HospitalMap.SOCKET_AT, 3.6, 1.2)


func _creature_in_sight(origin: Vector3, aim: Vector3, distance: float) -> bool:
	if ai.hidden():
		return false
	for height: float in [1.2, 0.6]:
		if _aims_at(origin, aim, creature.position + Vector3.UP * height, distance, 0.9):
			return true
	return false


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	var origin: Vector3 = (hunters[id] as Hunter).head.global_position
	if kind == ACT_ATTACK:
		match slot:
			SHOTGUN: _shoot(id, origin, aim)
			STUN: _stun(id, origin, aim)
			CABLE:
				if id != held and _aims_at_water(origin, aim):
					_lay_cable(id)
			FUSES:
				var panel := _aimed_panel(origin, aim)
				if id != held and panel >= 0:
					_fit_fuse(id, panel)
	elif kind == ACT_USE:
		if id == held:
			_struggle(id)
		else:
			_use(id, origin, aim)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		_collect(id, clue)
		return
	var panel := _aimed_panel(origin, aim)
	if panel >= 0:
		_fit_fuse(id, panel)
	elif _aims_at_lever(origin, aim):
		_pull_lever(id)
	elif _aims_at_water(origin, aim):
		_lay_cable(id)


## Anota o documento (se a etapa já permite) e abre na tela de quem examinou.
func _collect(id: int, index: int) -> bool:
	if not clues[index]:
		if index < PRINTS_DOC and index / 3 + 1 > current_stage():
			_notify(id, "Isto ainda não faz sentido.")
			return false
		clues[index] = true
		_notify(id, "Anotado no dossiê.")
		_send_state()
	if id == multiplayer.get_unique_id():
		_show_document(index)
	else:
		_show_document.rpc_id(id, index)
	return true


@rpc("authority", "call_remote", "reliable")
func _show_document(index: int) -> void:
	if index < 0 or index >= PROOFS.size():
		return
	hud.show_document(index, _document_title(index), _document_text(index), marks.get(index, []),
		PROOFS[index].get("hand", ""))


func _document_title(index: int) -> String:
	return (PROOFS[index].text as String).get_slice(": ", 0)


func _document_text(index: int) -> String:
	var text: String = PROOFS[index].text
	return text.substr(text.find(": ") + 2)


## Reabre pelo dossiê um documento que a dupla já achou.
func _open_from_journal(index: int) -> void:
	if outcome == 0 and not local_hunter.downed and index >= 0 and index < PROOFS.size() and clues[index]:
		hud.set_journal_open(false)
		_show_document(index)


# --- grifo e ficha (quem decide é o anfitrião) ---

func _send_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(1, document, word, on)
	else:
		_request_mark.rpc_id(1, document, word, on)


@rpc("any_peer", "call_remote", "reliable")
func _request_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(multiplayer.get_remote_sender_id(), document, word, on)


func _apply_mark(id: int, document: int, word: int, on: bool) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if document < 0 or document >= PROOFS.size() or not clues[document] \
			or word < 0 or word >= MarkedText.words(_document_text(document)).size():
		return
	var words: Array = (marks.get(document, []) as Array).duplicate()
	if on == (word in words):
		return
	if on:
		words.append(word)
		words.sort()
	else:
		words.erase(word)
	_sync_marks.rpc(document, words)


@rpc("authority", "call_local", "reliable")
func _sync_marks(document: int, words: Array) -> void:
	marks[document] = words
	if hud.reader_document == document:
		hud.set_document_marks(words)


func sheet_options() -> PackedStringArray:
	var options := PackedStringArray()
	for i in range(PROOFS.size()):
		for excerpt: String in MarkedText.excerpts(_document_text(i), marks.get(i, [])):
			var option := SheetRules.option(excerpt)
			if not option.is_empty() and not option in options:
				options.append(option)
	return options


func _send_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(1, field, text)
	else:
		_request_answer.rpc_id(1, field, text)


func _send_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(1, stage)
	else:
		_request_check.rpc_id(1, stage)


@rpc("any_peer", "call_remote", "reliable")
func _request_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(multiplayer.get_remote_sender_id(), field, text)


@rpc("any_peer", "call_remote", "reliable")
func _request_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(multiplayer.get_remote_sender_id(), stage)


func _field_stage(field: String) -> int:
	for i in range(SHEET.size()):
		if (SHEET[i] as Array).any(func(entry: Dictionary) -> bool: return entry.id == field):
			return i + 1
	return 0


func _apply_answer(id: int, field: String, text: String) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	var stage := _field_stage(field)
	if stage == 0 or stage > current_stage() or sheets[stage - 1] or not text in sheet_options():
		return
	answers[field] = text
	_send_state()


## Confere a folha inteira: nunca diz qual campo está errado.
func _apply_check(id: int, stage: int) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if stage < 1 or stage > 3 or stage != current_stage() or sheets[stage - 1]:
		return
	var options := sheet_options()
	for entry: Dictionary in SHEET[stage - 1]:
		if not answers.get(entry.id, "") in options:
			_notify(id, "A ficha desta etapa está incompleta.")
			return
	if sheet_cooldown > 0.0:
		_notify(id, "Respirem. Releiam antes de conferir de novo.")
		return
	for entry: Dictionary in SHEET[stage - 1]:
		if not SheetRules.correct(entry, answers[entry.id]):
			sheet_cooldown = SHEET_COOLDOWN
			_notify(id, SHEET_WRONG)
			ai.hear(creature.position, (hunters[id] as Hunter).position, 200.0, lit_rooms())
			_screech.rpc(0.8)
			return
	sheets[stage - 1] = true
	_check_stages()
	_send_state()


func _sheet_state() -> Dictionary:
	var stages := []
	for stage in range(1, 4):
		var fields := []
		for entry: Dictionary in SHEET[stage - 1]:
			fields.append({"id": entry.id, "label": entry.label, "value": answers.get(entry.id, "")})
		stages.append({"title": STAGE_TITLES[stage - 1], "solved": sheets[stage - 1],
			"open": stage <= current_stage(), "fields": fields})
	return {"stages": stages, "options": Array(sheet_options())}


func _clue_text_page() -> String:
	var blocks := PackedStringArray()
	for i in range(PROOFS.size()):
		if clues[i]:
			blocks.append("[url=%d][color=#%s]%s  ▸ abrir[/color][/url]\n%s" % [i, PilotUI.UI.STAMP_RED.to_html(false),
				_document_title(i), MarkedText.bbcode(_document_text(i), marks.get(i, []))])
	return "\n\n".join(blocks) if not blocks.is_empty() else "Nenhuma pista registrada."


func _has_overlay() -> bool:
	return super() or hud.reader.visible


func _check_stages() -> void:
	if not doors[0] and sheets[0] and powered[0]:
		doors[0] = true
		_notify_all(STAGE_OPENED[0])
	if doors[0] and not doors[1] and sheets[1] and powered[1]:
		doors[1] = true
		_notify_all(STAGE_OPENED[1])
	if solved() and powered[2]:
		_notify_all(STAGE_OPENED[2])


func _fit_fuse(id: int, panel: int) -> void:
	if powered[panel]:
		_notify(id, "Este quadro já está ligado.")
		return
	if not FUSES in loadout[id] or supplies[id][S_FUSES] <= 0:
		_notify(id, "Falta um fusível. Há uma caixa no porta-malas.")
		return
	supplies[id][S_FUSES] -= 1
	powered[panel] = true
	_play_gesture.rpc(id, &"pickup")
	_panel_click.rpc(HospitalMap.PANELS[panel])
	_notify(id, "Quadro ligado. Ele não entra onde há luz.")
	_check_stages()
	_send_state()


func _lay_cable(id: int) -> void:
	if not CABLE in loadout[id]:
		_notify(id, "Um cabo de força levaria a corrente até aqui.")
		return
	cable_placed = true
	_play_gesture.rpc(id, &"pickup")
	_notify_all("O cabo está na água. Atraiam-no para a hidroterapia e liguem o gerador de fora.")
	_send_state()


func _pull_lever(id: int) -> void:
	if _lever_wait > 0.0 or _current_left > 0.0:
		_notify(id, "O disjuntor ainda está quente. Esperem.")
	elif not cable_placed:
		_notify(id, "O gerador gira no vazio: falta o cabo na água da hidroterapia.")
	elif not powered[2]:
		_notify(id, "O gerador não parte sem o quadro do subsolo ligado.")
	else:
		_lever_wait = LEVER_REST
		_current_left = CURRENT_SECONDS
		_electrify.rpc()
		for other in peer_ids:
			if in_pool((hunters[other] as Hunter).position):
				_notify(other, "A corrente pegou você na água!")
				damage(other, POOL_SHOCK)
		if outcome != 0:
			return
		if ai.room == HospitalMap.POOL and not ai.hidden():
			if solved():
				outcome = 1
			else:
				ai.stun(STUN_SECONDS)
				_notify_all("Ele convulsionou e sobreviveu. Ainda há algo que não sabemos.")
		else:
			_notify_all("A corrente estalou na água vazia. Ele não estava lá.")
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
	var hit := not submerged() and _creature_in_sight(origin, aim, 12.0)
	if hit:
		_spirit_hit.rpc(creature.position + Vector3.UP, id)
		if held != 0:
			_notify(id, "O sal não o faz soltar.")
		else:
			ai.flee(lit_rooms())
			_notify(id, "O sal só o espantou para os canos.")
	else:
		ai.hear(creature.position, (hunters[id] as Hunter).position, NOISE_SHOT, lit_rooms())
	_send_state()


func _stun(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_STUN] <= 0:
		_notify(id, "Sem carga. Há mais no porta-malas.")
		return
	items[S_STUN] -= 1
	cooldown[id] = 1.1
	_play_stun.rpc(id)
	var hunter: Hunter = hunters[id]
	# Preso nos braços dele não tem como errar.
	if id == held or _creature_in_sight(origin, aim, STUN_RANGE):
		_spirit_hit.rpc(creature.position + Vector3.UP, id)
		ai.stun(STUN_SECONDS)
		_strike_left = 0.0
		_release()
		_notify(id, "Paralisado. Afastem-se ou levem-no para a água.")
	if in_pool(hunter.position):
		_notify(id, "A água conduz: você levou o choque junto.")
		damage(id, SELF_SHOCK)
	if outcome == 0:
		_send_state()


# --- atualização ---

func _update_case(delta: float) -> void:
	map.follow(local_hunter.camera.global_position)
	local_hunter.water_drag = _drag(local_hunter.position)
	_strike_pose = maxf(0.0, _strike_pose - delta * 1.6)
	_hush_left = maxf(0.0, _hush_left - delta)
	_current_left = maxf(0.0, _current_left - delta)
	_flicker_left = maxf(0.0, _flicker_left - delta)
	map.arc.visible = _current_left > 0.0
	map.arc.light_energy = randf_range(1.0, 7.0) if _current_left > 0.0 else 0.0
	if _flicker_panel >= 0:
		var on: bool = _flicker_left > 0.0 and powered[_flicker_panel]
		map.set_powered(_flicker_panel, powered[_flicker_panel], randf_range(0.1, 1.0) if on else 1.0)
		if not on:
			_flicker_panel = -1
	if multiplayer.is_server():
		_update_server(delta)
	else:
		creature.position = creature.position.lerp(_snapshot, 1.0 - exp(-13.0 * delta))
	_animate(delta)
	if held == multiplayer.get_unique_id() and not local_hunter.downed:
		# Sacudido debaixo d'água.
		local_hunter.head.rotation.z = sin(Time.get_ticks_msec() / 70.0) * 0.16
	hud.set_clue_page(_clue_text_page())
	hud.case_sheet.refresh(_sheet_state())


func _drag(at: Vector3) -> float:
	var room := HospitalMap.room_of(at)
	if room < 0:
		return 1.0
	# Fora d'água ainda dá para andar devagar com Ctrl.
	if HospitalMap.is_dry(at):
		return 0.99
	return 0.68 if in_pool(at) else 0.9


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	_lever_wait = maxf(0.0, _lever_wait - delta)
	_cry_wait = maxf(0.0, _cry_wait - delta)
	sheet_cooldown = maxf(0.0, sheet_cooldown - delta)
	if outcome != 0:
		return
	ai.aggression = current_stage() - 1
	var lit := lit_rooms()
	_listen(delta, lit)
	_leave_prints()
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if health[id] > 0 and id != held:
			var hunter: Hunter = hunters[id]
			var at := hunter.position
			var room := HospitalMap.room_of(at)
			if room >= 0 and not lit[room]:
				var ahead := -hunter.head.global_basis.z
				ahead.y = 0.0
				preys.append({"at": at, "id": id, "dry": HospitalMap.is_dry(at), "ahead": ahead.normalized()})
	ai.pace = creature_pace()
	var before := creature.position
	creature.position = ai.advance(delta, creature.position, preys, lit, _scent, _sightline)
	match ai.cue:
		RawheadAI.Cue.GURGLE:
			_gurgle.rpc(HospitalMap.DRAINS[ai.destination])
		RawheadAI.Cue.EMERGE:
			_gurgle.rpc(creature.position)
		RawheadAI.Cue.HUSH:
			_hush.rpc()
	if ai.mark_at.is_finite():
		_leave_mark(ai.mark_at)
		ai.mark_at = Vector3.INF
	if held != 0:
		_update_held(delta, lit)
	else:
		_strike(delta, preys)
	_update_yaw(delta, creature.position - before)
	_burn_fuses(delta)
	_sync_wait += delta
	if _sync_wait >= 0.08:
		_sync_wait = 0.0
		_hidden = ai.hidden()
		_mode = _current_mode() as RawheadBody.Mode
		_update_creature.rpc(creature.position, _hidden, _mode, ai.room, _yaw)


func _current_mode() -> int:
	if ai.state == RawheadAI.State.STUNNED:
		return RawheadBody.Mode.STUNNED
	if held != 0:
		return RawheadBody.Mode.DROWN
	if _strike_pose > 0.0:
		return RawheadBody.Mode.LUNGE
	if _hush_left > 0.0:
		return RawheadBody.Mode.HUSH
	match ai.state:
		RawheadAI.State.PEEK: return RawheadBody.Mode.PEEK
		RawheadAI.State.LURK: return RawheadBody.Mode.LURK
		RawheadAI.State.SNIFF: return RawheadBody.Mode.SNIFF
		RawheadAI.State.REST: return RawheadBody.Mode.REST
	return RawheadBody.Mode.CRAWL


func _update_yaw(delta: float, motion: Vector3) -> void:
	var toward := motion
	if held != 0:
		toward = (hunters[held] as Hunter).position - creature.position
	elif _strike_pose > 0.0 and hunters.has(_strike_target):
		toward = (hunters[_strike_target] as Hunter).position - creature.position
	elif ai.state == RawheadAI.State.PEEK:
		toward = ai.watched - creature.position
	var flat := Vector2(toward.x, toward.z).length()
	if flat > 0.004 and flat < 3.0 or ai.state == RawheadAI.State.PEEK:
		_yaw = rotate_toward(_yaw, atan2(-toward.x, -toward.z), 8.0 * delta)


func _sightline(feet: Vector3, spot: Vector3) -> bool:
	return _clear_line(feet + Vector3.UP * 1.5, spot + Vector3.UP * 0.8)


## Mede o barulho de cada caçador pela velocidade na água.
func _listen(delta: float, lit: Array) -> void:
	_noise_clock += delta
	if _noise_clock < 0.3:
		return
	for id in peer_ids:
		var at: Vector3 = (hunters[id] as Hunter).position
		if health[id] > 0 and id != held and _noise_at.has(id):
			var speed: float = Vector2(at.x - _noise_at[id].x, at.z - _noise_at[id].z).length() / _noise_clock
			var loud := 0.0
			if speed > 4.6:
				loud = NOISE_SPRINT
			elif speed > 2.3:
				loud = NOISE_WALK
			elif speed > 0.4:
				loud = NOISE_SNEAK
			# No estrado só a corrida faz barulho.
			if HospitalMap.is_dry(at):
				loud = NOISE_WALK if speed > 4.6 else 0.0
			if loud > 0.0:
				ai.hear(creature.position, at, loud, lit, id)
		_noise_at[id] = at
	_noise_clock = 0.0


## Quem sai da água marca o chão seco: as botas de vocês e os pés dele.
func _leave_prints() -> void:
	while not _scent.is_empty() and ai.clock - float(_scent[0].born) > PRINT_SCENT:
		_scent.remove_at(0)
	for id in peer_ids:
		if health[id] > 0 and id != held:
			_step(id, (hunters[id] as Hunter).position, (hunters[id] as Hunter).rotation.y, WetMarks.Kind.BOOT)
	if not ai.hidden() and ai.state != RawheadAI.State.STUNNED:
		_step(0, creature.position, _yaw, WetMarks.Kind.CHILD)


## `who` 0 é a criatura.
func _step(who: int, at: Vector3, yaw: float, kind: int) -> void:
	if not HospitalMap.is_dry(at):
		if HospitalMap.room_of(at) >= 0:
			_wet_left[who] = WET_STEPS
		_stride_from[who] = at
		return
	var from: Vector3 = _stride_from.get(who, at)
	var gap := Vector2(at.x - from.x, at.z - from.z).length()
	if gap < STRIDE:
		return
	_stride_from[who] = at
	if gap > 2.0 or int(_wet_left.get(who, 0)) <= 0:
		return
	_wet_left[who] -= 1
	_foot[who] = -int(_foot.get(who, -1))
	if who != 0:
		_scent.append({"at": at, "born": ai.clock})
	_stamp.rpc(at, yaw, _foot[who], kind)


## O vulto sumiu encarado: fica a mão molhada na parede mais próxima, ou pegadas.
func _leave_mark(at: Vector3) -> void:
	for turn in range(8):
		var toward := Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0)
		var from := at + Vector3.UP * 0.9
		var query := PhysicsRayQueryParameters3D.create(from, from + toward * 1.8, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.3:
			_hand.rpc(hit.position, hit.normal)
			return
	if HospitalMap.is_dry(at):
		for side: int in [-1, 1]:
			_stamp.rpc(at, _yaw, side, WetMarks.Kind.CHILD)
		return
	var room := HospitalMap.room_of(at)
	if room >= 0:
		_stain.rpc(Vector3(at.x, HospitalMap.water_surface(room) + 0.012, at.z), _yaw)


func _strike(delta: float, preys: Array[Dictionary]) -> void:
	if ai.hidden() or ai.state in [RawheadAI.State.STUNNED, RawheadAI.State.PEEK]:
		_strike_left = 0.0
		return
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left > 0.0:
			return
		for prey in preys:
			if int(prey.id) == _strike_target and creature.position.distance_to(prey.at) < RawheadAI.STRIKE_RANGE + 0.35:
				_seize(_strike_target)
		return
	if _attack_wait > 0.0:
		return
	for prey in preys:
		if HospitalMap.room_of(prey.at) == ai.room and creature.position.distance_to(prey.at) <= RawheadAI.STRIKE_RANGE \
				and ai.located(prey, creature.position):
			# Antes da primeira etapa, só o susto.
			if ai.aggression == 0:
				_attack_wait = creature_rest(8.0)
				_screech.rpc(1.3)
				_notify_all("Algo sem pele olhou para vocês e sumiu pelo ralo.")
				ai.flee(lit_rooms())
				return
			_strike_left = STRIKE_WINDUP
			_strike_target = int(prey.id)
			_telegraph.rpc()
			return


# --- afogamento ---

func _seize(id: int) -> void:
	ai.hold()
	struggle = 0
	_held_for = 0.0
	_drown_clock = 0.0
	var at: Vector3 = (hunters[id] as Hunter).position
	var away := Vector3(creature.position.x - at.x, 0, creature.position.z - at.z)
	creature.position = at + (away.normalized() if not away.is_zero_approx() else Vector3.FORWARD) * 0.75
	creature.position.y = HospitalMap.floor_y(creature.position)
	_set_held.rpc(id)
	_sync_struggle.rpc(0)
	if not _solo():
		for other in peer_ids:
			if other != id:
				_notify(other, "Seu parceiro está se debatendo na água!")


func _update_held(delta: float, lit: Array) -> void:
	if health[held] == 0:
		_release()
		return
	if lit[ai.room]:
		_notify_all("A luz acendeu e ele largou.")
		_release()
		return
	_held_for += delta
	_drown_clock += delta
	if _drown_clock >= DROWN_TICK:
		_drown_clock -= DROWN_TICK
		creature_damage(held, DROWN_DAMAGE)
		if outcome != 0 or health[held] == 0:
			_release()
			return
	# Na segunda etapa ele só ameaça: solta sozinho.
	if ai.aggression < 2 and _held_for >= DROWN_SHORT:
		_release()


func _release() -> void:
	if held == 0:
		return
	_set_held.rpc(0)
	_attack_wait = creature_rest(GRAB_REST)
	if ai.state == RawheadAI.State.HOLD:
		ai.flee(lit_rooms())


## [E] preso: sozinho, agarra um cano; na dupla, grita.
func _struggle(id: int) -> void:
	if _solo():
		struggle += 1
		_sync_struggle.rpc(struggle)
		if struggle >= STRUGGLE_PRESSES:
			_notify(id, "Você agarrou um cano e se puxou para fora.")
			_release()
			damage(id, STRUGGLE_DAMAGE)
	elif _cry_wait <= 0.0:
		_cry_wait = 1.2
		_cry.rpc((hunters[id] as Hunter).position)


## Com gente numa ala acesa há tempo, um fusível estala e queima.
func _burn_fuses(delta: float) -> void:
	if ai.aggression == 0 or cable_placed:
		return
	if _burn_panel >= 0:
		_burn_left -= delta
		if _burn_left <= 0.0:
			powered[_burn_panel] = false
			_burn_panel = -1
			_notify_all("Um fusível queimou. A ala ficou escura.")
			_send_state()
		return
	_burn_wait -= delta
	if _burn_wait > 0.0:
		return
	# Quanto mais raiva, mais cedo estala o próximo.
	_burn_wait = ai.rng.randf_range(45.0, 75.0) * (1.0 - ai.rage * 0.4)
	for panel in range(powered.size()):
		if not powered[panel]:
			continue
		for id in peer_ids:
			if health[id] > 0 and HospitalMap.room_of((hunters[id] as Hunter).position) in HospitalMap.PANEL_ROOMS[panel]:
				_burn_panel = panel
				_burn_left = BURN_WARNING
				_warn_burn.rpc(panel)
				return


func _animate(delta: float) -> void:
	var motion := creature.position - _last_at
	_last_at = creature.position
	var flat := Vector2(motion.x, motion.z).length()
	if flat > 1.5:
		flat = 0.0
	_speed = lerpf(_speed, minf(flat / maxf(delta, 0.0001), 5.0), 1.0 - exp(-8.0 * delta))
	creature.rotation.y = rotate_toward(creature.rotation.y, _yaw, 10.0 * delta)
	body.animate(delta, _speed, _mode)
	var out := _mode in [RawheadBody.Mode.STUNNED, RawheadBody.Mode.DROWN, RawheadBody.Mode.LUNGE, RawheadBody.Mode.PEEK]
	var under := not out and (ai.room == HospitalMap.POOL or _mode == RawheadBody.Mode.LURK)
	body.visible = not _hidden and not under
	var surface := HospitalMap.water_surface(ai.room)
	# Debaixo d'água ou a caminho pelo cano: só a água mexendo.
	map.ripples.visible = outcome == 0 and (_hidden or under)
	map.ripples.position = Vector3(creature.position.x, surface + 0.02, creature.position.z)
	_bubbles.emitting = outcome == 0 and not _hidden and _mode == RawheadBody.Mode.LURK
	_bubbles.position = Vector3(creature.position.x, surface, creature.position.z)
	_bubble_wait -= delta
	if _bubbles.emitting and _bubble_wait <= 0.0:
		_bubble_wait = 2.6
		_gurgle(creature.position)
	# Marolas abrindo no caminho: a direção em que ele nada.
	if outcome == 0 and not _hidden and (ai.room == HospitalMap.POOL or not HospitalMap.is_dry(creature.position)):
		_ripple_run += flat
		if _ripple_run >= 0.45:
			_ripple_run = 0.0
			wet.ripple(Vector3(creature.position.x, surface + 0.015, creature.position.z), 0.8)


func _threat_position() -> Vector3:
	return Vector3(0, -100, 0) if _hidden else creature.position + Vector3.UP


## O EMF só reage à criatura, nunca aponta documento.
func _emf_distance(at: Vector3) -> float:
	return INF if _hidden else at.distance_to(creature.position) * 0.7


# --- suprimentos, estado e HUD ---

func _refill(id: int, bag: Array) -> void:
	var items: Array = supplies[id]
	if SHOTGUN in bag:
		items[S_LOADED] = ShotgunAmmo.CHAMBER
		items[S_POCKET] = spare_shells()
	if STUN in bag:
		items[S_STUN] = stock(STUN_STOCK)
	if FUSES in bag:
		items[S_FUSES] = FUSE_STOCK


func _case_state() -> Dictionary:
	return {"clues": clues, "powered": powered, "doors": doors, "cable": cable_placed,
		"answers": answers, "sheets": sheets}


func _apply_case_state(state: Dictionary) -> void:
	var found: Array = state.clues
	for i in range(found.size()):
		if found[i] and not _seen_clues.has(i):
			_seen_clues[i] = true
			hud.flag_clue()
	clues = found.duplicate()
	powered = (state.powered as Array).duplicate()
	doors = (state.doors as Array).duplicate()
	cable_placed = state.cable
	answers = (state.answers as Dictionary).duplicate()
	sheets = (state.sheets as Array).duplicate()
	for panel in range(powered.size()):
		map.set_powered(panel, powered[panel])
	for number in [1, 2]:
		map.set_door(number, doors[number - 1])
	map.cable.visible = cable_placed
	if powered[2] and _hum.stream != null and not _hum.playing:
		_hum.play()
	elif not powered[2]:
		_hum.stop()


func _case_prompt() -> String:
	if held == multiplayer.get_unique_id():
		return "Aperte [E] para agarrar um cano (%d/%d)" % [struggle, STRUGGLE_PRESSES] if _solo() else "[E] Gritar por ajuda"
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Examinar"
	var panel := _aimed_panel(origin, aim)
	if panel >= 0 and not powered[panel]:
		return "[E] Instalar fusível" if FUSES in bag else "Quadro sem fusível."
	if _aims_at_lever(origin, aim):
		return "[E] Ligar o gerador"
	if _aims_at_water(origin, aim):
		return "[E] Soltar o cabo na água" if CABLE in bag else "Água parada. Falta um cabo de força."
	return ""


func _case_journal() -> Array:
	var notes := PackedStringArray()
	if outcome == 0 and not solved():
		var stage := current_stage()
		notes.append("Objetivo: %s (%s)." % [STAGE_GOALS[stage - 1], STAGE_PLACES[stage - 1]])
	for i in range(PROOFS.size()):
		if clues[i]:
			notes.append(PROOFS[i].text)
	var deduction := PackedStringArray()
	for stage in range(1, 4):
		var state := "trancada" if stage > current_stage() else ("confere" if sheets[stage - 1] else "em aberto")
		deduction.append("FOLHA %d — %s: %s" % [stage, STAGE_TITLES[stage - 1].to_upper(), state])
	var ritual := "Ainda não sabemos como acabar com ele. A luz o mantém fora; o choque o faz soltar."
	if solved():
		ritual = "Cabo na água, quadro do subsolo ligado, ele lá dentro e ninguém mais: a alavanca do gerador."
	if outcome != 0:
		ritual = _result_text(outcome == 1)
	var transcript := "DIÁRIO DE CAMPO\n%s • %s\n\n%s\n\n%s\n\n%s" % [CASE_TITLE, CASE_LOCATION,
		"\n\n".join(notes), "\n".join(deduction), ritual]
	return [transcript, "\n\n".join(notes) if not notes.is_empty() else "Nenhuma pista registrada.",
		"\n".join(deduction), ritual]


func _result_text(won: bool) -> String:
	return VICTORY if won else DEFEAT


# --- RPCs ---

@rpc("authority", "call_remote", "unreliable_ordered")
func _update_creature(at: Vector3, hidden: bool, mode: int, room: int, yaw: float) -> void:
	_snapshot = at
	if _hidden and not hidden:
		creature.position = at
	_hidden = hidden
	_mode = mode as RawheadBody.Mode
	_yaw = yaw
	ai.room = room


@rpc("authority", "call_local", "reliable")
func _screech(pitch: float) -> void:
	if outcome == 0 and _screech_player.stream != null:
		_screech_player.pitch_scale = pitch
		_screech_player.play()


@rpc("authority", "call_local", "reliable")
func _telegraph() -> void:
	_strike_pose = 1.0
	_screech(0.55)


@rpc("authority", "call_local", "reliable")
func _hush() -> void:
	_hush_left = 0.9
	if outcome == 0:
		_shush_player.play()


@rpc("authority", "call_local", "reliable")
func _stamp(at: Vector3, yaw: float, side: int, kind: int) -> void:
	wet.stamp(at, yaw, side, kind)


@rpc("authority", "call_local", "reliable")
func _hand(at: Vector3, normal: Vector3) -> void:
	wet.hand(at, normal)


@rpc("authority", "call_local", "reliable")
func _stain(at: Vector3, yaw: float) -> void:
	wet.stain(at, yaw)


@rpc("authority", "call_local", "reliable")
func _cry(at: Vector3) -> void:
	ItemAudio.play_at(self, "revive", at + Vector3.UP * 0.4, 6.0, 40.0, 1.5)


@rpc("authority", "call_local", "reliable")
func _sync_struggle(count: int) -> void:
	struggle = count


## Prende ou solta um caçador (0 solta): sem andar, com a cara na água.
@rpc("authority", "call_local", "reliable")
func _set_held(id: int) -> void:
	if held != 0:
		var was: Hunter = hunters[held]
		was.avatar.rotation.x = 0.0
		if was.is_local:
			was.set_physics_process(true)
			was.head.rotation.z = 0.0
			was.head.position.y = 0.48 if was.downed else Hunter.EYE_HEIGHT
	held = id
	if held == 0:
		return
	var hunter: Hunter = hunters[held]
	hunter.velocity = Vector3.ZERO
	hunter.avatar.rotation.x = -1.15
	if hunter.is_local:
		hunter.set_physics_process(false)
		hunter.head.position.y = 0.3
		hud.close_document()
		hud.set_journal_open(false)
		_sync_cursor()


@rpc("authority", "call_local", "reliable")
func _gurgle(at: Vector3) -> void:
	_pipe_player.position = at
	if _pipe_player.stream != null:
		_pipe_player.pitch_scale = randf_range(0.45, 0.65)
		_pipe_player.play()


@rpc("authority", "call_local", "reliable")
func _warn_burn(panel: int) -> void:
	_flicker_panel = panel
	_flicker_left = BURN_WARNING
	_show_notice("Os fusíveis estalam…")


@rpc("authority", "call_local", "reliable")
func _panel_click(at: Vector3) -> void:
	ItemAudio.play_at(self, "tape_clunk", at, 2.0, 25.0, 0.7)


@rpc("authority", "call_local", "reliable")
func _electrify() -> void:
	_current_left = CURRENT_SECONDS
	ItemAudio.play_at(self, "flare_strike", Vector3(4, -0.6, -40), 6.0, 45.0, 0.45)


@rpc("authority", "call_local", "reliable")
func _play_stun(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.fire_stun()
	else:
		hunter.play_gesture(&"flare")
	ItemAudio.play_at(self, "flare_strike", hunter.position + Vector3.UP, -4.0, 18.0, 1.8)
