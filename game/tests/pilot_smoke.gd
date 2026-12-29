extends SceneTree

const Progress := preload("res://scripts/progress.gd")
const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const Solver := preload("res://tests/sheet_solver.gd")
const GhostAI := preload("res://scripts/ghost_ai.gd")
const EquipmentView := preload("res://scripts/equipment_view.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const OpenGrass := preload("res://addons/open_grass/open_grass_3d.gd")
const SMOKE_TIMEOUT_SECONDS := 55.0

class LobbyProbe extends Node:
	var guest_saw_outcome := false
	var guest_saw_transition := false
	var valley_pose_seen := false
	var trunk_step := 0

	@rpc("any_peer", "call_remote", "reliable")
	func confirm_outcome() -> void:
		guest_saw_outcome = true

	@rpc("authority", "call_remote", "reliable")
	func confirm_valley_pose() -> void:
		valley_pose_seen = true

	@rpc("any_peer", "call_remote", "reliable")
	func advance_trunk(step: int) -> void:
		trunk_step = step

	@rpc("any_peer", "call_remote", "reliable")
	func confirm_transition() -> void:
		guest_saw_transition = true

var game: Main
var lobby_probe: LobbyProbe
var hosting := false
var route := "win"
var online := false
var verified_outcome := false


func _initialize() -> void:
	# O teste não pode marcar casos como resolvidos no progresso de quem joga.
	Progress.path = "user://progress_pilot_smoke_%d.cfg" % OS.get_process_id()
	Pilot.Audio.settings_path = "user://audio_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	route = "loss" if "--loss" in args else "win"
	online = "--online" in args
	create_timer(SMOKE_TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("O teste excedeu o tempo limite."))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Pilot.Audio.settings_path):
		DirAccess.remove_absolute(Pilot.Audio.settings_path)


func _run() -> void:
	game = MainScene.instantiate() as Main
	root.add_child(game)
	game.fixed_seed = 0
	game.cinematics = false
	lobby_probe = LobbyProbe.new()
	lobby_probe.name = "LobbyProbe"
	game.add_child(lobby_probe)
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
	game.network.session_lost.connect(_on_session_lost)
	# O par se forma no rádio; o anfitrião escolhe no quadro e dá a partida.
	while game.partner == 0:
		await process_frame
	if not game.lobby.board.visible or game.lobby.board.mode != ("host" if hosting else "guest"):
		_fail("Depois do rádio, os dois precisam ver o quadro de casos.")
		return
	if hosting:
		await create_timer(0.5).timeout
		game._start_hunt()
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as Pilot
	await physics_frame
	if pilot.peer_ids.size() != 2 or pilot.local_hunter == null or pilot.arrival == null or not pilot.arrival.camera.current:
		_fail("O caso não iniciou com dois caçadores e uma câmera local.")
		return
	if pilot.intro_left <= 0.0 or pilot.arrival == null or not pilot.arrival.camera.current:
		_fail("O caso deve abrir com a chegada em primeira pessoa.")
		return
	pilot._end_intro()
	# Os sustos roteirizados são testados à parte, no roteiro do anfitrião.
	pilot.moments_enabled = false
	pilot.hold_scale = 0.0
	pilot.burn_seconds = 0.0
	if pilot.arrival != null or pilot.intro_left != 0.0 or not pilot.local_hunter.camera.current or not pilot.hud.visible:
		_fail("Pular a introdução deve liberar o controle.")
		return
	if not _verify_opening(pilot):
		return
	if not await _verify_cursor(pilot):
		return
	var detail := pilot.farm.get_node("TerrainDetail") as Pilot.Farm.Detail
	while not detail.scenery_populated:
		await process_frame
	if not _verify_field_hud(pilot):
		return
	if not _verify_assets(pilot):
		return
	if not _verify_hero_models(pilot):
		return
	if not _verify_character_animation(pilot):
		return
	if not _verify_trunk_collision(pilot):
		return
	if not await _verify_shared_trunk(pilot):
		return
	if not _verify_terrain(pilot):
		return
	if not _verify_valley(pilot):
		return
	if not _verify_scenery_volume(pilot):
		return
	if not await _verify_landmark_entries(pilot):
		return
	if not _verify_prop_collisions(pilot):
		return
	if not _verify_table_collision(pilot):
		return
	pilot.loadout[root.multiplayer.get_unique_id()] = [1, 2, 3, 4, 5, 6]
	pilot._sync_hands()
	if not _verify_equipment(pilot):
		return
	if not _verify_ghost_ai():
		return
	if not _verify_ghost_stage(pilot):
		return
	if not _verify_ghost_light(pilot):
		return
	if not _verify_atmosphere(pilot):
		return
	if not _verify_renderer_setup(pilot):
		return
	if not _verify_art_pass(pilot):
		return
	if not _verify_audio_mix(pilot):
		return
	if not _verify_reader(pilot):
		return
	if not await _verify_valley_pose(pilot):
		return
	if hosting:
		pilot.loadout[1] = [2, 4, 5]
		pilot.loadout[pilot.peer_ids[1]] = [1, 2, 3]
		pilot.supplies[1] = [6, 1, 1, 6]
		pilot.supplies[pilot.peer_ids[1]] = [6, 1, 1, 6]
		pilot._send_state()
		if route == "win" and not _verify_guest_shot_history(pilot):
			return
		await _host_scenario(pilot)
	elif route == "win":
		await _guest_scenario(pilot)
	while pilot.outcome == 0:
		await process_frame
	var expected := 1 if route == "win" else -1
	if pilot.outcome != expected or not pilot.finish.visible or (expected == 1 and (pilot.grave_stage != 3 or not pilot._grave_found())):
		_fail("O resultado do caso ou o diário não foi sincronizado.")
		return
	pilot._update_music(0.6)
	if pilot.music_banish.playing != (expected == 1) or pilot.music_exploration.volume_db > -80.0 or pilot.music_chase.volume_db > -80.0:
		_fail("A trilha não encerrou com o resultado correto.")
		return
	await process_frame
	await process_frame
	if not _verify_ending(pilot, expected):
		return
	verified_outcome = true
	print("PILOT PASS: ", "host" if hosting else "guest", " / ", route, " / ", "WebRTC" if online else "ENet")
	if hosting:
		while not lobby_probe.guest_saw_outcome:
			await process_frame
		var back: Button = pilot.hud.finish_back
		back.pressed.emit()
	else:
		lobby_probe.confirm_outcome.rpc_id(1)
	if route == "win":
		if not await _verify_transition_sync(pilot):
			return
	while game.pilot != null:
		await process_frame
	await process_frame
	var peer := root.multiplayer.multiplayer_peer
	if not game.lobby.visible or game.network.occupied or (peer != null and not peer is OfflineMultiplayerPeer):
		_fail("O lobby não foi restaurado após o encerramento da sessão.")
		return
	print("LOBBY PASS: ", "host" if hosting else "guest", " / ", route)
	await create_timer(0.25).timeout
	quit()


func _verify_transition_sync(pilot: Pilot) -> bool:
	var wait := 0.0
	while pilot.dawn == null and wait < 8.0:
		await process_frame
		wait += 0.02
	if pilot.dawn == null:
		_fail("A volta ao amanhecer não começou após o relatório de vitória.")
		return false
	var dawn := pilot.dawn
	if dawn.camera == null or not dawn.camera.current or dawn.car == null:
		_fail("A volta precisa da câmera dentro do Maverick.")
		return false
	if dawn.seat_index != (0 if hosting else 1):
		_fail("Na volta o anfitrião dirige e o convidado vai no passageiro.")
		return false
	if pilot.finish.visible or pilot.hud.visible:
		_fail("O relatório e o HUD devem sair de cena durante a volta.")
		return false
	var z0: float = dawn.car.position.z
	await create_timer(4.0).timeout
	if dawn.car.position.z <= z0:
		_fail("O Maverick não deixa a fazenda durante a volta.")
		return false
	if hosting:
		var confirm_wait := 0.0
		while not lobby_probe.guest_saw_transition and confirm_wait < 10.0:
			await process_frame
			confirm_wait += 0.02
		if not lobby_probe.guest_saw_transition:
			_fail("O convidado não acompanhou a volta.")
			return false
		dawn.skip.complete()
		await create_timer(0.5).timeout
		print("TRANSITION PASS: dawn return plays in first person; host voted to skip")
		return true
	lobby_probe.confirm_transition.rpc_id(1)
	await create_timer(0.3).timeout
	dawn.skip.complete()
	var end_wait := 0.0
	while game.pilot != null and end_wait < 10.0:
		await process_frame
		end_wait += 0.02
	if game.pilot != null:
		_fail("Os dois seguraram e a volta não terminou no convidado.")
		return false
	print("TRANSITION PASS: guest skipped together with the host")
	return true


func _verify_cursor(pilot: Pilot) -> bool:
	var headless := DisplayServer.get_name() == "headless"
	if not headless and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_fail("O caso não capturou o cursor ao iniciar.")
		return false
	if hosting:
		pilot.holding_revive = true
		pilot.revive_elapsed = 0.5
	pilot.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or pilot.holding_revive or pilot.revive_elapsed != 0.0:
		_fail("Perder o foco deve liberar o cursor e interromper a reanimação.")
		return false
	pilot.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await process_frame
	if not headless and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_fail("Recuperar o foco deve capturar o cursor novamente.")
		return false
	pilot._set_pause_open(true)
	if paused:
		_fail("Esc jamais deve pausar a simulação cooperativa.")
		return false
	var guide := false
	for label: Label in pilot.pause_menu.find_children("*", "Label", true, false):
		if label.text.contains("GUIA RÁPIDO DE CAMPO") or label.text.contains("4+E salgar os ossos"):
			guide = true
	if not guide:
		_fail("O menu Esc deve conter o tutorial conciso em português.")
		return false
	var click_blockers := PackedStringArray()
	for control: Control in pilot.hud._base.find_children("*", "Control", true, false):
		if control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			click_blockers.append(control.name)
	if not click_blockers.is_empty():
		_fail("O HUD não pode engolir cliques: %s" % ", ".join(click_blockers))
		return false
	pilot.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	pilot._unhandled_input(click)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		_fail("O menu aberto deve manter o cursor livre.")
		return false
	pilot._set_pause_open(false)
	pilot.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	pilot._unhandled_input(click)
	if not headless and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_fail("Clicar no jogo deve capturar o cursor novamente.")
		return false
	print("CURSOR PASS: focus loss cancels revive; pause leaves cursor visible" if headless else
		"CURSOR PASS: startup, focus changes, pause overlay and click recapture")
	return true


func _verify_opening(pilot: Pilot) -> bool:
	var lobby_copy := game.lobby.find_children("*", "Label", true, false)
	var has_briefing := false
	for label: Label in lobby_copy:
		if label.text == "Caso piloto: O Peão Sem Nome • Fazenda Vale Frio":
			has_briefing = true
	if game.lobby.board._pins.size() != game.CaseCatalog.CASES.size() or game.lobby.board._pins[0].locked:
		_fail("O quadro de casos perdeu a foto da fazenda.")
		return false
	if Pilot.CASE_ID != "case_01_peao_sem_nome" or not has_briefing or not pilot.notice.contains("maleta"):
		_fail("A abertura não apresenta o caso e o aviso de chegada esperados.")
		return false
	pilot._update_hud()
	var opening := "DIÁRIO DE CAMPO\nO Peão Sem Nome • Fazenda Vale Frio\n\nGeada, de novo. Peguem o equipamento na maleta do porta-malas — cabem 3 itens por caçador. Descubram quem era, como morreu e onde está."
	if pilot.journal.text != opening:
		_fail("O diário inicial não deve revelar pistas nem desfecho.")
		return false
	if pilot.journal_panel.visible or pilot.pause_menu.visible or pilot.finish.visible:
		_fail("Os painéis do dossiê devem iniciar fechados.")
		return false
	return true


func _verify_field_hud(pilot: Pilot) -> bool:
	var hud := pilot.hud
	if hud._damage.visible or not hud.layout.find_children("*", "TextureRect", true, false).is_empty():
		_fail("O HUD deve iniciar sem dano e sem blocos visuais de hotbar.")
		return false
	var last_severity := 0.0
	for hp: int in [75, 50, 25]:
		hud.update_health(hp)
		var severity: float = hud._damage_material.get_shader_parameter(&"severity")
		if not hud._damage.visible or severity <= last_severity:
			_fail("A vinheta deve aumentar à medida que o caçador perde vida.")
			return false
		last_severity = severity
	hud.update_health(0)
	hud.update_field(true, -1.0, 0.0, -1.0, "", "")
	if hud._damage.visible or not hud._vignette.visible:
		_fail("O caçador derrubado deve manter somente a vinheta fria.")
		return false
	pilot._update_hud()
	if hud._damage.visible or hud._vignette.visible:
		_fail("A vida restaurada deve limpar a vinheta.")
		return false
	print("FIELD HUD PASS: no hotbar blocks, progressive damage and cold downed vignette")
	return true


func _verify_ending(pilot: Pilot, expected: int) -> bool:
	var viewport := pilot.hud.layout.get_global_rect()
	var report := pilot.finish.get_global_rect()
	if pilot.pause_menu.visible or not viewport.encloses(report) or not report.encloses(pilot.finish_message.get_global_rect()):
		_fail("O relatório deve caber na tela sem o menu de áudio.")
		return false
	var journal_key := InputEventAction.new()
	journal_key.action = &"journal"
	journal_key.pressed = true
	root.push_input(journal_key, true)
	pilot._update_hud()
	if not pilot.journal_panel.visible:
		_fail("O diário não pode ser aberto no desfecho.")
		return false
	var journal_panel := pilot.journal_panel
	if pilot.finish.get_global_rect().intersects(journal_panel.get_global_rect()):
		_fail("O menu de desfecho sobrepõe o diário de campo.")
		return false
	var hook := "O selo VF-17 aparece em registros de outros três vales."
	if expected == 1:
		var victory := "Fantasma banido. A geada cedeu."
		if not pilot.finish_message.text.begins_with(victory + "\n" + hook) or not pilot.finish_message.text.contains("Nota ") or not pilot.journal.text.ends_with(victory + " " + hook) \
			or not pilot.journal.text.contains("Casarão — folha de pagamento") or not pilot.journal.text.contains("Capela — diário de Margaret") \
			or pilot.journal.text.contains("Queimem os ossos"):
			_fail("O desfecho de vitória perdeu pistas, o banimento ou o gancho do selo.")
			return false
	else:
		var defeat := "Os dois caçadores caíram. A geada não cedeu."
		if pilot.finish_message.text != defeat or not pilot.journal.text.ends_with(defeat) or pilot.journal.text.contains(hook):
			_fail("O diário de derrota não deve revelar o gancho da vitória.")
			return false
	return true


