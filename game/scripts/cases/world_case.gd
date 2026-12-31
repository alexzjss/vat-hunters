## Base dos casos que moram no mundo aberto: usa os caçadores, o carro e a campanha que já
## existem, no lugar dos que o investigation_case.gd criaria. Nasceu do farm_case.gd da C1; o
## caso da Fazenda ainda tem a cópia dele.
extends "res://scripts/investigation/investigation_case.gd"

const Campaign := preload("res://scripts/campaign/campaign.gd")
const Art := preload("res://scripts/world/art.gd")

## A cortiça (1,42 m) cabe no forro da tampa (1,16 m).
const LID_FIT := 0.82
## Segundos com o EMF parado sobre a marca até a leitura ir para o dossiê.
const EMF_SETTLE := 1.2
const EMF_NEAR := 1.7

var world: Node3D
## O hóspede do caso (case_guest.gd), dono dos lugares.
var guest: Node3D
var run: Node
var _trunk_wanted := false
var _said: Dictionary = {}


# --- ganchos do caso ---

## Antes de declarar as provas: pega o mapa e sorteia.
func _prepare() -> void:
	pass


## Depois de tudo montado.
func _settled() -> void:
	pass


## A campanha mudou de fase (nos dois computadores).
func set_phase(_phase: int) -> void:
	pass


## Frases dos caçadores: devolve o id da próxima, ou "".
func _next_aside() -> String:
	return ""


func _aside_text(_id: String) -> String:
	return ""


# --- montagem ---

func _ready() -> void:
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	hunters = world.hunters
	local_hunter = hunters[multiplayer.get_unique_id()]
	_prepare()
	_build_case()
	emf_sound = _audio_player("emf", &"SFX", SILENT_DB)
	# As músicas antigas ficam caladas: aqui o som é o do mundo.
	music_exploration = _audio_player("music_exploration", &"Music", SILENT_DB)
	music_chase = _audio_player("music_chase", &"Music", SILENT_DB)
	music_banish = _audio_player("music_banish", &"Music", SILENT_DB)
	for id: int in peer_ids:
		_enlist(id)
	_build_trunk()
	_build_hud()
	_after_ready()
	_settled()


func _enlist(id: int) -> void:
	health[id] = 100
	supplies[id] = [0, 0, 0, 0]
	loadout[id] = []
	cooldown[id] = 0.0


func welcome(peer: int) -> void:
	peer_ids.append(peer)
	_enlist(peer)


func farewell(peer: int) -> void:
	var i := peer_ids.find(peer)
	if i >= 0:
		peer_ids.remove_at(i)
	for table: Dictionary in [health, supplies, loadout, cooldown]:
		table.erase(peer)


## Depois que a campanha devolveu o que estava salvo.
func after_link() -> void:
	inv.evidence_found.connect(_on_proof)
	if not multiplayer.is_server():
		_ask_state.rpc_id(1)
		return
	for who: String in _moods():
		if not inv.talk.moods.has(who) and inv.found.is_empty():
			inv.talk.moods[who] = _moods()[who]
	inv.push()


## Humor de chegada de cada morador.
func _moods() -> Dictionary:
	return {}


## Só no anfitrião importa; a base chama nos dois.
func _on_proof(_id: String, _peer: int) -> void:
	pass


## Quem chega depois pede o que já se sabe.
@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if multiplayer.is_server():
		inv.push()


func leave() -> void:
	local_hunter.equipment_view.hide()
	local_hunter.chest_lamp = false
	local_hunter.burden = false
	for hunter: Hunter in hunters.values():
		hunter.uv_lamp.hide()
		hunter.working = false
	world.car.open_trunk(false)
	inv.puzzle.carried.clear()
	local_hunter.can_sneak = false


func _unlock(who: String, topic: String) -> void:
	var open: Dictionary = inv.talk.unlocked.get(who, {})
	open[topic] = true
	inv.talk.unlocked[who] = open


# --- peças de declarar ---

func _spot(at: Vector3, radius: float) -> Dictionary:
	return {"at": at, "radius": radius, "hint": ""}


func _mark(id: String, at: Vector3, radius := 0.5, more := {}) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "evidence": id, "text": inv.catalog[id].text}
	inv.points[id].merge(more, true)


