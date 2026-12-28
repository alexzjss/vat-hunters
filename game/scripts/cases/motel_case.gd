extends Node3D

signal leave_requested

const SoloRules := preload("res://scripts/cases/solo_rules.gd")
const AtmospherePost := preload("res://scripts/atmosphere_post.gd")
const ShotgunAmmo := preload("res://scripts/shotgun_ammo.gd")
const SpiritBurst := preload("res://scripts/spirit_burst.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const MotelEnvironment := preload("res://scripts/cases/motel_environment.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const CollectorAI := preload("res://scripts/creatures/mirror_collector_ai.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")

const CASE_ID := "case_04_colecionador_espelhos"
const CASE_TITLE := "O Colecionador de Espelhos"
const CASE_LOCATION := "Vale do Motel"
const TARGETS := MotelEnvironment.TARGETS
const CLUES := [
	"Recepção — livro de hóspedes: “Quarto 7 saiu às 2h13. Quarto 3 saiu às 2h13. Nos espelhos, todos ainda ocupados.” Os nomes repetem o mesmo rosto.",
	"Quarto 7 — recado arranhado atrás do espelho: “Não olhe para ele. Olhe pelo vidro. A luz negra mostra por onde ele passou.”",
	"Letreiro — ordem de reparo: “Cacos vendados com giz de marcação ritual. O círculo só fecha quando não houver fresta para o reflexo escapar.”",
]
const DEDUCTION := "Dedução: o Colecionador viaja entre espelhos. O corpo só se firma sob luz UV; o reflexo denuncia o espelho ativo. Um círculo de giz sem frestas prende a passagem antes do banimento."
const OPENING := "Vale do Motel. Hóspedes somem, mas os espelhos continuam ocupados. Peguem a lanterna UV e o giz no porta-malas."
const GEAR_LOCKED := "A lanterna UV e o giz estão no porta-malas do carro."
const CIRCLE_LOCKED := "Faltam provas. Cruzem recepção, quarto 7 e letreiro antes de arriscar o círculo."
const RITUAL_LOG := [
	"O círculo ainda está aberto. Sigam o rastro UV e fechem cada trecho com o giz [8] + [E/Clique].",
	"O giz cortou a passagem. Esperem o Colecionador cruzar para o espelho dentro do círculo.",
	"Preso no círculo. Firme-o sob a lanterna UV [7] e banam-no com [E/Clique].",
]
const VICTORY := "Colecionador banido. Todos os espelhos do motel voltaram a refletir só os vivos."
const VICTORY_HOOK := "No verso do espelho do escritório, o selo VF-17 marca o quarto vale."
const DEFEAT_SOLO := "O caçador caiu. Pela manhã, há um reflexo a mais no motel."
const DEFEAT := "Os dois caçadores caíram. Pela manhã, há dois reflexos a mais no motel."
const REVIVE_SECONDS := 2.5
const REVIVE_DISTANCE := 2.3
const SILENT_DB := -80.0
const COLLECTOR_ATTACK_DAMAGE := 25
const COLLECTOR_ATTACK_SECONDS := 1.45
const COLLECTOR_EYE_HEIGHT := 1.15
const UV_EXPOSE_SECONDS := 2.8
const TRAIL_SECONDS := 6.0
const CIRCLE_STEPS := 16
const CIRCLE_STEP_INCREMENT := 4
const LIGHT_OFF := 0
const LIGHT_NORMAL := 1
const LIGHT_UV := 2

var peer_ids: PackedInt32Array
var hunters: Dictionary = {}
var health: Dictionary = {}
var supplies: Dictionary = {}
var revive_time: Dictionary = {}
var second_wind := true
var cooldown: Dictionary = {}
## Posição dos cartuchos do bolso dentro de supplies.
var ammo_pocket := 3
var light_modes: Dictionary = {}
var clues_checked := [false, false, false]
var gear_unlocked := false
var circle_steps := 0
var outcome := 0
var collector: Node3D
var motel: MotelEnvironment
var local_hunter: Hunter
var kit := 1
var collector_ai := CollectorAI.new()
var collector_animator := CharacterAnimator.new()
var collector_snapshot := Vector3.ZERO
var collector_visual_at := Vector3.ZERO
var collector_visual_speed := 0.0
var collector_corporeal := false
var collector_pose := CharacterAnimator.GhostPose.FLOAT
var pose_timer := 0.0
var collector_timer := 0.0
var attack_timer := 0.0
var trail_until: Array[float] = []
var trail_mask := 0
var holding_revive := false
var revive_elapsed := 0.0
var notice := ""
var notice_time := 0.0
var emf_sound: AudioStreamPlayer
var emf_whistle: AudioStreamPlayer
var ghost_sound: AudioStreamPlayer3D
var music_exploration: AudioStreamPlayer
var music_chase: AudioStreamPlayer
var music_banish: AudioStreamPlayer
var emf_level := 1
var whisper_cooldown := 0.0
var atmosphere_post: AtmospherePost
var hud: PilotUI
var _recorded_clues := [false, false, false]
var _music_level := 1.0
var _chase_mix := 0.0
var _score_mix := 1.0
var _played_banish := false
var _last_collector_state := -1
var _last_collector_corporeal := false
var _last_mirror_index := -1

var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var finish: PanelContainer
var finish_message: Label


func _ready() -> void:
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	motel = MotelEnvironment.new()
	motel.name = "MotelEnvironment"
	add_child(motel)
	for i in range(MotelEnvironment.MIRROR_ANCHORS.size()):
		trail_until.append(0.0)
	collector = Node3D.new()
	collector.name = "MirrorCollector"
	collector.position = MotelEnvironment.MIRROR_ANCHORS[0]
	collector_snapshot = collector.position
	collector_visual_at = collector.position
	add_child(collector)
	_build_collector_visual()
	collector.hide()
	motel.set_active_mirror(0)
	ghost_sound = Audio.spatial(collector, Audio.clip("res://assets/audio/ghost.ogg"), -4.0, 22.0,
		Vector3.ZERO, &"Ghost", 0.0, 5.5)
	emf_sound = _audio_player("emf", &"SFX", SILENT_DB)
	emf_whistle = _audio_player("emf_whistle", &"SFX", SILENT_DB, true)
	music_exploration = _audio_player("music_exploration", &"Music", -16.0, true)
	music_chase = _audio_player("music_chase", &"Music", SILENT_DB, true)
	music_banish = _audio_player("music_banish", &"Music", -6.0)
	for track: AudioStreamPlayer in [music_exploration, music_chase]:
		if track.stream != null:
			track.play()
	for i in range(peer_ids.size()):
		var id := peer_ids[i]
		var hunter := Hunter.new()
		hunter.name = "Hunter_%d" % id
		hunter.is_local = id == multiplayer.get_unique_id()
		hunter.avatar_asset = "characters/hunter_%d" % (i + 1)
		hunter.equipment_slots = Equipment.RITUAL_CHALK_SLOT
		hunter.position = Vector3(-1.5 + i * 1.4, 0.05, 13.0)
		hunter.rotation.y = 0.0
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = [6, 1, 1, ShotgunAmmo.POCKET]
		cooldown[id] = 0.0
		light_modes[id] = LIGHT_OFF
		add_child(hunter)
		hunter.weapon_fired.connect(_duck_music.bind(hunter))
		if hunter.is_local:
			local_hunter = hunter
	_build_hud()
	_show_notice(OPENING)
	_sync_cursor()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN:
			if not _has_overlay():
				_sync_cursor.call_deferred()
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_stop_revive()


func _build_collector_visual() -> void:
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.9, Vector3.DOWN * 1.1):
			model.name = "mirror_collector_body"
			collector.add_child(model)
			collector_animator.bind(model)
			collector_animator.update_ghost(1.0, CharacterAnimator.GhostPose.FLOAT, 0.0, 0.0)
	else:
		var fallback := MeshInstance3D.new()
		var body := CapsuleMesh.new()
		body.height = 2.0
		body.radius = 0.34
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#6f9cb8")
		material.emission_enabled = true
		material.emission = Color("#4c7899")
		material.emission_energy_multiplier = 0.7
		fallback.mesh = body
		fallback.material_override = material
		collector.add_child(fallback)
	# Mirror-silverskin shards distinguish the Collector while reusing the pilot creature mesh.
	var shard_material := StandardMaterial3D.new()
	shard_material.albedo_color = Color("#b9d7e4")
	shard_material.metallic = 0.92
	shard_material.roughness = 0.12
	shard_material.emission_enabled = true
	shard_material.emission = Color("#385c78")
	shard_material.emission_energy_multiplier = 0.45
	for i in range(7):
		var shard := MeshInstance3D.new()
		var plane := BoxMesh.new()
		plane.size = Vector3(0.09 + 0.025 * (i % 3), 0.16, 0.012)
		shard.mesh = plane
		shard.material_override = shard_material
		shard.position = Vector3(sin(i * 2.4) * 0.24, 0.55 + i * 0.15, cos(i * 1.7) * 0.13 - 0.08)
		shard.rotation = Vector3(i * 0.31, i * 0.73, i * 0.47)
		collector.add_child(shard)


