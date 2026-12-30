## Abre o mundo sozinho, sem o menu, para testar a versão em blocos:
##   godot4 --path game res://scenes/open_world.tscn                    solo
##   ... -- --host            anfitrião na rede local
##   ... -- --join=192.168.0.10
##   ... -- --at=case_04_porto_amaro   começa em outro lugar
## A luz e a tela daqui são provisórias: o dia é da B2 e a arte vem na versão final.
extends Node

const OpenWorld := preload("res://scripts/world/open_world.gd")
const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const Network := preload("res://scripts/network/network_manager.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Settings := preload("res://scripts/game_settings.gd")
const KeyPrompt := preload("res://scripts/ui/key_prompt.gd")
const PaperMap := preload("res://scripts/car/paper_map.gd")
const HELP := "WASD dirigir e andar · Espaço freio de mão · F faróis ou lanterna · H buzina · C trocar de banco · V janela do carona · M mapa · Esc solta o mouse"

var world: OpenWorld
var network: Network
var map: PaperMap
var _start := Locations.STATION
var _layer: CanvasLayer
var _prompt: KeyPrompt
var _caption: Label
var _gauges: Label
var _message: Label
var _message_left := 0.0


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
	_light()
	_hud()
	var mode := "solo"
	var address := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--host":
			mode = "host"
		elif arg.begins_with("--join="):
			mode = "join"
			address = arg.trim_prefix("--join=")
		elif arg.begins_with("--at="):
			_start = arg.trim_prefix("--at=")
	if mode == "solo" and OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless" and get_tree().current_scene == self:
		_choose()
		return
	_open(mode, address)


## Sem argumentos: escolhe na tela entre solo e dupla na rede local.
func _choose() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_layer.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_label(box, 26).text = "Vale de Alkor — versão em blocos"
	var address := LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "IP do anfitrião"
	for entry: Array in [["Sozinho", "solo"], ["Dupla: ser o anfitrião (rede local)", "host"], ["Dupla: entrar no IP abaixo", "join"]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(420, 46)
		button.pressed.connect(func() -> void:
			box.queue_free()
			_open(entry[1], address.text))
		box.add_child(button)
	box.add_child(address)


func _open(mode: String, address: String) -> void:
	if mode == "solo":
		begin(PackedInt32Array([1]))
		return
	network = Network.new()
	network.name = "Network"
	add_child(network)
	network.status_changed.connect(func(text: String) -> void: say(text, 30.0))
	network.session_lost.connect(func(text: String) -> void: say(text, 30.0))
	network.pair_ready.connect(func(other: int) -> void:
		if multiplayer.is_server():
			var pair := PackedInt32Array([1, other])
			_begin.rpc_id(other, pair, _start)
			_begin(pair, _start))
	if mode == "host":
		network.host_lan()
	else:
		network.join_lan(address)


@rpc("authority", "call_remote", "reliable")
func _begin(pair: PackedInt32Array, at: String) -> void:
	_start = at
	begin(pair)


func begin(peers: PackedInt32Array) -> void:
	if world != null:
		return
	world = OpenWorld.new()
	world.name = "OpenWorld"
	add_child(world)
	if not world.setup(peers, _start):
		say("O mapa não abriu. Rode tools/build_world.py.", 60.0)
		return
	world.notice.connect(func(text: String) -> void: say(text, 4.0))
	world.location_entered.connect(func(id: String, peer: int) -> void:
		if peer == multiplayer.get_unique_id():
			say(Locations.find(id).name, 4.0))
	world.state_changed.connect(_refresh_map)
	map.stroke_drawn.connect(world.share_stroke)
	_refresh_map()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say(HELP, 14.0)


func _refresh_map() -> void:
	for id: String in world.visited:
		map.visited[id] = true
	map.strokes.assign(world.strokes)
	map.queue_redraw()


func _light() -> void:
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#8d979f")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#98a4ae")
	sky.ambient_light_energy = 1.15
	sky.tonemap_mode = Environment.TONE_MAPPER_ACES
	sky.fog_enabled = true
	sky.fog_light_color = Color("#8d979f")
	sky.fog_density = 0.0042
	sky.fog_sky_affect = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = sky
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color("#dfe4e6")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)


func _hud() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	map = PaperMap.new()
	map.hide()
	_layer.add_child(map)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	_layer.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.offset_top = -170
	column.offset_bottom = -18
	_message = _label(column, 18)
	_prompt = KeyPrompt.new()
	_prompt.hide()
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_prompt)
	_caption = _label(column, 15)
	_gauges = _label(_layer, 15)
	_gauges.position = Vector2(18, 14)
	_gauges.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _label(parent: Node, size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func say(text: String, seconds: float) -> void:
	_message.text = text
	_message_left = seconds


func _process(delta: float) -> void:
	_message_left -= delta
	if _message_left <= 0.0:
		_message.text = ""
	if world == null or world.car == null:
		return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() > 0.02 and not map.visible:
		world.look(stick * delta * 2.2)
	var text: String = world.offer.get("text", "")
	if text == "" or not _prompt.read(text, world.hold_progress):
		_prompt.hide()
	_caption.text = text
	if world.stuck.stuck and world.seats.seat_of(multiplayer.get_unique_id()) == 0:
		_caption.text = "Atolado: acelere quando o carro balançar para a frente" if not world.stuck.plank else "Pneu calçado: acelere"
	var car := world.car
	_gauges.text = "%d km/h   gasolina %d%%%s   %d fps" % [roundi(absf(car.speed) * 3.6), roundi(world.fuel.share() * 100.0),
		" + galão" if world.fuel.spare else "", Engine.get_frames_per_second()]
	if map.visible and not world.can_open_map():
		_toggle_map()


func _toggle_map() -> void:
	map.visible = not map.visible
	world.busy = map.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map.visible else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if world == null or world.car == null:
		return
	if event.is_action_pressed("paper_map"):
		if map.visible or world.can_open_map():
			_toggle_map()
		else:
			say("Pare o carro para abrir o mapa.", 2.5)
	elif event.is_action_pressed("ui_cancel"):
		if map.visible:
			_toggle_map()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not map.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
