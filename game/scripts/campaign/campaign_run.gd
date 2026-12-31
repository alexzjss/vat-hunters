extends Node3D

## Uma campanha em jogo: junta as regras (campaign.gd), a luz, o rádio, a névoa e o mundo.
## O mundo é trocável: hoje o terreno de teste, depois o da B1. O que ele precisa ter está
## em test_ground.gd.

const Campaign := preload("res://scripts/campaign/campaign.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")
const DayCycle := preload("res://scripts/campaign/day_cycle.gd")
const Radio := preload("res://scripts/campaign/radio_calls.gd")
const NightMist := preload("res://scripts/campaign/night_mist.gd")
const MistVeil := preload("res://scripts/campaign/mist_veil.gd")
const PhaseScene := preload("res://scripts/campaign/phase_scene.gd")
const Audio := preload("res://scripts/case_audio.gd")
const CabinView := preload("res://scripts/campaign/cabin_view.gd")
const HuntLink := preload("res://scripts/campaign/hunt_link.gd")
const Link := preload("res://scripts/campaign/investigation_link.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")
const KeyPrompt := preload("res://scripts/ui/key_prompt.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const UI := preload("res://scripts/ui_theme.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")

## A que distância do Maverick se ouve o rádio.
const RADIO_REACH := 14.0
const HOLD_TEXT := {
	"enter_case": "Começar a investigar",
	"end_day": "Esperar a noite",
	"retreat": "Trancar as portas até amanhecer. A noite será perdida",
}

signal leave_requested
signal frequency_requested(local: bool)

var campaign: Campaign
var cycle: DayCycle
var radio: Radio
var mist := NightMist.new()
var veil: MistVeil
## A investigação do caso aberto (investigation_link.gd), quando houver.
var link: Node
## A caçada do caso aberto (hunt_link.gd), quando houver.
var hunt: Node
var _wind: AudioStreamPlayer
var world: Node3D
var scene: PhaseScene
var menu: Control
var solo: bool:
	get: return campaign.peers.size() < 2
var _votes := {}
var _radios: Array[Vector3] = []
var _hud: CanvasLayer
var _prompt: KeyPrompt
var _hint: Label
var _note: PanelContainer
var _notice: Label
var _notice_left := 0.0
var _holding := ""
var _held := 0.0
var _partner_holds := false
var _hour_goal := 9.0
var _frequency: Control
var _frequency_note: Label
## Passagens só tocam quando a fase muda jogando, nunca ao retomar ou entrar no meio.
var _live := false


func build(made_world: Node3D) -> void:
	name = "Run"
	cycle = DayCycle.new()
	add_child(cycle)
	radio = Radio.new()
	add_child(radio)
	veil = MistVeil.new()
	add_child(veil)
	_wind = AudioStreamPlayer.new()
	_wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	_wind.bus = &"Ambience"
	_wind.volume_db = -26.0
	add_child(_wind)
	if _wind.stream != null:
		_wind.play()
	campaign = Campaign.new()
	add_child(campaign)
	world = made_world
	world.name = "World"
	world.set("run", self)
	add_child(world)
	campaign.in_place = _in_place
	campaign.collect = func() -> void:
		campaign.state.blobs.world = world.save_state()
		if link != null:
			link.store()
		if hunt != null:
			hunt.store()
	campaign.phase_changed.connect(_on_phase)
	campaign.synced.connect(func() -> void: _live = true)
	campaign.call_heard.connect(func(case_id: String, index: int) -> void: radio.play_call(case_id, index, case_id in campaign.state.lost))
	campaign.stuck.connect(_on_stuck)
	campaign.state_changed.connect(_refresh_note)
	campaign.holds_changed.connect(_on_holds)
	_build_hud()


func begin(state: State, slot := -1) -> void:
	world.load_state(state.blobs.get("world", {}))
	_live = false
	campaign.begin(state, slot)
	# Um amanhecer interrompido segue para o que viria depois dele.
	if campaign.has_authority() and campaign.phase == Campaign.Phase.DAWN and campaign.state.dawn != "victory":
		campaign.leave_dawn()
	_live = true


# --- Fases ---

func _on_phase(phase: int) -> void:
	_holding = ""
	_held = 0.0
	var state := campaign.state
	cycle.lost_nights = campaign.failures() if phase != Campaign.Phase.ROAD else 0
	cycle.victory = state.dawn == "victory" and phase in [Campaign.Phase.DAWN, Campaign.Phase.ROAD]
	mist.open()
	world.set_phase(phase, state)
	match phase:
		Campaign.Phase.ROAD:
			mist.rooms = []
			_radios = []
			cycle.hour = campaign.road_hour()
		Campaign.Phase.DAY:
			_hour_goal = campaign.day_hour()
			if state.night == 1 and state.found == 0.0 and _live:
				_play("arrival", Vector2(cycle.hour, _hour_goal), [[2.6, "Na manhã seguinte."]])
			else:
				cycle.hour = _hour_goal
				# Manhã depois de uma noite perdida: o rádio conta o que houve.
				var mornings: Array = Sheets.sheet(state.active_case).get("mornings", [])
				if _live and not state.fresh_loss.is_empty() and state.night >= 2 and state.night - 2 < mornings.size() and state.found == state.found_at_dawn:
					radio.say(CallBook.caller(state.active_case), mornings[state.night - 2], "", hash(CallBook.caller(state.active_case)))
		Campaign.Phase.NIGHT:
			var place: Dictionary = world.case_place(state.active_case)
			mist.close(place.center, place.radius)
			if _live:
				_play("dusk", Vector2(cycle.hour, 22.0), _dusk_lines())
			else:
				cycle.hour = 22.0
		Campaign.Phase.DAWN:
			if _live:
				# De 22h até 6h30 do dia seguinte: 30,5.
				_play("lost" if state.dawn == "lost" else "dawn", Vector2(28.5 if state.dawn == "victory" else 29.75, 30.5), _dawn_lines())
			else:
				cycle.hour = DayCycle.DAWN


func _dusk_lines() -> Array:
	if not campaign.knows_little():
		return [[3.0, "“Então é hoje.”"], [9.0, "“Lanterna na mão. Vamos.”"]]
	# No solo o caçador pensa alto; em dupla, um fala com o outro.
	return [[3.0, "“Ainda sei pouco disso aqui.”" if solo else "“A gente ainda sabe pouco disso aqui.”"],
		[9.0, "“Agora é tarde.”"]]


func _dawn_lines() -> Array:
	match campaign.state.dawn:
		"victory": return [[3.0, "“Acabou.”"], [8.5, "“Olha só. Sol.”"]]
		"failed": return [[3.0, "“Amanheceu. Estou inteiro.”" if solo else "“Amanheceu. Estamos inteiros.”"], [8.5, world.loss_line(campaign.state)]]
	var said: Array = Sheets.sheet(campaign.active_case).get("defeat", [])
	if not said.is_empty():
		return said
	return [[3.0, "“Não tem mais o que fazer aqui.”"], [9.0, "“Um dia a gente volta.”" if not solo else "“Um dia eu volto.”"]]


func _play(kind: String, hours: Vector2, lines: Array) -> void:
	_close_scene()
	_votes.clear()
	campaign.in_transition = true
	world.set_controls(false)
	radio.clear()
	_prompt.hide()
	_hint.text = ""
	scene = PhaseScene.new()
	add_child(scene)
	scene.finished.connect(_on_scene_finished)
	scene.skip_held.connect(_on_skip)
	# A vitória é vista de pé, com o sol; o resto, de dentro do Maverick.
	if kind == "dusk" or kind == "lost" or (kind == "dawn" and campaign.state.dawn == "failed"):
		scene.view = CabinView.new()
		add_child(scene.view)
		world.show_car(false)
		scene.view.build(kind, world.car_transform(), cycle, campaign.state.hunter, 0 if campaign.has_authority() else 1, not solo, campaign.failures())
	if kind == "lost":
		scene.knocks = Sheets.sheet(campaign.active_case).get("knocks", [])
	scene.play(kind, cycle, hours, lines, not solo)


func _on_scene_finished() -> void:
	if campaign.has_authority():
		_finish_scene()


func _on_skip() -> void:
	if campaign.has_authority():
		_vote(multiplayer.get_unique_id())
	else:
		_ask_skip.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _ask_skip() -> void:
	if campaign.has_authority():
		_vote(multiplayer.get_remote_sender_id())


func _vote(peer: int) -> void:
	_votes[peer] = true
	if campaign.peers.all(func(id: int) -> bool: return _votes.has(id)):
		_finish_scene()


func _finish_scene() -> void:
	if scene == null:
		return
	campaign.tell_node(self, &"_end_scene")
	_end_scene()
	if campaign.phase == Campaign.Phase.DAWN and campaign.state.dawn != "victory":
		campaign.leave_dawn()


@rpc("authority", "call_remote", "reliable")
func _end_scene() -> void:
	if scene == null:
		return
	var kind := scene.kind
	_close_scene()
	match kind:
		"arrival": cycle.hour = _hour_goal
		"dusk": cycle.hour = 22.0
		"dawn", "lost": cycle.hour = DayCycle.DAWN


func _close_scene() -> void:
	if scene != null:
		scene.stop()
		if scene.view != null:
			scene.view.close()
			world.show_car(true)
		scene.queue_free()
		scene = null
	campaign.in_transition = false
	world.set_controls(true)


func _process(delta: float) -> void:
	if campaign == null or world == null:
		return
	if not campaign.has_authority() and campaign.phase == Campaign.Phase.ROAD:
		# Só para a luz andar igual nos dois; quem decide o chamado é o anfitrião.
		campaign.state.road_seconds += delta * campaign.road_pace
	if scene == null:
		match campaign.phase:
			Campaign.Phase.ROAD:
				cycle.hour = move_toward(cycle.hour, campaign.road_hour(), delta * 0.5)
				if cycle.hour > 9.0:
					cycle.victory = false
			Campaign.Phase.DAY:
				_hour_goal = campaign.day_hour()
				cycle.hour = move_toward(cycle.hour, _hour_goal, delta * 0.12)
			Campaign.Phase.DAWN:
				if campaign.has_authority() and _everyone_left():
					campaign.leave_dawn()
	var me: Node3D = world.local_person()
	if me != null:
		# Num interior longe do mapa, o tempo lá fora é o do lugar do caso.
		var inside := mist.indoors(me.global_position)
		cycle.region = world.region_at(world.case_place(campaign.active_case).center if inside else me.global_position)
		# Numa passagem quem olha está no carro, não onde a pessoa ficou.
		cycle.mist = mist.density(world.car_transform().origin if scene != null and scene.view != null else me.global_position)
		NightMist.muffle(cycle.mist)
		veil.follow(me.global_position, cycle.mist if scene == null else 0.0, cycle.mist_tint(), delta)
		# O vento sobe quando a luz cai e some dentro da névoa.
		var gust := -17.0 if cycle.is_dark() else -25.0
		_wind.volume_db = move_toward(_wind.volume_db, -46.0 if inside else lerpf(gust, -60.0, cycle.mist), delta * 14.0)
	_update_prompt(delta)
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice.text = ""


func _exit_tree() -> void:
	NightMist.muffle(0.0)


func _everyone_left() -> bool:
	return campaign.peers.all(func(peer: int) -> bool:
		return world.person(peer) != null and _area_of(campaign.active_case, peer) < 0 and not mist.indoors(world.person(peer).global_position))


## As áreas do caso, a principal primeiro: o próprio lugar e as de `areas` que não são ele.
func _areas(case_id: String) -> Array:
	var place: Dictionary = world.case_place(case_id)
	if place.is_empty():
		return []
	var out := [place]
	for area: Dictionary in place.get("areas", []):
		if (area.center as Vector3).distance_to(place.center) > 1.0:
			out.append(area)
	return out


## Em qual área do caso a pessoa está; -1 fora de todas. A 0 é a principal.
func _area_of(case_id: String, peer: int) -> int:
	var body: Node3D = world.person(peer)
	if body == null:
		return -1
	var areas: Array = _areas(case_id)
	for i in range(areas.size()):
		if body.global_position.distance_to(areas[i].center) <= float(areas[i].radius):
			return i
	return -1


## O caso avisa, nos dois computadores, que a investigação dele está pronta.
func use_investigation(inv: Node) -> void:
	drop_investigation()
	link = Link.new()
	add_child(link)
	link.attach(inv, campaign)


## O caso avisa, no anfitrião, que o diretor da caçada está pronto.
func use_hunt(director: RefCounted) -> void:
	drop_hunt()
	hunt = HuntLink.new()
	add_child(hunt)
	hunt.attach(director, self)


## O caso avisa, nos dois computadores, dos interiores que montou longe do mapa, em
## [{center, radius}]: quem está neles continua no caso, sem névoa. Vale até a estrada.
func use_rooms(rooms: Array) -> void:
	mist.rooms = rooms


## Outros rádios do caso, além do carro, onde quem emperra também ouve a dica (anfitrião).
func use_radios(places: Array[Vector3]) -> void:
	_radios = places


func drop_hunt() -> void:
	if hunt != null:
		remove_child(hunt)
		hunt.queue_free()
		hunt = null


func drop_investigation() -> void:
	if link != null:
		remove_child(link)
		link.queue_free()
		link = null


## Ninguém acha nada há minutos: quem chamou cita um lugar que falta, pelo rádio do carro.
func _on_stuck() -> void:
	if radio.speaking or scene != null:
		return
	var sets: Array[Vector3] = [world.car_transform().origin]
	sets.append_array(_radios)
	var near := campaign.peers.any(func(peer: int) -> bool:
		return world.person(peer) != null and sets.any(func(at: Vector3) -> bool:
			return world.person(peer).global_position.distance_to(at) < RADIO_REACH))
	if not near:
		return
	var line := Sheets.nudge(Sheets.sheet(campaign.active_case).get("stuck", []), link.visited() if link != null else [])
	campaign.nudged()
	if not line.is_empty():
		var caller := CallBook.caller(campaign.active_case)
		campaign.tell_node(self, &"_say", [caller, line])
		_say(caller, line)


@rpc("authority", "call_remote", "reliable")
func _say(who: String, line: String) -> void:
	radio.say(who, line, "", hash(who))


# --- Segurar juntos ---

func _in_place(action: String, peer: int) -> bool:
	if action == "enter_case":
		# Em qualquer área, desde que os dois estejam na mesma.
		var area := _area_of(campaign.state.call_case, peer)
		return area >= 0 and campaign.peers.all(func(other: int) -> bool: return _area_of(campaign.state.call_case, other) == area)
	# O dia só se encerra na área principal, dentro do carro.
	return _area_of(campaign.active_case, peer) == 0 and world.is_seated(peer)


## A ação que esta pessoa pode segurar agora, ou "".
func offered() -> String:
	for action: String in Campaign.HOLDS:
		if campaign.hold_allowed(action) and _in_place(action, multiplayer.get_unique_id()):
			return action
	return ""


func _update_prompt(delta: float) -> void:
	var action := offered() if scene == null and not menu.visible else ""
	var pressing := not action.is_empty() and Input.is_physical_key_pressed(KEY_SPACE)
	var now := action if pressing else ""
	if now != _holding:
		if not _holding.is_empty():
			campaign.request_hold(_holding, false)
		if not now.is_empty():
			campaign.request_hold(now, true)
		_holding = now
	if action.is_empty():
		_held = 0.0
		_prompt.hide()
		_hint.text = world.hint() if scene == null else ""
		return
	var together := pressing and (solo or _partner_holds)
	_held = _held + delta if together else 0.0
	_prompt.show_keys(PackedStringArray(["ESPAÇO"]), KeyPrompt.Mode.HOLD, clampf(_held / float(Campaign.HOLDS[action]), 0.0, 1.0))
	_hint.text = HOLD_TEXT[action]
	if not solo:
		_hint.text += "\n" + ("O parceiro está esperando você" if _partner_holds and not pressing else "Os dois precisam segurar")
	# A outra coisa que dá para fazer daqui (sair do carro) continua à vista.
	_hint.text = (_hint.text + "\n" + world.hint()).strip_edges()


func _on_holds(holds: Dictionary) -> void:
	_partner_holds = false
	for action: String in holds:
		for peer: int in holds[action]:
			if peer != multiplayer.get_unique_id():
				_partner_holds = true


# --- Parceiro ---

func partner_joined(peer: int, was_here: bool) -> void:
	world.add_person(peer)
	if link != null:
		link.join(peer, world.person(peer))
	campaign.add_partner(peer, was_here)
	if hunt != null:
		hunt.party_changed()
	notice("O parceiro entrou." if peer in campaign.peers else "O parceiro chegou. Ele entra quando amanhecer.")


func partner_gone(peer: int) -> void:
	campaign.remove_partner(peer)
	if link != null:
		link.leave(peer)
	world.remove_person(peer)
	if hunt != null:
		hunt.party_changed()
	_votes.erase(peer)
	notice("O parceiro saiu. Você segue sozinho; ele pode voltar com o mesmo código.")
	if scene != null and _votes.has(1):
		_finish_scene()


func notice(text: String) -> void:
	_notice.text = text
	_notice_left = 7.0


# --- Tela ---

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.theme = UI.shared()
	_hud.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prompt = KeyPrompt.new()
	holder.add_child(_prompt)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	# À esquerda do meio: a tecla do mundo (E) fica no centro.
	_prompt.offset_left = -270
	_prompt.offset_right = -80
	_prompt.offset_top = -92
	_prompt.offset_bottom = -26
	_prompt.hide()
	_hint = Sign.text(holder, "", 17)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hint.offset_left = -320
	_hint.offset_right = 320
	_hint.offset_top = 90
	_hint.offset_bottom = 150
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 7)
	_notice = Sign.text(holder, "", 17, Sign.AMBER)
	_notice.position = Vector2(28, 24)
	_notice.add_theme_color_override("font_outline_color", Color.BLACK)
	_notice.add_theme_constant_override("outline_size", 6)
	_note = Dossier.sheet(holder, Color(1.0, 0.98, 0.9), 22, 18)
	_note.custom_minimum_size.x = 280
	_note.rotation = 0.03
	_note.hide()
	_build_menu(holder)


