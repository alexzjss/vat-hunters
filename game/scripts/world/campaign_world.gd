## O Vale de Alkor como a campanha da B2 espera um mundo: troca direta por
## campaign/test_ground.gd em `run.build(...)`. O conteúdo de cada caso é da seção dele.
extends "res://scripts/world/open_world.gd"

const WorldUi := preload("res://scripts/world/world_ui.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")
const BROTHERS := ["Renato", "Anderson"]

## O campaign_run.gd, posto por ele antes de o mundo entrar na árvore.
var run: Node
var ui: WorldUi
var _phase := 0
var _shown := true


func _ready() -> void:
	if not setup(PackedInt32Array([multiplayer.get_unique_id()])):
		return
	ui = WorldUi.new()
	add_child(ui)
	ui.build(self)
	encounters.radio_ghost.connect(_ghost_call)
	car.lights_on = false


# --- O que a campanha pergunta -------------------------------------------------------

## {id, name, center, radius, region, areas...}; vazio se o lugar não existe.
func case_place(id: String) -> Dictionary:
	return Locations.find(id)


## [{name, center, radius}], a principal primeiro.
func case_areas(id: String) -> Array:
	return case_place(id).get("areas", [])


## Falas para quando a dupla trava no caso. Cada seção de caso devolve as suas.
func stuck_lines(_id: String) -> Array:
	return []


func visited_places() -> Array:
	return visited.keys()


func person(peer: int) -> Node3D:
	return hunters.get(peer)


func local_person() -> Node3D:
	return hunters.get(_me)


func is_seated(peer: int) -> bool:
	return seats.seat_of(peer) >= 0


func loss_line(state: State) -> String:
	return "“Alguém gritou lá fora.”" if state.night == 1 else "“De novo. Mais um.”"


## A tecla da ação já aparece pela tela do mundo.
func hint() -> String:
	return ""


func set_controls(on: bool) -> void:
	busy = not on
	var me := hunters[_me] as Hunter
	if seats.seat_of(_me) < 0:
		me.captive = &"" if on else &"waiting"
	ui.visible = on
	if on:
		_take_camera()


func car_transform() -> Transform3D:
	return car.global_transform


## As passagens montam uma cabine própria: o Maverick e as pessoas somem enquanto duram.
func show_car(on: bool) -> void:
	_shown = on
	car.visible = on
	for id: int in hunters:
		(hunters[id] as Hunter).visible = on and seats.seat_of(id) < 0
	if on:
		_take_camera()


func _take_camera() -> void:
	if seats.seat_of(_me) >= 0:
		seats.camera.make_current()
	else:
		(hunters[_me] as Hunter).camera.make_current()


func load_state(data: Dictionary) -> void:
	if data.is_empty():
		bring_back(Locations.STATION)
		return
	super(data)


func set_phase(phase: int, state: State) -> void:
	_phase = phase
	set_lead(state.hunter)
	for id: int in hunters:
		# À noite a lanterna tem a força aprovada; o campo é da B3.
		if &"lamp_power" in hunters[id]:
			hunters[id].set(&"lamp_power", 2.0 if phase == Campaign.Phase.NIGHT else 1.0)
	# Nada de caminhão nem vulto de estrada durante um caso.
	roads_alive = phase == Campaign.Phase.ROAD
	if phase != Campaign.Phase.ROAD:
		traffic.leave()
		encounters.finish()
	for id: String in state.lost:
		ui.map.mark_lost(id)
	if not state.call_case.is_empty():
		ui.map.add_note(state.call_case, _note(state))
	for id: String in ui.map.notes.keys():
		if id != state.call_case and id != state.active_case:
			ui.map.notes.erase(id)
	if not multiplayer.is_server():
		return
	for id: int in fallen:
		fallen[id] = false
	var place := case_place(state.active_case)
	if not place.is_empty() and phase != Campaign.Phase.ROAD:
		# Retomada: o carro tem de estar no lugar do caso.
		if not _inside_place(place, car.global_position):
			send_back(place.id)
		if phase in [Campaign.Phase.NIGHT, Campaign.Phase.DAWN]:
			empty_seats()
			if phase == Campaign.Phase.DAWN and state.dawn == "failed":
				# Acorda-se no carro, onde quer que se tenha caído.
				gather()
			return
	_broadcast()


## Em qualquer das áreas do lugar: a Fazenda também começa pela vila.
static func _inside_place(place: Dictionary, at: Vector3) -> bool:
	for area: Dictionary in place.areas:
		if Vector2(at.x - area.center.x, at.z - area.center.z).length() <= float(area.radius):
			return true
	return false


## O chamado de um caso perdido tem outro texto: quem sabe é a CallBook, da B2.
static func _note(state: State) -> String:
	var book: Script = CallBook
	for method: Dictionary in book.get_script_method_list():
		if method.name == "note_for":
			return "\n".join(book.call(&"note_for", state) as PackedStringArray)
	return "\n".join(CallBook.note(state.call_case, state.call_heard))


## O bilhete cresce a cada chamado repetido.
func _process(delta: float) -> void:
	super(delta)
	if run == null or run.campaign == null or run.campaign.state == null or ui == null:
		return
	var state: State = run.campaign.state
	if not state.call_case.is_empty():
		var text := _note(state)
		if ui.map.notes.get(state.call_case, "") != text:
			ui.map.add_note(state.call_case, text)


func _physics_process(delta: float) -> void:
	super(delta)
	if run == null or car == null or run.campaign == null or run.campaign.in_transition:
		return
	# A névoa que devolve: vira quem sai do lugar à noite, a pé ou ao volante.
	if car.driving and car.linear_velocity.length() > 0.5:
		var turned: float = run.mist.turn(0, car.global_position, car.linear_velocity * Vector3(1, 0, 1))
		if turned != 0.0:
			car.global_transform = Transform3D(Basis(Vector3.UP, turned) * car.global_basis, car.global_position)
			car.linear_velocity = car.linear_velocity.rotated(Vector3.UP, turned)
			car.angular_velocity = Vector3.ZERO
	if car.driving:
		var held: Vector3 = run.mist.hold_in(car.global_position)
		if held != car.global_position:
			held.y = maxf(held.y, World.height_at(held.x, held.z) + 0.1)
			car.global_position = held
			car.linear_velocity *= 0.4
	if seats.seat_of(_me) < 0:
		var me := hunters[_me] as Hunter
		var turned: float = run.mist.turn(_me, me.global_position, me.velocity * Vector3(1, 0, 1))
		me.rotation.y += turned
		me.global_position = run.mist.hold_in(me.global_position)


## O rádio diz o nome de quem dirige entre chiados. A voz e o chiado são da B2.
func _ghost_call(seconds: float) -> void:
	if run == null or run.radio == null:
		return
	var name: String = BROTHERS[brother_of(seats.peers[0])]
	run.radio.glitch(seconds)
	run.radio.say("", "“…%s… %s, encosta… já chegamos…”" % [name, name])