func _process(delta: float) -> void:
	_update_music(delta)
	_update_emf_whistle(delta)
	var manifested := outcome == 0 and collector.visible
	if manifested:
		_update_collector_visual(delta)
	var distance := local_hunter.camera.global_position.distance_to(collector.global_position)
	atmosphere_post.advance(distance, manifested and not local_hunter.downed, delta)
	local_hunter.equipment_view.set_threat(1.0 - smoothstep(2.3, 12.0, distance) if manifested and not local_hunter.downed else 0.0)
	for hunter: Hunter in hunters.values():
		var normal_power := Atmosphere.flicker(Time.get_ticks_msec() / 1000.0, hunter.head.global_position.distance_to(collector.global_position), manifested and not hunter.downed)
		hunter.lamp.light_energy = Hunter.FLASHLIGHT_ENERGY * normal_power
		hunter.lamp_beam.set_shader_parameter(&"strength", Hunter.FLASHLIGHT_BEAM_OPACITY * normal_power)
		if hunter.is_local:
			hunter.equipment_view.flashlight_lens.emission_energy_multiplier = normal_power


func _exit_tree() -> void:
	if music_exploration != null:
		Audio.set_bus_linear(&"Music", _music_level)


func _audio_player(clip_name: String, bus: StringName, volume: float, looped := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = clip_name
	var stream := Audio.clip("res://assets/audio/%s.ogg" % clip_name)
	player.stream = Audio.loop(stream) if looped else stream
	player.bus = bus
	player.volume_db = volume
	add_child(player)
	return player


func _physics_process(delta: float) -> void:
	if outcome == 0:
		pose_timer += delta
		if pose_timer >= 0.05:
			pose_timer = 0.0
			if multiplayer.is_server():
				light_modes[multiplayer.get_unique_id()] = _local_light_mode()
				_apply_pose.rpc(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, _local_light_mode())
			else:
				_receive_pose.rpc_id(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, _local_light_mode())
		if multiplayer.is_server():
			_update_collector(delta)
			_update_revives(delta)
		else:
			_interpolate_collector(delta)
		if holding_revive:
			if local_hunter.downed or _downed_partner(multiplayer.get_unique_id()) == 0:
				_stop_revive()
			else:
				revive_elapsed = minf(REVIVE_SECONDS, revive_elapsed + delta)
	notice_time = maxf(0, notice_time - delta)
	whisper_cooldown = maxf(0, whisper_cooldown - delta)
	if outcome == 0 and ghost_sound.stream != null and collector.visible and whisper_cooldown == 0.0 and local_hunter.position.distance_to(collector.position) < 10.0:
		ghost_sound.pitch_scale = 1.18
		ghost_sound.play()
		whisper_cooldown = 8.0
	_update_hud()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		_set_journal_open(not journal_panel.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and outcome == 0:
		_set_pause_open(not pause_menu.visible)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if outcome != 0:
		return
	if event.is_action_released("interact"):
		_stop_revive()
	var recapture_click := false
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed and not _has_overlay():
			_sync_cursor()
			recapture_click = event.is_action_pressed("defend")
			if not recapture_click:
				get_viewport().set_input_as_handled()
				return
		else:
			return
	if local_hunter.downed:
		return
	for i in range(1, Equipment.RITUAL_CHALK_SLOT + 1):
		if event.is_action_pressed("slot_%d" % i):
			_select_kit(i)
	if event.is_action_pressed("flashlight"):
		if kit == Equipment.FLASHLIGHT_SLOT:
			_set_light_mode(LIGHT_OFF if local_hunter.lamp.visible else LIGHT_NORMAL)
		elif kit == Equipment.UV_FLASHLIGHT_SLOT:
			_set_light_mode(LIGHT_OFF if local_hunter.uv_lamp.visible else LIGHT_UV)
		else:
			_select_kit(Equipment.FLASHLIGHT_SLOT)
	if event.is_action_pressed("reload") and kit == 2:
		_send_action(5)
	if event.is_action_pressed("defend"):
		if kit == 2 and supplies[multiplayer.get_unique_id()][0] == 0:
			local_hunter.play_dry_fire()
		_primary_use()
	if event.is_action_pressed("interact"):
		if _downed_partner(multiplayer.get_unique_id()) != 0:
			holding_revive = true
			revive_elapsed = 0.0
			_send_action(2)
		else:
			_send_action(0)


func _primary_use() -> void:
	if kit in [2, 3]:
		_send_action(1)
	elif kit in [4, 5, Equipment.RITUAL_CHALK_SLOT]:
		_send_action(0)
	elif kit == Equipment.FLASHLIGHT_SLOT:
		_set_light_mode(LIGHT_OFF if local_hunter.lamp.visible else LIGHT_NORMAL)
	elif kit == Equipment.UV_FLASHLIGHT_SLOT:
		var aim := -local_hunter.head.global_basis.z
		if not local_hunter.uv_lamp.visible:
			_set_light_mode(LIGHT_UV)
		elif _target_at(local_hunter.head.global_position, aim) == 5:
			_send_action(0)
		else:
			_set_light_mode(LIGHT_OFF)


func _select_kit(slot: int) -> void:
	if slot in [Equipment.UV_FLASHLIGHT_SLOT, Equipment.RITUAL_CHALK_SLOT] and not gear_unlocked:
		_show_notice(GEAR_LOCKED)
		return
	if slot == kit:
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	if kit == Equipment.FLASHLIGHT_SLOT:
		_set_light_mode(LIGHT_NORMAL)
	elif kit == Equipment.UV_FLASHLIGHT_SLOT:
		_set_light_mode(LIGHT_UV)
	else:
		_set_light_mode(LIGHT_OFF)


func _local_light_mode() -> int:
	if local_hunter.uv_lamp.visible:
		return LIGHT_UV
	if local_hunter.lamp.visible:
		return LIGHT_NORMAL
	return LIGHT_OFF


func _set_light_mode(mode: int) -> void:
	local_hunter.lamp.visible = mode == LIGHT_NORMAL
	local_hunter.uv_lamp.visible = mode == LIGHT_UV
	local_hunter.equipment_view.set_flashlight(mode == LIGHT_NORMAL)
	local_hunter.equipment_view.set_uv_flashlight(mode == LIGHT_UV)
	light_modes[multiplayer.get_unique_id()] = mode


func _send_action(kind: int) -> void:
	var aim := -local_hunter.head.global_basis.z
	if multiplayer.is_server():
		_handle_action(1, kind, kit, aim)
	else:
		_request_action.rpc_id(1, kind, kit, aim)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(at: Vector3, yaw: float, pitch: float, light_mode: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not hunters.has(id) or health[id] == 0 or outcome != 0:
		return
	if not at.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return
	if absf(at.x) > 24 or absf(at.z) > 23 or at.y < -1.0 or at.y > 4.0:
		return
	light_modes[id] = clampi(light_mode, LIGHT_OFF, LIGHT_UV)
	_apply_pose(id, at, yaw, pitch, light_mode)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: int, at: Vector3, yaw: float, pitch: float, light_mode: int) -> void:
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local:
		return
	if not hunter.downed:
		hunter.position = at
		hunter.rotation.y = yaw
		hunter.head.rotation.x = clampf(pitch, -1.42, 1.42)
		hunter.lamp.visible = light_mode == LIGHT_NORMAL
		hunter.uv_lamp.visible = light_mode == LIGHT_UV


@rpc("any_peer", "call_remote", "reliable")
func _request_action(kind: int, slot: int, aim: Vector3) -> void:
	if multiplayer.is_server():
		_handle_action(multiplayer.get_remote_sender_id(), kind, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if not hunters.has(id) or outcome != 0:
		return
	if kind == 3:
		_stop_reviving(id)
		return
	if health[id] == 0 or not aim.is_finite() or absf(aim.length_squared() - 1.0) > 0.01:
		return
	aim = aim.normalized()
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	var items: Array = supplies[id]
	if kind == 5:
		if slot == 2 and cooldown[id] <= 0.0 and ShotgunAmmo.chamber_shells(items, ammo_pocket):
			cooldown[id] = ShotgunAmmo.RELOAD_SECONDS
			_play_reload.rpc(id)
			_send_state()
		return
	if kind == 2:
		if _downed_partner(id) != 0 and not revive_time.has(id):
			revive_time[id] = 0.0
			_set_revive_pose.rpc(id, true)
		return
	if kind == 1:
		if not (slot in [2, 3]) or cooldown[id] > 0.0:
			return
		if slot == 2:
			if items[0] <= 0:
				_notify(id, ShotgunAmmo.DRY_NOTICE if items[ammo_pocket] == 0 else "Arma vazia. [R] recarrega.")
				_play_gesture.rpc(id, &"dry")
				return
			items[0] -= 1
		cooldown[id] = 0.85 if slot == 2 else 0.6
		_play_attack.rpc(id, slot)
		var distance := 10.0 if slot == 2 else 2.8
		if collector_corporeal and _aims_at(origin, aim, collector.global_position + Vector3.UP * 0.65, distance, 0.72):
			_spirit_hit.rpc(collector.global_position + Vector3.UP * 0.65, id)
			_play_impact.rpc(id, slot, collector.global_position + Vector3.UP * 0.65)
			collector_ai.disperse()
			_notify(id, "O corpo se desfez em vidro. Ele ainda corre pelos espelhos.")
			_play_collector.rpc(1.24)
		elif slot == 2:
			_notify(id, "Disparo de sal. Nenhuma reação corporal.")
		_send_state()
		return
	if kind != 0:
		return
	var target := _target_at(origin, aim)
	if target in [0, 1, 2]:
		if not clues_checked[target]:
			clues_checked[target] = true
		_notify(id, ["Livro da recepção registrado.", "Recado do quarto 7 registrado.", "Ordem de reparo do letreiro registrada."][target])
	elif target == 3:
		supplies[id] = [6, 1, 1, ShotgunAmmo.POCKET]
		if not gear_unlocked:
			gear_unlocked = true
			motel.pickup_case_gear()
			_notify(id, "Lanterna UV [7] e giz ritual [8] distribuídos. O rastro deve aparecer sob luz negra.")
		else:
			_notify(id, "Suprimentos conferidos. O porta-malas não fornece coragem.")
	elif target == 4:
		if not gear_unlocked:
			_notify(id, GEAR_LOCKED)
			return
		if not _clues_complete():
			_notify(id, CIRCLE_LOCKED)
			return
		if slot != Equipment.RITUAL_CHALK_SLOT:
			_notify(id, "Use o giz ritual [8] para fechar o círculo.")
			return
		if circle_steps < CIRCLE_STEPS:
			circle_steps = mini(CIRCLE_STEPS, circle_steps + CIRCLE_STEP_INCREMENT)
			_play_chalk.rpc(id)
			_notify(id, "Trecho de giz fechado (%d/%d)." % [circle_steps, CIRCLE_STEPS])
			if circle_steps == CIRCLE_STEPS and collector_ai.trap_if_inside(collector.position, MotelEnvironment.CIRCLE_CENTER, MotelEnvironment.CIRCLE_RADIUS):
				_notify(id, "O círculo fechou com ele dentro. A passagem cortou.")
		else:
			_notify(id, "O círculo já está fechado.")
	elif target == 5:
		if collector_ai.state != CollectorAI.State.TRAPPED:
			_notify(id, "Ele precisa estar preso dentro do círculo de giz.")
			return
		if slot != Equipment.UV_FLASHLIGHT_SLOT or light_modes.get(id, LIGHT_OFF) != LIGHT_UV:
			_notify(id, "Firme-o sob a lanterna UV [7] acesa antes do banimento.")
			return
		collector_ai.banish()
		outcome = 1
	else:
		return
	_send_state()


func _update_collector(delta: float) -> void:
	for id in cooldown:
		cooldown[id] = maxf(0.0, cooldown[id] - delta)
	if outcome != 0:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	_update_uv_exposure(delta)
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if health[id] == 0:
			continue
		var hunter: Hunter = hunters[id]
		preys.append({"id": id, "at": hunter.position, "ahead": -hunter.global_basis.z, "lit": light_modes.get(id, LIGHT_OFF) != LIGHT_OFF})
	var previous := collector.position
	collector.position = collector_ai.advance(delta * SoloRules.pace(_solo()), collector.position, MotelEnvironment.MIRROR_ANCHORS, preys,
		MotelEnvironment.CIRCLE_CENTER, MotelEnvironment.CIRCLE_RADIUS, circle_steps == CIRCLE_STEPS, _collector_aggression())
	collector.position.y = 0.08
	if collector_ai.state == CollectorAI.State.TRAPPED and _last_collector_state != CollectorAI.State.TRAPPED:
		for id in peer_ids:
			_notify(id, "O reflexo bateu no giz e ficou. UV nele.")
	collector_corporeal = collector_ai.corporeal()
	if collector_ai.state == CollectorAI.State.TRAPPED or collector_ai.state == CollectorAI.State.BANISHED:
		collector_corporeal = collector_ai.state == CollectorAI.State.TRAPPED
	if collector_ai.state != _last_collector_state or collector_corporeal != _last_collector_corporeal or collector_ai.mirror_index != _last_mirror_index:
		_sync_collector()
	if collector.position.distance_squared_to(previous) > 0.0001:
		var nearest := _nearest_collector_target()
		if nearest != 0:
			var toward: Vector3 = hunters[nearest].position - collector.position
			collector.rotation.y = atan2(-toward.x, -toward.z)
	if collector_ai.state == CollectorAI.State.MANIFEST and _collector_aggression() >= 2 and attack_timer == 0.0:
		var target := _nearest_collector_target()
		if target != 0 and _collector_gap(hunters[target]) < 1.35 and _collector_reaches(hunters[target]):
			attack_timer = SoloRules.attack_rest(COLLECTOR_ATTACK_SECONDS, _solo())
			_damage_hunter(target, COLLECTOR_ATTACK_DAMAGE)
			_play_collector.rpc(0.72)
	collector_timer += delta
	if collector_timer >= 0.08:
		collector_timer = 0.0
		_update_collector_position.rpc(collector.position)


func _update_uv_exposure(delta: float) -> void:
	var exposed := false
	for id in peer_ids:
		if health[id] == 0 or light_modes.get(id, LIGHT_OFF) != LIGHT_UV:
			continue
		var hunter: Hunter = hunters[id]
		var origin := hunter.head.global_position
		var aim := -hunter.head.global_basis.z
		if _aims_at(origin, aim, collector.global_position + Vector3.UP * 0.7, 10.5, 0.86):
			exposed = true
		for i in range(trail_until.size()):
			if i == collector_ai.mirror_index and _aims_at(origin, aim, MotelEnvironment.MIRROR_ANCHORS[i] + Vector3.UP * 0.05, 9.0, 1.05):
				trail_until[i] = TRAIL_SECONDS
	if exposed:
		collector_ai.expose(UV_EXPOSE_SECONDS)
	var mask := 0
	for i in range(trail_until.size()):
		trail_until[i] = maxf(0.0, trail_until[i] - delta)
		if trail_until[i] > 0.0:
			mask |= 1 << i
	if mask != trail_mask:
		trail_mask = mask
		_apply_trail_mask.rpc(mask)
		_apply_trail_mask(mask)


func _damage_hunter(id: int, damage: int) -> void:
	if health[id] == 0 or outcome != 0:
		return
	health[id] = maxi(0, health[id] - damage)
	if health[id] == 0:
		_stop_reviving(id)
	if health[id] == 0 and _solo() and second_wind:
		second_wind = false
		health[id] = SoloRules.SECOND_WIND_HEALTH
		_notify(id, SoloRules.SECOND_WIND_NOTICE)
	if _everyone_downed():
		outcome = -1
	_send_state()


func _nearest_collector_target() -> int:
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		if health[id] == 0:
			continue
		var dist := _collector_gap(hunters[id])
		if dist < gap:
			nearest = id
			gap = dist
	return nearest


func _collector_gap(hunter: Hunter) -> float:
	return hunter.position.distance_to(collector.position)


func _collector_reaches(hunter: Hunter) -> bool:
	return _clear_line(hunter.position + Vector3.UP * COLLECTOR_EYE_HEIGHT, collector.position + Vector3.UP * COLLECTOR_EYE_HEIGHT)


func _interpolate_collector(delta: float) -> void:
	collector.position = collector.position.lerp(collector_snapshot, 1.0 - exp(-13.0 * delta))


func _update_collector_visual(delta: float) -> void:
	var velocity := collector.position - collector_visual_at
	collector_visual_at = collector.position
	var speed := Vector2(velocity.x, velocity.z).length() / maxf(delta, 0.0001)
	collector_visual_speed = lerpf(collector_visual_speed, minf(speed, 5.0), 1.0 - exp(-9.0 * delta))
	collector_animator.update_ghost(delta, collector_pose, collector_visual_speed / 3.0, 0.0)


func _sync_collector() -> void:
	_last_collector_state = collector_ai.state
	_last_collector_corporeal = collector_corporeal
	_last_mirror_index = collector_ai.mirror_index
	_set_collector.rpc(collector.position, collector_ai.mirror_index, collector_ai.state, collector_corporeal)
	_set_collector(collector.position, collector_ai.mirror_index, collector_ai.state, collector_corporeal)


@rpc("authority", "call_remote", "unreliable_ordered")
func _update_collector_position(at: Vector3) -> void:
	collector_snapshot = at


@rpc("authority", "call_remote", "reliable")
func _set_collector(at: Vector3, mirror: int, state: int, corporeal: bool) -> void:
	collector.position = at
	collector_snapshot = at
	collector_visual_at = at
	collector_ai.mirror_index = mirror
	collector_ai.state = state
	collector_corporeal = corporeal
	var was_visible := collector.visible
	collector.visible = corporeal and outcome == 0
	if collector.visible and not was_visible and local_hunter != null and local_hunter.uv_lamp.visible:
		motel.reveal(collector)
	if outcome == 0:
		motel.set_active_mirror(mirror)
	else:
		motel.set_reflections_visible(false)


@rpc("authority", "call_remote", "reliable")
func _apply_trail_mask(mask: int) -> void:
	trail_mask = mask
	motel.set_trail_mask(mask)


@rpc("authority", "call_local", "reliable")
func _play_gesture(id: int, gesture: StringName) -> void:
	(hunters[id] as Hunter).play_gesture(gesture)


@rpc("authority", "call_local", "reliable")
func _play_impact(id: int, slot: int, at: Vector3) -> void:
	(hunters[id] as Hunter).play_impact(slot, at)


@rpc("authority", "call_local", "reliable")
func _play_reload(id: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.play_reload()


@rpc("authority", "call_local", "reliable")
func _spirit_hit(at: Vector3, shooter: int) -> void:
	SpiritBurst.spawn(self, at)
	if shooter == multiplayer.get_unique_id():
		hud.hit_marker()


@rpc("authority", "call_local", "reliable")
func _play_attack(id: int, slot: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.play_attack(slot)


@rpc("authority", "call_local", "reliable")
func _play_chalk(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local and hunter.equipment_view != null:
		hunter.equipment_view.play_chalk()
	else:
		hunter.play_gesture(&"chalk")


@rpc("authority", "call_local", "reliable")
func _play_collector(pitch: float) -> void:
	if outcome == 0 and ghost_sound.stream != null:
		ghost_sound.pitch_scale = pitch
		ghost_sound.play()
		whisper_cooldown = 8.0


func _update_revives(delta: float) -> void:
	if outcome != 0:
		return
	for id in revive_time.keys():
		var partner := _downed_partner(id)
		if partner == 0 or health[id] == 0:
			_stop_reviving(id)
			continue
		revive_time[id] += delta
		if revive_time[id] >= REVIVE_SECONDS:
			_stop_reviving(id)
			health[partner] = 50
			_notify(id, "Parceiro de pé. Continuem juntos.")
			_notify(partner, "De pé outra vez. Não fiquem parados.")
			_send_state()


func _stop_reviving(id: int) -> void:
	if revive_time.erase(id):
		_set_revive_pose.rpc(id, false)


@rpc("authority", "call_local", "reliable")
func _set_revive_pose(id: int, active: bool) -> void:
	var hunter: Hunter = hunters[id]
	hunter.reviving = active and not hunter.downed


func _solo() -> bool:
	return peer_ids.size() == 1


func _everyone_downed() -> bool:
	for peer in peer_ids:
		if health[peer] > 0:
			return false
	return true


func _downed_partner(id: int) -> int:
	var hunter: Hunter = hunters[id]
	for partner in peer_ids:
		if partner != id and health[partner] == 0:
			var other: Hunter = hunters[partner]
			if hunter.position.distance_to(other.position) <= REVIVE_DISTANCE and _clear_line(hunter.head.global_position, other.head.global_position):
				return partner
	return 0


func _target_at(origin: Vector3, aim: Vector3) -> int:
	if collector_ai.state == CollectorAI.State.TRAPPED and collector_corporeal and _aims_at(origin, aim, collector.global_position + Vector3.UP * 0.65, 3.5, 0.82):
		return 5
	for i in range(TARGETS.size()):
		var radius := 1.05 if i == 4 else 0.78
		if _aims_at(origin, aim, TARGETS[i], 3.1, radius):
			return i
	return -1


func _clear_line(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _aims_at(origin: Vector3, aim: Vector3, at: Vector3, max_range: float, radius: float) -> bool:
	var offset := at - origin
	var depth := aim.dot(offset)
	return depth > 0.0 and offset.length() <= max_range and (offset - depth * aim).length() <= radius and _clear_line(origin, at)


func _collector_aggression() -> int:
	var clues := 0
	for found: bool in clues_checked:
		if found:
			clues += 1
	if clues >= clues_checked.size():
		return 2
	return 1 if clues >= 1 else 0


func _clues_complete() -> bool:
	return clues_checked[0] and clues_checked[1] and clues_checked[2]


func _send_state() -> void:
	_apply_state.rpc(clues_checked, gear_unlocked, circle_steps, outcome, health, supplies)
	_apply_state(clues_checked, gear_unlocked, circle_steps, outcome, health, supplies)


@rpc("authority", "call_remote", "reliable")
func _apply_state(clues: Array, gear: bool, steps: int, result: int, hp: Dictionary, stock: Dictionary) -> void:
	for i in range(clues.size()):
		if clues[i] and not _recorded_clues[i]:
			hud.flag_clue()
		_recorded_clues[i] = clues[i]
	clues_checked = clues
	gear_unlocked = gear
	circle_steps = steps
	outcome = result
	health = hp
	supplies = stock
	motel.set_circle_progress(circle_steps, circle_steps == CIRCLE_STEPS)
	if gear_unlocked:
		motel.pickup_case_gear()
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		hunter.set_downed(health[id] == 0)
	if result != 0:
		collector.hide()
		motel.set_reflections_visible(false)
		for hunter: Hunter in hunters.values():
			hunter.reviving = false
		hud.show_result(result == 1, VICTORY + "\n" + VICTORY_HOOK if result == 1 else (DEFEAT_SOLO if _solo() else DEFEAT))
		_sync_cursor()


func _notify(id: int, message: String) -> void:
	if id == multiplayer.get_unique_id():
		_show_notice(message)
	else:
		_show_notice.rpc_id(id, message)


@rpc("authority", "call_remote", "reliable")
func _show_notice(message: String) -> void:
	notice = message
	notice_time = 3.7


func _build_hud() -> void:
	atmosphere_post = AtmospherePost.new()
	add_child(atmosphere_post)
	atmosphere_post.bind_camera(local_hunter.camera)
	hud = PilotUI.new()
	add_child(hud)
	hud.build(CASE_TITLE, CASE_LOCATION, Equipment.RITUAL_CHALK_SLOT)
	hud.resume_requested.connect(_set_pause_open.bind(false))
	hud.leave_requested.connect(func() -> void: leave_requested.emit())
	hud.volume_changed.connect(_save_mix_volume)
	hud.bind_wheel(_wheel_entries, func() -> int: return kit, _select_kit)
	action = hud.action
	journal = hud.journal
	journal_panel = hud.journal_panel
	pause_menu = hud.pause_menu
	finish = hud.finish
	finish_message = hud.finish_message


func _save_mix_volume(linear: float, bus: StringName) -> void:
	_set_mix_volume(linear, bus)
	if Audio.save_settings(bus, linear) != OK:
		push_warning("Não foi possível salvar os ajustes de áudio.")


func _set_mix_volume(linear: float, bus: StringName) -> void:
	if bus == &"Music":
		_music_level = linear
		_apply_music_level()
	else:
		Audio.set_bus_linear(bus, linear)


func _apply_music_level() -> void:
	Audio.set_bus_linear(&"Music", _music_level)


func _duck_music(slot: int, hunter: Hunter) -> void:
	if Audio.get_bus_linear(&"SFX") <= 0.0 or hunter == null:
		return


func _update_music(delta: float) -> void:
	var chasing := outcome == 0 and collector.visible and not local_hunter.downed \
		and local_hunter.position.distance_to(collector.position) < 9.0
	_chase_mix = move_toward(_chase_mix, 1.0 if chasing else 0.0, delta / 0.8)
	_score_mix = move_toward(_score_mix, 1.0 if outcome == 0 else 0.0, delta / 0.6)
	music_exploration.volume_db = -16.0 + linear_to_db(maxf(0.0001, (1.0 - _chase_mix) * _score_mix))
	music_chase.volume_db = -10.0 + linear_to_db(maxf(0.0001, _chase_mix * _score_mix))
	if outcome == 1 and not _played_banish:
		_played_banish = true
		if music_banish.stream != null:
			music_banish.play()


func _update_emf_whistle(delta: float) -> void:
	if emf_whistle.stream == null:
		return
	var active := outcome == 0 and kit == 1 and not local_hunter.downed and emf_level > 1
	if active and not emf_whistle.playing:
		emf_whistle.pitch_scale = 0.75 + emf_level * 0.16
		emf_whistle.play()
	var target_db := -40.0 + emf_level * 3.0 if active else SILENT_DB
	var level := db_to_linear(emf_whistle.volume_db)
	level = move_toward(level, db_to_linear(target_db), 1.4 * delta)
	emf_whistle.volume_db = linear_to_db(level)
	if not active and emf_whistle.playing and level == db_to_linear(target_db):
		emf_whistle.stop()


func _emf_level(at: Vector3) -> int:
	var distance := INF
	for i in range(3):
		distance = minf(distance, at.distance_to(TARGETS[i]) + 1.0)
	distance = minf(distance, at.distance_to(MotelEnvironment.CIRCLE_CENTER) + 2.0)
	return _reading(distance)


func _cold_level(at: Vector3) -> int:
	return _reading(at.distance_to(collector.position))


func _reading(distance: float) -> int:
	return 1 if is_inf(distance) else clampi(5 - int(distance / 1.9), 1, 5)


func _update_hud() -> void:
	var id := multiplayer.get_unique_id()
	# No solo não há parceiro: o próprio id desliga os avisos de socorro.
	var partner := id if _solo() else (peer_ids[1] if id == peer_ids[0] else peer_ids[0])
	hud.update_health(health[id])
	hud.update_equipment(kit)
	if kit == 1:
		var emf := _emf_level(local_hunter.position)
		var cold := _cold_level(local_hunter.position)
		var celsius := roundi(lerpf(Equipment.AMBIENT_CELSIUS, -2.0, (cold - 1) / 4.0))
		var rose := emf > emf_level
		emf_level = emf
		local_hunter.equipment_view.set_emf(emf)
		local_hunter.equipment_view.set_cold(cold, celsius)
		if outcome == 0 and emf_sound.stream != null and not local_hunter.downed and rose:
			emf_sound.volume_db = -24.0 + emf * 1.5
			emf_sound.pitch_scale = 0.8 + emf * 0.08
			emf_sound.play()
	else:
		emf_level = 1
	var prompt := ""
	var revive_progress := -1.0
	var partner_distance := -1.0
	var bearing := 0.0
	if partner != id and health[partner] == 0:
		var other: Hunter = hunters[partner]
		var offset := other.global_position - local_hunter.global_position
		partner_distance = offset.length()
		var local_offset := local_hunter.global_basis.inverse() * offset
		bearing = atan2(local_offset.x, -local_offset.z)
	if not local_hunter.downed and _downed_partner(id) != 0:
		prompt = "Segure [E] para reanimar o parceiro."
		revive_progress = revive_elapsed / REVIVE_SECONDS
	elif not local_hunter.downed:
		match _target_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z):
			0: prompt = "[E] Registrar livro da recepção"
			1: prompt = "[E] Registrar recado do quarto 7"
			2: prompt = "[E] Registrar ordem do letreiro"
			3: prompt = "[E] Pegar lanterna UV, giz e suprimentos" if not gear_unlocked else "[E] Reabastecer no porta-malas"
			4:
				if not gear_unlocked:
					prompt = GEAR_LOCKED
				elif not _clues_complete():
					prompt = CIRCLE_LOCKED
				elif circle_steps < CIRCLE_STEPS:
					prompt = "[8] + [E/Clique] Fechar trecho do círculo (%d/%d)" % [circle_steps, CIRCLE_STEPS]
				else:
					prompt = "Círculo fechado. Aguardem o reflexo entrar."
			5:
				prompt = "[7] UV acesa + [E/Clique] Banir o Colecionador" if collector_ai.state == CollectorAI.State.TRAPPED else "Ele não está preso no círculo."
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	hud.update_ammo(kit == 2 and not local_hunter.downed, supplies[id][0], supplies[id][ammo_pocket])
	var entries := PackedStringArray(["DIÁRIO DE CAMPO\n%s • %s" % [CASE_TITLE, CASE_LOCATION]])
	var clues := PackedStringArray()
	if outcome == 0 and not _clues_complete():
		clues.append(OPENING)
	for i in range(CLUES.size()):
		if clues_checked[i]:
			clues.append(CLUES[i])
	entries.append_array(clues)
	var deduction := DEDUCTION if _clues_complete() else "Dedução pendente. Cruzem recepção, quarto 7 e letreiro."
	var ritual := "Ritual ainda não identificado."
	if outcome == 1:
		ritual = VICTORY + " " + VICTORY_HOOK
		entries.append(ritual)
	elif outcome == -1:
		ritual = DEFEAT
		entries.append(ritual)
	elif collector_ai.state == CollectorAI.State.TRAPPED:
		ritual = RITUAL_LOG[2]
		entries.append(deduction)
		entries.append(ritual)
	elif _clues_complete():
		ritual = RITUAL_LOG[0] if circle_steps < CIRCLE_STEPS else RITUAL_LOG[1]
		entries.append(deduction)
		entries.append(ritual)
	hud.update_journal("\n\n".join(entries), "\n\n".join(clues) if not clues.is_empty() else "Nenhuma pista registrada.", deduction, ritual)


func _set_journal_open(open: bool) -> void:
	hud.set_journal_open(open)
	_sync_cursor()


func _set_pause_open(open: bool) -> void:
	hud.set_pause_open(open)
	_sync_cursor()


func _has_overlay() -> bool:
	return journal_panel.visible or pause_menu.visible or finish.visible


func _sync_cursor() -> void:
	var can_capture := not _has_overlay() and (DisplayServer.get_name() == "headless" or get_window().has_focus())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if can_capture else Input.MOUSE_MODE_VISIBLE
	if not can_capture:
		_stop_revive()


func _stop_revive() -> void:
	if holding_revive:
		holding_revive = false
		revive_elapsed = 0.0
		_send_action(3)


func _wheel_entries() -> Array:
	var slots := range(1, Equipment.FLASHLIGHT_SLOT + 1)
	if gear_unlocked:
		slots.append_array([Equipment.UV_FLASHLIGHT_SLOT, Equipment.RITUAL_CHALK_SLOT])
	return PilotUI.wheel_entries(slots, supplies.get(multiplayer.get_unique_id(), []))