## O bilhete do chamado: Tab mostra. No mundo da B1 ele vai preso ao mapa de papel.
func _refresh_note() -> void:
	var inset := _note.get_node("Inset")
	for child in inset.get_children():
		inset.remove_child(child)
		child.queue_free()
	var state := campaign.state
	var body := UI.stack(inset, 7)
	var lines := CallBook.note_for(state)
	if lines.is_empty():
		UI.label(body, "Nada anotado.", 19, UI.FADED_INK)
	for line in lines:
		UI.label(body, line, 20, UI.STAMP_BLUE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for case_id in state.lost:
		UI.label(body, "✗ %s" % world.case_place(case_id).get("name", ""), 19, UI.STAMP_RED)
	if _frequency != null:
		_frequency.visible = campaign.has_authority() and solo


func _build_menu(holder: Control) -> void:
	menu = Control.new()
	holder.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sheet := Dossier.sheet(center, Dossier.SHEET_TINT, 34, 28)
	sheet.custom_minimum_size.x = 420
	var body := Dossier.body(sheet, 12)
	UI.label(body, "NA ESTRADA", 24, UI.INK, true)
	UI.label(body, "O jogo não para e salva sozinho.", 16, UI.FADED_INK)
	_frequency_note = UI.label(body, "", 18, UI.STAMP_BLUE)
	UI.button(body, "Voltar ao jogo", toggle_menu, &"PrimaryButton")
	_frequency = UI.stack(body, 8)
	UI.button(_frequency, "Abrir frequência para o parceiro", func() -> void: frequency_requested.emit(false))
	UI.button(_frequency, "Abrir na rede local", func() -> void: frequency_requested.emit(true))
	UI.button(body, "Sair para o menu", func() -> void: leave_requested.emit())
	menu.hide()


func show_frequency(code: String) -> void:
	_frequency_note.text = "Frequência: %s" % code


func toggle_menu() -> void:
	menu.visible = not menu.visible
	_frequency.visible = campaign.has_authority() and solo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action("journal"):
		_note.visible = event.is_pressed()
		_note.position = Vector2(get_viewport().get_visible_rect().size.x - 330, 40)
