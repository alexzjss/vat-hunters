## Base dos casos refeitos: liga a investigação (estado, bancada, telas) aos
## caçadores, à HUD e à rede do hunt_case. O caso novo estende isto e preenche
## `_build_map`, `_declare` e, à noite, a caçada. Exemplo: training_case.gd.
extends "res://scripts/cases/hunt_case.gd"

const Investigation := preload("res://scripts/investigation/investigation.gd")
const Backpack := preload("res://scripts/investigation/backpack.gd")
const TrunkBay := preload("res://scripts/investigation/trunk_bay.gd")
const Bench := preload("res://scripts/investigation/bench.gd")
const FieldHud := preload("res://scripts/investigation/field_hud.gd")
const PhotoLab := preload("res://scripts/investigation/photo_lab.gd")
const WorldItems := preload("res://scripts/investigation/world_items.gd")
const Vigil := preload("res://scripts/investigation/tools/vigil.gd")
const Samples := preload("res://scripts/investigation/tools/samples.gd")
const CameraTool := preload("res://scripts/investigation/tools/camera.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")

const NAMES := ["Renato", "Anderson"]
## Segundos segurando [E] em cada gesto.
const HOLDS := {"collect": 1.2, "trap": 1.4, "body": 0.6, "grab": 0.4}
const FIELD_GUIDE := "WASD mover · Shift correr · mouse olhar\n[E] examina, pega, conversa; segurar colhe, arma e carrega\nClique usa a ferramenta · botão direito aponta\n[R] gira, rebobina, troca e recarrega\n[B] abre a mochila · [G] larga no chão · segure [Q]: roda\n[F] lanterna · [Tab] dossiê\nNo porta-malas: a mochila embaixo, o quadro na tampa"

var inv: Investigation
var bench: Bench
var field: FieldHud
var lab: PhotoLab
var world_items: WorldItems
var aiming := false
var _hold := {}
var _trap_kind := 0
var _emf_now := {}
var _steady := 0.0
var _steady_on := ""
var _carry_yaw := 0.0
var _talking := ""
var _was_uv := false


# --- ganchos do caso ---

func _build_map() -> void:
	pass


## Preenche catalog, cards, points, places, residents, cena e corpos.
func _declare() -> void:
	pass


## Itens que a campanha já liberou, na ordem dos berços.
func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer"]


## Onde fica o porta-malas; quem o usa olha para -Z.
func trunk_transform() -> Transform3D:
	return Transform3D.IDENTITY


## Luz natural em `at`, de 0 a 1, durante o dia.
func _daylight(_at: Vector3) -> float:
	return 0.0


# --- montagem ---

func _build_case() -> void:
	_build_map()
	inv = Investigation.new()
	inv.name = "Investigation"
	inv.clear_line = _clear_line
	inv.daylight = _daylight
	inv.trunk_at = trunk_transform().origin
	_declare()
	add_child(inv)


func _equipment_slots() -> int:
	return Equipment.ITEM_ASSETS.size()


func _build_trunk() -> void:
	var bay := TrunkBay.new()
	bay.berths = trunk_items()
	bay.transform = trunk_transform()
	add_child(bay)
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("#23282f")
	shell.metallic = 0.5
	shell.roughness = 0.5
	bay.build(shell)
	bay.board.inv = inv
	trunk_case = bay


func _after_ready() -> void:
	inv.setup(hunters, trunk_items())
	local_hunter.camera.cull_mask &= ~Townsfolk.PHOTO_LAYER
	local_hunter.equipment_view.hide_cold()
	# O próprio facho não entra na bancada nem nas fotos.
	for light: Node3D in [local_hunter.lamp, local_hunter.uv_lamp]:
		for part: Node in light.find_children("*", "VisualInstance3D", true, false):
			(part as VisualInstance3D).layers = Bench.HANDS_LAYER
	world_items = WorldItems.new()
	world_items.inv = inv
	add_child(world_items)
	lab = PhotoLab.new()
	add_child(lab)
	lab.developed.connect(_on_developed)
	field = FieldHud.new()
	add_child(field)
	bench = Bench.new()
	bench.inv = inv
	bench.hunter = local_hunter
	bench.peer = multiplayer.get_unique_id()
	bench.bay = trunk_case as TrunkBay
	add_child(bench)
	bench.changed.connect(_on_bench)
	bench.answer_asked.connect(_ask_answer)
	bench.read_asked.connect(read)
	inv.state_changed.connect(_on_state)
	inv.board_changed.connect(func() -> void: (trunk_case as TrunkBay).board.refresh())
	inv.effect.connect(_on_effect)
	inv.told.connect(func(_peer: int, message: String) -> void: _show_notice(message))
	inv.evidence_found.connect(_on_found)
	hud.enable_documents()
	hud.only_clues()
	hud.set_field_guide(FIELD_GUIDE)
	hud.reader_toggled.connect(_sync_cursor)
	hud.document_requested.connect(func(index: int) -> void: read(inv.catalog.keys()[index]))
	hud.mark_requested.connect(func(index: int, word: int, on: bool) -> void:
		inv.request(&"mark", {"id": inv.catalog.keys()[index], "word": word, "on": on}))
	_on_state()