func _verify_assets(pilot: Pilot) -> bool:
	var material := pilot.farm._material(Color.WHITE, "wood")
	if material.albedo_texture == null or not material.normal_enabled or material.roughness_texture == null:
		_fail("As texturas da fazenda não foram carregadas.")
		return false
	if pilot.farm.fire_sound.stream == null or pilot.emf_sound.stream == null or pilot.ghost_sound.stream == null or pilot.local_hunter.steps.size() != 3 or pilot.local_hunter.shot == null or pilot.local_hunter.iron == null:
		_fail("Os sons do caso não foram carregados.")
		return false
	var missing_clip := Pilot.Audio.clip("res://assets/audio/does_not_exist.ogg")
	if missing_clip != null or Pilot.Audio.loop(missing_clip) != null or pilot.farm._texture("res://assets/textures/does_not_exist.jpg") != null:
		_fail("Assets ausentes não devem produzir recursos.")
		return false
	print("ASSETS PASS: audio and textures loaded; missing assets safely skipped")
	var detail := pilot.farm.get_node_or_null("TerrainDetail")
	var grass := pilot.farm.get_node_or_null("TerrainDetail/FieldGrass") as OpenGrass
	if detail == null or grass == null or grass.blade_count() < 1000:
		_fail("A fazenda não gerou a grama instanciada.")
		return false
	var patch := Vector3(4, 0, 9)
	var image := grass.mask.get_image()
	for point: Vector2 in [Vector2(0, 12), Vector2(-8, 1), Vector2(8, -30), Vector2(patch.x, patch.z)]:
		var uv := (point - grass.mask_rect.position) / grass.mask_rect.size
		var pixel := Vector2i((uv * Vector2(image.get_size() - Vector2i.ONE)).round())
		var planted := image.get_pixelv(pixel).r > 0.0
		if planted != (point == Vector2(patch.x, patch.z)):
			_fail("A máscara da grama não separa o campo da estrada e dos interiores.")
			return false
	if absf(grass.height_at(patch.x, patch.z) - Pilot.Farm.terrain_height(patch.x, patch.z)) > 0.01:
		_fail("A grama interativa não acompanha o relevo.")
		return false
	if get_nodes_in_group("open_grass_body").size() != pilot.hunters.size() or grass.flattened_at(patch) != 0.0:
		_fail("Os caçadores não foram registrados na grama ou o campo já contém um rastro inesperado.")
		return false
	grass.flatten_at(patch, 1.3)
	if grass.flattened_at(patch) <= 0.0:
		_fail("A grama não registrou o rastro.")
		return false
	grass.clear_trails()
	print("OPENGRASS PASS: terrain heights, road and interior masks, two bodies and trail")
	var assets := {}
	for child in detail.get_children():
		if child.has_meta("asset") and child.get_child_count() > 0:
			assets[child.get_meta("asset")] = true
	for asset in ["pine_sapling_small", "wooden_crate_02", "rock_09", "dry_branches_medium_01", "fern_02",
			"rock_moss_set_01", "tree_stump_01", "shrub_04", "dead_tree_trunk_02", "moss_01", "rock_moss_set_02"]:
		if not assets.has(asset):
			_fail("Modelo GLB do exterior ausente: " + asset)
			return false
	if assets.size() != 11:
		_fail("Os modelos GLB da fazenda não foram carregados.")
		return false
	print("TERRAIN PASS: instanced grass and eleven GLB assets")
	return true


func _verify_terrain(pilot: Pilot) -> bool:
	var world := pilot.get_world_3d().direct_space_state
	var high := -INF
	var low := INF
	for at: Vector3 in [Vector3(-15.25, 0, 8.1), Vector3(4.5, 0, -10.1), Vector3(13.1, 0, -19.2)]:
		var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at - Vector3.UP * 2.0)
		var hit := world.intersect_ray(query)
		var height := Pilot.Farm.terrain_height(at.x, at.z)
		if hit.is_empty() or absf(hit.position.y - height) > 0.025:
			_fail("A colisão do terreno não acompanha o relevo.")
			return false
		high = maxf(high, height)
		low = minf(low, height)
	if high - low < 0.25:
		_fail("O terreno perdeu o relevo da fazenda.")
		return false
	print("HEIGHTFIELD PASS: sloped ground and collision agree")
	return true


func _verify_valley(pilot: Pilot) -> bool:
	var farm := pilot.farm
	var terrain := pilot.get_world_3d().direct_space_state
	var bridge := Pilot.Farm.Terrain.BRIDGE_CENTER
	var grade := Pilot.Farm.Terrain.road_grade(bridge.y)
	for z: float in [bridge.y - 4.6, bridge.y, bridge.y + 4.6]:
		var at := Vector3(bridge.x, grade, z)
		var hit := terrain.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at - Vector3.UP * 2.0))
		if hit.is_empty() or hit.collider.name != &"CreekBridgeDeck" or absf(hit.position.y - grade - 0.10) > 0.02:
			_fail("O tabuleiro da ponte não está contínuo e acima do riacho.")
			return false
	var creek := Pilot.Farm.terrain_height(bridge.x + 2.24, bridge.y)
	if grade - creek < 0.75 or Pilot.Farm.terrain_height(bridge.x, bridge.y + 5.0) < grade - 0.2:
		_fail("O riacho ou a aproximação da ponte não coincide com o relevo.")
		return false
	var grass := farm.get_node("TerrainDetail/FieldGrass") as OpenGrass
	var mask := grass.mask.get_image()
	for point: Vector2 in [bridge, Vector2(26, -30), Vector2(-20, -30), Vector2(6, -69), Vector2(-27, 3), Vector2(-10.8, -77)]:
		var uv := (point - grass.mask_rect.position) / grass.mask_rect.size
		var pixel := Vector2i((uv * Vector2(mask.get_size() - Vector2i.ONE)).round())
		if mask.get_pixelv(pixel).r > 0.0:
			_fail("A grama invadiu um marco ou caminho do vale.")
			return false
	var point_query := PhysicsPointQueryParameters3D.new()
	point_query.collision_mask = 1
	for at: Vector3 in [Vector3(-78, 0.65, 17), Vector3(78, 0.65, 17), Vector3(7, 0.65, -96), Vector3(7, 0.65, 84)]:
		point_query.position = Pilot.Farm.grounded(at)
		if terrain.intersect_point(point_query).is_empty():
			_fail("O perímetro do vale deixou uma abertura.")
			return false
	var count := 0
	var batches := 0
	var distant_count := 0
	var distant_batches := 0
	var trunks := 0
	for child in farm.get_node("Forest").get_children():
		if child is MultiMeshInstance3D:
			if child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				distant_count += child.multimesh.instance_count
				distant_batches += 1
			else:
				count += child.multimesh.instance_count
				batches += 1
		elif child is StaticBody3D:
			trunks += 1
	if batches != 6 or count < 750 or count > 900 or trunks < 650 or trunks >= count:
		_fail("A floresta expandida perdeu as seis instâncias ou colisões dos troncos.")
		return false
	if distant_batches != batches or distant_count != count:
		_fail("Os lotes distantes não cobrem a mesma floresta que os lotes próximos.")
		return false
	for floor_name: String in ["GeneratorShedFloor", "StableFloor", "TimberSilo"]:
		var mesh := farm.get_node(floor_name) as MeshInstance3D
		point_query.position = mesh.global_position
		if terrain.intersect_point(point_query).is_empty():
			_fail("Falta colisão em " + floor_name)
			return false
	var gate := Pilot.Farm.grounded(Vector3(6, 0.9, -64.29))
	point_query.position = gate
	if not terrain.intersect_point(point_query).is_empty():
		_fail("O portão aberto do cemitério está bloqueado.")
		return false
	print("VALLEY PASS: bridge, creek, terrain mask, fence, six tree batches and landmark collisions")
	return true


func _verify_scenery_volume(pilot: Pilot) -> bool:
	var farm := pilot.farm
	var detail := farm.get_node("TerrainDetail") as Pilot.Farm.Detail
	var tufts := 0
	var grass_variants := {}
	for child in detail.get_children():
		var cluster := child as MultiMeshInstance3D
		if cluster != null and cluster.name.begins_with("Tufts_"):
			tufts += cluster.multimesh.instance_count
			var mesh := cluster.multimesh.mesh as ArrayMesh
			grass_variants[mesh] = true
	for mesh: ArrayMesh in grass_variants:
		var material := mesh.surface_get_material(0) as ShaderMaterial
		for map in ["albedo_map", "normal_map", "arm_map"]:
			if material == null or material.get_shader_parameter(map) == null:
				_fail("A vegetação importada perdeu seus mapas PBR.")
				return false
		var arrays := mesh.surface_get_arrays(0)
		var tangents: Variant = arrays[Mesh.ARRAY_TANGENT]
		if not tangents is PackedFloat32Array or tangents.size() != mesh.surface_get_array_len(0) * 4:
			_fail("A grama importada não tem tangentes para o mapa de normais.")
			return false
	var canopy := farm.get_node_or_null("Forest/DetailCanopy")
	if grass_variants.size() < 6 or canopy == null or canopy.get_child_count() < 12:
		_fail("As variantes CC0 de grama ou a copa detalhada não foram carregadas.")
		return false
	var foliage_materials := _scenery_materials(canopy)
	for child in detail.get_children():
		if child.get_meta("asset", "") == "moss_01":
			foliage_materials.merge(_scenery_materials(child))
	for material_name in ["fir_sapling_twigs", "moss_01"]:
		if foliage_materials.get(material_name) != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			_fail("A folhagem importada perdeu o recorte alfa: " + material_name)
			return false
	if foliage_materials.get("fir_sapling_branches") != BaseMaterial3D.TRANSPARENCY_DISABLED:
		_fail("A madeira do abeto deixou de ser opaca.")
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7142
	var samples := 0
	for batch in detail._tuft_batches(Vector2(-10, 0), rng, 3):
		samples += batch.size()
		for transform: Transform3D in batch:
			var at := transform.origin
			if Pilot.Farm.Terrain.road_distance(at.x, at.z) < 2.09 or detail._in_clearing(Vector2(at.x, at.z)) \
					or not is_equal_approx(at.y, Pilot.Farm.terrain_height(at.x, at.z) - 0.025):
				_fail("Um tufo não acompanha o terreno ou invade a faixa de circulação.")
				return false
	var shingles := 0
	for child in farm.get_children():
		var course := child as MultiMeshInstance3D
		if course != null and course.name.begins_with("RoofShingles_"):
			shingles += course.multimesh.instance_count
	if samples == 0 or tufts < 3000 or shingles < 400:
		_fail("A fazenda não montou as camadas de tufos ou as telhas em relevo.")
		return false
	print("SCENERY PASS: terrain-aligned tufts outside paths and raised roof shingles")
	print("FOLIAGE PASS: meadow tangents, fir and moss cutouts, and opaque fir bark")
	return true


func _scenery_materials(root_node: Node) -> Dictionary:
	var modes := {}
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var instance := child as MeshInstance3D
		for surface in range(instance.mesh.get_surface_count()):
			var material := instance.get_active_material(surface) as StandardMaterial3D
			if material != null:
				modes[material.resource_name] = material.transparency
	return modes


func _verify_landmark_entries(pilot: Pilot) -> bool:
	var walker := CharacterBody3D.new()
	walker.collision_layer = 0
	walker.collision_mask = pilot.local_hunter.collision_mask
	var shape := pilot.local_hunter.find_children("*", "CollisionShape3D", false, false)[0]
	walker.add_child(shape.duplicate())
	pilot.add_child(walker)
	var step := 1.0 / Engine.physics_ticks_per_second
	for start: Vector3 in [Vector3(25.8, 0.01, -27.3), Vector3(-22.38, 0.01, -26.0)]:
		walker.position = Pilot.Farm.grounded(start)
		walker.velocity = Vector3.ZERO
		for frame in range(45):
			await physics_frame
			walker.velocity.z = -2.5
			if not walker.is_on_floor():
				walker.velocity.y -= 17.0 * step
			walker.move_and_slide()
		if walker.position.z > start.z - 1.5 or not walker.is_on_floor():
			walker.queue_free()
			_fail("A soleira do gerador ou do estábulo impede a entrada do caçador.")
			return false
	walker.queue_free()
	print("THRESHOLD PASS: hunter capsule walks into the generator shed and the stable")
	return true


func _verify_valley_pose(pilot: Pilot) -> bool:
	var explore := Pilot.Farm.grounded(Vector3(-49, 0.04, -61))
	var limit := Time.get_ticks_msec() + 6000
	if hosting:
		var remote: Pilot.Hunter = pilot.hunters[pilot.peer_ids[1]]
		var spawn := remote.position
		while remote.position.distance_to(explore) > 0.1 and Time.get_ticks_msec() < limit:
			await process_frame
		if remote.position.distance_to(explore) > 0.1:
			_fail("A posição do convidado dentro do vale não foi sincronizada.")
			return false
		while remote.lamp.visible and Time.get_ticks_msec() < limit:
			await process_frame
		if remote.lamp.visible:
			_fail("O anfitrião não viu a lanterna apagar quando o convidado trocou de item.")
			return false
		lobby_probe.confirm_valley_pose.rpc_id(pilot.peer_ids[1])
		while remote.position.distance_to(spawn) > 0.4 and Time.get_ticks_msec() < limit:
			if remote.position.distance_to(explore) > 0.1:
				_fail("O servidor aceitou uma posição fora do perímetro do vale.")
				return false
			await process_frame
		if remote.position.distance_to(spawn) > 0.4:
			_fail("O convidado não retornou da exploração do vale.")
			return false
	else:
		var hunter := pilot.local_hunter
		var spawn := hunter.position
		hunter.set_physics_process(false)
		hunter.position = explore
		pilot._select_kit(1)
		while not lobby_probe.valley_pose_seen and Time.get_ticks_msec() < limit:
			await process_frame
		if not lobby_probe.valley_pose_seen:
			_fail("O anfitrião não recebeu a posição do convidado no vale.")
			return false
		hunter.position = Pilot.Farm.grounded(Vector3(81, 0.04, 77))
		await create_timer(0.35).timeout
		hunter.position = spawn
		pilot._select_kit(Pilot.Equipment.FLASHLIGHT_SLOT)
		hunter.set_physics_process(true)
	print("VALLEY POSE PASS: ", "host" if hosting else "guest")
	return true


func _verify_prop_collisions(pilot: Pilot) -> bool:
	var world := pilot.get_world_3d().direct_space_state
	var query := PhysicsPointQueryParameters3D.new()
	query.collision_mask = pilot.local_hunter.collision_mask
	var counts := {"pine_sapling_small": 0, "wooden_crate_02": 0}
	for prop in pilot.farm.get_node("TerrainDetail").get_children():
		if not prop.has_meta("asset"):
			continue
		var asset: String = prop.get_meta("asset")
		var bodies := prop.find_children("*", "StaticBody3D", false, false)
		if not counts.has(asset):
			if not bodies.is_empty():
				_fail("A decoração pequena não deve bloquear os caçadores.")
				return false
			continue
		if bodies.size() != 1:
			_fail("O objeto sólido não tem um corpo estático: " + asset)
			return false
		var body := bodies[0] as StaticBody3D
		query.position = body.global_position
		var found := false
		for hit in world.intersect_point(query):
			if hit.collider == body:
				found = true
		if not found:
			_fail("A colisão do objeto não está ativa: " + asset)
			return false
		counts[asset] += 1
	if counts["pine_sapling_small"] != 16 or counts["wooden_crate_02"] != 2:
		_fail("Nem todos os pinheiros e caixotes têm colisão.")
		return false
	for at: Vector3 in [Vector3(3.3, 1, 10.9), Vector3(12.0, 1, -20.0)]:
		query.position = pilot.farm.to_global(Pilot.Farm.grounded(at))
		if world.intersect_point(query).is_empty():
			_fail("O poste de energia não tem colisão ativa.")
			return false
	print("COLLISION PASS: sixteen sapling trunks, two crates and two utility poles")
	return true


