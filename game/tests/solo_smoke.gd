extends SceneTree

const Progress := preload("res://scripts/progress.gd")
const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const Solver := preload("res://tests/sheet_solver.gd")
const SMOKE_TIMEOUT_SECONDS := 55.0

var game: Main
var route := "win"
var verified_outcome := false


func _initialize() -> void:
	# O teste não pode marcar casos como resolvidos no progresso de quem joga.
	Progress.path = "user://progress_solo_smoke_%d.cfg" % OS.get_process_id()
	Pilot.Audio.settings_path = "user://audio_solo_smoke_%d.cfg" % OS.get_process_id()
	route = "loss" if "--loss" in OS.get_cmdline_user_args() else "win"
	create_timer(SMOKE_TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("O teste solo excedeu o tempo limite."))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Pilot.Audio.settings_path):
		DirAccess.remove_absolute(Pilot.Audio.settings_path)


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.fixed_seed = 0
	game.cinematics = false
	var solo_button: Button = null
	for button: Button in game.lobby.find_children("*", "Button", true, false):
		if button.text == "Começar caçada":
			solo_button = button
	if solo_button == null:
		_fail("O lobby não apresenta o botão de caçada solo.")
		return
	# Regressão: uma LAN prévia não pode impedir o solo offline.
	game._select_case(0)
	game.network.host_lan()
	await process_frame
	solo_button.pressed.emit()
	while game.pilot == null:
		await process_frame
	var pilot: Pilot = game.pilot as Pilot
	await physics_frame
	if pilot.peer_ids.size() != 1 or pilot.hunters.size() != 1 or pilot.local_hunter == null or pilot.arrival == null or not pilot.arrival.camera.current:
		_fail("A caçada solo não iniciou com um único caçador local.")
		return
	var peer := root.multiplayer.multiplayer_peer
	if peer != null and not peer is OfflineMultiplayerPeer:
		_fail("A caçada solo não pode abrir conexão de rede.")
		return
	if game.lobby.visible or game.network.occupied:
		_fail("O lobby deve ceder lugar ao caso sem ocupar a rede.")
		return
	if not root.multiplayer.is_server() or root.multiplayer.get_unique_id() != 1:
		_fail("O solo depois da LAN precisa restaurar a autoridade local offline.")
		return
	pilot._end_intro()
	pilot.moments_enabled = false
	pilot.hold_scale = 0.0
	pilot.burn_seconds = 0.0
	pilot._update_hud()
	if pilot.hud.finish.visible or pilot.journal_panel.visible or pilot.pause_menu.visible:
		_fail("Os painéis do dossiê devem iniciar fechados no solo.")
		return
	if pilot.notice.is_empty():
		_fail("A chegada ao caso não apresentou o aviso inicial.")
		return
	print("SOLO BOOT PASS: lobby button, single local hunter, no network peer")

	if not _verify_drifted_aim(pilot):
		return

	if not await _verify_second_wind(pilot):
		return
	if route == "loss":
		if not await _verify_solo_defeat(pilot):
			return
	else:
		if not await _verify_investigation_and_ritual(pilot):
			return
	var expected := 1 if route == "win" else -1
	while pilot.outcome == 0:
		await process_frame
	if pilot.outcome != expected or not pilot.finish.visible or (expected == 1 and pilot.grave_stage != 3):
		_fail("O resultado do caso solo não corresponde ao roteiro.")
		return
	if expected == -1 and pilot.finish_message.text != Pilot.DEFEAT_SOLO:
		_fail("A derrota solo deve usar o texto de um único caçador.")
		return
	verified_outcome = true
	print("PILOT SOLO PASS: ", route)
	var back: Button = pilot.hud.finish_back
	back.pressed.emit()
	while game.pilot != null:
		await process_frame
	await process_frame
	if not game.lobby.visible or game.network.occupied:
		_fail("O lobby não foi restaurado após a caçada solo.")
		return
	print("LOBBY SOLO PASS")
	await create_timer(0.25).timeout
	quit()