func _team_lost() -> bool:
	return super()


# --- estado -> tela ---

func _on_state() -> void:
	for id: int in peer_ids:
		if not inv.bags.has(id):
			continue
		loadout[id] = inv.bags[id].keys().map(func(item: String) -> int: return Backpack.info(item).slot) \
			.filter(func(slot: int) -> bool: return slot > 0)
		var hunter: Hunter = hunters[id]
		var glowing: bool = inv.ultraviolet.on.has(id)
		hunter.uv_lamp.visible = glowing and not hunter.downed
		if hunter.is_local and glowing != _was_uv:
			_was_uv = glowing
			hunter.equipment_view.set_uv_flashlight(glowing)
		hunter.burden = inv.puzzle.burdened(id)
		if hunter.is_local or not hunter.reviving:
			hunter.working = inv.is_packing(id)
	_settle_hand(loadout[multiplayer.get_unique_id()])
	_sync_hands()
	var bay := trunk_case as TrunkBay
	bay.show_trunk(inv.trunk, bench.held)
	bay.board.refresh()
	world_items.refresh()
	for id: String in inv.points:
		var point: Dictionary = inv.points[id]
		if point.has("item") and point.get("node") != null:
			point.node.visible = not inv.taken.has(id)
		elif point.kind == "light" and point.get("lamp") != null:
			point.lamp.visible = inv.lit[id]
	var conversation: String = inv.talk.of(multiplayer.get_unique_id())
	_talking = conversation if inv.talk.speaking.get(conversation, 0) == multiplayer.get_unique_id() else ""
	_show_topics()
	for evidence: String in inv.camera.shots:
		if not bay.board.photos.has(evidence):
			bay.board.photos[evidence] = null
			lab.shoot(evidence, inv.camera.shots[evidence][0], inv.camera.shots[evidence][1])
	if hud.reader_document >= 0:
		hud.set_document_marks(inv.marks.get(inv.catalog.keys()[hud.reader_document], []))
	hud.set_clue_page(_dossier())
	_sync_cursor()


func _on_found(id: String, _peer: int) -> void:
	hud.flag_clue()
	if hud.reader.visible or not bench.mode.is_empty():
		return
	# Fala e fita já estão na tela; o aviso as cobriria.
	if not inv.catalog[id].get("tool", "") in ["talk", "recorder"]:
		_show_notice("No dossiê: %s" % inv.catalog[id].title)


## Papéis, fotos, fitas e falas recolhidas. O jogo não liga nada por ninguém.
func _dossier() -> String:
	var blocks := PackedStringArray()
	var keys: Array = inv.catalog.keys()
	for id: String in inv.found:
		blocks.append("[url=%d][color=#%s]%s  ▸ abrir[/color][/url]\n%s" % [keys.find(id), PilotUI.UI.STAMP_RED.to_html(false),
			inv.catalog[id].title, MarkedText.bbcode(evidence_text(id), inv.marks.get(id, []))])
	return "\n\n".join(blocks) if not blocks.is_empty() else "Nada recolhido ainda."


func evidence_text(id: String) -> String:
	return inv.recorder.heard.get(id, inv.catalog[id].get("text", ""))


## O dossiê, para o carona ou para o solo com o carro parado.
func open_dossier(open := true) -> void:
	hud.set_journal_open(open)
	_sync_cursor()


