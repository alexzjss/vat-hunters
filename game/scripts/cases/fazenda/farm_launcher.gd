## Abre a Fazenda nova sem passar pelo menu, sozinho ou em dupla pela rede local. Nada
## é gravado: as campanhas salvas ficam como estão.
##   godot4 --path game res://scenes/fazenda.tscn               do posto, com o chamado
##   ... -- --vila | --dia | --noite                            já em São Brás, na fazenda ou no anoitecer
##   ... -- --noite --sabendo      o mesmo anoitecer depois de um dia bem investigado
##   ... -- --host    e, no outro computador,    ... -- --join=ENDEREÇO
extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Run := preload("res://scripts/campaign/campaign_run.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const World := preload("res://scripts/cases/alkor_world.gd")
const Guest := preload("res://scripts/cases/fazenda/farm_guest.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Settings := preload("res://scripts/game_settings.gd")

var network: Network
var run: Run
var world: World
var partner := 0
var _start := ""
var _knowing := false


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
	network = Network.new()
	network.name = "Network"
	add_child(network)
	network.status_changed.connect(func(message: String) -> void: print(message))
	network.session_lost.connect(func(_message: String) -> void: get_tree().quit())
	network.partner_left.connect(func(peer: int) -> void:
		partner = 0
		if run != null:
			run.partner_gone(peer))
	network.pair_ready.connect(func(other: int) -> void:
		if not multiplayer.is_server():
			return
		partner = other
		# Os dois montam o mundo ao mesmo tempo, e a rede espera.
		network.wait_for_loading(other, true)
		_join.rpc_id(other)
		network.flush()
		if run == null:
			begin())
	var hosting := false
	for argument in OS.get_cmdline_user_args():
		if argument == "--host":
			hosting = true
		elif argument.begins_with("--join"):
			network.join_lan(argument.get_slice("=", 1) if "=" in argument else "127.0.0.1")
			return
		elif argument in ["--vila", "--dia", "--noite"]:
			_start = argument
		elif argument == "--sabendo":
			_knowing = true
	if hosting:
		network.host_lan(true)
	else:
		begin()


func _build() -> void:
	run = Run.new()
	add_child(run)
	world = World.new()
	run.build(world)
	run.leave_requested.connect(func() -> void: get_tree().quit())
	run.frequency_requested.connect(func(_local: bool) -> void: network.host_lan(true))
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func begin() -> void:
	_build()
	run.campaign.playable.assign([Guest.FARM])
	var sheet := Sheets.sheet(Guest.FARM)
	run.campaign.rewards[Guest.FARM] = sheet.get("reward", [])
	run.campaign.supply_floor[Guest.FARM] = sheet.get("floor", {})
	run.begin(Campaign.fresh(0))
	if not _start.is_empty():
		_skip_ahead()


## Pula a estrada, para testar: já com o chamado ouvido e o carro no lugar.
func _skip_ahead() -> void:
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(0.1)
	run.radio.clear()
	if _start == "--vila":
		var line: Array = world.World.layout.lanes[1].path
		var at: Vector3 = world.Locations.ground(line[0][0] - 1.0, line[0][1] + 6.0)
		world.car.place(Transform3D(Basis.looking_at(Vector3(-0.1, 0, 1).normalized()), at + Vector3(0, 0.15, 0)))
		world.gather()
	else:
		world.send_back(Guest.FARM)
	run.campaign.enter_case()
	if _start == "--noite":
		run._finish_scene()
		if _knowing:
			_study()
		run.campaign.end_day()


## O quadro certo, a chave no porta-malas e a ajuda dos moradores.
func _study() -> void:
	var inv: Node = world.case.inv
	for id: String in ["key", "stool", "scratches", "porch_photo", "lair_door", "tape_door", "armchair", "help_norberto", "help_caio", "help_cida"]:
		inv.discover(id, 1)
	inv.taken["key"] = true
	inv.taken["key_mark"] = true
	inv.trunk["key"] = true
	var answers: Dictionary = Guest.FarmCase.ANSWERS.duplicate()
	answers.lair = world.case.lair
	for question: String in answers:
		inv.board.answers[question] = answers[question]
	inv.push()


@rpc("authority", "call_remote", "reliable")
func _join() -> void:
	if run != null:
		return
	partner = multiplayer.get_remote_sender_id()
	network.wait_for_loading(partner, true)
	_build()
	run.campaign.synced.connect(func() -> void: network.wait_for_loading(1, false))
	run.world.add_person(partner)
	_joined.rpc_id(partner)


## O convidado montou o mundo: só agora recebe a campanha.
@rpc("any_peer", "call_remote", "reliable")
func _joined() -> void:
	if run != null and multiplayer.is_server():
		network.wait_for_loading(multiplayer.get_remote_sender_id(), false)
		run.partner_joined(multiplayer.get_remote_sender_id(), false)
