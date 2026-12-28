extends SceneTree

const Progress := preload("res://scripts/progress.gd")
const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const SawmillCase := preload("res://scripts/sawmill_case.gd")
const Sawmill := preload("res://scripts/sawmill.gd")
const SawmillEnvironmentScene := preload("res://scenes/vale_da_serraria.tscn")
const Flare := preload("res://scripts/flare.gd")
const TIMEOUT_SECONDS := 70.0

var game: Main
var hosting := false
var online := false
var route := "win"
var verified := false


func _initialize() -> void:
	# O teste não pode marcar casos como resolvidos no progresso de quem joga.
	Progress.path = "user://progress_sawmill_smoke_%d.cfg" % OS.get_process_id()
	SawmillCase.Audio.settings_path = "user://audio_sawmill_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	online = "--online" in args
	route = "loss" if "--loss" in args else "win"
	create_timer(TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("O smoke do Caso 2 excedeu o tempo limite."))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(SawmillCase.Audio.settings_path):
		DirAccess.remove_absolute(SawmillCase.Audio.settings_path)


func _run() -> void:
	var sawmill_environment := SawmillEnvironmentScene.instantiate()
	root.add_child(sawmill_environment)
	await process_frame
	await physics_frame
	for node_name in ["SculptedGround", "Forest", "MountainLandscape", "SawmillCC0Props", "TerrainDetail"]:
		if sawmill_environment.get_node_or_null(node_name) == null:
			_fail("Vale da Serraria sem " + node_name)
			return
	if sawmill_environment.get_node("SawmillCC0Props").get_child_count() < 7:
		_fail("Props CC0 da serraria não carregaram.")
		return
	sawmill_environment.queue_free()
	print("SAWMILL ENVIRONMENT PASS: terrain, forest, shed props and modular scene loaded")
	game = MainScene.instantiate() as Main
	root.add_child(game)
	await process_frame
	game.case_selector.selected = 1
	if online:
		var args := OS.get_cmdline_user_args()
		var url := args[args.find("--online") + 1]
		if hosting:
			game.network.room_ready.connect(func(code: String) -> void: print("ROOM_CODE=", code))
		game.network.start_online(url, "" if hosting else args[args.find("--code") + 1], hosting)
	elif hosting:
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as SawmillCase
	if pilot == null:
		_fail("O lobby não abriu a cena modular do Caso 2.")
		return
	await physics_frame
	if pilot.peer_ids.size() != 2 or pilot.local_hunter == null or not pilot.local_hunter.camera.current:
		_fail("O Caso 2 não iniciou com dois caçadores e câmera local.")
		return
	if pilot.farm == null or pilot.farm.find_child("SawmillFogBank_1", true, false) == null:
		_fail("A serraria não criou a névoa densa.")
		return
	if pilot.local_hunter.equipment_view.items.size() < SawmillCase.FLARE_SLOT or pilot.hud.find_children("*", "Label", true, false).is_empty():
		_fail("O equipamento do Caso 2 não inclui o slot do sinalizador.")
		return
	if SawmillCase.Equipment.ITEM_ASSETS[SawmillCase.FLARE_SLOT - 1] != "flare":
		_fail("O item novo não está registrado no slot do sinalizador.")
		return
	pilot._select_kit(SawmillCase.FLARE_SLOT)
	await create_timer(0.24).timeout
	if pilot.kit != SawmillCase.FLARE_SLOT or not pilot.local_hunter.equipment_view.items[SawmillCase.FLARE_SLOT - 1].visible:
		_fail("O sinalizador não pode ser empunhado no slot do sinalizador.")
		return
	pilot._select_kit(1)
	if pilot._target_at(pilot.local_hunter.head.global_position, Vector3.FORWARD) != -1:
		_fail("O detector de alvos aceitou uma direção vazia.")
		return
	# O passeio do convidado é local: sem isto, a posição enviada por ele desfaz a que o host testa.
	if not hosting:
		pilot.pose_sync_enabled = false
	if not await _walks_into_office(pilot):
		_fail("O caçador não consegue entrar no escritório andando.")
		return
	if hosting:
		if route == "loss":
			await _host_loss(pilot)
		else:
			await _host_win(pilot)
	else:
		await _guest_verify(pilot)
	var expected := 1 if route == "win" else -1
	if pilot.outcome != expected or not pilot.finish.visible or (expected == 1 and pilot.grave_stage != 3):
		_fail("O resultado do Caso 2 não foi sincronizado.")
		return
	pilot._update_hud()
	var ending := "A lâmina-mãe tinha o selo VF-17" if expected == 1 else "A serraria voltou a serrar sozinha"
	if not pilot.journal.text.contains(ending):
		_fail("O diário final não registra o desfecho do Caso 2.")
		return
	# Anfitrião e convidado salvam a vitória, cada um no seu computador.
	# process_frame dispara antes dos _process: só no segundo o progresso já foi gravado.
	await process_frame
	await process_frame
	if Progress.solved(SawmillCase.CASE2_ID) != (route == "win"):
		_fail("O progresso do Caso 2 não bate com o resultado.")
		return
	verified = true
	print("SAWMILL PASS: ", "host" if hosting else "guest", " / ", route, " / ", "WebRTC" if online else "ENet")
	quit()