func read(id: String) -> void:
	hud.show_document(inv.catalog.keys().find(id), inv.catalog[id].title, evidence_text(id), inv.marks.get(id, []), inv.catalog[id].get("hand", ""))


func _on_developed(id: String, picture: Texture2D) -> void:
	if id.begins_with("print:"):
		field.show_print(picture, id.ends_with("1"))
		return
	var board := (trunk_case as TrunkBay).board
	board.photos[id] = picture
	board.refresh()


func _on_effect(what: StringName, data: Dictionary) -> void:
	match what:
		&"open": _open_point(data.point)
		&"speech": _hear(data)
		&"tape":
			ItemAudio.play_at(self, "tape_button", data.at, 0.0, 14.0)
			ItemAudio.play_at(self, "tape_hiss" if data.on else "tape_clunk", data.at, -8.0, 9.0)
		&"flash":
			_flash(data.at, data.direction)
			if data.peer == multiplayer.get_unique_id():
				lab.shoot("print:%d" % int(data.evidence != ""), data.at, data.direction)
		&"collect":
			ItemAudio.play_at(self, "draw_liquid", inv.spot(data.point), -3.0, 10.0)
		&"reaction":
			ItemAudio.play_at(self, "sample_boil" if data.reacts else "tape_clunk", data.at, 0.0, 12.0)
			if data.reacts:
				ItemFx.puff(self, data.at, Color(0.8, 0.8, 0.75, 0.35), 0.12, 14, Vector3(0, 0.4, 0), 1.4)
		&"vigil":
			if data.kind == "bell":
				world_items.ring_bell(data.at)
			elif data.kind == "thread":
				ItemAudio.play_at(self, "creak", data.at, -10.0, 12.0)


func _flash(at: Vector3, direction: Vector3) -> void:
	ItemAudio.play_at(self, "camera_shot", at, 0.0, 16.0)
	ItemAudio.play_at(self, "flash_charge", at, -24.0, 5.0, 1.0, 1.1)
	var burst := OmniLight3D.new()
	burst.light_color = Color("#eef2ff")
	burst.light_energy = 7.0
	burst.omni_range = 12.0
	add_child(burst)
	burst.global_position = at + direction * 0.3
	create_tween().tween_property(burst, "light_energy", 0.0, 0.22).finished.connect(burst.queue_free)


## Fala perto de quem ouve; longe, fica só no dossiê.
func _hear(data: Dictionary) -> void:
	var here := local_hunter.position
	if data.has("resident"):
		if here.distance_to(inv.talk.at(data.resident)) < inv.talk.HEARING:
			_show_notice("%s: %s" % [inv.talk.residents[data.resident].name, data.line])
			_murmur(data.resident, data.line)
			notice_time = 7.0
	elif here.distance_to(data.at) < 6.0:
		_show_notice("Fita: " + String(data.line))
		var silent: bool = data.line == inv.recorder.HISS
		ItemAudio.play_at(self, "tape_hiss" if silent else "tape_voice", data.at + Vector3.UP, -3.0, 9.0)
		notice_time = 8.0


## Som de fala sem palavra, uma sílaba por palavra, na altura de cada pessoa.
func _murmur(resident: String, line: String) -> void:
	var words := mini(line.split(" ", false).size(), 16)
	var pitch: float = inv.talk.residents[resident].get("voice", 1.0)
	for i in range(words):
		ItemAudio.play_at(self, "talk_%d" % (1 + absi(hash(line) + i * 7) % 3), inv.talk.at(resident), -9.0, inv.talk.HEARING,
			pitch * (1.0 + 0.09 * sin(i * 2.3)), i * 0.15)


func _open_point(id: String) -> void:
	var point: Dictionary = inv.points[id]
	match point.kind:
		"paper":
			if point.has("evidence"):
				read(point.evidence)
			else:
				hud.show_document(-1, point.title, point.text, [], point.get("hand", ""))
		"object":
			bench.open_object(id)
			_show_notice(point.get("text", ""))
		_:
			_show_notice(point.get("text", ""))


# --- mãos ---

func loadout_limit() -> int:
	return 9


func _settle_hand(mine: Array) -> void:
	if kit != 0 and not kit in mine:
		_select_kit(0)


