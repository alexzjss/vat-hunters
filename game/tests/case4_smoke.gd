extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Motel := preload("res://scripts/cases/motel_case.gd")
const MotelEnvironment := preload("res://scripts/cases/motel_environment.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const SMOKE_TIMEOUT_SECONDS := 35.0

class LobbyProbe extends Node:
	var guest_saw_outcome := false

	@rpc("any_peer", "call_remote", "reliable")
	func confirm_outcome() -> void:
		guest_saw_outcome = true


var game: Main
var lobby_probe: LobbyProbe
var hosting := false
var route := "win"
var online := false
var verified_outcome := false


func _initialize() -> void:
	Motel.Audio.settings_path = "user://audio_case4_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	route = "loss" if "--loss" in args else "win"
	online = "--online" in args
	create_timer(SMOKE_TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("O teste do Caso 4 excedeu o tempo limite."))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Motel.Audio.settings_path):
		DirAccess.remove_absolute(Motel.Audio.settings_path)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	game = MainScene.instantiate() as Main
	root.add_child(game)
	lobby_probe = LobbyProbe.new()
	lobby_probe.name = "LobbyProbe"
	game.add_child(lobby_probe)
	if online:
		var worker_url := args[args.find("--online") + 1]
		if hosting:
			game.network.room_ready.connect(func(code: String) -> void: print("ROOM_CODE=", code))
		game._select_case(3)
		game.network.start_online(worker_url, "" if hosting else args[args.find("--code") + 1], hosting)
	elif hosting:
		game._select_case(3)
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	# O Motel saiu do lobby (o Caso 4 agora é Porto Amaro); o teste o abre pelo id.
	game.network.pair_ready.disconnect(game._on_pair_ready)
	game.network.pair_ready.connect(func(other: int) -> void:
		var pair := PackedInt32Array([1, other])
		game._start_case.rpc_id(other, pair, Motel.CASE_ID, 1)
		game._start_case.call_deferred(pair, Motel.CASE_ID, 1))
	game.network.session_lost.connect(_on_session_lost)
	while game.pilot == null:
		await process_frame
	var case := game.pilot as Motel
	if case == null:
		_fail("A seleção do lobby não abriu o Caso 4.")
		return
	await physics_frame
	if not await _verify_boot(case):
		return
	if hosting:
		if route == "win":
			await _host_win(case)
		else:
			_host_loss(case)
	while case.outcome == 0:
		await process_frame
	var expected := 1 if route == "win" else -1
	await process_frame
	await process_frame
	if case.outcome != expected or not case.finish.visible:
		_fail("Vitória/derrota do Caso 4 não sincronizou.")
		return
	if expected == 1 and (not case._clues_complete() or case.circle_steps != Motel.CIRCLE_STEPS or not case.finish_message.text.contains("VF-17")):
		_fail("Pistas, círculo ou desfecho VF-17 não foram registrados no dossiê.")
		return
	if case.collector.visible or case.motel.reflection_nodes.any(func(node: MeshInstance3D) -> bool: return node.visible):
		_fail("O Colecionador e os reflexos devem desaparecer no encerramento.")
		return
	verified_outcome = true
	print("CASE4 PASS: ", "host" if hosting else "guest", " / ", route, " / ", "WebRTC" if online else "ENet")
	if hosting:
		while not lobby_probe.guest_saw_outcome:
			await process_frame
		case.hud.finish_back.pressed.emit()
	else:
		lobby_probe.confirm_outcome.rpc_id(1)
	while game.pilot != null:
		await process_frame
	print("CASE4 LOBBY PASS: ", "host" if hosting else "guest")
	await create_timer(0.2).timeout
	quit()


func _verify_boot(case: Motel) -> bool:
	if case.peer_ids.size() != 2 or case.local_hunter == null or not case.local_hunter.camera.current:
		_fail("O Caso 4 não iniciou com dois caçadores e câmera local.")
		return false
	if case.motel.reflection_nodes.size() != 5 or case.motel.trail_nodes.size() != 5 or case.motel.circle_segments.size() != Motel.CIRCLE_STEPS:
		_fail("O motel modular não criou espelhos, rastro UV e segmentos do círculo.")
		return false
	if not case.motel.reflection_nodes[0].visible or case.collector.visible:
		_fail("O Colecionador deve começar invisível no mundo e visível só pelo espelho ativo.")
		return false
	if case.local_hunter.equipment_view.items.size() < Equipment.RITUAL_CHALK_SLOT:
		_fail("A mão em primeira pessoa deve ter lanterna UV e giz ritual.")
		return false
	if case.local_hunter.equipment_view.items[Equipment.UV_FLASHLIGHT_SLOT - 1].find_child("Lens", true, false) == null \
			or case.local_hunter.equipment_view.items[Equipment.RITUAL_CHALK_SLOT - 1].find_child("ChalkStick", true, false) == null:
		_fail("Lanterna UV e giz ritual precisam de props 3D próprios.")
		return false
	case._update_hud()
	if not case.journal.text.contains("O Colecionador de Espelhos") or not case.journal.text.contains("porta-malas"):
		_fail("O diário inicial do motel não apresenta o caso e o objetivo.")
		return false
	if root.multiplayer.is_server():
		var id := root.multiplayer.get_unique_id()
		var health_before: int = case.health[id]
		case.collector_ai.teleport_left = 99.0
		case.collector_ai.state = Motel.CollectorAI.State.LURKING
		case.collector.position = case.local_hunter.position + Vector3(1.4, 0, 0)
		for frame in range(5):
			await physics_frame
		if case.collector_ai.state == Motel.CollectorAI.State.MANIFEST or case.health[id] != health_before:
			_fail("O Colecionador não pode perseguir nem causar dano antes das pistas.")
			return false
		case.collector_ai.teleport_left = 0.2
		case.collector.position = MotelEnvironment.MIRROR_ANCHORS[case.collector_ai.mirror_index]
	return true


