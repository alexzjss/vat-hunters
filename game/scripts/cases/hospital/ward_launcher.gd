## Abre o Hospital São Lázaro sem passar pelo menu, sozinho ou em dupla pela rede local. Nada
## é gravado: as campanhas salvas ficam como estão.
##   godot4 --path game res://scenes/hospital.tscn               do posto, com o chamado
##   ... -- --dia | --noite                                   já na passarela, de manhã ou no anoitecer
##   ... -- --noite --sabendo                                 o anoitecer depois de um dia bem investigado
##   ... -- --host    e, no outro computador,    ... -- --join=ENDEREÇO
extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Run := preload("res://scripts/campaign/campaign_run.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const World := preload("res://scripts/cases/alkor_world.gd")
const Guest := preload("res://scripts/cases/hospital/ward_guest.gd")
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
		elif argument == "--sabendo":
			_knowing = true
		elif argument in ["--dia", "--noite"]:
			_start = argument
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
	run.campaign.playable.assign([Guest.HOSPITAL])
	var sheet := Sheets.sheet(Guest.HOSPITAL)
	run.campaign.rewards[Guest.HOSPITAL] = sheet.get("reward", [])
	run.campaign.supply_floor[Guest.HOSPITAL] = sheet.get("floor", {})
	run.begin(Campaign.fresh(0))
	if not _start.is_empty():
		_skip_ahead()


## Pula a estrada, para testar: já com o chamado ouvido e o carro no lugar.
func _skip_ahead() -> void:
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(0.1)
	run.radio.clear()
	world.send_back(Guest.HOSPITAL)
	run.campaign.enter_case()
	if _start == "--noite":
		run._finish_scene()
		if _knowing:
			study()
		run.campaign.end_day()


## O quadro certo e a ajuda dos moradores.
func study() -> void:
	var inv: Node = world.case.inv
	for id: String in ["grave", "corpse", "request", "anchor", "burnt", "pipe", "warm_pipe", "tape_room", "load_log", "list", "lia_dalva", "neide_light_man", "help_prates", "help_ivone", "help_rubens", "help_amadeu"]:
		inv.discover(id, 1)
	var answers: Dictionary = Guest.WardCase.ANSWERS.duplicate()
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
