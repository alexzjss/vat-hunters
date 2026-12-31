## Abre o mundo sozinho, sem o menu, para testar:
##   godot4 --path game res://scenes/open_world.tscn                    solo
##   ... -- --host            anfitrião na rede local
##   ... -- --join=192.168.0.10
##   ... -- --at=case_04_porto_amaro   começa em outro lugar
##   ... -- --hour=22         outra hora do dia
extends Node

const OpenWorld := preload("res://scripts/world/open_world.gd")
const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const Network := preload("res://scripts/network/network_manager.gd")
const DayCycle := preload("res://scripts/campaign/day_cycle.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Settings := preload("res://scripts/game_settings.gd")
const WorldUi := preload("res://scripts/world/world_ui.gd")
const HELP := "WASD dirigir e andar · Espaço freio de mão · F faróis ou lanterna · H buzina · C trocar de banco · V janela do carona · R rádio · M mapa · E ler, pegar e agir · F4 muda a hora · Esc solta o mouse"

var world: OpenWorld
var network: Network
var ui: WorldUi
var cycle: DayCycle
var _hour := 10.0
var _start := Locations.STATION
var _layer: CanvasLayer
var _gauges: Label
var _message: Label
var _message_left := 0.0
var _debug := false


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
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
		elif arg.begins_with("--hour="):
			_hour = arg.trim_prefix("--hour=").to_float()
	_light()
	_hud()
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
	_label(box, 26).text = "Vale de Alkor"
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
	ui = WorldUi.new()
	add_child(ui)
	ui.build(world)
	world.encounters.radio_ghost.connect(_ghost_radio)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say(HELP, 14.0)


## No lugar da B2: o rádio liga sozinho, chia e diz o nome de quem dirige.
func _ghost_radio(seconds: float) -> void:
	var was := world.car.dash.radio_on
	world.car.dash.set_radio(true)
	say("“…Renato… Renato, encosta… já chegamos…”", seconds - 1.5)
	await get_tree().create_timer(seconds).timeout
	world.car.dash.set_radio(was)


## A luz é a da B2: céu, sol e névoa por hora e por região.
func _light() -> void:
	cycle = DayCycle.new()
	add_child(cycle)
	cycle.hour = _hour


func _hud() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	_layer.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	column.offset_top = -170
	column.offset_bottom = -18
	_message = _label(column, 18)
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
	cycle.region = world.region_at(world.position_of(multiplayer.get_unique_id()))
	if _debug:
		var car := world.car
		_gauges.text = "%d km/h   gasolina %d%%   %d fps   desenhos %d" % [roundi(absf(car.speed) * 3.6), roundi(world.fuel.share() * 100.0),
			Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
	else:
		_gauges.text = "%d fps" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_debug = not _debug
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F4:
		# Só nesta cena de teste: percorre as horas do dia.
		cycle.hour = {9: 13.0, 13: 17.5, 17: 22.0, 22: 6.5, 6: 9.0}.get(int(cycle.hour), 9.0)