func _select_kit(slot: int) -> void:
	if slot == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(not local_hunter.lamp.visible)
		_sync_hands()
		return
	# A mesma tecla guarda o item e deixa as mãos livres.
	if slot == kit and slot != 0:
		slot = 0
	if slot == kit or (slot != 0 and not slot in loadout.get(multiplayer.get_unique_id(), [])):
		return
	if kit == Equipment.UV_FLASHLIGHT_SLOT:
		inv.request(&"lamp", {"on": false})
	kit = slot
	_set_aiming(false)
	_steady = 0.0
	_sync_hands()


func item_in_hand() -> String:
	return Backpack.item_of_slot(kit)


## Mãos livres seguram a lanterna; ocupadas, ela fica no peito, mais fraca.
func _sync_hands() -> void:
	if local_hunter == null or local_hunter.equipment_view == null:
		return
	local_hunter.chest_lamp = kit != 0
	var view := local_hunter.equipment_view
	if kit != 0:
		view.select_slot(kit)
	elif local_hunter.lamp.visible:
		view.select_slot(Equipment.FLASHLIGHT_SLOT)
	else:
		view.show_none()
	view.visible = _hands_visible() and not local_hunter.downed


func _hands_visible() -> bool:
	return (kit != 0 or local_hunter.lamp.visible) and (bench == null or bench.mode.is_empty()) and not aiming_camera() \
		and not local_hunter.burden and local_hunter.captive == &""


func aiming_camera() -> bool:
	return aiming and kit == Equipment.CAMERA_SLOT


func _set_aiming(on: bool) -> void:
	aiming = on and kit != 0
	field.show_finder(aiming_camera())
	local_hunter.camera.fov = CameraTool.FOV if aiming_camera() else 75.0


func _wheel_entries() -> Array:
	var entries := []
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	for i in range(bag.size()):
		entries.append({"slot": bag[i], "note": _item_note(bag[i]), "key": i + 1})
	return entries


func _item_note(slot: int) -> String:
	var me := multiplayer.get_unique_id()
	match Backpack.item_of_slot(slot):
		"camera": return "%d fotos" % inv.film[me]
		"samples": return "%d frascos" % inv.vials[me]
		"recorder": return "gravando" if inv.recorder.left > 0.0 else ("fita gravada" if not inv.recorder.tape.is_empty() else "fita virgem")
	return ""


func _update_reader() -> void:
	var view := local_hunter.equipment_view
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	if kit == Equipment.THERMOMETER_SLOT:
		view.set_gauge(inv.thermometer.target(origin, direction), get_physics_process_delta_time())
	if kit != 1:
		emf_level = 1
		return
	_emf_now = inv.emf.reading(origin, direction)
	if _emf_now.unrest > 0 and randf() < 0.12 * _emf_now.unrest:
		_emf_now.level = clampi(_emf_now.level + randi_range(-_emf_now.unrest, _emf_now.unrest), 1, 5)
	view.em_hum = _emf_now.noise
	view.set_emf(_emf_now.level)
	if _emf_now.level > emf_level and not local_hunter.downed and emf_sound.stream != null and not _emf_now.noise:
		emf_sound.volume_db = -24.0 + _emf_now.level * 1.5
		emf_sound.pitch_scale = 0.8 + _emf_now.level * 0.08
		emf_sound.play()
	emf_level = _emf_now.level


# --- o que há na frente ---

