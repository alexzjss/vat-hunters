extends Node3D

## Põe a campanha dentro do Vale de Alkor (world/open_world.gd, da B1): traduz o que
## campaign_run.gd pergunta para o que o mundo oferece. O mesmo papel de test_ground.gd.
## Carrega o mundo por caminho: enquanto ele não estiver na main, `available()` é falso.

const Campaign := preload("res://scripts/campaign/campaign.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

const WORLD := "res://scripts/world/open_world.gd"
const LOCATIONS := "res://scripts/world/locations.gd"
const LAYOUT := "res://scripts/world/world_data.gd"
const PAPER_MAP := "res://scripts/car/paper_map.gd"
## Áreas a mais de um caso, reservadas no desenho do mapa.
const EXTRA_AREAS := {"case_01_peao_sem_nome": "vila_fazenda"}

var run: Node
var open: Node3D
var map: Control
var _locations: GDScript
var _layout: GDScript
var _noted := {}
var _failed := false


static func available() -> bool:
	return ResourceLoader.exists(WORLD) or FileAccess.file_exists(WORLD)


func _ready() -> void:
	_locations = load(LOCATIONS)
	_layout = load(LAYOUT)
	open = (load(WORLD) as GDScript).new()
	open.name = "OpenWorld"
	add_child(open)
	var me := multiplayer.get_unique_id()
	# O convidado já monta com o anfitrião; o anfitrião começa só e recebe quem chega.
	if not open.setup(PackedInt32Array([me] if me == 1 else [1, me])):
		_failed = true
		push_error("O Vale de Alkor não abriu.")
		return
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	map = (load(PAPER_MAP) as GDScript).new()
	map.hide()
	layer.add_child(map)
	map.connect(&"stroke_drawn", open.share_stroke)
	open.state_changed.connect(_refresh_map)
	open.notice.connect(func(text: String) -> void: run.notice(text))


func _refresh_map() -> void:
	for id: String in open.visited:
		map.visited[id] = true
	map.strokes.assign(open.strokes)
	map.queue_redraw()


# --- O que a campanha pergunta ---

func case_place(id: String) -> Dictionary:
	return _locations.find(id)


func case_areas(id: String) -> Array:
	var main := case_place(id)
	if main.is_empty():
		return []
	var out := [main]
	for entry: Dictionary in _layout.layout.get("reserved", []):
		if entry.id == EXTRA_AREAS.get(id, ""):
			out.append({"id": entry.id, "name": entry.name, "center": _locations.ground(entry.center[0], entry.center[1]), "radius": float(entry.radius)})
	return out


func stuck_lines(id: String) -> Array:
	return Sheets.sheet(id).get("stuck", [])


func visited_places() -> Array:
	return open.visited.keys()


## Sentado, quem conta é o carro: o corpo do caçador fica onde ele entrou.
func person(peer: int) -> Node3D:
	if not open.hunters.has(peer):
		return null
	return open.car if is_seated(peer) else open.hunters[peer]


func local_person() -> Node3D:
	return person(multiplayer.get_unique_id())


func is_seated(peer: int) -> bool:
	return open.seats.seat_of(peer) >= 0


func region_at(at: Vector3) -> String:
	return open.region_at(at.x, at.z)


func car_transform() -> Transform3D:
	return open.car.shell.global_transform


func show_car(on: bool) -> void:
	open.car.visible = on
	for peer: int in open.hunters:
		open.hunters[peer].visible = on and not is_seated(peer)


func loss_line(_state: State) -> String:
	return "“Ouviu isso?”"


func hint() -> String:
	if multiplayer.get_unique_id() in run.campaign.waiting:
		return "Você entra na caçada quando amanhecer"
	return open.offer.get("text", "")


func set_controls(on: bool) -> void:
	open.busy = not on
	var me: Node3D = open.hunters[multiplayer.get_unique_id()]
	if not is_seated(multiplayer.get_unique_id()):
		me.set("captive", &"" if on else &"scene")


func add_person(peer: int) -> void:
	if not open.hunters.has(peer) and open.has_method(&"add_peer"):
		open.add_peer(peer)


func remove_person(peer: int) -> void:
	if open.has_method(&"remove_peer"):
		open.remove_peer(peer)


func save_state() -> Dictionary:
	return open.save_state()


func load_state(data: Dictionary) -> void:
	if not data.is_empty():
		open.load_state(data)


func set_phase(phase: int, state: State) -> void:
	_annotate(state)
	if not is_multiplayer_authority():
		return
	match phase:
		Campaign.Phase.NIGHT:
			_everyone_out()
		Campaign.Phase.DAWN:
			_everyone_out()
			if state.dawn == "failed":
				# Acorda-se no carro, no pátio do lugar, onde quer que se tenha caído.
				open.send_back(state.active_case)


func _everyone_out() -> void:
	open._next_seats([0, 0] as Array[int])


## O bilhete do chamado e o X dos casos perdidos, no mapa de papel.
func _annotate(state: State) -> void:
	for case_id in state.lost:
		map.mark_lost(case_id)
	var again := state.call_case in state.lost
	var lines := CallBook.note(state.call_case, state.call_heard, again)
	# O caso perdido pode chamar de novo: o bilhete recomeça.
	if state.call_case.is_empty():
		_noted.clear()
	if not lines.is_empty() and _noted.get(state.call_case, 0) != lines.size():
		_noted[state.call_case] = lines.size()
		map.add_note(state.call_case, "\n".join(lines))


# --- A névoa que devolve ---

func _physics_process(_delta: float) -> void:
	if _failed or run == null:
		return
	# No quase breu a lanterna vale o dobro (esboço aprovado).
	for hunter: Node3D in open.hunters.values():
		hunter.lamp_power = 2.0 if run.cycle.is_dark() else 1.0
		hunter.lamp.light_energy = hunter.FLASHLIGHT_ENERGY * hunter.lamp_power * hunter.lamp_fault
	if not run.mist.active or run.campaign.in_transition:
		return
	var me := multiplayer.get_unique_id()
	var seat: int = open.seats.seat_of(me)
	if seat == 1:
		return
	var body: Node3D = open.car if seat == 0 else open.hunters[me]
	var motion: Vector3 = body.linear_velocity if seat == 0 else body.velocity
	var turned: float = run.mist.turn(me, body.global_position, motion * Vector3(1, 0, 1))
	var held: Vector3 = run.mist.hold_in(body.global_position)
	if seat < 0:
		body.rotation.y += turned
		body.global_position = held
	elif turned != 0.0 or held != body.global_position:
		body.global_transform = Transform3D(Basis(Vector3.UP, turned) * body.global_basis, held)
		body.linear_velocity = motion.rotated(Vector3.UP, turned)


func _process(_delta: float) -> void:
	if not _failed and run != null and map.visible and not open.can_open_map():
		_toggle_map()


func _toggle_map() -> void:
	map.visible = not map.visible
	open.busy = map.visible or run.campaign.in_transition
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map.visible else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if _failed or run == null or not InputMap.has_action(&"paper_map"):
		return
	if event.is_action_pressed(&"paper_map") or (map.visible and event.is_action_pressed(&"ui_cancel")):
		if map.visible or open.can_open_map():
			_annotate(run.campaign.state)
			_toggle_map()
		else:
			run.notice("Pare o carro para abrir o mapa.")
		get_viewport().set_input_as_handled()