func _verify_table_collision(pilot: Pilot) -> bool:
	var interior := pilot.farm.get_node("InteriorProps") as Pilot.Farm.Detail
	for prop in interior.get_children():
		if prop.get_meta("asset", "") != "wooden_table_02":
			continue
		var table := prop as Node3D
		var bounds := interior._mesh_bounds(table, table.transform.affine_inverse())
		var bodies := table.find_children("*", "StaticBody3D", false, false)
		if bodies.size() != 1:
			break
		var body := bodies[0] as StaticBody3D
		var shape := (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
		if not is_equal_approx(body.position.y + shape.size.y * 0.5, bounds.end.y):
			break
		var space := pilot.get_world_3d().direct_space_state
		var query := PhysicsPointQueryParameters3D.new()
		query.collision_mask = pilot.local_hunter.collision_mask
		for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var edge := Vector3(0, bounds.end.y - 0.04, 0) + direction * (bounds.size.dot(direction.abs()) * 0.5)
			for inset: float in [0.01, -0.01]:
				query.position = table.to_global(edge - direction * inset)
				var found := false
				for hit in space.intersect_point(query):
					if hit.collider == body:
						found = true
				if found != (inset > 0.0):
					_fail("A colisão não coincide com a borda do tampo do casarão.")
					return false
		print("TABLE COLLISION PASS: all four tabletop edges match the GLB")
		return true
	_fail("A mesa GLB do casarão não tem colisão no tampo.")
	return false


func _verify_hero_models(pilot: Pilot) -> bool:
	var models := Pilot.HeroModel
	for i in pilot.peer_ids.size():
		var hunter: Pilot.Hunter = pilot.hunters[pilot.peer_ids[i]]
		var model := hunter.avatar.get_node_or_null("hunter_%d" % (i + 1)) as Node3D
		if not _verify_rigged_model(model, 1.82, -0.88) or hunter.avatar.visible == hunter.is_local:
			_fail("O modelo de caçador, rig ou visibilidade local está incorreto.")
			return false
	var ghost := pilot.ghost.get_node_or_null("vengeful_ghost") as Node3D
	if not _verify_rigged_model(ghost, 1.88, -1.2) or pilot.ghost_sound.get_parent() != pilot.ghost:
		_fail("O modelo do fantasma ou a âncora de áudio está incorreto.")
		return false
	var car := pilot.farm.get_node_or_null("maverick_v8_gt") as Node3D
	if car == null or car.get_node_or_null("RearviewPentagram") == null:
		_fail("O Maverick ou o pingente do retrovisor está ausente.")
		return false
	var car_bounds := models.mesh_bounds(car)
	if not is_zero_approx(car_bounds.position.y) or not is_equal_approx(car_bounds.size.z, 4.6) \
			or not car_bounds.get_center().slide(Vector3.UP).is_equal_approx(Pilot.Farm.CAR_ORIGIN):
		_fail("O Maverick não está alinhado à estrada.")
		return false
	var view := pilot.local_hunter.equipment_view
	var shotgun := view.items[1].get_node_or_null("winchester_1200") as Node3D
	if shotgun == null or shotgun.find_children("*", "MeshInstance3D", true, false).is_empty() \
			or not view.muzzle_flash.position.is_equal_approx(view.SHOTGUN_MUZZLE):
		_fail("A Winchester ou o clarão do cano está ausente.")
		return false
	for mesh: MeshInstance3D in shotgun.find_children("*", "MeshInstance3D", true, false):
		if mesh.layers != 2 or mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			_fail("A Winchester não está configurada na camada de primeira pessoa.")
			return false
	var empty := Node3D.new()
	var invalid := models.fit(empty, 0.0, Vector3.AXIS_Y, 1.82, Vector3.ZERO)
	empty.free()
	if invalid or models.load_model("characters/does_not_exist") != null:
		_fail("Modelos heróis vazios ou ausentes devem ser ignorados.")
		return false
	var fallback := Pilot.Hunter.new()
	fallback.avatar_asset = "characters/does_not_exist"
	pilot.add_child(fallback)
	fallback.set_downed(true)
	var capsule := fallback.avatar.get_child(0) as MeshInstance3D
	var fallback_valid := capsule != null and capsule.mesh is CapsuleMesh \
		and is_equal_approx(fallback.avatar.position.y, 0.36) and is_equal_approx(fallback.avatar.rotation.z, PI / 2.0)
	fallback.free()
	if not fallback_valid:
		_fail("O caçador sem modelo não preservou a cápsula ou a pose caída.")
		return false
	print("HERO MODELS PASS: rigged hunters and ghost, grounded Maverick and pendant, first-person Winchester, fallback")
	return true


func _verify_trunk_collision(pilot: Pilot) -> bool:
	var trunk := Pilot.Farm.TRUNK
	var hunter := pilot.local_hunter
	var space := pilot.get_world_3d().direct_space_state
	for offset: float in [-0.65, 0.0, 0.65]:
		var rear := Vector3(trunk.x + offset, 0.85, trunk.z)
		var query := PhysicsRayQueryParameters3D.create(rear - Vector3.BACK * 0.10, rear, hunter.collision_mask)
		if space.intersect_ray(query).is_empty():
			_fail("A colisão não cobre o painel traseiro do porta-malas.")
			return false
	var motion := PhysicsTestMotionParameters3D.new()
	motion.from = Transform3D(Basis.IDENTITY, Pilot.Farm.grounded(Vector3(trunk.x, 0.02, trunk.z - 1.2)))
	motion.motion = Vector3.BACK * 1.2
	var result := PhysicsTestMotionResult3D.new()
	if not PhysicsServer3D.body_test_motion(hunter.get_rid(), motion, result):
		_fail("O caçador atravessou o painel traseiro.")
		return false
	var eye := motion.from.origin + result.get_travel() + Vector3.UP * Pilot.Hunter.EYE_HEIGHT
	if pilot._target_at(eye, eye.direction_to(trunk)) != pilot.TRUNK_TARGET:
		_fail("O porta-malas não pode ser alcançado ao encostar no carro.")
		return false
	print("TRUNK COLLISION PASS: rear panel blocks hunters and resupply remains reachable")
	return true


func _verify_rigged_model(model: Node3D, height: float, floor_y: float) -> bool:
	if model == null or model.find_children("*", "Skeleton3D", true, false).is_empty():
		return false
	var bounds := Pilot.HeroModel.mesh_bounds(model)
	return is_equal_approx(bounds.size.y, height) and is_equal_approx(bounds.position.y, floor_y)


func _verify_character_animation(pilot: Pilot) -> bool:
	var animator_type := Pilot.CharacterAnimator
	var missing := animator_type.new()
	if missing.bind(null):
		_fail("Um modelo ausente não deve fornecer um rig.")
		return false
	missing.update_hunter(0.1, 0.0, 0.0, false, false)
	missing.update_ghost(0.1, animator_type.GhostPose.FLOAT, 0.0, 0.0)
	var remote: Pilot.Hunter = pilot.hunters[pilot.peer_ids[1] if hosting else pilot.peer_ids[0]]
	remote.set_process(false)
	var animator := remote.animator
	# As medidas abaixo são de mãos vazias; o item na mão é testado adiante.
	animator.hold = &""
	animator.held_hands = {}
	animator._time = 0.0
	animator._cycle = 0.0
	animator._movement = 0.0
	animator._attack_slot = 0
	animator._attack_time = 0.0
	var rig := animator.skeleton
	var hips := rig.find_bone("mixamorig_Hips")
	var hand := rig.find_bone("mixamorig_RightHand")
	var forearm := rig.find_bone("mixamorig_RightForeArm")
	var knee := rig.find_bone("mixamorig_LeftLeg")
	var neck := rig.find_bone("mixamorig_Neck")
	animator.update_hunter(0.5, 0.0, 0.0, false, false)
	var idle_hand := rig.get_bone_global_pose(hand).origin
	var idle_hips := rig.get_bone_pose_position(hips)
	var idle_neck := rig.get_bone_pose_rotation(neck)
	var idle_elbow := rig.get_bone_pose_rotation(forearm)
	var idle_knee := rig.get_bone_pose_rotation(knee)
	var middle := rig.find_bone("mixamorig_RightHandMiddle1")
	var idle_finger := rig.get_bone_pose_rotation(middle)
	if not _verify_finger_curl(rig):
		return false
	for limb: String in ["Left", "Right"]:
		var wrist := rig.find_bone("mixamorig_" + limb + "Hand")
		var knuckles := PackedVector3Array()
		for digit: String in ["Middle", "Index", "Pinky"]:
			var bone := rig.find_bone("mixamorig_" + limb + "Hand" + digit + "1")
			knuckles.append((rig.get_bone_global_pose(bone).origin - rig.get_bone_global_pose(wrist).origin).normalized())
		var palm := knuckles[0].cross(knuckles[1] - knuckles[2]).normalized()
		if (animator._character_to_skeleton.inverse() * palm).x < 0.5:
			_fail("As palmas do caçador devem apontar para o corpo em repouso.")
			return false
	var hand_rest := rig.get_bone_global_rest(hand).origin
	if idle_hand.y > hand_rest.y - 0.085 or absf(idle_hand.z) > absf(hand_rest.z) * 0.72:
		_fail("O braço em repouso não saiu da pose de referência.")
		return false
	var stride := 0.0
	var sprint_elbow := 0.0
	for frame in range(60):
		animator.update_hunter(1.0 / 60.0, 1.0 if frame < 30 else 1.5, 0.5, false, false)
		if frame < 30:
			stride = maxf(stride, rig.get_bone_pose_rotation(knee).angle_to(idle_knee))
		else:
			sprint_elbow = maxf(sprint_elbow, rig.get_bone_pose_rotation(forearm).angle_to(idle_elbow))
		if frame in [29, 59] and not _verify_finger_curl(rig):
			return false
	if rig.get_bone_pose_rotation(middle).angle_to(idle_finger) < 0.35:
		_fail("A corrida deve fechar mais os dedos do caçador.")
		return false
	if stride < 0.22 or sprint_elbow < 0.45 or rig.get_bone_pose_rotation(neck).angle_to(idle_neck) < 0.05:
		_fail("A passada, a corrida e a inclinação da cabeça devem articular o rig.")
		return false
	animator.update_hunter(0.5, 0.0, 0.0, false, true)
	if not _verify_finger_curl(rig):
		return false
	var revive_hips := rig.get_bone_pose_position(hips)
	remote.set_downed(true)
	animator.update_hunter(0.5, 0.0, 0.0, true, false)
	if not _verify_finger_curl(rig):
		return false
	if not is_zero_approx(remote.avatar.rotation.z) or rig.get_bone_pose_position(hips).y >= revive_hips.y or revive_hips.y > idle_hips.y - 0.20:
		_fail("O caçador com rig deve ajoelhar e cair sem girar o avatar inteiro.")
		return false
	remote.set_downed(false)
	animator.update_hunter(0.5, 0.0, 0.0, false, false)
	for slot in [2, 3]:
		remote.play_attack(slot)
		remote._update_attack_flash(0.016)
		if not remote._attack_flash.visible or (remote._attack_light.light_energy > 0.0) != (slot == 2):
			_fail("O ataque remoto deve mostrar clarão de disparo ou brilho de ferro.")
			return false
		for frame in range(12):
			animator.update_hunter(1.0 / 60.0, 0.0, 0.0, false, false)
		if not _verify_finger_curl(rig):
			return false
		if rig.get_bone_pose_rotation(forearm).angle_to(idle_elbow) < 0.07:
			_fail("O golpe não afetou o braço do caçador remoto.")
			return false
		for frame in range(60):
			animator.update_hunter(1.0 / 60.0, 0.0, 0.0, false, false)
		remote._update_attack_flash(0.25)
		if remote._attack_flash.visible:
			_fail("O clarão remoto deve desaparecer após o golpe.")
			return false
	var original_at := remote.position
	var original_yaw := remote.rotation.y
	var original_pitch := remote.head.rotation.x
	var remote_id := pilot.peer_ids[1] if hosting else pilot.peer_ids[0]
	var visual_start := remote.avatar.position
	pilot._apply_pose(remote_id, original_at + Vector3.RIGHT, original_yaw + 0.7, 0.52, remote.lamp.visible)
	remote._process(0.02)
	if remote.position.is_equal_approx(original_at) or remote._visual_at.distance_to(remote.position) < 0.1 \
			or remote.avatar.position.is_equal_approx(visual_start) or is_equal_approx(remote._visual_pitch, remote.head.rotation.x):
		_fail("A pose remota deve interpolar a apresentação sem atrasar a posição autoritativa.")
		return false
	pilot._apply_pose(remote_id, original_at, original_yaw, original_pitch, remote.lamp.visible, 3)
	remote._process(0.5)
	if remote.held_slot != 3 or remote.held.slot != 3 or remote.held.get_child_count() < 1 or not remote.held.visible:
		_fail("O parceiro deve segurar o item recebido na pose.")
		return false
	remote.set_downed(true)
	remote._process(0.02)
	if remote.held.visible:
		_fail("Caído, o parceiro não mostra o item.")
		return false
	remote.set_downed(false)
	pilot._apply_pose(remote_id, original_at, original_yaw, original_pitch, remote.lamp.visible)
	remote._process(0.5)
	print("HELD ITEM PASS: partner shows, hides and stows the equipped item")
	var ghost_rig := pilot.ghost_animator.skeleton
	var ghost_hips := ghost_rig.find_bone("mixamorig_Hips")
	var ghost_hand := ghost_rig.find_bone("mixamorig_RightHand")
	pilot.ghost_animator.update_ghost(0.3, animator_type.GhostPose.LUNGE_TELEGRAPH, 0.0, 0.0)
	if not _verify_finger_curl(ghost_rig):
		return false
	var windup := ghost_rig.get_bone_global_pose(ghost_hand).origin
	var drawn_back := ghost_rig.get_bone_pose_position(ghost_hips)
	pilot.ghost_animator.update_ghost(0.3, animator_type.GhostPose.LUNGE_STRIKE, 1.0, 0.0)
	if not _verify_finger_curl(ghost_rig):
		return false
	var lunge := ghost_rig.get_bone_global_pose(ghost_hand).origin
	if lunge.x <= windup.x + 0.15 or ghost_rig.get_bone_pose_position(ghost_hips).x <= drawn_back.x + 0.10:
		_fail("A investida deve avançar o corpo e as mãos após o recuo.")
		return false
	pilot.ghost_animator.update_ghost(0.5, animator_type.GhostPose.FLOAT, 0.0, 0.0)
	if not _verify_finger_curl(ghost_rig):
		return false
	if not hosting:
		var ghost_at := pilot.ghost.position
		var sample := ghost_at + Vector3.RIGHT
		pilot._update_ghost_position(sample)
		if pilot.ghost.position != ghost_at:
			_fail("Receber uma amostra não deve mover o fantasma imediatamente.")
			return false
		pilot._interpolate_ghost(0.02)
		var displacement := pilot.ghost.position.distance_to(ghost_at)
		if displacement <= 0.0 or displacement >= 1.0:
			_fail("O fantasma no cliente deve interpolar as amostras recebidas.")
			return false
		pilot._set_apparition(ghost_at, 0.0, true, false)
		if pilot.ghost.position != ghost_at or pilot._ghost_snapshot != ghost_at:
			_fail("Manifestar o fantasma deve sincronizar a posição imediatamente.")
			return false
		pilot.ghost.hide()
		pilot._update_ghost_position(sample)
		pilot._physics_process(0.02)
		if pilot.ghost.position.distance_to(sample) >= ghost_at.distance_to(sample):
			_fail("O convidado deve acompanhar o fantasma escondido.")
			return false
	remote.set_process(true)
	print("SKELETAL PASS: relaxed idle, gait, sprint, head tracking, revive, downed, attack and ghost lunge")
	print("3P HANDS PASS: inward hunter palms, relaxed and sprint curls, and ghost claws")
	return true


func _verify_finger_curl(rig: Skeleton3D) -> bool:
	for limb: String in ["Left", "Right"]:
		for digit: String in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			for segment in range(1, 4):
				var name := "mixamorig_" + limb + "Hand" + digit + str(segment)
				var bone := rig.find_bone(name)
				if bone < 0 or rig.get_bone_pose_rotation(bone).angle_to(rig.get_bone_rest(bone).basis.get_rotation_quaternion()) < 0.04:
					_fail("A falange não acompanhou a pose da mão: " + name)
					return false
	return true


func _verify_grip_clearance(pilot: Pilot) -> bool:
	var view := pilot.local_hunter.equipment_view
	for slot: int in [1, 2, 4]:
		pilot._select_kit(slot)
		view._cancel_motion()
		view._show_slot(slot)
		if not _hands_clear_of_item(view, slot):
			return false
	pilot._select_kit(2)
	view._cancel_motion()
	view._show_slot(2)
	view.attack(2)
	view.motion.pause()
	for step: float in [0.048, 0.14, 0.13, 0.035, 0.08, 0.07]:
		view.motion.custom_step(step)
		if not _hands_clear_of_item(view, 2):
			return false
	pilot._select_kit(4)
	view._cancel_motion()
	view._show_slot(4)
	view.play_ritual(4)
	view.motion.pause()
	for step: float in [0.19, 0.085, 0.085, 0.085]:
		view.motion.custom_step(step)
		if not _hands_clear_of_item(view, 4):
			return false
	pilot._select_kit(Pilot.Equipment.FLASHLIGHT_SLOT)
	view._cancel_motion()
	view._show_slot(Pilot.Equipment.FLASHLIGHT_SLOT)
	return true


## Fails when an edge of the visible arm mesh crosses the surface of the held item.
func _hands_clear_of_item(view: Pilot.Equipment, slot: int) -> bool:
	view._pose_grips(true)
	var item := view.items[slot - 1]
	# Geometry is tested in millimetres: the engine's absolute epsilon drops millimetre-sized hits.
	var faces := PackedVector3Array()
	_collect_item_faces(item, view.muzzle_flash, Transform3D.IDENTITY.scaled(Vector3.ONE * 1000.0), faces)
	var solid := TriangleMesh.new()
	if not solid.create_from_faces(faces):
		_fail("O item empunhado não tem geometria: %s." % item.name)
		return false
	for grip in view.grips:
		if not grip.arm.is_visible_in_tree():
			continue
		var mesh := grip.arm.get_child(0) as MeshInstance3D
		var to_item := item.global_transform.affine_inverse() * grip.arm.global_transform
		to_item = Transform3D.IDENTITY.scaled(Vector3.ONE * 1000.0) * to_item
		var binds: Array[Transform3D] = []
		for bind in mesh.skin.get_bind_count():
			var bone_name := mesh.skin.get_bind_name(bind)
			var bone := grip.arm.find_bone(bone_name) if not bone_name.is_empty() else mesh.skin.get_bind_bone(bind)
			binds.append(to_item * grip.arm.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var influences := bones.size() / vertices.size()
			var posed := PackedVector3Array()
			posed.resize(vertices.size())
			for vertex in vertices.size():
				for influence in influences:
					var i := vertex * influences + influence
					if weights[i] > 0.0:
						posed[vertex] += binds[bones[i]] * vertices[vertex] * weights[i]
			for triangle in range(0, indices.size(), 3):
				for edge in 3:
					var from := posed[indices[triangle + edge]]
					var to := posed[indices[triangle + (edge + 1) % 3]]
					if not solid.intersect_segment(from, to).is_empty():
						_fail("O braço atravessa o item: %s (%s)." % [item.name, grip.arm.name])
						return false
	return true


func _collect_item_faces(node: Node3D, skip: Node3D, to_item: Transform3D, faces: PackedVector3Array) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for point: Vector3 in node.mesh.get_faces():
			faces.append(to_item * point)
	for child in node.get_children():
		if child is Node3D and child != skip and not child is Skeleton3D and child.visible:
			_collect_item_faces(child, skip, to_item * child.transform, faces)


func _verify_equipment(pilot: Pilot) -> bool:
	var local_view := pilot.local_hunter.equipment_view
	var remote: Pilot.Hunter = pilot.hunters[pilot.peer_ids[0] if not hosting else pilot.peer_ids[1]]
	if local_view == null or remote.equipment_view != null or local_view.items.size() != Pilot.Equipment.ITEM_ASSETS.size():
		_fail("O equipamento em primeira pessoa deve existir só na câmera local.")
		return false
	if not _verify_iron_meshes(local_view.items[2].get_node_or_null("iron_bar")):
		return false
	var expected_outfit := "characters/hunter_1" if hosting else "characters/hunter_2"
	if local_view.arms_asset != expected_outfit or local_view.grips.size() != 9 or local_view.revive_grip == null:
		_fail("A câmera não está usando o rig Tripo do caçador local.")
		return false
	var flashlight_slot := Pilot.Equipment.FLASHLIGHT_SLOT
	for slot in range(1, Pilot.Equipment.FLASHLIGHT_SLOT + 1):
		pilot._select_kit(slot)
		if local_view.transition != null and local_view.transition.is_running():
			local_view.transition.custom_step(0.25)
		for i in range(local_view.items.size()):
			if local_view.items[i].visible != (i == slot - 1):
				_fail("O equipamento visível não acompanha o slot.")
				return false
		local_view._pose_grips(true)
		var hands := 0
		var left_hands := 0
		for grip in local_view.grips:
			if not grip.arm.is_visible_in_tree():
				continue
			hands += 1
			left_hands += int(grip.side == "Left")
			var mount := grip.arm.get_parent() as Node3D
			var wrist_at := grip.arm.get_bone_global_pose(grip.wrist).origin
			var index_at := grip.arm.get_bone_global_pose(grip.fingers[1][0]).origin
			var middle_at := grip.arm.get_bone_global_pose(grip.fingers[2][0]).origin
			var pinky_at := grip.arm.get_bone_global_pose(grip.fingers[4][0]).origin
			var palm_normal := (middle_at - wrist_at).cross(index_at - pinky_at).normalized()
			var facing := (mount.global_basis.inverse() * grip.arm.global_basis * palm_normal).normalized()
			if facing.dot(grip.inward) * (-1.0 if grip.side == "Right" else 1.0) < 0.9:
				_fail("A mão do caçador está invertida: %s." % mount.name)
				return false
			var bounds := AABB()
			for child in mount.get_children():
				if child is Skeleton3D or child == local_view.forend or child == local_view.muzzle_flash or child == local_view.fuel_flame:
					continue
				var model_bounds := HeroModel.mesh_bounds(child)
				if model_bounds.has_volume():
					bounds = model_bounds if not bounds.has_volume() else bounds.merge(model_bounds)
			var palm := mount.to_local(grip.palm_position())
			if not palm.is_equal_approx(grip.anchor - grip.inward * grip.depth) or not bounds.grow(0.035).has_point(grip.anchor):
				_fail("A palma não acompanha a empunhadura do equipamento: %s." % mount.name)
				return false
			var close_tips := 0
			for digit in grip.fingers:
				var tip := mount.to_local(grip.arm.to_global(grip.arm.get_bone_global_pose(digit[2] + 1).origin))
				if mount == local_view.lighter_grip:
					for bone in [digit[0], digit[1], digit[2], digit[2] + 1]:
						var joint := mount.to_local(grip.arm.to_global(grip.arm.get_bone_global_pose(bone).origin))
						if joint.y >= 0.01:
							_fail("Os dedos devem ficar abaixo da chaminé do isqueiro.")
							return false
				if bounds.grow(0.065).has_point(tip) and tip.distance_to(grip.anchor) < 0.15:
					close_tips += 1
			var mesh := grip.arm.get_child(0) as MeshInstance3D
			if close_tips < 3 or mesh == null or mesh.layers != 2 or mesh.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				_fail("Os dedos ou a malha do caçador não acompanham o equipamento: %s." % mount.name)
				return false
		var two_handed := slot in [2, 5]
		if hands != (2 if two_handed else 1) or left_hands != int(two_handed or slot == flashlight_slot):
			_fail("Cada slot deve mostrar só as mãos do equipamento selecionado, sem lanterna auxiliar.")
			return false
		if pilot.local_hunter.lamp.visible != (slot == flashlight_slot):
			_fail("O feixe deve aparecer somente com a lanterna equipada.")
			return false
	if not _verify_grip_clearance(pilot):
		return false
	local_view.select_slot(0)
	if local_view.selected != flashlight_slot or not local_view.items[flashlight_slot - 1].visible:
		_fail("Um slot inválido alterou o equipamento.")
		return false
	pilot._set_flashlight(false)
	if pilot.local_hunter.lamp.visible or local_view.flashlight_lens.emission_enabled:
		_fail("O feixe e a lente da lanterna devem apagar juntos.")
		return false
	pilot._set_flashlight(true)
	if not pilot.local_hunter.lamp.visible or not local_view.flashlight_lens.emission_enabled:
		_fail("O feixe e a lente da lanterna devem acender juntos.")
		return false
	local_view.set_reviving(true)
	local_view._process(0.25)
	if not local_view.revive_hand.visible or local_view.items[flashlight_slot - 1].visible:
		_fail("A mão de reanimação não substituiu a lanterna.")
		return false
	local_view.set_reviving(false)
	local_view._process(0.25)
	if not local_view.items[flashlight_slot - 1].position.is_equal_approx(local_view.FLASHLIGHT_AT):
		_fail("A lanterna não voltou à posição de repouso.")
		return false
	for slot in [2, 3]:
		pilot._select_kit(slot)
		pilot.local_hunter.play_attack(slot)
		if local_view.motion == null or not local_view.motion.is_running():
			_fail("O equipamento não iniciou a animação de ataque.")
			return false
		if local_view.muzzle_flash.visible != (slot == 2):
			_fail("O clarão não acompanha o disparo de sal.")
			return false
		local_view.motion.custom_step(0.30)
		local_view._process(0.016)
		if (slot == 2 and local_view.forend.position.z <= 0.0) or pilot.local_hunter.camera.rotation.is_zero_approx():
			_fail("O ataque não animou a câmera ou a telha móvel.")
			return false
		local_view.motion.custom_step(1.0)
		if not local_view.forend.position.is_zero_approx() or local_view.muzzle_flash.visible:
			_fail("O ataque não retornou à posição de repouso.")
			return false
	pilot._select_kit(1)
	local_view.transition.custom_step(0.25)
	local_view.set_threat(0.0)
	var phase_before := local_view._breathing_phase
	local_view._process(0.10)
	var slow := fposmod(local_view._breathing_phase - phase_before, TAU)
	local_view.set_threat(1.0)
	phase_before = local_view._breathing_phase
	local_view._process(0.10)
	if fposmod(local_view._breathing_phase - phase_before, TAU) <= slow:
		_fail("A proximidade da aparição não acelerou a respiração.")
		return false
	local_view.set_threat(0.0)
	local_view.set_reviving(true)
	local_view._process(0.25)
	if not local_view.revive_hand.visible or local_view.items[0].visible:
		_fail("A mão de reanimação não substituiu o equipamento.")
		return false
	local_view.set_reviving(false)
	local_view._process(0.25)
	var fallback := EquipmentView.new()
	fallback.avatar_asset = "characters/nonexistent"
	root.add_child(fallback)
	var fallback_arm := fallback.items[0].get_node_or_null("RightArm") as Skeleton3D
	var fallback_flashlight_arm := fallback.items[flashlight_slot - 1].get_node_or_null("LeftArm") as Skeleton3D
	var has_fallback := fallback.arms_asset.is_empty() and fallback_arm != null and fallback_arm.find_bone("hand") >= 0 \
		and fallback_flashlight_arm != null and fallback_flashlight_arm.find_bone("hand") >= 0
	fallback.free()
	if not has_fallback:
		_fail("O equipamento não tem fallback para um personagem indisponível.")
		return false
	pilot._select_kit(5)
	pilot._select_kit(1)
	local_view.transition.custom_step(0.25)
	if pilot.local_hunter.lamp.visible or local_view.flashlight_lens.emission_enabled:
		_fail("Guardar a lanterna deve apagar o feixe e a lente.")
		return false
	local_view.set_emf(3)
	for i in range(5):
		if local_view.leds[i].emission_enabled != (i < 3):
			_fail("Os LEDs não representam a leitura de EMF.")
			return false
	print("FP HANDS PASS: correct palm chirality, single-item grips, and no off-hand flashlight")
	print("EQUIPMENT PASS: slots, EMF, flashlight and both attack animations")
	print("FP RIG PASS: ", local_view.arms_asset, " / all grips, recoil, pump, breathing, revive and missing-asset fallback")
	return true


func _prey(at: Vector3, sees := false) -> Array[Dictionary]:
	var preys: Array[Dictionary] = [{"at": at, "ahead": Vector3.FORWARD, "lit": true, "sees": sees}]
	return preys


func _open_sight(_feet: Vector3, _spot: Vector3) -> bool:
	return true


func _no_sight(_feet: Vector3, _spot: Vector3) -> bool:
	return false


func _on_cover(at: Vector3) -> bool:
	return GhostAI.COVER.any(func(spot: Dictionary) -> bool: return spot.at.is_equal_approx(at))


func _peeking(stage: GhostAI.Phase, prey_at: Vector3) -> Array:
	var ai := GhostAI.new()
	ai.rng.seed = 7
	ai.phase = stage
	ai.timer = 0.0
	var at := ai.advance(0.05, Vector3.ZERO, stage, _prey(prey_at), _open_sight)
	return [ai, at]


## Simula cinco minutos com um caçador parado no quintal, sem olhar para o fantasma.
func _haunt(stage: GhostAI.Phase) -> Dictionary:
	var ai := GhostAI.new()
	ai.rng.seed = 11
	var at := Vector3(0, 0, -13)
	var yard := Vector3(0, 0, 10)
	var seen := {"peeks": 0, "charges": 0, "scares": 0, "shown": 0.0, "whispers": 0, "open_peeks": 0, "front_scares": 0}
	for i in range(6000):
		var before := ai.state
		at = ai.advance(0.05, at, stage, _prey(yard), _open_sight)
		if ai.shown():
			seen.shown += 0.05
		if ai.cue == GhostAI.Cue.WHISPER:
			seen.whispers += 1
		if ai.cue == GhostAI.Cue.SCARE:
			seen.scares += 1
			if (at - yard).dot(Vector3.FORWARD) >= 0.0:
				seen.front_scares += 1
		if ai.state == GhostAI.State.PEEK:
			if before != GhostAI.State.PEEK:
				seen.peeks += 1
			if not _on_cover(at):
				seen.open_peeks += 1
		if ai.state == GhostAI.State.CHARGE and before != GhostAI.State.CHARGE:
			seen.charges += 1
		if ai.state == GhostAI.State.CHARGE and Vector2(at.x - yard.x, at.z - yard.z).length() < 1.2:
			ai.strike()
	return seen


func _verify_ghost_ai() -> bool:
	var early := _haunt(GhostAI.Phase.EARLY)
	var mid := _haunt(GhostAI.Phase.MID)
	var late := _haunt(GhostAI.Phase.LATE)
	for seen: Dictionary in [early, mid, late]:
		if seen.open_peeks != 0 or seen.front_scares != 0 or seen.whispers == 0 or seen.shown > 150.0:
			_fail("O fantasma se expôs fora da cobertura, assustou pela frente ou ficou sem presença: %s" % seen)
			return false
	if early.peeks < 3 or early.charges != 0 or early.shown > 30.0:
		_fail("No começo só deve haver vislumbres raros: %s" % early)
		return false
	if mid.peeks <= early.peeks or mid.scares == 0 or late.charges <= mid.charges or late.scares <= mid.scares:
		_fail("A pressão deve crescer com as pistas: %s / %s / %s" % [early, mid, late])
		return false

	var prey_at := Vector3(0, 0, 10)
	for stage: GhostAI.Phase in [GhostAI.Phase.EARLY, GhostAI.Phase.MID, GhostAI.Phase.LATE]:
		var pair := _peeking(stage, prey_at)
		var ai: GhostAI = pair[0]
		var at: Vector3 = pair[1]
		var rules := GhostAI.PHASES[stage]
		var distance := Vector2(at.x - prey_at.x, at.z - prey_at.z).length()
		if ai.state != GhostAI.State.PEEK or not _on_cover(at) or distance < rules.near or distance > rules.far:
			_fail("A espiada deve partir de uma cobertura na distância da fase.")
			return false
		if ai.advance(0.05, at, stage, _prey(prey_at, true), _open_sight) != at or ai.state != GhostAI.State.PEEK:
			_fail("A espiada deve ficar parada e durar o bastante para ser notada.")
			return false
		ai.advance(rules.tolerance, at, stage, _prey(prey_at, true), _open_sight)
		var expected := GhostAI.State.CHARGE if stage == GhostAI.Phase.LATE else GhostAI.State.HIDDEN
		if ai.state != expected:
			_fail("Ao ser visto, deve sumir cedo e investir no fim do caso.")
			return false

	for stage: GhostAI.Phase in [GhostAI.Phase.EARLY, GhostAI.Phase.MID]:
		var pair := _peeking(stage, prey_at)
		var ai: GhostAI = pair[0]
		var at: Vector3 = pair[1]
		ai.spot_kind = &"corner"
		ai.advance(0.05, at, stage, _prey(at + Vector3(GhostAI.PHASES[stage].flee - 0.1, 0, 0)), _open_sight)
		if ai.state != GhostAI.State.HIDDEN:
			_fail("Aproximar-se cedo de uma quina deve espantar a aparição.")
			return false

	for kind: StringName in [&"door", &"tree"]:
		var pair := _peeking(GhostAI.Phase.MID, prey_at)
		var ai: GhostAI = pair[0]
		var at: Vector3 = pair[1]
		ai.spot_kind = kind
		var close := _prey(at + Vector3(5, 0, 0))
		ai.advance(0.05, at, GhostAI.Phase.MID, close, _open_sight)
		if ai.state != GhostAI.State.CHARGE or ai.cue != GhostAI.Cue.CHARGE:
			_fail("Porta e bosque devem esconder uma emboscada na fase intermediária.")
			return false
		var gap_before := Vector2(at.x - close[0].at.x, at.z - close[0].at.z).length()
		var rush := ai.advance(0.1, at, GhostAI.Phase.MID, close, _open_sight)
		var gap_after := Vector2(rush.x - close[0].at.x, rush.z - close[0].at.z).length()
		if not is_equal_approx(rush.distance_to(at), 0.3):
			_fail("A emboscada não se moveu para assustar o caçador.")
			return false
		if ai.attack_enabled or gap_after < gap_before - 0.01:
			_fail("O susto intermediário não pode avançar direto nem virar ataque.")
			return false
		ai.advance(GhostAI.PHASES[GhostAI.Phase.MID].charge, rush, GhostAI.Phase.MID, close, _open_sight)
		ai.advance(0.1, rush, GhostAI.Phase.MID, close, _open_sight)
		if ai.state != GhostAI.State.HIDDEN:
			_fail("A investida intermediária deve ser breve.")
			return false

	var flank := GhostAI.new()
	flank.phase = GhostAI.Phase.LATE
	flank.appearances = 1
	flank.timer = 0.0
	var behind := flank.advance(0.05, Vector3.ZERO, GhostAI.Phase.LATE, _prey(prey_at), _open_sight)
	if flank.cue != GhostAI.Cue.SCARE or behind.z <= prey_at.z \
			or flank.advance(0.1, behind, GhostAI.Phase.LATE, _prey(prey_at), _open_sight) != behind:
		_fail("O susto deve surgir pelas costas e hesitar antes de investir.")
		return false
	flank.strike()
	if flank.shown() or not is_equal_approx(flank.timer, GhostAI.PHASES[GhostAI.Phase.LATE].rest):
		_fail("Depois do golpe a aparição deve sumir.")
		return false

	var blind := GhostAI.new()
	blind.timer = 0.0
	if blind.advance(0.05, Vector3.ONE, GhostAI.Phase.EARLY, _prey(prey_at), _no_sight) != Vector3.ONE or blind.shown():
		_fail("Sem linha de visão não deve haver aparição.")
		return false
	print("GHOST AI PASS: cover peeks, early vanish, mid ambush, late hunt, flank and escalation")
	return true


func _verify_ghost_stage(pilot: Pilot) -> bool:
	if pilot.ghost.visible or pilot.ghost_dispersed or pilot._ghost_phase() != GhostAI.Phase.DORMANT:
		_fail("O caso deve começar sem aparição à vista.")
		return false
	var clues := pilot.targets_checked
	pilot.targets_checked = [true, true, true, true, true, true, true, true, true]
	var investigating := pilot._ghost_phase()
	pilot.grave_stage = 1
	var ritual := pilot._ghost_phase()
	pilot.grave_stage = 0
	pilot.targets_checked = clues
	var growth := []
	pilot.moments_enabled = true
	growth.append(pilot._ghost_phase())
	for found: int in [1, 3, 6]:
		var checked := [false, false, false, false, false, false, false, false, false]
		for i in range(found):
			checked[i] = true
		pilot.targets_checked = checked
		pilot.solved = [found >= 3, found >= 6, false]
		growth.append(pilot._ghost_phase())
	pilot.targets_checked = clues
	pilot.solved = [false, false, false]
	pilot.moments_enabled = false
	if growth != [GhostAI.Phase.DORMANT, GhostAI.Phase.EARLY, GhostAI.Phase.MID, GhostAI.Phase.HUNT]:
		_fail("A assombração deve crescer a cada etapa: %s." % str(growth))
		return false
	if investigating != GhostAI.Phase.DORMANT or ritual != GhostAI.Phase.LATE:
		_fail("Fora dos momentos marcados, o fantasma só se solta no ritual.")
		return false
	var dormant := GhostAI.new()
	for step in 600:
		dormant.advance(0.5, Vector3.ZERO, GhostAI.Phase.DORMANT, _prey(Vector3(0, 0, 8)), _open_sight)
	if dormant.shown():
		_fail("Sem pistas, o fantasma não pode se mostrar.")
		return false
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = 1
	var covers: Array[Dictionary] = []
	covers.assign(GhostAI.COVER)
	for stage in range(1, 4):
		covers = pilot.vale.region_cover(stage)
		for spot in covers:
			query.transform.origin = Pilot.Farm.grounded(spot.at + Vector3.UP * 1.2)
			if not pilot.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				_fail("Cobertura da etapa %d dentro de um colisor: %s" % [stage, spot.at])
				return false
	covers = []
	for spot in covers:
		query.transform.origin = Pilot.Farm.grounded(spot.at + Vector3.UP * 1.2)
		if not pilot.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			_fail("Cobertura dentro de um colisor: %s" % spot.at)
			return false
	print("GHOST STAGE PASS: hidden opening, clue phases and clear cover spots")
	return true


func _verify_ghost_light(pilot: Pilot) -> bool:
	var hunter := pilot.local_hunter
	var original_at := pilot.ghost.global_position
	var original_visibility := pilot.ghost.visible
	pilot.ghost.show()
	var original_lamp := hunter.lamp.visible
	hunter.lamp.show()
	var eye := hunter.head.global_position
	var forward := -hunter.head.global_basis.z
	pilot.ghost.global_position = eye + forward * 2.0
	var seen := pilot._beam_on_ghost(hunter)
	pilot.ghost.global_position = eye - forward * 2.0
	var behind := pilot._beam_on_ghost(hunter)
	pilot.ghost.global_position = eye + forward * 2.0
	hunter.lamp.hide()
	var dark := pilot._beam_on_ghost(hunter)
	hunter.lamp.visible = original_lamp
	pilot.ghost.global_position = original_at
	pilot.ghost.visible = original_visibility
	if not seen or behind or dark:
		_fail("Só um facho aceso e apontado deve alcançar o fantasma.")
		return false
	print("GHOST LIGHT PASS: beam cone and switched-off lamp")
	return true


func _verify_atmosphere(pilot: Pilot) -> bool:
	var effect := pilot.atmosphere_post
	var original_position := pilot.ghost.global_position
	var original_visibility := pilot.ghost.visible
	var eye := pilot.local_hunter.camera.global_position
	pilot.ghost.show()
	pilot.ghost.global_position = eye + Vector3.FORWARD * 30.0
	pilot._process(0.8)
	var distant := effect.intensity
	pilot.ghost.global_position = eye + Vector3.FORWARD * 2.0
	pilot._process(0.25)
	var near := effect.intensity
	var overlay_amount: float = effect.grade.get_shader_parameter(&"supernatural")
	var grade_amount: float = effect.atmosphere.get_shader_parameter(&"supernatural")
	pilot.ghost.hide()
	pilot._process(0.2)
	var fading := effect.intensity
	pilot._process(0.8)
	var hidden := effect.intensity
	pilot.ghost.global_position = original_position
	pilot.ghost.visible = original_visibility
	if distant != 0.0 or not (near > 0.0 and near < 1.0) or overlay_amount != near or grade_amount != near or not (fading < near and fading > 0.0) or hidden != 0.0:
		_fail("O pós-processamento não acompanha a distância e a dispersão do fantasma local.")
		return false
	print("ATMOSPHERE PASS: local proximity, shader intensity and disappearance fade")
	return true


func _verify_renderer_setup(pilot: Pilot) -> bool:
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus" and DisplayServer.get_name() != "headless"
	var environment := pilot.farm.get_world_3d().environment
	var sky := environment.sky.sky_material as ShaderMaterial
	if sky == null or not sky.get_shader_parameter(&"has_panorama") or sky.get_shader_parameter(&"cloud_steps") != (6 if forward else 8) \
			or environment.ssr_enabled or environment.ssil_enabled or environment.volumetric_fog_enabled != forward:
		_fail("Céu, reflexão de tela ou neblina não correspondem ao renderizador.")
		return false
	if root.use_taa != forward or root.msaa_3d != (Viewport.MSAA_DISABLED if forward else Viewport.MSAA_4X):
		_fail("TAA ou MSAA não correspondem ao renderizador.")
		return false
	var dust := pilot.local_hunter.lamp.find_children("*", "GPUParticles3D" if forward else "CPUParticles3D", false, false)
	var emitters := pilot.farm.find_children("*", "GPUParticles3D" if forward else "CPUParticles3D", true, false)
	if dust.size() != 1 or emitters.size() != (7 if forward else 5):
		_fail("A poeira e a névoa usam emissores incompatíveis com o renderizador.")
		return false
	var puddle_count := 0
	for child in pilot.farm.wear.get_children():
		var puddle := child as MeshInstance3D
		if puddle == null:
			continue
		var material := puddle.material_override as ShaderMaterial
		if not material.get_shader_parameter(&"wet"):
			continue
		puddle_count += 1
		var reflection := material.get_shader_parameter(&"sky_reflection") as Texture2D
		if puddle.layers != 8 or not material.get_shader_parameter(&"has_sky_reflection") or reflection == null:
			_fail("Uma poça não usa a camada ou a textura de reflexão esperada.")
			return false
	var skin_count := 0
	var fallback := EquipmentView.new()
	root.add_child(fallback)
	for child in fallback.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or not material.resource_name.containsn("skin"):
				continue
			skin_count += 1
			if material.subsurf_scatter_enabled != forward or (forward and not material.subsurf_scatter_skin_mode):
				fallback.free()
				_fail("O material de pele não corresponde ao renderizador.")
				return false
	fallback.free()
	if puddle_count != 17 or skin_count == 0:
		_fail("Não foram encontradas as poças ou os materiais de pele esperados.")
		return false
	if not _verify_puddle_planes(pilot.farm.wear):
		return false
	print("RENDERER PASS: sky, fog, particles, puddles and skin / ", "Forward+" if forward else "fallback")
	return true


func _verify_puddle_planes(wear: Pilot.Farm.Wear) -> bool:
	for center in [Vector2(-7.15, 6.94), Vector2(-2.24, 20.75)]:
		var height := Pilot.Farm.terrain_height(center.x, center.y) + 0.013
		if not _has_puddle_vertex(wear, Vector3(center.x, height, center.y)):
			_fail("A poça não acompanha a altura do terreno.")
			return false
	var creek := Pilot.Farm.Terrain.BRIDGE_CENTER
	var water := Pilot.Farm.Terrain.road_grade(creek.y) - 0.65
	if not _has_puddle_vertex(wear, Vector3(creek.x, water, creek.y)):
		_fail("A poça do riacho não acompanha o nível da água.")
		return false
	print("PUDDLE PASS: terrain-aligned porch and road, fixed creek water level")
	return true


func _has_puddle_vertex(wear: Pilot.Farm.Wear, point: Vector3) -> bool:
	for child in wear.get_children():
		var puddle := child as MeshInstance3D
		if puddle == null or puddle.layers != Pilot.Farm.Wear.PUDDLE_LAYER:
			continue
		var positions: PackedVector3Array = puddle.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex in positions:
			if puddle.to_global(vertex).is_equal_approx(point):
				return true
	return false


func _verify_furniture_collision(pilot: Pilot, interior: Pilot.Farm.Detail, prop: Node3D, asset: String) -> bool:
	var bounds := interior._mesh_bounds(prop.get_node("Visual"), Transform3D.IDENTITY)
	var shapes := prop.find_children("*", "CollisionShape3D", true, false)
	if shapes.size() != 1:
		_fail("A mobília não tem uma única colisão: " + asset)
		return false
	var collider := shapes[0] as CollisionShape3D
	var box := collider.shape as BoxShape3D
	var body := collider.get_parent() as StaticBody3D
	if body == null or box == null or collider.disabled or not box.size.is_equal_approx(bounds.size) \
			or not prop.to_local(collider.global_position).is_equal_approx(bounds.get_center()):
		_fail("A colisão não acompanha os limites da mobília: " + asset)
		return false
	var query := PhysicsPointQueryParameters3D.new()
	query.collision_mask = pilot.local_hunter.collision_mask
	query.position = prop.to_global(bounds.get_center())
	for hit in pilot.get_world_3d().direct_space_state.intersect_point(query):
		if hit.collider == body:
			return true
	_fail("A colisão da mobília não está ativa para os caçadores: " + asset)
	return false


func _verify_art_pass(pilot: Pilot) -> bool:
	if not _verify_evidence(pilot.farm):
		return false
	var interior := pilot.farm.get_node("InteriorProps") as Pilot.Farm.Detail
	var props := {}
	var house_crates: Array[Node3D] = []
	var barn_crates: Array[Node3D] = []
	var furniture := ["rockingchair_01", "wooden_bookshelf_worn"]
	for child in interior.get_children():
		var asset: String = child.get_meta("asset")
		props[asset] = int(props.get(asset, 0)) + 1
		if asset == "wooden_crate_02":
			if child.position.x < 0.0:
				house_crates.append(child)
			else:
				barn_crates.append(child)
		if asset in furniture and not _verify_furniture_collision(pilot, interior, child, asset):
			return false
	for asset in ["wooden_table_02", "painted_wooden_chair_01", "wooden_crate_02", "wooden_lantern_01", "wine_barrel_01",
			"wooden_bookshelf_worn", "rockingchair_01", "jug_01", "wooden_bucket_01"]:
		if not props.has(asset):
			_fail("Modelo GLB do interior ausente: " + asset)
			return false
	print("FURNITURE COLLISION PASS: rocking chair and bookcase match their GLB bounds")
	var missing := interior._place("does_not_exist", Vector3.ZERO, 1.0, 1)
	if props.size() != 10 or props.get("fancy_picture_frame_01", 0) != 3 or house_crates.size() != 2 or barn_crates.size() != 2 \
			or missing != null or pilot.farm.wear.get_child_count() < 12:
		_fail("Os modelos, poças ou marcas de desgaste da fazenda não foram montados.")
		return false
	var farm := pilot.farm
	for stack in [house_crates, barn_crates]:
		var lower := interior._mesh_bounds(stack[0], Transform3D.IDENTITY)
		var upper := interior._mesh_bounds(stack[1], Transform3D.IDENTITY)
		var floor_y := Pilot.Farm.terrain_height(lower.get_center().x, lower.get_center().z) + Pilot.Farm.FLOOR_TOP
		if not is_equal_approx(lower.position.y, floor_y) or not is_equal_approx(lower.end.y, upper.position.y):
			_fail("Os caixotes do interior não estão apoiados.")
			return false
		for index in range(stack.size()):
			var crate: Node3D = stack[index]
			var shapes := crate.find_children("*", "CollisionShape3D", true, false)
			if shapes.size() != 1:
				_fail("O caixote do interior não tem uma única colisão.")
				return false
			var collider := shapes[0] as CollisionShape3D
			var box := collider.shape as BoxShape3D
			var visual := lower if index == 0 else upper
			if box == null or collider.disabled or not is_equal_approx(box.size.y, visual.size.y) \
					or not is_equal_approx(interior.to_local(collider.global_position).y, visual.get_center().y):
				_fail("A colisão do caixote não acompanha a altura do modelo.")
				return false
	print("CRATE COLLISION PASS: both indoor stacks match their visible crates")
	for texture in ["plaster", "wood_floor"]:
		var material := farm._material(Color.WHITE, texture)
		if material.albedo_texture == null or not material.normal_enabled or material.roughness_texture == null:
			_fail("Material PBR do interior ausente: " + texture)
			return false
	var terrain := farm.get_node("SculptedGround").get_child(0) as MeshInstance3D
	var ground := terrain.material_override as ShaderMaterial
	for sampler in ["earth", "earth_normal", "earth_roughness", "mud", "mud_normal", "mud_roughness"]:
		if ground.get_shader_parameter(sampler) == null:
			_fail("Mapa PBR do terreno ausente: " + sampler)
			return false
	var drone_stream := farm.drone.stream as AudioStreamWAV
	if drone_stream == null or drone_stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or farm.creak_sources.size() != 4:
		_fail("O drone em loop ou as origens espaciais dos rangidos estão ausentes.")
		return false
	farm._play_creak()
	if farm.creak_clock.time_left < 8.0 or farm.creak_clock.time_left > 19.0:
		_fail("O rangido não agendou o próximo intervalo.")
		return false
	var lamp := pilot.local_hunter.lamp
	var original_at := pilot.ghost.global_position
	var original_visibility := pilot.ghost.visible
	var original_lamp := lamp.visible
	pilot.ghost.show()
	pilot.ghost.global_position = farm.porch_lamp.global_position
	pilot._process(0.25)
	var porch_dimmed := farm.porch_lamp.light_energy < Pilot.Farm.PORCH_ENERGY
	pilot.ghost.global_position = lamp.global_position
	lamp.hide()
	pilot._process(0.25)
	var flashlight_dimmed := lamp.light_energy < Pilot.Hunter.FLASHLIGHT_ENERGY
	var flashlight_stayed_off := not lamp.visible
	pilot.ghost.hide()
	pilot._process(0.8)
	var restored := is_equal_approx(lamp.light_energy, Pilot.Hunter.FLASHLIGHT_ENERGY)
	restored = restored and is_equal_approx(farm.porch_lamp.light_energy, Pilot.Farm.PORCH_ENERGY)
	pilot.ghost.global_position = original_at
	pilot.ghost.visible = original_visibility
	lamp.visible = original_lamp
	if not porch_dimmed or not flashlight_dimmed or not flashlight_stayed_off or not restored:
		_fail("A oscilação não acompanha a manifestação ou alterou o comando da lanterna.")
		return false
	print("ART PASS: GLB interiors, wet overlays, spatial creaks and ghost-driven lighting")
	return true


func _verify_evidence(farm: Pilot.Farm) -> bool:
	var pieces := farm.bones.get_children()
	if pieces.size() != 5:
		_fail("A sepultura deve conter cinco fragmentos de ossos.")
		return false
	for child in pieces:
		var piece := child as MeshInstance3D
		if piece == null or not piece.mesh is ArrayMesh or not piece.material_override is ShaderMaterial:
			_fail("O fragmento não usa uma malha anatômica com material de osso.")
			return false
	for stage in [0, 1, 2, 3]:
		farm.show_grave(stage)
		if farm.bones.visible != (stage == 1 or stage == 2) or farm.grave_cover.visible != (stage == 0):
			_fail("Os ossos não acompanham as etapas do ritual.")
			return false
	farm.fire_sound.stop()
	farm.show_grave(0)
	for clue in [["FarmhouseDiary", farm.house_clue_at], ["BarnRegister", farm.coveiro_at]]:
		var book := farm.get_node_or_null(clue[0]) as Node3D
		if book == null or book.position != clue[1] or book.find_children("*", "MeshInstance3D", true, false).size() < 12:
			_fail("O livro não foi montado no ponto de interação da pista.")
			return false
	print("EVIDENCE PASS: weathered bones follow ritual stages and layered books retain clue anchors")
	return true


func _verify_iron_meshes(root_node: Node) -> bool:
	var meshes := [] if root_node == null else root_node.find_children("*", "MeshInstance3D", true, false)
	# O visual do Tripo entra como "TripoModel"; a estrutura conferida é a do modelo base.
	var skin := root_node.find_child("TripoModel", true, false) if root_node != null else null
	if skin != null:
		meshes = meshes.filter(func(mesh: Node) -> bool: return mesh != skin and not skin.is_ancestor_of(mesh))
	if meshes.size() != 4:
		_fail("A barra deve ter uma haste, duas pontas e uma empunhadura.")
		return false
	for child in meshes:
		var mesh := (child as MeshInstance3D).mesh
		var finish := mesh.surface_get_material(0) as StandardMaterial3D
		if finish == null or finish.albedo_texture == null or finish.normal_texture == null or finish.roughness_texture == null:
			_fail("A malha da barra não carregou os mapas PBR.")
			return false
	return true


func _verify_audio_mix(pilot: Pilot) -> bool:
	for i in range(Pilot.Audio.BUSES.size()):
		if AudioServer.get_bus_index(Pilot.Audio.BUSES[i]) != i:
			_fail("Os buses de áudio do caso não foram carregados.")
			return false
	var controls := pilot.hud.volume_rows
	if not pilot.finish.is_ancestor_of(pilot.finish_message) or not pilot.finish.is_ancestor_of(pilot.hud.finish_back) \
			or not pilot.pause_menu.is_ancestor_of(controls) or controls.get_child_count() != Pilot.Audio.BUSES.size():
		_fail("Os controles de volume não preservam o botão do lobby.")
		return false
	var music_slider: HSlider
	var bus_labels := ["Geral", "Música", "Ambiente", "Efeitos", "Fantasma", "Voz", "Interface"]
	for i in range(Pilot.Audio.BUSES.size()):
		var row := controls.get_child(i) as HBoxContainer
		var label := row.get_child(0) as Label if row != null else null
		var slider := row.get_child(1) as HSlider if row != null else null
		var percent := row.get_child(2) as Label if row != null else null
		if label == null or slider == null or label.text != bus_labels[i] \
				or row.get_theme_constant("separation") < 12 or label.custom_minimum_size.x < 110.0 \
				or slider.custom_minimum_size.x < 180.0 or slider.focus_mode != Control.FOCUS_ALL \
				or percent == null or percent.text != "%d%%" % roundi(slider.value * 100.0):
			_fail("Cada bus deve ter rótulo e controle separados em sua própria linha.")
			return false
		if Pilot.Audio.BUSES[i] == &"Music":
			music_slider = slider
	_press_key(KEY_ESCAPE)
	if not pilot.pause_menu.visible or pilot.finish.visible or paused:
		_fail("O menu de áudio deve abrir sem pausar e sem mostrar o relatório final.")
		return false
	music_slider.grab_focus()
	_press_key(KEY_DOWN)
	if root.gui_get_focus_owner() != (controls.get_child(2) as HBoxContainer).get_child(1):
		_fail("As setas devem navegar entre os controles de áudio.")
		return false
	music_slider.grab_focus()
	var config := ConfigFile.new()
	config.set_value("volume", &"Voice", 0.33)
	if config.save(Pilot.Audio.settings_path) != OK:
		_fail("Não foi possível preparar as configurações de áudio compartilhadas.")
		return false
	music_slider.value = 0.5
	if (music_slider.get_parent().get_child(2) as Label).text != "50%" \
			or config.load(Pilot.Audio.settings_path) != OK:
		_fail("O volume não atualizou o percentual ou não foi salvo.")
		return false
	if not is_equal_approx(config.get_value("volume", &"Voice", 1.0), 0.33) \
			or config.has_section_key("volume", &"SFX"):
		_fail("Salvar a música não deve sobrescrever os demais volumes.")
		return false
	Pilot.Audio.set_bus_linear(&"Music", 0.9)
	Pilot.Audio.load_settings()
	if not is_equal_approx(Pilot.Audio.get_bus_linear(&"Music"), 0.5):
		_fail("O volume salvo não foi restaurado.")
		return false
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.keycode = KEY_TAB
	tab.pressed = true
	var journal_was_visible := pilot.journal_panel.visible
	root.push_input(tab, true)
	var journal_toggled := pilot.journal_panel.visible != journal_was_visible
	_press_key(KEY_ESCAPE)
	if not journal_toggled:
		_fail("Tab deve alternar o diário depois de ajustar o volume.")
		return false
	var journal_tabs := pilot.hud._tabs
	if root.gui_get_focus_owner() != journal_tabs.get_tab_bar():
		_fail("Fechar o menu de áudio deve devolver o foco ao diário aberto.")
		return false
	_press_key(KEY_RIGHT)
	if journal_tabs.current_tab != 1:
		_fail("As setas devem continuar alternando as abas do diário.")
		return false
	journal_tabs.current_tab = 0
	root.push_input(tab, true)
	if pilot.journal_panel.visible or pilot.pause_menu.visible:
		_fail("Fechar o diário deve ocultar o painel inteiro.")
		return false
	print("JOURNAL INPUT PASS: Tab toggles the journal after a volume adjustment")
	var radio := pilot.farm.radio_sound
	var ghost_sound := pilot.ghost_sound
	var hunter := pilot.local_hunter
	if radio.bus != &"Ambience" or not radio.playing or radio.position != Pilot.Farm.grounded(Vector3(-3.0, 1.15, 15.6)) or ghost_sound.bus != &"Ghost" or ghost_sound.max_db != 0.0:
		_fail("O rádio ou o fantasma não usa a origem e o bus esperados.")
		return false
	var partner_id := pilot.peer_ids[1] if hunter == pilot.hunters[1] else 1
	var partner: Pilot.Hunter = pilot.hunters[partner_id]
	if hunter.local_attack_sound.bus != &"SFX" or hunter.attack_sound != null or partner.local_attack_sound != null or partner.attack_sound.max_db != 0.0:
		_fail("O áudio de armas local e espacial não está separado.")
		return false
	if hunter.local_attack_sound.max_polyphony != 3 or partner.attack_sound.max_polyphony != 3 \
			or hunter.local_attack_sound.stream != hunter.shot or partner.attack_sound.stream != partner.shot \
			or hunter.local_iron_sound.stream != hunter.iron or partner.iron_sound.stream != partner.iron:
		_fail("Os sons das armas devem sobrepor disparos e preservar suas caudas.")
		return false
	music_slider.value = 0.5
	hunter.play_attack(2)
	if not is_equal_approx(Pilot.Audio.get_bus_linear(&"Music"), 0.5 * db_to_linear(-10.0)):
		_fail("O disparo não reduz o volume da trilha.")
		return false
	pilot._update_music(1.0)
	var partner_at := partner.position
	partner.position = hunter.position + Vector3(31.0, 0.0, 0.0)
	partner.play_attack(2)
	if not is_equal_approx(Pilot.Audio.get_bus_linear(&"Music"), 0.5):
		_fail("Um disparo fora de alcance não deve reduzir a trilha.")
		return false
	partner.position = hunter.position + Vector3(3.0, 0.0, 0.0)
	partner.play_attack(3)
	partner.position = partner_at
	if not is_equal_approx(Pilot.Audio.get_bus_linear(&"Music"), 0.5 * db_to_linear(-5.0)):
		_fail("O golpe de ferro não reduz o volume da trilha.")
		return false
	pilot._update_music(1.0)
	var sfx_index := AudioServer.get_bus_index(&"SFX")
	var sfx_level := Pilot.Audio.get_bus_linear(&"SFX")
	AudioServer.set_bus_mute(sfx_index, true)
	hunter.play_attack(2)
	var muted_mix := Pilot.Audio.get_bus_linear(&"Music")
	pilot._update_music(1.0)
	pilot._set_mix_volume(0.0, &"SFX")
	hunter.play_attack(3)
	var zero_mix := Pilot.Audio.get_bus_linear(&"Music")
	pilot._set_mix_volume(sfx_level, &"SFX")
	if not is_equal_approx(muted_mix, 0.5) or not is_equal_approx(zero_mix, 0.5):
		_fail("Ataques silenciosos não devem reduzir o volume da trilha.")
		return false
	print("SFX DUCKING PASS: muted and zero-volume attacks leave music unchanged")
	music_slider.value = 0.0
	pilot._update_music(1.0)
	if Pilot.Audio.get_bus_linear(&"Music") != 0.0 or Pilot.Audio.get_bus_linear(&"Missing") != 0.0:
		_fail("Um bus silenciado ou ausente não deve produzir volume.")
		return false
	music_slider.value = 1.0
	var original_at := pilot.ghost.position
	var original_visibility := pilot.ghost.visible
	pilot.ghost.position = hunter.position + Vector3(0, 1.2, -3.0)
	pilot.ghost.show()
	pilot._update_music(0.8)
	pilot.ghost.position = original_at
	pilot.ghost.visible = original_visibility
	if pilot.music_chase.stream == null or not is_equal_approx(pilot.music_chase.volume_db, -10.0):
		_fail("A trilha de perseguição não acompanhou a aproximação do fantasma.")
		return false
	pilot._update_music(0.8)
	pilot._select_kit(1)
	pilot.emf_level = 3
	pilot._update_emf_whistle(0.25)
	if not pilot.emf_whistle.playing or not is_equal_approx(pilot.emf_whistle.pitch_scale, 1.23):
		_fail("O assobio do EMF não acompanhou o nível do sinal.")
		return false
	pilot.emf_level = 1
	pilot._update_emf_whistle(0.25)
	if pilot.emf_whistle.playing:
		_fail("O assobio do EMF não parou sem sinal.")
		return false
	if not _verify_audio_config_recovery():
		return false
	print("AUDIO PASS: buses, volume and mute, radio, local and remote weapons, chase, EMF")
	return true


func _verify_audio_config_recovery() -> bool:
	var file := FileAccess.open(Pilot.Audio.settings_path, FileAccess.WRITE)
	if file == null:
		_fail("Não foi possível preparar as configurações de áudio inválidas.")
		return false
	file.store_string("[volume]\nVoice=0.33\n[broken")
	file.close()
	var print_errors := Engine.print_error_messages
	Engine.print_error_messages = false
	var result := Pilot.Audio.save_settings(&"UI", 0.25)
	Engine.print_error_messages = print_errors
	var config := ConfigFile.new()
	if result != OK or config.load(Pilot.Audio.settings_path) != OK \
			or not is_equal_approx(config.get_value("volume", &"UI", 1.0), 0.25) \
			or config.has_section_key("volume", &"Voice"):
		_fail("Salvar um volume deve recuperar as configurações de áudio inválidas.")
		return false
	print("AUDIO CONFIG PASS: a volume change recovers a malformed settings file")
	return true


func _verify_reader(pilot: Pilot) -> bool:
	var hunter := pilot.local_hunter
	var original_at := hunter.position
	var original_ghost := pilot.ghost.position
	var original_visibility := pilot.ghost.visible
	var original_clues := pilot.targets_checked
	var original_solved := pilot.solved
	var original_dispersed := pilot.ghost_dispersed
	var away := Pilot.Farm.grounded(Vector3(0, 0.05, 13.4))
	var view := hunter.equipment_view
	var temperature := view.temperature_display

	pilot._select_kit(1)

	# Aparição à vista: leitor e termômetro reagem.
	hunter.position = away
	pilot.ghost.position = away + Vector3.UP * 1.2
	pilot.ghost.show()
	pilot._update_hud()
	if not _reads(pilot, 5, 5):
		_fail("A aparição junto ao caçador deve subir o EMF e baixar a temperatura.")
		return false
	if not temperature.is_visible_in_tree() or temperature.text != "-8 °C":
		_fail("O visor deve mostrar -8 °C junto à aparição.")
		return false
	pilot.ghost.position = away + Vector3.BACK * 4.0
	pilot._update_hud()
	if not _reads(pilot, 3, 3) or temperature.text != "-3 °C":
		_fail("O visor deve acompanhar uma leitura intermediária.")
		return false

	pilot.ghost.hide()
	pilot.ghost_dispersed = false
	pilot._update_hud()
	if not _reads(pilot, 1, Pilot.LURKING_COLD) or temperature.text != "-3 °C":
		_fail("A aparição oculta deve ser sentida pelo frio, mais fraco.")
		return false
	pilot.ghost_dispersed = true

	# Uma prova por perto não mexe no leitor: achar é com os olhos.
	for clue: Vector3 in [pilot.targets[0], pilot.targets[1]]:
		hunter.position = clue - Vector3.UP * 1.25
		pilot._update_hud()
		if pilot._emf_level(hunter.position) != 1:
			_fail("O EMF não pode apontar onde está uma prova.")
			return false

	# Aparição à vista: EMF e frio sobem juntos.
	pilot.ghost.position = hunter.position + Vector3.UP * 1.2
	pilot.ghost.show()
	pilot._update_hud()
	if pilot._emf_level(hunter.position) < 4 or not _reads(pilot, pilot._emf_level(hunter.position), 5):
		_fail("EMF e frio devem ser lidos ao mesmo tempo.")
		return false

	# O cemitério e a fraqueza só aparece com as três etapas.
	pilot.ghost.hide()
	var cemetery := Pilot.Farm.Terrain.VALE_CEMETERY
	hunter.position = Pilot.Farm.grounded(Vector3(cemetery.x, 0.04, cemetery.y))
	for found: int in [0, 3, 6, 9]:
		var checked := []
		for i in range(9):
			checked.append(i < found)
		pilot.targets_checked = checked
		pilot.solved = [found >= 3, found >= 6, found >= 9]
		pilot._update_hud()
		var all: bool = found == 9
		if pilot._emf_level(hunter.position) != 1 or pilot.journal.text.contains(Pilot.RITUAL_LOG[0]) != all or pilot._cold_level(hunter.position) != 1:
			_fail("O diário ou o EMF do cemitério não respeitam as três etapas.")
			return false

	if temperature.text != "2 °C":
		_fail("O visor deve voltar a 2 °C sem a aparição.")
		return false
	pilot._select_kit(2)
	view.transition.custom_step(0.25)
	if temperature.is_visible_in_tree():
		_fail("O visor do termômetro deve sumir quando o leitor é guardado.")
		return false
	pilot._select_kit(1)
	view.transition.custom_step(0.25)
	print("TEMPERATURE PASS: 2 °C ambient, -3 °C intermediate, -8 °C near the ghost, hidden when stowed")
	hunter.position = original_at
	pilot.ghost.position = original_ghost
	pilot.ghost.visible = original_visibility
	pilot.targets_checked = original_clues
	pilot.solved = original_solved
	pilot.ghost_dispersed = original_dispersed
	pilot._update_hud()
	pilot._select_kit(Pilot.Equipment.FLASHLIGHT_SLOT)
	print("READER PASS: EMF and cold follow the apparition only; proofs stay silent")
	return true


func _reads(pilot: Pilot, emf: int, cold: int) -> bool:
	if pilot.emf_level != emf:
		return false
	var view := pilot.local_hunter.equipment_view
	for i in range(5):
		if view.leds[i].emission_enabled != (i < emf) or view.cold_leds[i].emission_enabled != (i < cold):
			return false
	return true


func _verify_guest_shot_history(pilot: Pilot) -> bool:
	var guest_id := pilot.peer_ids[1]
	var guest: Pilot.Hunter = pilot.hunters[guest_id]
	var origin := guest.head.global_position
	var aim := Vector3.BACK
	var original_at := pilot.ghost.position
	var in_range := origin + aim * 10.85
	var out_of_range := origin + aim * 11.15
	pilot._ghost_shot_history.clear()
	pilot.ghost.show()
	pilot.ghost.position = in_range
	pilot._remember_ghost_position()
	pilot._update_ghost_position(out_of_range)
	pilot._interpolate_ghost(1.0 / 60.0)
	var displayed := pilot.ghost.global_position
	pilot.ghost.position = out_of_range
	if not pilot._clear_line(origin, out_of_range) or not pilot._aims_at(origin, aim, displayed, 11.0, 0.7) \
			or pilot._aims_at(origin, aim, out_of_range, 11.0, 0.7):
		_fail("O teste deve reproduzir a diferença de alcance entre a interpolação e a posição do servidor.")
		return false
	if pilot._ghost_in_weapon_sight(origin, aim, 11.0, false) \
			or pilot._ghost_in_weapon_sight(origin, -aim, 11.0, true):
		_fail("O histórico não deve mudar o disparo local nem aceitar um disparo na direção errada.")
		return false
	pilot._ghost_shot_history[0].timestamp_ms -= Pilot.GUEST_SHOT_GRACE_MS + 1
	if pilot._ghost_in_weapon_sight(origin, aim, 11.0, true):
		_fail("Uma posição antiga do fantasma não deve aceitar um disparo.")
		return false
	pilot.ghost.position = in_range
	pilot._remember_ghost_position()
	pilot.ghost.position = out_of_range
	var shells: int = pilot.supplies[guest_id][0]
	pilot._handle_action(guest_id, 1, 2, aim)
	if pilot.ghost.visible or pilot.supplies[guest_id][0] != shells - 1 or not pilot._ghost_shot_history.is_empty():
		_fail("O disparo do convidado deve consumir um cartucho e dispersar o fantasma sem deixar posições antigas.")
		return false
	pilot.banished_for = 0.0
	pilot.cooldown[guest_id] = 0.0
	pilot.supplies[guest_id][0] = shells
	pilot._set_apparition.rpc(original_at, 0.0, false, false)
	pilot._send_state()
	print("GUEST SHOT PASS: interpolated ghost hit across the range boundary; stale and off-aim samples rejected")
	return true


func _host_scenario(pilot: Pilot) -> void:
	var guest_id := pilot.peer_ids[1]
	var guest: Pilot.Hunter = pilot.hunters[guest_id]
	# Golpe não atravessa a parede oeste do casarão.
	var health_before: int = pilot.health[1]
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(-12.0, 0.04, 0))
	await physics_frame
	_charge_from(pilot, Pilot.Farm.grounded(Vector3(-12.95, 0.04, 0)) + Vector3.UP * 1.2)
	pilot._set_ghost_attack_pose(Pilot.CharacterAnimator.GhostPose.LUNGE_STRIKE, 1)
	pilot._ghost_phase_left = 0.3
	for frame in range(3):
		await physics_frame
	if pilot.health[1] != health_before or pilot._reachable_ghost_target() == 1:
		_fail("O golpe do fantasma não deve atravessar paredes.")
		return
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(0, 0.05, 13.4))
	await physics_frame

	if route == "loss":
		pilot.health[1] = 25
		pilot.health[guest_id] = 25
		_charge_from(pilot, pilot.local_hunter.position + Vector3.UP * 1.2)
		while pilot.health[1] > 0:
			await physics_frame
		await create_timer(0.4).timeout
		if pilot.ghost.visible:
			_fail("O fantasma não sumiu depois do golpe.")
			return
		_charge_from(pilot, guest.position + Vector3.UP * 1.2)
		return

	_charge_from(pilot, guest.position + Vector3.UP * 1.2)
	pilot.health[guest_id] = 25
	# O fantasma procura o caçador mais próximo; afaste-se antes do golpe.
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(-5, 0.04, 12))
	var telegraphed := false
	while pilot.health[guest_id] > 0:
		await physics_frame
		telegraphed = telegraphed or pilot._ghost_pose == Pilot.CharacterAnimator.GhostPose.LUNGE_TELEGRAPH
	if not telegraphed or pilot._ghost_pose != Pilot.CharacterAnimator.GhostPose.LUNGE_STRIKE:
		_fail("O golpe autoritativo deve vir depois da preparação e durante a investida.")
		return
	if pilot.outcome != 0:
		_fail("Um único caçador derrubado não deve encerrar o caso.")
		return
	pilot.ghost.position = pilot.ghost_spawn
	pilot.local_hunter.position = guest.position + Vector3.LEFT
	await physics_frame
	pilot._handle_action(1, 2, 1, Vector3.FORWARD)
	await create_timer(Pilot.REVIVE_SECONDS + 0.2).timeout
	if pilot.health[guest_id] != 50:
		_fail("Reanimação não restaurou a vida do parceiro.")
		return

	_charge_from(pilot, pilot.local_hunter.head.global_position + Vector3.FORWARD * 4.0)
	pilot._handle_action(1, 1, 2, Vector3.FORWARD)
	if pilot.ghost.visible or not pilot.ghost_dispersed:
		_fail("O fantasma não se dispersou após o disparo de sal.")
		return

	if not await _investigate(pilot, guest_id):
		return
	pilot.hud.close_document()
	var correct: int = pilot.FIRST_GRAVE_TARGET + pilot.vale.layout.correct
	var grave: Vector3 = pilot.targets[correct]
	var stand := _stand_for(pilot, correct)
	await _interact_at(pilot, grave, stand, 1)
	pilot._update_hud()
	if pilot.grave_stage != 1 or not pilot.journal.text.ends_with("O frio sobe da cova. Salguem os ossos."):
		_fail("O diário não indicou o sal depois de expor os ossos.")
		return
	_calm(pilot)
	await _interact_at(pilot, grave, stand, 5)
	if pilot.grave_stage != 1:
		_fail("O fogo ignorou a etapa do sal.")
		return
	if not pilot.notice.begins_with("A ordem importa: sal, depois fogo."):
		_fail("A tentativa de usar fogo cedo não indicou a ordem do ritual.")
		return
	if pilot.local_hunter.equipment_view.fuel_flame.visible:
		_fail("Uma tentativa de fogo rejeitada mostrou a ignição.")
		return
	_calm(pilot)
	await _interact_at(pilot, grave, stand, 4)
	var view := pilot.local_hunter.equipment_view
	if view.motion == null or not view.motion.is_running():
		_fail("O sal aceito não iniciou o gesto em primeira pessoa.")
		return
	view.motion.custom_step(0.26)
	if view.items[3].rotation.x > -1.0:
		_fail("O gesto não inclinou o recipiente de sal.")
		return
	pilot._update_hud()
	if not pilot.journal.text.ends_with("O frio atravessa o sal. Queimem os ossos."):
		_fail("O diário não indicou o fogo depois do sal.")
		return
	_calm(pilot)
	await _interact_at(pilot, grave, stand, 5)
	if view.motion == null or not view.motion.is_running():
		_fail("O fogo aceito não iniciou o gesto em primeira pessoa.")
		return
	view.motion.custom_step(0.30)
	if view.can_grip.rotation.z > -1.0 or view.fuel_flame.visible:
		_fail("A gasolina deve ser derramada antes da ignição.")
		return
	view.motion.custom_step(0.35)
	if not view.fuel_flame.visible:
		_fail("O gesto não acendeu o isqueiro.")
		return
	print("FP RITUAL PASS: rejected early fire, accepted salt shake, pour and ignition")


