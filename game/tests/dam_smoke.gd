## Smoke test do Caso 3 (A Sombra do Silêncio). Dois processos:
##   godot --headless --path game --script res://tests/dam_smoke.gd -- --host
##   godot --headless --path game --script res://tests/dam_smoke.gd
## Passe --loss nos dois para o caminho de derrota.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const DamCase := preload("res://scripts/dam_case.gd")
const StalkerAI := preload("res://scripts/stalker_ai.gd")
const Hunter := preload("res://scripts/hunter.gd")
const SMOKE_TIMEOUT_SECONDS := 90.0

var game: Main
var hosting := false
var route := "win"
var verified_outcome := false


func _initialize() -> void:
	DamCase.Audio.settings_path = "user://audio_dam_smoke_%d.cfg" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	hosting = "--host" in args
	route = "loss" if "--loss" in args else "win"
	create_timer(SMOKE_TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("O teste excedeu o tempo limite."))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(DamCase.Audio.settings_path):
		DirAccess.remove_absolute(DamCase.Audio.settings_path)


func _run() -> void:
	game = MainScene.instantiate() as Main
	root.add_child(game)
	if hosting:
		game.case_picker.select(2)
		game.case_picker.item_selected.emit(2)
		# A Represa saiu do lobby (o Caso 3 agora é o hospital); o teste a abre pelo id.
		game.network.pair_ready.disconnect(game._on_pair_ready)
		game.network.pair_ready.connect(func(other: int) -> void:
			var pair := PackedInt32Array([1, other])
			game._start_case.rpc_id(other, pair, DamCase.CASE_ID, 1)
			game._start_case.call_deferred(pair, DamCase.CASE_ID, 1))
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	game.network.session_lost.connect(_on_session_lost)
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as DamCase
	if pilot == null:
		_fail("O caso iniciado não é A Sombra do Silêncio.")
		return
	await physics_frame
	if pilot.peer_ids.size() != 2 or pilot.local_hunter == null or not pilot.local_hunter.camera.current:
		_fail("O caso não iniciou com dois caçadores e uma câmera local.")
		return
	if pilot.farm == null or pilot.ghost == null:
		_fail("O vale ou a criatura não foram construídos.")
		return
	var detail := pilot.farm.get_node_or_null("TerrainDetail")
	if detail != null:
		while not detail.scenery_populated:
			await process_frame
	if not await _verify_opening(pilot):
		return
	if hosting:
		if not await _verify_noise_mechanic(pilot):
			return
		if not await _verify_decoy(pilot):
			return
		await _host_scenario(pilot)
	elif route == "win":
		await _guest_scenario(pilot)
	while pilot.outcome == 0:
		await process_frame
	var expected := 1 if route == "win" else -1
	if pilot.outcome != expected or not pilot.finish.visible:
		_fail("O resultado do caso não foi sincronizado.")
		return
	verified_outcome = true
	print("DAM PASS: ", "host" if hosting else "guest", " / ", route)
	await create_timer(1.2).timeout
	quit()


func _verify_opening(pilot: DamCase) -> bool:
	if pilot.hud == null or pilot.journal == null:
		_fail("O HUD do caso não foi construído.")
		return false
	# Silêncio: parada, a caçadora não deve atrair a criatura.
	for frame in range(30):
		await physics_frame
	if pilot.ghost_ai.state == StalkerAI.State.CHARGE:
		_fail("A Sombra investiu contra uma caçadora parada e em silêncio.")
		return false
	print("OPENING PASS: dois caçadores, criatura espreitando, silêncio não atrai")
	return true


func _verify_noise_mechanic(pilot: DamCase) -> bool:
	# Correr perto da criatura deve atraí-la; o tiro de sal é o som mais alto do vale.
	var hunter := pilot.local_hunter
	var original := hunter.position
	pilot.ghost.position = Vector3(hunter.position.x + 12.0, pilot.ghost.position.y, hunter.position.z)
	last_noise_test_reset(pilot)
	# Simula passos de corrida: desloca o caçador rápido por alguns frames.
	var heard := false
	for frame in range(40):
		hunter.position += Vector3(-0.14, 0, 0)
		pilot.ghost_ai.hear(hunter.position, pilot._noise_at(hunter.position, pilot.SPRINT_NOISE))
		await physics_frame
		if pilot.ghost_ai.state != StalkerAI.State.LURK:
			heard = true
	if not heard:
		_fail("Corrida próxima não atraiu a Sombra.")
		return false
	if pilot.ghost_ai.state == StalkerAI.State.CHARGE or pilot.ghost_ai.attack_enabled:
		_fail("A Sombra não pode investir antes da investigação abrir os ossos.")
		return false
	var gap_before := Vector2(pilot.ghost.position.x - hunter.position.x, pilot.ghost.position.z - hunter.position.z).length()
	for frame in range(45):
		pilot._feed_noise(hunter.position, pilot.SPRINT_NOISE)
		await physics_frame
	var gap_after := Vector2(pilot.ghost.position.x - hunter.position.x, pilot.ghost.position.z - hunter.position.z).length()
	if gap_after >= gap_before:
		_fail("A Sombra não se aproximou da fonte de ruído.")
		return false
	print("NOISE PASS: corrida atrai e aproxima a criatura")
	pilot.ghost_ai.scatter(0.1)
	hunter.position = original
	pilot.ghost.position = pilot.ghost_spawn
	return true


func last_noise_test_reset(pilot: DamCase) -> void:
	pilot.ghost_ai.scatter(0.1)
	pilot.ghost_ai.hidden = false