## Folha na parede ou na mesa. `wall`: a frente olha para +Z da base dada.
func _paper(at: Vector3, evidence: String, wall := false, turn := Basis.IDENTITY) -> void:
	var sheet := MeshInstance3D.new()
	var page := BoxMesh.new()
	page.size = Vector3(0.21, 0.004, 0.28)
	sheet.mesh = page
	sheet.material_override = Art.skin("paper")
	sheet.position = at
	sheet.basis = turn * (Basis(Vector3.RIGHT, PI * 0.5) if wall else Basis(Vector3.UP, hash(evidence) % 5 * 0.25))
	add_child(sheet)
	inv.points[evidence] = {"kind": "paper", "at": at, "radius": 0.4, "evidence": evidence}


# --- quadro a quadro ---

func trunk_transform() -> Transform3D:
	return world.car.trunk_point.global_transform


func has_overlay() -> bool:
	return _has_overlay()


func _has_overlay() -> bool:
	return hud != null and super()


## O [E] é da investigação, e não do carro.
func wants_key() -> bool:
	return bench != null and (not target().is_empty() or not _hold.is_empty() or _has_overlay())


func _seated() -> bool:
	return world.is_seated(multiplayer.get_unique_id())


func _threat_position() -> Vector3:
	return Vector3(0, -500, 0)


## Poses e passos são do mundo da B1; aqui só a investigação e a tela.
func _physics_process(delta: float) -> void:
	if bench == null:
		return
	if multiplayer.is_server():
		for id: int in cooldown:
			cooldown[id] = maxf(0.0, cooldown[id] - delta)
	_update_case(delta)
	notice_time = maxf(0.0, notice_time - delta)
	_update_hud()


func _update_case(_delta: float) -> void:
	if run.campaign.phase == Campaign.Phase.DAY and not _seated() and notice_time <= 0.0:
		var id := _next_aside()
		if not id.is_empty() and not _said.has(id):
			_said[id] = true
			_show_notice("“%s”" % _aside_text(id))
			notice_time = 4.5


func _process(delta: float) -> void:
	super(delta)
	if bench == null:
		return
	# O porta-malas vai com o carro.
	var bay := trunk_case as TrunkBay
	var at := trunk_transform()
	if not bay.global_transform.is_equal_approx(at):
		bay.global_transform = at
		inv.trunk_at = at.origin
	var wanted := peer_ids.has(1) and _someone_at_trunk()
	if wanted != _trunk_wanted:
		_trunk_wanted = wanted
		world.car.open_trunk(wanted)
	bay.visible = world.car.trunk_open > 0.05
	_hang_board(bay)
	hud.visible = run.scene == null and not run.menu.visible


## O quadro vai preso por dentro da tampa do Maverick, e sobe com ela.
func _hang_board(bay: TrunkBay) -> void:
	var lid: Node3D = world.car.trunk_lid
	if lid == null:
		return
	var inside := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN).scaled(Vector3.ONE * LID_FIT)
	bay.board.global_transform = lid.global_transform * Transform3D(inside, Vector3(0, -0.055, 0.48))


func _someone_at_trunk() -> bool:
	if absf(world.car.speed) > 0.5:
		return false
	var behind: Vector3 = trunk_transform().origin + trunk_transform().basis.z * 1.1
	return hunters.keys().any(func(id: int) -> bool:
		return not world.is_seated(id) and (hunters[id] as Node3D).global_position.distance_to(behind) < 2.4)


## O assunto que vira prova já aparece como fala; o aviso do dossiê a cobriria.
func _on_found(id: String, peer: int) -> void:
	if inv.catalog[id].tool in ["talk", "recorder"]:
		hud.flag_clue()
		return
	super(id, peer)


## Quem pediu, no anfitrião.
func _asker() -> int:
	var peer := multiplayer.get_remote_sender_id()
	return multiplayer.get_unique_id() if peer == 0 else peer


func drop_hands() -> void:
	_set_aiming(false)
	_select_kit(0)


# --- entrada ---

func _input(event: InputEvent) -> void:
	if bench == null or run.scene != null:
		return
	if event.is_action_pressed("journal") and not world.ui.map.visible:
		hud.set_journal_open(not journal_panel.visible)
		_sync_cursor()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if journal_panel.visible:
			hud.set_journal_open(false)
		elif hud.reader.visible:
			hud.close_document()
		elif field.choosing():
			field.close_list()
		elif not _talking.is_empty():
			inv.request(&"talk", {"do": "end", "resident": _talking})
		elif not bench.mode.is_empty():
			bench.close()
		else:
			# Nada aberto: o menu é o da campanha.
			return
		_sync_cursor()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if bench == null or _seated() or run.scene != null or run.menu.visible or world.ui.map.visible:
		return
	super(event)


func _sync_cursor() -> void:
	if world.ui.map.visible or run.menu != null and run.menu.visible:
		return
	super()