## Três etapas, sustos sem dano, cova errada e, por fim, as três provas juntas.
func _investigate(pilot: Pilot, guest_id: int) -> bool:
	var correct: int = pilot.vale.layout.correct
	var right: int = pilot.FIRST_GRAVE_TARGET + correct
	await _interact_at(pilot, pilot.targets[right], _stand_for(pilot, right), 1)
	if pilot.grave_stage != 0 or pilot.notice != pilot.GRAVE_LOCKED:
		_fail("A cova foi aberta antes da investigação.")
		return false
	await _collect(pilot, 3)
	if pilot.targets_checked[3]:
		_fail("Uma prova da etapa 2 foi aceita antes de fechar a etapa 1.")
		return false
	await _collect(pilot, 0)
	if not pilot.hud.reader.visible or not pilot.hud._reader_body.get_parsed_text().begins_with("Safra de 1978."):
		_fail("Examinar uma prova deve abrir o documento para leitura.")
		return false
	pilot.hud.close_document()
	pilot._update_hud()
	if not pilot.journal.text.contains("Casarão — folha de pagamento") or pilot.journal.text.contains("Alojamento — retrato"):
		_fail("A primeira prova não entrou sozinha no diário.")
		return false
	while not pilot.targets_checked[1]:
		await physics_frame
	pilot.moments_enabled = true
	var health: int = pilot.health[1]
	_calm(pilot)
	await _collect(pilot, 2)
	if pilot.stage_done(1) or pilot.vale.gate_open[0]:
		_fail("Achar as provas não pode fechar a etapa sozinho.")
		return false
	_calm(pilot)
	pilot.moments_enabled = false
	Solver.fill(pilot, 1, 1, {"nome": "Bento"})
	pilot._apply_check(1, 1)
	if pilot.stage_done(1) or pilot.notice != Pilot.SHEET_WRONG or pilot.sheet_cooldown <= 0.0:
		_fail("Uma ficha errada deve ser recusada sem dizer o campo.")
		return false
	Solver.fill(pilot, 1, 1)
	pilot._apply_check(1, 1)
	if pilot.stage_done(1):
		_fail("A ficha não pode ser conferida durante a pausa do erro.")
		return false
	pilot.moments_enabled = true
	Solver.solve(pilot, 1, 1)
	if not pilot.stage_done(1) or not pilot.vale.gate_open[0] or pilot.vale.gate_open[1]:
		_fail("Fechar a etapa 1 deve abrir somente a primeira porteira.")
		return false
	if not pilot.ghost.visible or pilot.moment_left <= 0.0:
		_fail("Fechar a etapa não mostrou o vulto na porteira.")
		return false
	_calm(pilot)
	pilot.moments_enabled = false
	await _collect(pilot, 3)
	pilot.moments_enabled = true
	await _collect(pilot, 5)
	for frame in range(20):
		await physics_frame
	if not pilot.targets_checked[5] or pilot.health[1] != health:
		_fail("O susto da prova-chave não pode causar dano.")
		return false
	pilot.moments_enabled = false
	_calm(pilot)
	await _collect(pilot, 4)
	Solver.solve(pilot, 1, 2)
	if not pilot.stage_done(2) or not pilot.vale.gate_open[1]:
		_fail("Fechar a etapa 2 não abriu a porteira do bosque.")
		return false
	for index in [6, 7, 8]:
		await _collect(pilot, index)
	if pilot._grave_found():
		_fail("As nove provas sem a última ficha não liberam o ritual.")
		return false
	Solver.solve(pilot, 1, 3)
	if not pilot._grave_found():
		_fail("A ficha completa não liberou o ritual.")
		return false
	pilot._update_hud()
	if not pilot.journal.text.contains(Pilot.RITUAL_LOG[0]) or pilot.journal.text.contains("Margaret Hargrove o enterrou"):
		_fail("O diário deve liberar o ritual sem entregar a conclusão.")
		return false
	# Cova errada: gasta sal e provoca investida, sem abrir nada.
	var wrong: int = pilot.FIRST_GRAVE_TARGET + (correct + 1) % 6
	var salt: int = pilot.supplies[1][1]
	await _interact_at(pilot, pilot.targets[wrong], _stand_for(pilot, wrong), 1)
	if pilot.grave_stage != 0 or pilot.supplies[1][1] != maxi(0, salt - 1) or not pilot.ghost.visible:
		_fail("A cova errada deve gastar o sal e atrair o fantasma.")
		return false
	_calm(pilot)
	pilot.health[1] = 100
	pilot.health[guest_id] = 100
	pilot.supplies[1][1] = salt
	pilot._send_state()
	print("STAGES PASS: gating, gates, scripted moments without damage and wrong-grave penalty")
	return true