func _walks_into_office(pilot: SawmillCase) -> bool:
	var hunter: SawmillCase.Hunter = pilot.local_hunter
	var spawn := hunter.position
	var center := Sawmill.grounded(Sawmill.OFFICE_CENTER)
	hunter.set_physics_process(false)
	hunter.position = Sawmill.grounded(Vector3(center.x, 0.05, center.z + 4.0))
	hunter.velocity = Vector3.ZERO
	for frame in range(120):
		await physics_frame
		hunter.velocity.x = 0.0
		hunter.velocity.z = -SawmillCase.Hunter.SPEED if hunter.position.z > center.z + 1.0 else 0.0
		hunter.velocity.y = 0.0 if hunter.is_on_floor() else hunter.velocity.y - 17.0 / Engine.physics_ticks_per_second
		hunter.move_and_slide()
	var entered := hunter.position.z < center.z + 1.5
	hunter.position = spawn
	hunter.velocity = Vector3.ZERO
	hunter.set_physics_process(true)
	return entered


func _host_win(pilot: SawmillCase) -> void:
	var host_id := pilot.peer_ids[0]
	var guest_id := pilot.peer_ids[1]
	var guest: SawmillCase.Hunter = pilot.hunters[guest_id]

	# A cova/ritual permanece fechada até as duas pistas.
	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 1)
	if pilot.grave_stage != 0 or pilot.notice != SawmillCase.HEART_LOCKED:
		_fail("O ritual do Caso 2 abriu antes das duas pistas.")
		return
	await _interact(pilot, Sawmill.office_clue(), _stand_near(Sawmill.office_clue(), 0.8, 1.2), 1)
	if not pilot.targets_checked[0]:
		_fail("A pista do escritório não foi registrada pelo host.")
		return

	# O convidado registra a pista do galpão; o host replica a posição e mira pelo contrato de autoridade.
	guest.position = _stand_near(Sawmill.mill_clue(), 0.8, 1.0)
	await physics_frame
	var guest_origin := guest.head.global_position
	var guest_aim := guest_origin.direction_to(Sawmill.mill_clue()).normalized()
	pilot._handle_action(guest_id, 0, 1, guest_aim)
	if not pilot._grave_found():
		_fail("As pistas compartilhadas não desbloquearam o ritual.")
		return

	# Um sinalizador do convidado ilumina a criatura; o host não pode usar a própria luz.
	pilot.ghost.position = Sawmill.grounded(Vector3(-38.0, 1.2, -39.0))
	pilot.ghost_ai.charge()
	pilot._sync_apparition()
	guest.position = Sawmill.grounded(Vector3(-42.0, 0.04, -36.0))
	await physics_frame
	var throw_origin := guest.position + Vector3.UP * SawmillCase.Hunter.EYE_HEIGHT
	var throw_aim := throw_origin.direction_to(pilot.ghost.position + Vector3.UP * 0.4).normalized()
	pilot._handle_action(guest_id, 4, SawmillCase.FLARE_SLOT, throw_aim)
	if pilot.flares.is_empty():
		_fail("O arremesso não criou o sinalizador autoritativo.")
		return
	var thrown := pilot.flares.values()[0] as Flare
	for frame in range(40):
		await physics_frame
		if thrown.resting:
			break
	if not thrown.burning or thrown.light == null or thrown.smoke == null:
		_fail("O sinalizador não acendeu com luz e fumaça.")
		return
	# Em teste, fixe o ponto de queda dentro do raio para verificar a regra de cooperação, não o arremesso balístico.
	thrown.position = pilot.ghost.position + Vector3(1.0, -0.7, 0.5)
	thrown.resting = true
	if pilot._flare_lighting_stalker() == null:
		_fail("O raio da luz vermelha não revelou o Espreitador.")
		return
	# A revelação leva alguns frames para propagar e acumular contraste visual nos dois clientes.
	await create_timer(0.55).timeout
	pilot._handle_action(guest_id, 1, 2, throw_aim)
	if pilot.ghost_dispersed:
		_fail("O mesmo caçador conseguiu segurar a luz e dispersar a criatura.")
		return

	pilot.local_hunter.position = Sawmill.grounded(Vector3(-42.5, 0.04, -36.8))
	await physics_frame
	var shot_origin := pilot.local_hunter.head.global_position
	var shot_aim := shot_origin.direction_to(pilot.ghost.global_position).normalized()
	pilot._handle_action(host_id, 1, 2, shot_aim)
	if not pilot.ghost_dispersed:
		_fail("O ataque do segundo caçador não dispersou a criatura iluminada.")
		return

	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 1)
	if pilot.grave_stage != 1:
		_fail("A tampa da lâmina-mãe não abriu após as pistas.")
		return
	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 5)
	if pilot.grave_stage != 1:
		_fail("O fogo ignorou a etapa do sal no Caso 2.")
		return
	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 4)
	if pilot.grave_stage != 2:
		_fail("O sal não avançou o ritual do coração de névoa.")
		return
	# Sem luz cooperativa a queima é rejeitada.
	thrown.owner_id = host_id
	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 5)
	if pilot.grave_stage != 2 or pilot.outcome != 0:
		_fail("O ritual final aceitou a própria luz do executor.")
		return
	thrown.owner_id = guest_id
	pilot.ghost.position = thrown.position + Vector3(0.5, 1.2, 0.2)
	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 5)


