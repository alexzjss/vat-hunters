## Abre o mini caso sozinho ou em dupla pela rede local, sem passar pelo menu.
extends Node

const Network := preload("res://scripts/network/network_manager.gd")
const Case := preload("res://scripts/investigation/training_case.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Settings := preload("res://scripts/game_settings.gd")

var network: Network
var pilot: Case


func _ready() -> void:
	Audio.load_settings()
	Settings.load_settings(get_tree().root)
	network = Network.new()
	network.name = "Network"
	add_child(network)
	network.status_changed.connect(func(message: String) -> void: print(message))
	network.session_lost.connect(func(_message: String) -> void: get_tree().quit())
	network.pair_ready.connect(func(other: int) -> void:
		var pair := PackedInt32Array([1, other])
		_open.rpc_id(other, pair)
		_open(pair))
	for argument in OS.get_cmdline_user_args():
		if argument == "--host":
			network.host_lan()
			return
		if argument.begins_with("--join"):
			network.join_lan(argument.get_slice("=", 1) if "=" in argument else "127.0.0.1")
			return
	_open(PackedInt32Array([1]))


@rpc("authority", "call_remote", "reliable")
func _open(peers: PackedInt32Array) -> void:
	pilot = Case.new()
	pilot.name = "Case"
	pilot.peer_ids = peers
	pilot.leave_requested.connect(func() -> void: get_tree().quit())
	add_child(pilot)