## {do, id}: o gesto de [E] neste instante, ou vazio.
func target() -> Dictionary:
	if local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty():
		return {}
	var me := multiplayer.get_unique_id()
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	if not inv.puzzle.held(me).is_empty():
		return {"do": "place", "id": inv.puzzle.held(me)}
	var resident: String = inv.talk.aimed(origin, direction)
	if not resident.is_empty():
		return {"do": "talk" if not inv.talk.speaking.has(resident) else "show", "id": resident}
	var fallen: String = inv.aimed_drop(origin, direction)
	if not fallen.is_empty():
		return {"do": "pick", "id": fallen}
	var bay := trunk_case as TrunkBay
	if inv.near_trunk(me):
		if inv.sees(origin, direction, bay.board.global_position, 3.4, 0.55):
			return {"do": "board", "id": ""}
		if inv.sees(origin, direction, bay.global_position, 3.2, 0.7):
			return {"do": "trunk", "id": ""}
	if item_in_hand() == "samples" and not inv.samples.holding.has(me):
		var sample: String = inv.aimed(origin, direction, ["sample"])
		if not sample.is_empty():
			return {"do": "collect", "id": sample}
	for body: String in inv.bodies:
		if inv.sees(origin, direction, inv.bodies[body].at, 2.6, inv.bodies[body].get("radius", 0.7)):
			return {"do": "body", "id": body}
	var point: String = inv.aimed(origin, direction, ["paper", "object", "mark", "uv"])
	if not point.is_empty() and (inv.points[point].kind != "uv" or inv.ultraviolet.reveals(point)):
		return {"do": "examine", "id": point}
	var machine: String = inv.aimed(origin, direction, ["light", "noise"])
	if not machine.is_empty():
		return {"do": "switch", "id": machine}
	var piece: String = inv.puzzle.aimed(origin, direction)
	if not piece.is_empty():
		return {"do": "grab", "id": piece}
	if inv.vigil.aimed(origin, direction) >= 0:
		return {"do": "examine", "id": ""}
	if item_in_hand() == "vigil" and inv.vigil.remaining(Vigil.KINDS[_trap_kind]) > 0:
		return {"do": "trap", "id": ""}
	var other: int = inv.partner_near(me, 1.8)
	if other != 0 and not item_in_hand().is_empty() and inv.sees(origin, direction, hunters[other].position + Vector3.UP * 1.2, 2.2, 0.5):
		return {"do": "give", "id": item_in_hand()}
	return {}


func _case_prompt() -> String:
	var now := target()
	if now.is_empty():
		return ""
	return "Segure [E]" if HOLDS.has(now.do) else "[E]"


func _case_progress() -> float:
	return _hold.time / _hold.need if not _hold.is_empty() else -1.0


func _interact() -> void:
	var now := target()
	if now.is_empty():
		return
	if HOLDS.has(now.do):
		_hold = {"do": now.do, "id": now.id, "time": 0.0, "need": HOLDS[now.do]}
		return
	act(now.do, now.id)


## O gesto, já decidido. Os testes chamam isto direto.
func act(what: String, id: String) -> void:
	match what:
		"talk": inv.request(&"talk", {"do": "start", "resident": id})
		"show": _choose_proof(id)
		"pick": inv.request(&"pick", {"item": id})
		"board": bench.open_board()
		"trunk": bench.open_trunk()
		"collect": inv.request(&"use", {"item": "samples", "mode": "collect"})
		"body": bench.open_exam(id)
		"examine": inv.request(&"examine")
		"switch":
			ItemAudio.play(self, "flash_click", -6.0, 0.7)
			inv.request(&"switch")
		"grab":
			_carry_yaw = 0.0
			inv.request(&"scene", {"do": "grab", "piece": id})
		"place": inv.request(&"scene", {"do": "place", "piece": id, "yaw": local_hunter.rotation.y + _carry_yaw})
		"trap":
			ItemAudio.play(self, "salt_pour" if _trap_kind == 0 else "draw_soft", -5.0)
			inv.request(&"use", {"item": "vigil", "mode": Vigil.KINDS[_trap_kind]})
		"give": inv.request(&"give", {"item": id})


## Clique com a ferramenta na mão.
func _use_tool(item: String) -> void:
	var me := multiplayer.get_unique_id()
	match item:
		"camera":
			if aiming_camera():
				inv.request(&"use", {"item": "camera"})
		"recorder":
			inv.request(&"use", {"item": "recorder", "mode": "record"})
		"uv":
			inv.request(&"lamp", {"on": not inv.ultraviolet.on.has(me)})
		"samples":
			if inv.samples.holding.has(me):
				var options := inv.samples.tests().map(func(reagent: String) -> Array:
					var title: String = inv.samples.title(reagent)
					return [title.left(1).to_upper() + title.substr(1), reagent])
				field.choose("Testar com", options, func(reagent: String) -> void:
					inv.request(&"use", {"item": "samples", "mode": reagent})
					_sync_cursor())
				_sync_cursor()