func _verify_decoy(pilot: DamCase) -> bool:
	# Larga a isca com o slot 0 e confirma que a criatura investiga o gravador.
	var hunter := pilot.local_hunter
	pilot.kit = DamCase.Equipment.TAPE_RECORDER_SLOT
	pilot._handle_action(1, 1, DamCase.Equipment.TAPE_RECORDER_SLOT, Vector3.FORWARD)
	if not pilot.decoy_at.has(1):
		_fail("O gravador não foi largado com o slot 0.")
		return false
	if not pilot.decoy_nodes.has(1) or not pilot.decoy_nodes[1].visible:
		_fail("O prop da isca não apareceu no mundo.")
		return false
	await process_frame
	# A isca deve puxar a atenção da criatura mesmo longe dos caçadores.
	pilot.ghost_ai.scatter(0.1)
	pilot.ghost_ai.hidden = false
	pilot.ghost.position = pilot.decoy_at[1] + Vector3(9.0, 1.2, 0)
	for frame in range(30):
		await physics_frame
	var focus_gap := Vector2(pilot.ghost_ai.focus.x - pilot.decoy_at[1].x, pilot.ghost_ai.focus.z - pilot.decoy_at[1].z).length()
	if pilot.ghost_ai.state == StalkerAI.State.LURK or focus_gap > 2.5:
		_fail("A Sombra não investigou a isca sonora.")
		return false
	print("DECOY PASS: isca sonora implantada atrai a criatura")
	# Recolhe a isca mirando nela.
	var eye: Vector3 = pilot.decoy_at[1] + Vector3(0, 1.4, 1.6)
	var aim: Vector3 = ((pilot.decoy_at[1] as Vector3) + Vector3.UP * 0.1 - eye).normalized()
	var owner := pilot._aims_at_decoy(eye, aim)
	if owner != 1:
		_fail("A mira não encontrou a isca para recolher.")
		return false
	pilot._handle_action(1, 1, DamCase.Equipment.TAPE_RECORDER_SLOT, aim)
	# _handle_decoy recolhe via alcance da cabeça do caçador; garante pelo caminho direto.
	if pilot.decoy_at.has(1):
		pilot.local_hunter.position = pilot.decoy_at[1] + Vector3(0, 0, 1.4)
		await physics_frame
		var head_aim: Vector3 = ((pilot.decoy_at[1] as Vector3) + Vector3.UP * 0.1 - pilot.local_hunter.head.global_position).normalized()
		pilot._handle_action(1, 1, DamCase.Equipment.TAPE_RECORDER_SLOT, head_aim)
	if pilot.decoy_at.has(1):
		_fail("A isca não foi recolhida.")
		return false
	print("DECOY PICKUP PASS: isca recolhida")
	return true


func _host_scenario(pilot: DamCase) -> void:
	if route == "loss":
		pilot.health[1] = 25
		pilot.health[pilot.peer_ids[1]] = 25
		pilot.ghost_ai.charge()
		pilot.ghost.position = pilot.local_hunter.position + Vector3.UP * 1.2
		pilot.attack_timer = 0.0
		pilot._set_ghost_attack_pose(pilot.CharacterAnimator.GhostPose.LUNGE_STRIKE, 1)
		pilot._ghost_phase_left = 0.4
		while pilot.health[1] > 0 or pilot.health[pilot.peer_ids[1]] > 0:
			pilot.health[pilot.peer_ids[1]] = 0
			await physics_frame
			if pilot.health[1] > 0:
				pilot.attack_timer = 0.0
				pilot.ghost.position = pilot.local_hunter.position + Vector3.UP * 1.2
				pilot._set_ghost_attack_pose(pilot.CharacterAnimator.GhostPose.LUNGE_STRIKE, 1)
				pilot._ghost_phase_left = 0.4
		return
	# Caminho de vitória: investigação, grade, sal e fogo.
	await _interact_at(pilot, pilot.TARGETS[0], pilot.Valley.grounded(Vector3(-26, 0.04, 14.5)), 1)
	if not pilot.targets_checked[0]:
		_fail("A pista da estação do guarda não foi registrada.")
		return
	await _interact_at(pilot, pilot.TARGETS[1], pilot.Valley.grounded(Vector3(24, 0.04, -35.3)), 1)
	if not pilot._grave_found():
		_fail("As duas pistas não foram reunidas.")
		return
	pilot._update_hud()
	if not pilot.journal.text.contains("VF-17"):
		_fail("O diário não registrou o selo da concessionária.")
		return
	var remains := pilot.Valley.REMAINS
	await _interact_at(pilot, remains, pilot.Valley.grounded(Vector3(0, 0.04, -42.6)), 1)
	if pilot.grave_stage != 1:
		_fail("A grade não foi aberta para expor os ossos.")
		return
	await _interact_at(pilot, remains, pilot.Valley.grounded(Vector3(0, 0.04, -42.6)), 4)
	if pilot.grave_stage != 2:
		_fail("O sal não avançou o ritual.")
		return
	await _interact_at(pilot, remains, pilot.Valley.grounded(Vector3(0, 0.04, -42.6)), 5)
	print("RITUAL PASS: grade aberta, sal e fogo na ordem")


func _guest_scenario(pilot: DamCase) -> void:
	# O convidado acompanha o resultado pela sincronização de estado.
	while pilot.outcome == 0 and not pilot._grave_found():
		await physics_frame


func _interact_at(pilot: DamCase, target: Vector3, at: Vector3, slot: int) -> void:
	pilot.local_hunter.position = pilot.Valley.grounded(at)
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


func _fail(message: String) -> void:
	push_error(message)
	quit(1)


func _on_session_lost(message: String) -> void:
	if not verified_outcome:
		_fail(message)
