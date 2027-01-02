## Abre Remanso Fundo, em blocos, sozinho ou em dupla pela rede local. Nada é gravado: as
## campanhas salvas ficam como estão.
##   godot4 --path game res://scenes/remanso.tscn             do posto, com o chamado
##   ... -- --dia                                             já na cidade, de manhã
##   ... -- --noite                                           o anoitecer, sem nada investigado
##   ... -- --noite --sabendo                                 o anoitecer depois de um dia bem investigado
##   ... -- --host    e, no outro computador,    ... -- --join=ENDEREÇO     (com --dia no anfitrião, se quiser)
extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Run := preload("res://scripts/campaign/campaign_run.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const World := preload("res://scripts/cases/remanso/fundo_world.gd")
const Guest := preload("res://scripts/cases/remanso/fundo_guest.gd")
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
	run.campaign.playable.assign([Guest.REMANSO])
	var sheet := Sheets.sheet(Guest.REMANSO)
	run.campaign.rewards[Guest.REMANSO] = sheet.get("reward", [])
	run.campaign.supply_floor[Guest.REMANSO] = sheet.get("floor", {})
	run.begin(Campaign.fresh(0))
	# Em dupla, só depois que o parceiro montou o mundo.
	if not _start.is_empty() and partner == 0:
		_skip_ahead()


## Pula a estrada, para testar: já com o chamado ouvido e o carro no lugar.
func _skip_ahead() -> void:
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(0.1)
	run.radio.clear()
	world.send_back(Guest.REMANSO)
	run.campaign.enter_case()
	if _start == "--noite":
		run._finish_scene()
		if _knowing:
			study()
		run.campaign.end_day()


## O quadro certo e a ajuda dos moradores.
func study() -> void:
	var inv: Node = world.case.inv
	for id: String in ["valter_car", "wet_seat", "residue", "thread", "window", "wall", "iron_feet", "register", "half", "names", "staged_room", "stones", "note", "tickets", "coffin", "warm_bed", "help_zefa", "help_queiroz", "help_sales", "help_odete", "help_genesio", "help_marina"]:
		inv.discover(id, 1)
	var answers: Dictionary = Guest.FundoCase.ANSWERS.duplicate()
	answers.lair = world.case.lair
	for question: String in answers:
		inv.board.answers[question] = answers[question]
	run.campaign.set_fact("chalk", "corridor")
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
		if not _start.is_empty() and run.campaign.active_case.is_empty():
			_skip_ahead()