## [R]: rebobina, troca a armadilha, gira o que se carrega; na espingarda, recarrega.
func _alternate() -> bool:
	if not inv.puzzle.held(multiplayer.get_unique_id()).is_empty():
		_carry_yaw = wrapf(_carry_yaw + PI / 6.0, -PI, PI)
		return true
	match item_in_hand():
		"recorder":
			inv.request(&"use", {"item": "recorder", "mode": "play"})
			return true
		"vigil":
			_trap_kind = (_trap_kind + 1) % Vigil.KINDS.size()
			return true
	return false


func _send_action(kind: int) -> void:
	if kind == ACT_USE:
		_interact()
	elif kind == ACT_RELOAD:
		if not _alternate():
			super(kind)
	elif kind == ACT_ATTACK and item_in_hand() in Backpack.TOOLS:
		_use_tool(item_in_hand())
	else:
		super(kind)


# O porta-malas novo não reabastece com um botão.
func _aims_at_trunk() -> bool:
	return false


func _stop_revive() -> void:
	_hold = {}
	super()


# --- entrada ---

func _has_overlay() -> bool:
	return super() or hud.reader.visible or (bench != null and not bench.mode.is_empty()) or not _talking.is_empty() \
		or (field != null and field.choosing())


func _input(event: InputEvent) -> void:
	if bench == null or outcome != 0 or hud.reader.visible or journal_panel.visible or pause_menu.visible:
		super(event)
		return
	if event.is_action_pressed("ui_cancel"):
		if field.choosing():
			field.close_list()
		elif not _talking.is_empty():
			inv.request(&"talk", {"do": "end", "resident": _talking})
		elif not bench.mode.is_empty():
			bench.close()
		else:
			super(event)
			return
		_sync_cursor()
		get_viewport().set_input_as_handled()
		return
	super(event)


func _unhandled_input(event: InputEvent) -> void:
	if outcome != 0 or bench == null:
		super(event)
		return
	if not bench.mode.is_empty():
		if not hud.reader.visible and not field.choosing() and bench.handle(event):
			get_viewport().set_input_as_handled()
		return
	if not _has_overlay() and not local_hunter.downed:
		if event.is_action_pressed("aim"):
			_set_aiming(true)
		elif event.is_action_released("aim"):
			_set_aiming(false)
		elif event.is_action_pressed("backpack"):
			bench.open_bag()
			return
		elif event.is_action_pressed("drop_item") and not item_in_hand().is_empty():
			inv.request(&"drop", {"item": item_in_hand()})
			return
	super(event)


func _on_bench() -> void:
	hud.aiming = bench.mode.is_empty()
	if not bench.mode.is_empty():
		notice_time = 0.0
		field.hide_print()
	_set_aiming(false)
	match bench.mode:
		"trunk", "bag":
			field.show_keys([["Clique", "pega e encaixa"], ["R", "gira"], ["G", "larga no chão"], ["B", "fecha"]])
		"board":
			field.show_keys([["Clique", "pega, prende e responde"], ["Botão direito", "puxa barbante"], ["E", "lê de perto"], ["G", "tira do quadro"], ["Esc", "sai"]])
		"exam":
			field.show_keys([["A / D", "olha outra parte"], ["E", "sai"]])
		"object":
			field.show_keys([["Arraste", "gira"], ["E", "guarda"]])
		_:
			field.show_keys([])
			field.close_list()
	_sync_hands()
	_sync_cursor()


# --- escolhas ---

## Cartões que servem de resposta: os da prova solta ali, ou todos os achados.
func _ask_answer(key: String, piece: String) -> void:
	var list: Array = inv.catalog[piece].get("cards", []) if not piece.is_empty() else inv.board.offered()
	if not piece.is_empty() and list.size() == 1:
		answer(key, list[0], piece)
		return
	var options := list.map(func(card: String) -> Array: return [inv.cards.get(card, card), card])
	if piece.is_empty() and not inv.conclusion(key).is_empty():
		options.append(["(tirar a resposta)", ""])
	field.choose("O que prender aqui?", options, func(card: String) -> void: answer(key, card, piece))


func answer(key: String, card: String, piece := "") -> void:
	inv.request(&"board", {"do": "answer", "key": key, "card": card})
	ItemAudio.play(self, "board_pin", -4.0)
	if not piece.is_empty() and not [piece, key] in inv.board.strings:
		inv.request(&"board", {"do": "string", "piece": piece, "key": key})


