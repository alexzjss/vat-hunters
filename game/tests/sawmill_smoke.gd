extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const SawmillCase := preload("res://scripts/sawmill_case.gd")
const Sawmill := preload("res://scripts/sawmill.gd")
const Flare := preload("res://scripts/flare.gd")
const TIMEOUT_SECONDS := 70.0

var game: Main
var hosting := false
var online := false
var route := "win"
var verified := false


func _initialize() -> void:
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
	if pilot.local_hunter.equipment_view.items.size() != SawmillCase.FLARE_SLOT or pilot.hud.find_children("*", "Label", true, false).is_empty():
		_fail("O equipamento do Caso 2 não inclui o sétimo slot.")
		return
	if SawmillCase.Equipment.ITEM_ASSETS[SawmillCase.FLARE_SLOT - 1] != "flare":
		_fail("O item novo não está registrado no slot 7.")
		return
	pilot._select_kit(SawmillCase.FLARE_SLOT)
	await create_timer(0.24).timeout
	if pilot.kit != SawmillCase.FLARE_SLOT or not pilot.local_hunter.equipment_view.items[SawmillCase.FLARE_SLOT - 1].visible:
		_fail("O sinalizador não pode ser empunhado no slot 7.")
		return
	pilot._select_kit(1)
	if pilot._target_at(pilot.local_hunter.head.global_position, Vector3.FORWARD) != -1:
		_fail("O detector de alvos aceitou uma direção vazia.")
		return
	var wall_eye := Sawmill.grounded(Vector3(26.5, SawmillCase.Hunter.EYE_HEIGHT, -16.4))
	var wall_spawn := pilot._flare_spawn_point(wall_eye, Vector3.BACK)
	if wall_spawn.z >= -16.24:
		_fail("O sinalizador nasce dentro da parede do escritório em arremesso rente.")
		return
	if hosting:
		if route == "loss":
			await _host_loss(pilot)
		else:
			await _host_win(pilot)
	else:
		pilot.pose_sync_enabled = false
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
	verified = true
	print("SAWMILL PASS: ", "host" if hosting else "guest", " / ", route, " / ", "WebRTC" if online else "ENet")
	quit()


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
	var guest_origin := guest.position + Vector3.UP * SawmillCase.Hunter.EYE_HEIGHT
	var guest_aim := guest_origin.direction_to(Sawmill.mill_clue()).normalized()
	pilot._handle_action(guest_id, 0, 1, guest_aim)
	if not pilot._grave_found():
		_fail("As pistas compartilhadas não desbloquearam o ritual.")
		return

	# O sinalizador do host fica longe no início; o do convidado revela a criatura. Depois ambos iluminam,
	# cobrindo o caso em que a luz do próprio atacante foi criada antes da luz cooperativa.
	pilot.ghost.position = Sawmill.grounded(Vector3(-38.0, 1.2, -39.0))
	pilot.ghost_ai.charge()
	pilot._sync_apparition()
	pilot.local_hunter.position = Sawmill.grounded(Vector3(-42.5, 0.04, -36.8))
	guest.position = Sawmill.grounded(Vector3(-42.0, 0.04, -36.0))
	await physics_frame
	var host_throw_origin := pilot.local_hunter.head.global_position
	var host_throw_aim := host_throw_origin.direction_to(pilot.ghost.position + Vector3.UP * 0.4).normalized()
	pilot._handle_action(host_id, 4, SawmillCase.FLARE_SLOT, host_throw_aim)
	if pilot.flares.is_empty():
		_fail("O arremesso não criou o sinalizador autoritativo.")
		return
	var host_flare := _flare_from(pilot, host_id)
	for frame in range(40):
		await physics_frame
		if host_flare.resting:
			break
	host_flare.position = pilot.ghost.position + Vector3(20.0, 0.0, 0.0)
	host_flare.resting = true

	var throw_origin := guest.position + Vector3.UP * SawmillCase.Hunter.EYE_HEIGHT
	var throw_aim := throw_origin.direction_to(pilot.ghost.position + Vector3.UP * 0.4).normalized()
	pilot._handle_action(guest_id, 4, SawmillCase.FLARE_SLOT, throw_aim)
	var thrown := _flare_from(pilot, guest_id)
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
	pilot.ghost_ai.charge()
	pilot._sync_apparition()
	var guest_shot_origin := guest.position + Vector3.UP * SawmillCase.Hunter.EYE_HEIGHT
	var guest_shot_aim := guest_shot_origin.direction_to(pilot.ghost.global_position).normalized()
	pilot._handle_action(guest_id, 1, 2, guest_shot_aim)
	if pilot.ghost_dispersed:
		_fail("O mesmo caçador conseguiu segurar a luz e dispersar a criatura.")
		return

	host_flare.position = pilot.ghost.position + Vector3(-0.8, -0.7, -0.4)
	await physics_frame
	var shot_origin := pilot.local_hunter.head.global_position
	var shot_aim := shot_origin.direction_to(pilot.ghost.global_position).normalized()
	pilot.ghost_ai.charge()
	pilot._sync_apparition()
	pilot._handle_action(host_id, 1, 2, shot_aim)
	if not pilot.ghost_dispersed:
		_fail("O ataque do segundo caçador não dispersou a criatura iluminada.")
		return

	await _interact(pilot, Sawmill.ritual_heart(), _stand_near(Sawmill.ritual_heart(), 1.2, 1.2), 1)
	if pilot.grave_stage != 1:
		_fail("A tampa da lâmina-mãe não abriu após as pistas.")
		return
	if not _cover_collision_disabled(pilot):
		_fail("A tampa do poço mantém colisão invisível depois de aberta.")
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


func _cover_collision_disabled(pilot: SawmillCase) -> bool:
	for node in pilot.farm.grave_cover.find_children("*", "CollisionShape3D", true, false):
		if not (node as CollisionShape3D).disabled:
			return false
	return true


func _flare_from(pilot: SawmillCase, owner_id: int) -> Flare:
	for flare: Flare in pilot.flares.values():
		if flare.owner_id == owner_id:
			return flare
	return null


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