## Regressão: depois de muito olhar com o mouse, a base do caçador acumula erro e a
## mira deixa de ter comprimento 1; o clique não pode parar de funcionar por isso.
func _verify_drifted_aim(pilot: Pilot) -> bool:
	var id := root.multiplayer.get_unique_id()
	var hunter: Pilot.Hunter = pilot.local_hunter
	var basis_before := hunter.head.basis
	var bag: Array = pilot.loadout.get(id, []).duplicate()
	var kit_before := pilot.kit
	pilot.loadout[id] = [3]
	pilot.kit = 3
	pilot.cooldown[id] = 0.0
	hunter.head.basis = basis_before.scaled(Vector3.ONE * 0.9999)
	var swings := [0]
	var count := func(_slot: int) -> void: swings[0] += 1
	hunter.weapon_fired.connect(count)
	pilot._send_action(1)
	hunter.weapon_fired.disconnect(count)
	hunter.head.basis = basis_before
	pilot.loadout[id] = bag
	pilot.kit = kit_before
	pilot.cooldown[id] = 0.0
	if swings[0] != 1:
		_fail("Uma mira com erro de arredondamento não pode ser descartada.")
		return false
	print("SOLO AIM DRIFT PASS")
	return true


func _verify_second_wind(pilot: Pilot) -> bool:
	var id := root.multiplayer.get_unique_id()
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(0, 0.05, 13.4))
	await physics_frame
	pilot.health[id] = 25
	_charge_from(pilot, pilot.local_hunter.position + Vector3.UP * 1.2)
	var frames := 0
	while pilot.health[id] == 25 and frames < 400:
		frames += 1
		await physics_frame
	for frame in range(4):
		await physics_frame
	if pilot.health[id] != 50 or not pilot._solo() or pilot.second_wind:
		_fail("O segundo fôlego não levantou o caçador solo ao cair.")
		return false
	if pilot.local_hunter.downed or pilot.outcome != 0:
		_fail("O segundo fôlego não pode derrubar o caçador nem encerrar o caso.")
		return false
	if pilot.notice != Pilot.SECOND_WIND_NOTICE:
		_fail("O segundo fôlego não avisou o caçador.")
		return false
	print("SECOND WIND PASS: solo hunter back on their feet once")
	pilot.attack_timer = 5.0
	pilot.ghost.position = pilot.ghost_spawn
	pilot.ghost_ai.vanish()
	pilot._sync_apparition()
	return true


func _verify_solo_defeat(pilot: Pilot) -> bool:
	var id := root.multiplayer.get_unique_id()
	pilot.health[id] = 25
	_charge_from(pilot, pilot.local_hunter.position + Vector3.UP * 1.2)
	var frames := 0
	while pilot.outcome == 0 and frames < 400:
		frames += 1
		await physics_frame
	if pilot.outcome != -1:
		_fail("Sem segundo fôlego, a queda do caçador solo deve encerrar o caso.")
		return false
	print("SOLO DEFEAT PASS: no second wind left")
	return true


func _verify_investigation_and_ritual(pilot: Pilot) -> bool:
	var right: int = pilot.FIRST_GRAVE_TARGET + pilot.vale.layout.correct
	var grave: Vector3 = pilot.targets[right]
	var grave_stand := _stand_for(pilot, right)
	await _interact_at(pilot, grave, grave_stand, 1)
	if pilot.grave_stage != 0 or pilot.notice != pilot.GRAVE_LOCKED:
		_fail("A cova solo deve continuar trancada antes das provas.")
		return false
	for index in range(9):
		await _interact_at(pilot, pilot.targets[index], _stand_for(pilot, index), 1)
		if index % 3 == 2:
			Solver.solve(pilot, root.multiplayer.get_unique_id(), index / 3 + 1)
	if not pilot._grave_found() or not pilot.vale.gate_open[0] or not pilot.vale.gate_open[1]:
		_fail("As três etapas solo não foram reunidas.")
		return false
	print("SOLO CLUES PASS: nine proofs read, three sheets checked and both gates opened")
	pilot.hud.close_document()
	var id := root.multiplayer.get_unique_id()
	# O porta-malas monta a carga solo: leitor, sal e gasolina cabem no limite de três itens.
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(Pilot.Farm.TRUNK.x, 0.04, Pilot.Farm.TRUNK.z + 1.4))
	await physics_frame
	pilot._apply_loadout(id, [1, 4, 5])
	if pilot.loadout.get(id, []) != [1, 4, 5] or pilot.supplies[id][1] != Pilot.SALT_STOCK or pilot.supplies[id][2] != 1:
		_fail("O porta-malas não montou a carga solo.")
		return false
	print("SOLO TRUNK PASS: solo loadout carries salt and fuel")
	if not _verify_item_wheel(pilot):
		return false
	await _interact_at(pilot, grave, grave_stand, 1)
	if pilot.grave_stage != 1:
		_fail("Expor os ossos falhou no solo.")
		return false
	await _interact_at(pilot, grave, grave_stand, 5)
	if pilot.grave_stage != 1:
		_fail("O fogo ignorou a etapa do sal no solo.")
		return false
	await _interact_at(pilot, grave, grave_stand, 4)
	if pilot.grave_stage != 2:
		_fail("O sal não avançou o ritual no solo.")
		return false
	if pilot.supplies[id][1] != Pilot.SALT_STOCK - 1:
		_fail("O sal deve ser consumido no ritual solo.")
		return false
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(Pilot.Farm.TRUNK.x, 0.04, Pilot.Farm.TRUNK.z + 1.4))
	await physics_frame
	pilot._apply_loadout(id, [1, 4, 5])
	if pilot.supplies[id][1] != Pilot.SALT_STOCK:
		_fail("O porta-malas não reabasteceu o sal do caçador solo.")
		return false
	await _interact_at(pilot, grave, grave_stand, 5)
	if pilot.grave_stage != 3:
		_fail("O fogo não concluiu o ritual no solo.")
		return false
	print("SOLO RITUAL PASS: salt then fire at the grave")
	return true