func _collect(pilot: Pilot, index: int) -> void:
	await _interact_at(pilot, pilot.targets[index], _stand_for(pilot, index), 1)


func _guest_scenario(pilot: Pilot) -> void:
	var id := pilot.peer_ids[1]
	while not pilot.local_hunter.downed:
		await physics_frame
	while pilot.local_hunter.downed:
		await physics_frame
	if pilot.health[id] != 50:
		_fail("O parceiro reanimado não recebeu o novo estado.")
		return
	while not pilot.ghost_dispersed:
		await physics_frame
	if pilot.ghost.visible:
		_fail("O convidado continuou vendo a aparição dispersada.")
		return
	while pilot.ghost_dispersed:
		await physics_frame
	if pilot.ghost.visible:
		_fail("A aparição deve voltar escondida.")
		return
	print("GHOST PASS: guest received banishment and return")
	pilot._update_hud()
	while not pilot.targets_checked[0]:
		await physics_frame
	pilot._update_hud()
	if not pilot.journal.text.contains("Casarão — folha de pagamento") or pilot.journal.text.contains("Alojamento — retrato"):
		_fail("A prova do casarão não chegou sozinha ao diário do convidado.")
		return
	pilot.local_hunter.position = Pilot.Farm.grounded(_stand_for(pilot, 1))
	await create_timer(0.22).timeout
	var aim := pilot.local_hunter.head.global_position.direction_to(pilot.targets[1])
	pilot._request_action.rpc_id(1, 0, 1, aim)