func _show_topics() -> void:
	if _talking.is_empty():
		field.close_talk()
		return
	var list: Array = inv.talk.topics(_talking).map(func(topic: String) -> Array:
		return [inv.talk.residents[_talking].topics[topic].name, topic])
	list.append(["Mostrar uma prova", "show"])
	list.append(["Encerrar", "end"])
	field.show_talk(list, func(topic: String) -> void:
		if topic == "show":
			_choose_proof(_talking)
		elif topic == "end":
			inv.request(&"talk", {"do": "end", "resident": _talking})
		else:
			inv.request(&"talk", {"do": "ask", "resident": _talking, "topic": topic}))


func _choose_proof(resident: String) -> void:
	var options: Array = inv.found.keys().map(func(id: String) -> Array: return [inv.catalog[id].title, id])
	field.choose("Mostrar", options, func(id: String) -> void:
		inv.request(&"talk", {"do": "show", "resident": resident, "evidence": id})
		_sync_cursor())
	_sync_cursor()


# --- quadro a quadro ---

func _process(delta: float) -> void:
	super(delta)
	if bench == null or outcome != 0:
		return
	var yaws := {}
	var carried: String = inv.puzzle.held(multiplayer.get_unique_id())
	if not carried.is_empty():
		yaws[carried] = local_hunter.rotation.y + _carry_yaw
	inv.puzzle.draw(yaws)
	_update_hold(delta)
	_update_steady(delta)
	_draw_partner_hand()
	field.set_tag(_tag())


func _update_hold(delta: float) -> void:
	if _hold.is_empty():
		return
	var now := target()
	if now.get("do", "") != _hold.do or now.id != _hold.id:
		_hold = {}
		return
	_hold.time += delta
	if _hold.time >= _hold.need:
		var done := _hold
		_hold = {}
		act(done.do, done.id)


## O termômetro firma depois de 1 s parado no mesmo ponto, com o botão direito.
func _update_steady(delta: float) -> void:
	var on := ""
	if aiming and kit == Equipment.THERMOMETER_SLOT:
		on = inv.aimed(local_hunter.head.global_position, -local_hunter.head.global_basis.z, ["heat"], inv.thermometer.REACH)
	if on != _steady_on or on.is_empty():
		_steady_on = on
		_steady = 0.0
		return
	var before := _steady
	_steady += delta
	if before < inv.thermometer.SETTLE and _steady >= inv.thermometer.SETTLE:
		inv.request(&"use", {"item": "thermometer"})


func _draw_partner_hand() -> void:
	for id: int in inv.board.hands:
		var hand: Dictionary = inv.board.hands[id]
		if inv.board.holds.get(hand.piece, 0) == id:
			(trunk_case as TrunkBay).board.float_card(hand.piece, hand.at, NAMES[peer_ids.find(id)])
		else:
			inv.board.hands.erase(id)
			(trunk_case as TrunkBay).board.drop_marks()
			(trunk_case as TrunkBay).board.refresh()
			return


## Leitura curta da ferramenta na mão; nunca diz o que ela significa.
func _tag() -> String:
	var me := multiplayer.get_unique_id()
	if bench.mode == "exam":
		var id := bench.part_id()
		var point: Dictionary = inv.points[id]
		var reading: String = "%d °C" % roundi(point.celsius) if point.has("celsius") and inv.bags[me].has("thermometer") else ""
		return "\n".join(PackedStringArray([point.get("text", ""), reading])).strip_edges()
	if not bench.mode.is_empty() or local_hunter.downed:
		return ""
	match item_in_hand():
		"thermometer":
			if aiming and _steady >= inv.thermometer.SETTLE:
				return "%d °C" % roundi(inv.points[_steady_on].celsius)
		"camera": return "%d fotos" % inv.film[me] if aiming else ""
		"recorder": return "gravando" if inv.recorder.left > 0.0 else ""
		"samples": return "%d frascos%s" % [inv.vials[me], "\ncolhido: %s" % inv.points[inv.samples.holding[me]].material if inv.samples.holding.has(me) else ""]
		"vigil": return "%s · %d" % [Vigil.NAMES[Vigil.KINDS[_trap_kind]], inv.vigil.remaining(Vigil.KINDS[_trap_kind])]
	return ""