## Segurar Q, apontar e soltar empunha o item; cancelar não troca nada.
func _verify_item_wheel(pilot: Pilot) -> bool:
	var wheel = pilot.hud.wheel
	if wheel.visible or pilot.kit != 1:
		_fail("A roda deve começar fechada com o primeiro item na mão.")
		return false
	_wheel_key(true)
	if not wheel.visible or wheel.entries.size() != 3:
		_fail("Segurar Q deve abrir a roda com os três itens da carga.")
		return false
	var yaw := pilot.local_hunter.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(70, 40)
	root.push_input(motion, true)
	if pilot.local_hunter.rotation.y != yaw or wheel.selected_slot() != 4:
		_fail("Com a roda aberta o mouse escolhe o item sem girar o caçador.")
		return false
	_wheel_key(false)
	if wheel.visible or pilot.kit != 4:
		_fail("Soltar Q deve empunhar o item apontado.")
		return false
	_wheel_key(true)
	var cancel := InputEventAction.new()
	cancel.action = &"journal"
	cancel.pressed = true
	root.push_input(cancel, true)
	if wheel.visible or pilot.kit != 4 or not pilot.journal_panel.visible:
		_fail("Abrir o diário deve fechar a roda sem trocar de item.")
		return false
	pilot._set_journal_open(false)
	print("ITEM WHEEL PASS: hold Q, point, release; journal cancels")
	return true


func _wheel_key(pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.keycode = KEY_Q
	key.pressed = pressed
	root.push_input(key, true)


## Ponto livre de onde o alvo é selecionado pela mira.
func _stand_for(pilot: Pilot, index: int) -> Vector3:
	var target: Vector3 = pilot.targets[index]
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	for radius: float in [1.5, 1.2, 1.8, 2.1, 0.9]:
		for i in range(16):
			var angle := PI * 0.5 - i * TAU / 16.0 if i % 2 == 0 else PI * 0.5 + i * TAU / 16.0
			var at := Vector3(target.x + cos(angle) * radius, 0.04, target.z + sin(angle) * radius)
			var ground := Pilot.Farm.terrain_height(at.x, at.z)
			query.transform.origin = Vector3(at.x, ground + 1.15, at.z)
			if not pilot.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				continue
			var eye := Vector3(at.x, ground + 0.04 + Pilot.Hunter.EYE_HEIGHT, at.z)
			if pilot._target_at(eye, eye.direction_to(target)) == index:
				return at
	_fail("Sem posição para interagir com o alvo %d." % index)
	return Vector3(target.x, 0.04, target.z + 1.7)


func _near_target(target: Vector3, x_offset: float, z_offset: float) -> Vector3:
	return Vector3(target.x + x_offset, 0.04, target.z + z_offset)


func _charge_from(pilot: Pilot, at: Vector3) -> void:
	pilot.ghost.position = at
	pilot.attack_timer = 0.0
	pilot.ghost_ai.charge()
	pilot._sync_apparition()


func _interact_at(pilot: Pilot, target: Vector3, at: Vector3, slot: int) -> void:
	pilot.local_hunter.position = Pilot.Farm.grounded(at)
	await physics_frame
	var aim := pilot.local_hunter.head.global_position.direction_to(target)
	if slot in [4, 5]:
		pilot.kit = slot
		pilot.local_hunter.equipment_view.select_slot(slot)
		pilot.local_hunter.rotation.y = atan2(-aim.x, -aim.z)
		pilot.local_hunter.head.rotation.x = asin(aim.y)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		pilot._unhandled_input(click)
	else:
		pilot._handle_action(root.multiplayer.get_unique_id(), 0, slot, aim)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