func _verify_map(pilot: Pilot) -> bool:
	var space := pilot.farm.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.5
	var head := pilot.local_hunter.head.position.y
	var home := pilot.local_hunter.position
	pilot.local_hunter.position = Vector3(60, 0.04, 70)
	for opened in range(3):
		for number: int in [1, 2]:
			pilot.vale.set_gate(number, opened >= number)
		await create_timer(1.8).timeout
		await physics_frame
		var reach := _flood(space, capsule, Vector2(0, 13))
		var north := 0.0
		for cell: Vector2i in reach:
			north = minf(north, cell.y * STEP)
		var limit: float = [Pilot.Farm.Terrain.GATE_ONE.y, Pilot.Farm.Terrain.GATE_TWO.y, -96.0][opened]
		if north < limit:
			_fail("A porteira fechada deixou passar: z=%.1f na etapa %d." % [north, opened + 1])
			return false
		var last := 2 if opened < 2 else 3
		for index in range(pilot.targets.size() - 1):
			var stage := index / 3 + 1 if index < 9 else 3
			if stage != opened + 1:
				continue
			if not _reachable_target(pilot, reach, head, index):
				_fail("Alvo %d inalcançável na etapa %d (%s)." % [index, stage, pilot.targets[index]])
				return false
		if opened == 0 and not _reachable_target(pilot, reach, head, pilot.TRUNK_TARGET):
			_fail("O porta-malas ficou inalcançável.")
			return false
	for number: int in [1, 2]:
		pilot.vale.set_gate(number, false)
	await create_timer(1.8).timeout
	pilot.local_hunter.position = home
	print("MAP PASS: gates hold each region and all proofs, six graves and trunk are reachable")
	return true