func _host_win(case: Motel) -> void:
	for target in [0, 1, 2]:
		await _interact(case, target, 1)
		if not case.clues_checked[target]:
			_fail("Pista %d não foi registrada no host." % target)
			return
		await process_frame
	await _interact(case, 3, 1)
	if not case.gear_unlocked or case.motel.uv_world_flashlight.visible or case.motel.world_chalk.visible:
		_fail("O porta-malas não liberou lanterna UV e giz.")
		return
	# Prove the UV beam reveals the office-mirror trail and exposes the creature before scripting the trap.
	case._set_light_mode(Motel.LIGHT_UV)
	case.collector_ai.mirror_index = 4
	case.collector.position = MotelEnvironment.MIRROR_ANCHORS[4]
	await _aim_hunter_at(case, MotelEnvironment.MIRROR_ANCHORS[4] + Vector3.UP * 0.05)
	case._update_uv_exposure(0.1)
	if case.trail_until[4] <= 0.0 or case.trail_mask == 0:
		_fail("A lanterna UV não revelou o rastro do espelho do escritório.")
		return
	await _aim_hunter_at(case, case.collector.global_position + Vector3.UP * 0.7)
	case._update_uv_exposure(0.1)
	if case.collector_ai.uv_hold <= 0.0:
		_fail("A lanterna UV não expôs o Colecionador no mundo.")
		return
	# The hunter pockets the UV light before drawing, just as a player does.
	case._select_kit(Equipment.RITUAL_CHALK_SLOT)
	# Force one authentic courtyard crossing: the office mirror anchor is inside the binding circle.
	case.collector_ai.uv_hold = 0.0
	case.collector_corporeal = false
	case.collector.hide()
	case.collector.position = MotelEnvironment.MIRROR_ANCHORS[4]
	case.collector_ai.mirror_index = 4
	case.collector_ai.teleport_left = 99.0
	case.collector_ai.state = Motel.CollectorAI.State.LURKING
	for i in range(4):
		if i == 3:
			case.collector.position = MotelEnvironment.MIRROR_ANCHORS[4]
			case.collector_ai.state = Motel.CollectorAI.State.LURKING
			case.collector_ai.target = 0
		await _interact(case, 4, Equipment.RITUAL_CHALK_SLOT)
	if case.circle_steps != Motel.CIRCLE_STEPS or case.collector_ai.state != Motel.CollectorAI.State.TRAPPED:
		_fail("O círculo completo não prendeu o Colecionador no espelho do escritório.")
		return
	for i in range(3):
		await physics_frame
	if not case.collector.visible:
		_fail("O Colecionador preso deve ficar corporal dentro do círculo.")
		return
	case._set_light_mode(Motel.LIGHT_UV)
	await _interact_at(case, case.collector.global_position + Vector3.UP * 0.65, Equipment.UV_FLASHLIGHT_SLOT)


func _host_loss(case: Motel) -> void:
	for id in case.peer_ids:
		for i in range(4):
			case._damage_hunter(id, 25)


func _interact(case: Motel, target: int, slot: int) -> void:
	await _interact_at(case, MotelEnvironment.TARGETS[target], slot)


func _aim_hunter_at(case: Motel, target: Vector3) -> void:
	var hunter = case.hunters[1]
	hunter.position = target + Vector3(0.0, 0.0, 2.4)
	hunter.position.y = 0.05
	await physics_frame
	var direction: Vector3 = (target - hunter.head.global_position).normalized()
	hunter.rotation.y = atan2(-direction.x, -direction.z)
	hunter.head.rotation.x = asin(clampf(direction.y, -1.0, 1.0))
	await physics_frame


func _interact_at(case: Motel, target: Vector3, slot: int) -> void:
	var hunter = case.hunters[1]
	var side := Vector3(0.0, 0.0, 1.35)
	if target.x > 5.0:
		side = Vector3(-1.25, 0.0, 0.8)
	elif target.x < -8.0:
		side = Vector3(1.25, 0.0, 0.8)
	hunter.position = target + side
	hunter.position.y = 0.05
	await physics_frame
	var origin: Vector3 = hunter.head.global_position
	var aim := (target - origin).normalized()
	if hunter.is_local:
		case._select_kit(slot)
		hunter.rotation.y = atan2(-aim.x, -aim.z)
		hunter.head.rotation.x = asin(clampf(aim.y, -1.0, 1.0))
		await physics_frame
		if slot in [Equipment.RITUAL_CHALK_SLOT, Equipment.UV_FLASHLIGHT_SLOT]:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			if slot == Equipment.UV_FLASHLIGHT_SLOT:
				case._set_light_mode(Motel.LIGHT_OFF)
				case._unhandled_input(click)
				if not case.local_hunter.uv_lamp.visible:
					_fail("O primeiro clique com a UV apagada deve acender a lanterna.")
					return
			case._unhandled_input(click)
		else:
			case._handle_action(1, 0, slot, aim)
	else:
		case._handle_action(1, 0, slot, aim)
	await process_frame


func _on_session_lost(message: String) -> void:
	if not verified_outcome:
		_fail("Sessão perdida: " + message)


func _fail(message: String) -> void:
	printerr("CASE4 FAIL: " + message)
	quit(1)