func _host_loss(pilot: SawmillCase) -> void:
	var host_id := pilot.peer_ids[0]
	var guest_id := pilot.peer_ids[1]
	var guest: SawmillCase.Hunter = pilot.hunters[guest_id]
	pilot.local_hunter.position = Sawmill.grounded(Vector3(-42.0, 0.04, -36.0))
	guest.position = Sawmill.grounded(Vector3(-38.0, 0.04, -39.0))
	pilot.health[host_id] = 25
	pilot.health[guest_id] = 25
	await physics_frame
	_charge_at(pilot, pilot.local_hunter.position)
	while pilot.health[host_id] > 0:
		await physics_frame
	if pilot.outcome != 0:
		_fail("Derrubar um caçador encerrou o Caso 2 antes da hora.")
		return
	while pilot.attack_timer > 0.0:
		await physics_frame
	_charge_at(pilot, guest.position)
	while pilot.health[guest_id] > 0:
		await physics_frame


func _charge_at(pilot: SawmillCase, feet: Vector3) -> void:
	pilot.ghost.position = feet + Vector3.UP * SawmillCase.GHOST_EYE_HEIGHT
	pilot.attack_timer = 0.0
	pilot.ghost_ai.charge()
	pilot._sync_apparition()


func _guest_verify(pilot: SawmillCase) -> void:
	if route == "loss":
		while pilot.outcome == 0:
			await process_frame
		return
	while pilot.flares.is_empty():
		await process_frame
	var flare := pilot.flares.values()[0] as Flare
	if not flare.burning or flare.light.omni_range < 6.0 or flare.smoke.amount < 20:
		_fail("O convidado não recebeu luz, raio e fumaça do sinalizador.")
		return
	while not pilot.ghost_dispersed:
		await process_frame
	if pilot.camouflage > 0.35:
		_fail("O convidado não recebeu o estado de revelação/camuflagem.")
		return
	while pilot.outcome == 0:
		await process_frame


func _stand_near(target: Vector3, x_offset: float, z_offset: float) -> Vector3:
	return Sawmill.grounded(Vector3(target.x + x_offset, 0.04, target.z + z_offset))


func _interact(pilot: SawmillCase, target: Vector3, at: Vector3, slot: int) -> void:
	pilot.local_hunter.position = at
	await physics_frame
	var aim := pilot.local_hunter.head.global_position.direction_to(target).normalized()
	pilot.kit = slot
	pilot._handle_action(1, 0, slot, aim)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