const STEP := 0.4


func _flood(space: PhysicsDirectSpaceState3D, capsule: CapsuleShape3D, from: Vector2) -> Dictionary:
	var start := Vector2i((from / STEP).round())
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			var at := Vector2(next) * STEP
			if seen.has(next) or absf(at.x) > 45.0 or at.y > 22.0 or at.y < -90.0:
				continue
			query.transform = Transform3D(Basis.IDENTITY,
				Vector3(at.x, Pilot.Farm.terrain_height(at.x, at.y) + 1.15, at.y))
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = true
				queue.append(next)
	return seen


func _reachable_target(pilot: Pilot, reach: Dictionary, head: float, index: int) -> bool:
	var target: Vector3 = pilot.targets[index]
	var center := Vector2i((Vector2(target.x, target.z) / STEP).round())
	for x in range(-6, 7):
		for z in range(-6, 7):
			var cell := center + Vector2i(x, z)
			if not reach.has(cell):
				continue
			var at := Vector2(cell) * STEP
			var eye := Vector3(at.x, Pilot.Farm.terrain_height(at.x, at.y) + head, at.y)
			if pilot._target_at(eye, eye.direction_to(target)) == index:
				return true
	return false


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


func _calm(pilot: Pilot) -> void:
	pilot.moment_left = 0.0
	pilot.banished_for = 0.0
	pilot.attack_timer = 5.0
	pilot.ghost.position = pilot.ghost_spawn
	pilot.ghost_ai.vanish()
	pilot._sync_apparition()


## Os dois se revezam na maleta: há um item de cada, então o que um pega some para o outro.
func _verify_shared_trunk(pilot: Pilot) -> bool:
	var id: int = root.multiplayer.get_unique_id()
	if hosting:
		if not await _verify_loadout(pilot) or not await _verify_primary_click(pilot):
			return false
		_signal_trunk(pilot, 1)
		await _await_trunk(2)
		for slot in [1, 3, 6]:
			if pilot.trunk_case.is_stocked(slot):
				_fail("O item pego pelo parceiro deve sumir da maleta do host.")
				return false
		for slot in [4, 5, 2]:
			if not await _click_cradle(pilot, slot, false):
				return false
		_signal_trunk(pilot, 3)
		await _await_trunk(4)
	else:
		await _await_trunk(1)
		var partner: int = pilot.peer_ids[0]
		for slot in [4, 5, 2]:
			if pilot.trunk_case.is_stocked(slot) or pilot._holder(slot) != partner:
				_fail("O item pego pelo host deve sumir da maleta do parceiro.")
				return false
		pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(Pilot.Farm.TRUNK.x, 0.02, Pilot.Farm.TRUNK.z - 0.45))
		# O host valida a distância pela pose recebida; espera ela chegar.
		await create_timer(0.3).timeout
		pilot._request_cradle.rpc_id(1, 2, true)
		_aim_cradle(pilot, 2)
		_click_defend(pilot)
		for slot in [1, 3, 6]:
			if not await _click_cradle(pilot, slot, true):
				return false
		if pilot.loadout[id] != [1, 3, 6] or 2 in pilot.loadout[id]:
			_fail("O parceiro não pode pegar um item que já saiu da maleta.")
			return false
		_signal_trunk(pilot, 2)
		await _await_trunk(3)
		for slot in [1, 3, 6]:
			if not await _click_cradle(pilot, slot, false):
				return false
		if not await _verify_loadout(pilot) or not await _verify_primary_click(pilot):
			return false
		for slot in [4, 5, 2]:
			if not await _click_cradle(pilot, slot, false):
				return false
		_signal_trunk(pilot, 4)
	print("SHARED TRUNK PASS: ", "host" if hosting else "guest")
	return true


func _signal_trunk(pilot: Pilot, step: int) -> void:
	lobby_probe.advance_trunk.rpc_id(pilot.peer_ids[1 if hosting else 0], step)


func _await_trunk(step: int) -> void:
	while lobby_probe.trunk_step < step:
		await process_frame


func _verify_loadout(pilot: Pilot) -> bool:
	var id: int = root.multiplayer.get_unique_id()
	if not pilot.loadout[id].is_empty() or pilot.supplies[id] != [0, 0, 0, 0]:
		_fail("Os caçadores devem começar de mãos vazias.")
		return false
	pilot._select_kit(2)
	if pilot.kit == 2:
		_fail("Não deve ser possível empunhar um item que não foi pego.")
		return false
	if pilot.local_hunter.equipment_view.visible:
		_fail("De mãos vazias, nenhum equipamento deve aparecer.")
		return false
	var trunk := Pilot.Farm.TRUNK
	pilot.local_hunter.position = Pilot.Farm.grounded(Vector3(trunk.x, 0.02, trunk.z - 0.45))
	await physics_frame
	var aim := pilot.local_hunter.head.global_position.direction_to(trunk)
	if pilot._target_at(pilot.local_hunter.head.global_position, aim) != pilot.TRUNK_TARGET:
		_fail("A mira deve alcançar o porta-malas na traseira do Maverick.")
		return false
	for slot in range(1, 7):
		_aim_cradle(pilot, slot)
		if pilot._aimed_cradle() != slot or not pilot.trunk_case.is_stocked(slot):
			_fail("Cada item deve estar visível e apontável na maleta.")
			return false
	var reserve_before: int = pilot.trunk_shells if hosting else -1
	for slot in [4, 2, 5]:
		if not await _click_cradle(pilot, slot, true):
			return false
	# A reserva é dividida: o parceiro pode ter gasto um cartucho do bolso antes.
	if pilot.loadout[id] != [4, 2, 5] or pilot.supplies[id].slice(0, 3) != [6, Pilot.SALT_STOCK, 1] or pilot.supplies[id][3] < 5:
		_fail("Os itens clicados não chegaram com munição, sal e gasolina.")
		return false
	if hosting:
		var spent := reserve_before - pilot.trunk_shells
		if spent < 12 or spent > 24:
			_fail("Os cartuchos devem sair da reserva contada do porta-malas.")
			return false
	_aim_cradle(pilot, 6)
	_click_defend(pilot)
	for frame in range(20):
		await physics_frame
	if pilot.loadout[id].size() != 3 or not pilot.trunk_case.is_stocked(6):
		_fail("A maleta deve recusar o quarto item e mantê-lo no berço.")
		return false
	if not await _click_cradle(pilot, 2, false) or not await _click_cradle(pilot, 2, true):
		return false
	if pilot.loadout[id] != [4, 5, 2]:
		_fail("Devolver e pegar de novo deve reordenar as teclas 1 a 3.")
		return false
	var listed: Array = pilot._wheel_entries().map(func(entry: Dictionary) -> Array: return [entry.key, entry.slot])
	if listed != [[1, 4], [2, 5], [3, 2]]:
		_fail("A roda deve listar os itens na ordem das teclas.")
		return false
	# A tecla escolhe pela posição na carga, não pelo tipo do item.
	pilot.local_hunter.head.rotation.x = 0.0
	pilot._update_hud()
	for pair: Array in [[KEY_1, 4], [KEY_2, 5], [KEY_3, 2]]:
		var key := InputEventKey.new()
		key.physical_keycode = pair[0]
		key.pressed = true
		# Headless não captura o mouse, então a tecla entra direto no roteador da carga.
		pilot._select_from_keys(key)
		if pilot.kit != pair[1] or not pilot.local_hunter.equipment_view.visible:
			_fail("As teclas 1 a 3 devem empunhar os itens pegos na maleta.")
			return false
	pilot._select_kit(1)
	if pilot.kit != 2:
		_fail("Um item fora da carga não deve ser selecionável.")
		return false
	pilot._select_kit(4)
	print("LOADOUT PASS: click to take and return from the trunk case, three items on keys 1-3")
	return true


func _aim_cradle(pilot: Pilot, slot: int) -> void:
	var hunter := pilot.local_hunter
	var aim := hunter.head.global_position.direction_to(pilot.trunk_case.cradle_point(slot))
	hunter.rotation.y = atan2(-aim.x, -aim.z)
	hunter.head.rotation.x = asin(aim.y)
	hunter.head.force_update_transform()


func _click_defend(pilot: Pilot) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	pilot._unhandled_input(click)


func _click_cradle(pilot: Pilot, slot: int, take: bool) -> bool:
	var id: int = root.multiplayer.get_unique_id()
	_aim_cradle(pilot, slot)
	_click_defend(pilot)
	var limit := Time.get_ticks_msec() + 4000
	while (slot in pilot.loadout[id]) != take and Time.get_ticks_msec() < limit:
		await process_frame
	if (slot in pilot.loadout[id]) != take or pilot.trunk_case.is_stocked(slot) == take:
		_fail("O clique na maleta não moveu o item %d." % slot)
		return false
	return true


func _verify_primary_click(pilot: Pilot) -> bool:
	var id: int = root.multiplayer.get_unique_id()
	pilot._select_kit(2)
	pilot.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var shells_before: int = pilot.supplies[id][0]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	pilot._unhandled_input(click)
	var limit := Time.get_ticks_msec() + 2500
	while pilot.supplies[id][0] == shells_before and Time.get_ticks_msec() < limit:
		await process_frame
	if pilot.supplies[id][0] != shells_before - 1:
		_fail("O clique que recaptura o mouse deve disparar a espingarda no mesmo clique.")
		return false
	print("PRIMARY CLICK PASS: recapture click fires the equipped shotgun")
	await create_timer(1.0).timeout
	var spare: int = pilot.supplies[id][3]
	pilot._send_action(5)
	limit = Time.get_ticks_msec() + 2500
	while pilot.supplies[id][0] != 6 and Time.get_ticks_msec() < limit:
		await process_frame
	if pilot.supplies[id][0] != 6 or pilot.supplies[id][3] != spare - 1:
		_fail("Recarregar deve passar cartuchos do bolso para a arma.")
		return false
	await create_timer(1.7).timeout
	print("RELOAD PASS: pocket shells refill the shotgun")
	return true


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
		pilot._handle_action(1, 0, slot, aim)


func _press_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	root.push_input(event, true)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _on_session_lost(message: String) -> void:
	if not verified_outcome:
		_fail(message)
