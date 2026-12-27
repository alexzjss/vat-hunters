extends Node3D

const AtmospherePost := preload("res://scripts/atmosphere_post.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")

signal leave_requested

const Farm := preload("res://scripts/farm.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Audio := preload("res://scripts/case_audio.gd")
const GhostAI := preload("res://scripts/ghost_ai.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")
const CASE_ID := "case_01_peao_sem_nome"
const CASE_TITLE := "O Peão Sem Nome"
const CASE_LOCATION := "Fazenda Vale Frio"
const SIGHT_ANGLE := 30.0
const LURKING_COLD := 3
const TARGETS := [Farm.HOUSE_CLUE, Farm.BARN_CLUE, Farm.GRAVE, Farm.TRUNK]
const CLUES := [
	"Casarão — diário: “O peão achou as contas verdadeiras. Os donos o mataram no celeiro, na geada. Toda geada ele volta.” Procure a cova sem nome no bosque atrás do celeiro.",
	"Celeiro — registro: “Safra e seguro: lançamentos trocados. Enterrado sem nome no bosque atrás do celeiro. Selo do comprador: VF-17.” Procure a lápide sem inscrição."
]
const DEDUCTION := "Dedução: o frio da geada é o peão voltando; diário e registro levam à cova sem nome no bosque. O ritual é lá."
const GRAVE_LOCKED := "Faltam provas. Investiguem o casarão e o celeiro."
const RITUAL_PROMPTS := ["[E] Expor os ossos", "[4] + [E] Salgar os ossos", "[5] + [E] Queimar os ossos"]
const RITUAL_LOG := [
	"Cova sem nome confirmada. Ele sabe. Exponham os ossos.",
	"O frio sobe da cova. Salguem os ossos [4] + [E].",
	"O frio atravessa o sal. Queimem os ossos [5] + [E]."
]
const VICTORY := "Fantasma banido. A geada cedeu."
const VICTORY_HOOK := "O selo VF-17 aparece em registros de outros três vales."
const DEFEAT := "Os dois caçadores caíram. A geada não cedeu."
const REVIVE_SECONDS := 2.5
const REVIVE_DISTANCE := 2.3
const SILENT_DB := -80.0
const EARLY_STALKING_RANGE := 7.0
const LATE_STALKING_RANGE := 18.0

var peer_ids: PackedInt32Array
var hunters: Dictionary = {}
var health: Dictionary = {}
var supplies: Dictionary = {}
var revive_time: Dictionary = {}
var cooldown: Dictionary = {}
var targets_checked := [false, false]
var grave_stage := 0
var outcome := 0
var banished_for := 0.0
var ghost_dispersed := false
var ghost: Node3D
var ghost_spawn := Vector3(0, 1.2, -13)
var farm: Farm
var local_hunter: Hunter
var kit := 1
var ghost_ai := GhostAI.new()
var pose_timer := 0.0
var ghost_timer := 0.0
var attack_timer := 0.0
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
var _music_level := 1.0
var _duck_db := 0.0
var _duck_recovery := 0.0
var _chase_mix := 0.0
var _score_mix := 1.0
var _played_banish := false
var emf_cooldown := 0.0
var whisper_cooldown := 0.0
var atmosphere_post: AtmospherePost
var flicker_phase := 0.0
var hud: PilotUI
var _recorded_clues := [false, false]

var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var finish: PanelContainer
var finish_message: Label


func _ready() -> void:
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	farm = Farm.new()
	add_child(farm)
	ghost_spawn = Farm.grounded(ghost_spawn)
	ghost = Node3D.new()
	ghost.name = "Ghost"
	ghost.position = ghost_spawn
	add_child(ghost)
	ghost.hide()
	_build_ghost_visual()
	ghost_sound = Audio.spatial(ghost, Audio.clip("res://assets/audio/ghost.ogg"), -4.0, 22.0,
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
		hunter.position = Farm.grounded(Vector3(i * 1.4, 0.05, 13.4))
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = [6, 1, 1]
		cooldown[id] = 0.0
		add_child(hunter)
		hunter.weapon_fired.connect(_duck_music.bind(hunter))
		if hunter.is_local:
			local_hunter = hunter
	_build_hud()
	_show_notice("Vale Frio. Outra noite de geada. Confiram o porta-malas.")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_ghost_visual() -> void:
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.DOWN * 1.2):
			model.name = "vengeful_ghost"
			ghost.add_child(model)
			return
		model.free()
	var fallback := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.height = 2.1
	body.radius = 0.34
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#92b1c4")
	material.emission_enabled = true
	material.emission = Color("#537487")
	material.emission_energy_multiplier = 0.65
	fallback.material_override = material
	fallback.mesh = body
	ghost.add_child(fallback)


func _process(delta: float) -> void:
	_update_music(delta)
	_update_emf_whistle(delta)
	var manifested := outcome == 0 and ghost.visible
	atmosphere_post.advance(local_hunter.camera.global_position.distance_to(ghost.global_position), manifested and not local_hunter.downed, delta)
	flicker_phase += delta
	farm.flicker_porch(flicker_phase, ghost.global_position, manifested)
	for hunter: Hunter in hunters.values():
		var power := Atmosphere.flicker(flicker_phase, hunter.head.global_position.distance_to(ghost.global_position), manifested and not hunter.downed)
		hunter.lamp.light_energy = Hunter.FLASHLIGHT_ENERGY * power
		hunter.lamp.light_volumetric_fog_energy = Hunter.FLASHLIGHT_FOG_ENERGY * power
		hunter.lamp_beam.set_shader_parameter(&"strength", Hunter.FLASHLIGHT_BEAM_OPACITY * power)
		if hunter.is_local:
			hunter.equipment_view.flashlight_lens.emission_energy_multiplier = power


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


func _stalking_range() -> float:
	return LATE_STALKING_RANGE if _grave_found() else EARLY_STALKING_RANGE


func _update_music(delta: float) -> void:
	var chasing := outcome == 0 and ghost.visible and not local_hunter.downed \
		and local_hunter.position.distance_to(ghost.position - Vector3.UP * 1.2) \
			< _stalking_range() * (GhostAI.LIGHT_LURE if local_hunter.lamp.visible else 1.0)
	_chase_mix = move_toward(_chase_mix, 1.0 if chasing else 0.0, delta / 0.8)
	_score_mix = move_toward(_score_mix, 1.0 if outcome == 0 else 0.0, delta / 0.6)
	music_exploration.volume_db = -16.0 + linear_to_db(maxf(0.0001, (1.0 - _chase_mix) * _score_mix))
	music_chase.volume_db = -10.0 + linear_to_db(maxf(0.0001, _chase_mix * _score_mix))
	if outcome == 1 and not _played_banish:
		_played_banish = true
		if music_banish.stream != null:
			music_banish.play()
	if _duck_db < 0.0:
		_duck_db = move_toward(_duck_db, 0.0, _duck_recovery * delta)
		_apply_music_level()


func _duck_music(slot: int, hunter: Hunter) -> void:
	if Audio.get_bus_linear(&"SFX") <= 0.0:
		return
	if not hunter.is_local:
		var source := hunter.attack_sound
		if local_hunter.camera.global_position.distance_to(source.global_position) > source.max_distance:
			return
	_duck_db = minf(_duck_db, -10.0 if slot == 2 else -5.0)
	_duck_recovery = -_duck_db
	_apply_music_level()


func _apply_music_level() -> void:
	Audio.set_bus_linear(&"Music", _music_level * db_to_linear(_duck_db))


func _update_emf_whistle(delta: float) -> void:
	if emf_whistle.stream == null:
		return
	var active := outcome == 0 and kit == 1 and not local_hunter.downed and emf_level > 1
	if active:
		if not emf_whistle.playing:
			emf_whistle.pitch_scale = 0.75 + emf_level * 0.16
			emf_whistle.play()
		emf_whistle.pitch_scale = move_toward(emf_whistle.pitch_scale, 0.75 + emf_level * 0.16, 2.5 * delta)
	var target_db := -28.0 + emf_level * 3.0 if active else SILENT_DB
	var target_level := db_to_linear(target_db)
	var level := db_to_linear(emf_whistle.volume_db)
	level = move_toward(level, target_level, 1.4 * delta)
	emf_whistle.volume_db = linear_to_db(level)
	if not active and emf_whistle.playing and level == target_level:
		emf_whistle.stop()


func _physics_process(delta: float) -> void:
	if outcome == 0:
		pose_timer += delta
		if pose_timer >= 0.05:
			pose_timer = 0.0
			if multiplayer.is_server():
				_apply_pose.rpc(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible)
			else:
				_receive_pose.rpc_id(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible)
		if multiplayer.is_server():
			_update_ghost(delta)
			_update_revives(delta)
		if holding_revive:
			if local_hunter.downed or _downed_partner(multiplayer.get_unique_id()) == 0:
				_stop_revive()
			else:
				revive_elapsed = minf(REVIVE_SECONDS, revive_elapsed + delta)
	notice_time = maxf(0, notice_time - delta)
	emf_cooldown = maxf(0, emf_cooldown - delta)
	whisper_cooldown = maxf(0, whisper_cooldown - delta)
	if outcome == 0 and ghost_sound.stream != null and ghost.visible and whisper_cooldown == 0.0 and local_hunter.position.distance_to(ghost.position) < 11.0:
		ghost_sound.pitch_scale = 1.0
		ghost_sound.play()
		whisper_cooldown = 9.0
	_update_hud()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		_set_journal_open(not journal_panel.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and outcome == 0:
		_set_pause_open(not pause_menu.visible)
		get_viewport().set_input_as_handled()


func _set_journal_open(open: bool) -> void:
	hud.set_journal_open(open)
	_sync_cursor()


func _set_pause_open(open: bool) -> void:
	hud.set_pause_open(open)
	_sync_cursor()


func _sync_cursor() -> void:
	var has_overlay := journal_panel.visible or pause_menu.visible or finish.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if has_overlay else Input.MOUSE_MODE_CAPTURED
	if has_overlay:
		_stop_revive()


func _stop_revive() -> void:
	if holding_revive:
		holding_revive = false
		revive_elapsed = 0.0
		_send_action(3)


func _unhandled_input(event: InputEvent) -> void:
	if outcome != 0:
		return
	if event.is_action_released("interact"):
		_stop_revive()
	if local_hunter.downed:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	for i in range(1, Equipment.ITEM_ASSETS.size() + 1):
		if event.is_action_pressed("slot_%d" % i):
			_select_kit(i)
	if event.is_action_pressed("flashlight"):
		if kit == Equipment.FLASHLIGHT_SLOT:
			_set_flashlight(not local_hunter.lamp.visible)
		else:
			_select_kit(Equipment.FLASHLIGHT_SLOT)
	if event.is_action_pressed("defend") and kit in [2, 3]:
		_send_action(1)
	if event.is_action_pressed("interact"):
		if _downed_partner(multiplayer.get_unique_id()) != 0:
			holding_revive = true
			revive_elapsed = 0.0
			_send_action(2)
		else:
			_send_action(0)


func _select_kit(slot: int) -> void:
	if slot == kit:
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	_set_flashlight(kit == Equipment.FLASHLIGHT_SLOT)


func _set_flashlight(on: bool) -> void:
	local_hunter.lamp.visible = on
	local_hunter.equipment_view.set_flashlight(on)


func _send_action(kind: int) -> void:
	var aim := -local_hunter.camera.global_basis.z
	if multiplayer.is_server():
		_handle_action(1, kind, kit, aim)
	else:
		_request_action.rpc_id(1, kind, kit, aim)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not hunters.has(id) or health[id] == 0 or outcome != 0:
		return
	if not at.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return
	if absf(at.x) > 78 or at.z < -96 or at.z > 84 or absf(at.y - Farm.terrain_height(at.x, at.z)) > 3:
		return
	_apply_pose(id, at, yaw, pitch, light)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: int, at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local:
		return
	if not hunter.downed:
		hunter.position = at
		hunter.rotation.y = yaw
		hunter.head.rotation.x = clampf(pitch, -1.42, 1.42)
		hunter.lamp.visible = light


@rpc("any_peer", "call_remote", "reliable")
func _request_action(kind: int, slot: int, aim: Vector3) -> void:
	if multiplayer.is_server():
		_handle_action(multiplayer.get_remote_sender_id(), kind, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if not hunters.has(id) or outcome != 0:
		return
	if kind == 3:
		revive_time.erase(id)
		return
	if health[id] == 0 or not aim.is_finite() or not is_equal_approx(aim.length_squared(), 1.0):
		return
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	var items: Array = supplies[id]
	if kind == 2:
		if _downed_partner(id) != 0 and not revive_time.has(id):
			revive_time[id] = 0.0
		return
	if kind == 1:
		if not (slot in [2, 3]) or cooldown[id] > 0.0:
			return
		if slot == 2:
			if items[0] <= 0:
				_notify(id, "Sem cartuchos. O porta-malas ainda é o almoxarifado.")
				return
			items[0] -= 1
		cooldown[id] = 0.85 if slot == 2 else 0.6
		_play_attack.rpc(id, slot)
		var distance := 11.0 if slot == 2 else 2.4
		if ghost.visible and _aims_at(origin, aim, ghost.global_position, distance, 0.7):
			banished_for = 8.0
			ghost_ai.vanish()
			_sync_apparition()
			_notify(id, "A aparição recuou. O frio ficou.")
		elif slot == 2:
			_notify(id, "Disparo de sal. Nenhuma reação.")
		_send_state()
		return
	if kind != 0:
		return
	match _target_at(origin, aim):
		0:
			targets_checked[0] = true
			_notify(id, "Diário do casarão registrado. As contas não fecham.")
		1:
			targets_checked[1] = true
			_notify(id, "Registro do celeiro arquivado. Alguém ficou sem nome.")
		2:
			if not _grave_found():
				_notify(id, GRAVE_LOCKED)
				return
			if grave_stage == 0:
				grave_stage = 1
				_notify(id, RITUAL_LOG[1])
			elif grave_stage == 1 and slot == 4 and items[1] > 0:
				items[1] -= 1
				grave_stage = 2
				_notify(id, RITUAL_LOG[2])
			elif grave_stage == 2 and slot == 5 and items[2] > 0:
				items[2] -= 1
				grave_stage = 3
				outcome = 1
			else:
				_notify(id, "A ordem importa: sal, depois fogo. Se faltar material, voltem ao carro.")
				return
		3:
			supplies[id] = [6, 1, 1]
			_notify(id, "Suprimentos conferidos. O porta-malas não fornece agasalho.")
		_:
			return
	_send_state()


func _update_ghost(delta: float) -> void:
	for id in cooldown:
		cooldown[id] = maxf(0.0, cooldown[id] - delta)
	if banished_for > 0.0:
		banished_for -= delta
		if banished_for > 0.0:
			return
		_sync_apparition()
	attack_timer = maxf(0.0, attack_timer - delta)
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if health[id] == 0:
			continue
		var hunter: Hunter = hunters[id]
		preys.append({"at": hunter.position, "ahead": -hunter.global_basis.z, "lit": hunter.lamp.visible,
			"sees": _sees_ghost(hunter)})
	if preys.is_empty():
		return
	var at := ghost_ai.advance(delta, ghost.position, _ghost_phase(), preys, _sightline)
	at.y = Farm.terrain_height(at.x, at.z) + 1.2
	ghost.position = at
	if ghost_ai.shown():
		var toward := ghost_ai.focus - at
		ghost.rotation.y = atan2(-toward.x, -toward.z)
	if ghost.visible != ghost_ai.shown():
		_sync_apparition()
	match ghost_ai.cue:
		GhostAI.Cue.CHARGE, GhostAI.Cue.SCARE:
			_ghost_cry.rpc()
		GhostAI.Cue.WHISPER:
			_ghost_whisper.rpc(at)
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		var dist := hunter.position.distance_to(ghost.position - Vector3.UP * 1.2)
		if health[id] > 0 and dist < gap:
			nearest = id
			gap = dist
	if ghost_ai.state == GhostAI.State.CHARGE and ghost_ai.windup <= 0.0 and gap < 1.2 and attack_timer == 0.0:
		attack_timer = 1.5
		health[nearest] = maxi(0, health[nearest] - 25)
		if health[nearest] == 0:
			revive_time.erase(nearest)
		if health[peer_ids[0]] == 0 and health[peer_ids[1]] == 0:
			outcome = -1
		ghost_ai.strike()
		_sync_apparition()
		_send_state()
	ghost_timer += delta
	if ghost_timer >= 0.08:
		ghost_timer = 0.0
		_update_ghost_position.rpc(ghost.position, ghost.rotation.y)


func _ghost_phase() -> GhostAI.Phase:
	if _grave_found() or grave_stage > 0:
		return GhostAI.Phase.LATE
	return GhostAI.Phase.MID if targets_checked[0] or targets_checked[1] else GhostAI.Phase.EARLY


func _sightline(feet: Vector3, spot: Vector3) -> bool:
	return _clear_line(feet + Vector3.UP * Hunter.EYE_HEIGHT, Farm.grounded(Vector3(spot.x, 1.4, spot.z)))


func _sees_ghost(hunter: Hunter) -> bool:
	if not ghost.visible:
		return false
	if _beam_on_ghost(hunter):
		return true
	var origin := hunter.head.global_position
	return (-hunter.head.global_basis.z).angle_to(ghost.global_position - origin) <= deg_to_rad(SIGHT_ANGLE) \
		and _clear_line(origin, ghost.global_position)


func _beam_on_ghost(hunter: Hunter) -> bool:
	if not hunter.lamp.visible or not ghost.visible:
		return false
	var origin := hunter.head.global_position
	var offset := ghost.global_position - origin
	return offset.length() <= hunter.lamp.spot_range \
		and (-hunter.head.global_basis.z).angle_to(offset) <= deg_to_rad(hunter.lamp.spot_angle) \
		and _clear_line(origin, ghost.global_position)


@rpc("authority", "call_remote", "unreliable_ordered")
func _update_ghost_position(at: Vector3, yaw: float) -> void:
	ghost.position = at
	ghost.rotation.y = yaw


func _sync_apparition() -> void:
	_set_apparition.rpc(ghost.position, ghost.rotation.y, ghost_ai.shown(), banished_for > 0.0)


@rpc("authority", "call_local", "reliable")
func _set_apparition(at: Vector3, yaw: float, seen: bool, dispersed: bool) -> void:
	var repelled := dispersed and not ghost_dispersed
	ghost.position = at
	ghost.rotation.y = yaw
	ghost.visible = seen and outcome == 0
	ghost_dispersed = dispersed
	if repelled:
		_play_ghost(1.20)


@rpc("authority", "call_local", "reliable")
func _ghost_cry() -> void:
	_play_ghost(0.68)


@rpc("authority", "call_local", "reliable")
func _ghost_whisper(at: Vector3) -> void:
	if not ghost.visible:
		ghost.position = at
	_play_ghost(0.55)


func _play_ghost(pitch: float) -> void:
	if outcome == 0 and ghost_sound.stream != null:
		ghost_sound.pitch_scale = pitch
		ghost_sound.play()
		whisper_cooldown = 9.0


@rpc("authority", "call_local", "reliable")
func _play_attack(id: int, slot: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.play_attack(slot)


func _update_revives(delta: float) -> void:
	if outcome != 0:
		return
	for id in revive_time.keys():
		var partner := _downed_partner(id)
		if partner == 0 or health[id] == 0:
			revive_time.erase(id)
			continue
		revive_time[id] += delta
		if revive_time[id] >= REVIVE_SECONDS:
			revive_time.erase(id)
			health[partner] = 50
			_notify(id, "Parceiro de pé. Continuem juntos.")
			_notify(partner, "De pé outra vez. Não fiquem parados.")
			_send_state()


func _downed_partner(id: int) -> int:
	var hunter: Hunter = hunters[id]
	for partner in peer_ids:
		if partner != id and health[partner] == 0:
			var other: Hunter = hunters[partner]
			if hunter.position.distance_to(other.position) <= REVIVE_DISTANCE and _clear_line(hunter.head.global_position, other.head.global_position):
				return partner
	return 0


func _clear_line(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _aims_at(origin: Vector3, aim: Vector3, at: Vector3, max_range: float, radius: float) -> bool:
	var offset := at - origin
	var depth := aim.dot(offset)
	return depth > 0.0 and offset.length() <= max_range and (offset - depth * aim).length() <= radius and _clear_line(origin, at)


func _target_at(origin: Vector3, aim: Vector3) -> int:
	for i in range(TARGETS.size()):
		if _aims_at(origin, aim, TARGETS[i], 3.0, 0.72):
			return i
	return -1


func _grave_found() -> bool:
	return targets_checked[0] and targets_checked[1]


func _send_state() -> void:
	_apply_state.rpc(targets_checked, grave_stage, outcome, health, supplies)
	_apply_state(targets_checked, grave_stage, outcome, health, supplies)


@rpc("authority", "call_remote", "reliable")
func _apply_state(clues: Array, stage: int, result: int, hp: Dictionary, stock: Dictionary) -> void:
	for i in range(clues.size()):
		if clues[i] and not _recorded_clues[i]:
			hud.flag_clue()
		_recorded_clues[i] = clues[i]
	targets_checked = clues
	grave_stage = stage
	outcome = result
	health = hp
	supplies = stock
	farm.show_grave(stage)
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		hunter.set_downed(health[id] == 0)
	if result != 0:
		ghost.hide()
		hud.show_result(result == 1, VICTORY + "\n" + VICTORY_HOOK if result == 1 else DEFEAT)
		_sync_cursor()


func _notify(id: int, message: String) -> void:
	if id == multiplayer.get_unique_id():
		_show_notice(message)
	else:
		_show_notice.rpc_id(id, message)


@rpc("authority", "call_remote", "reliable")
func _show_notice(message: String) -> void:
	notice = message
	notice_time = 3.5


func _build_hud() -> void:
	atmosphere_post = AtmospherePost.new()
	add_child(atmosphere_post)
	atmosphere_post.bind_camera(local_hunter.camera)
	hud = PilotUI.new()
	add_child(hud)
	hud.build(CASE_TITLE, CASE_LOCATION)
	hud.resume_requested.connect(_set_pause_open.bind(false))
	hud.leave_requested.connect(func() -> void: leave_requested.emit())
	hud.volume_changed.connect(_save_mix_volume)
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


func _emf_level(at: Vector3) -> int:
	var distance := INF
	for i in range(CLUES.size()):
		distance = minf(distance, at.distance_to(TARGETS[i]) + 1.0)
	if _grave_found():
		distance = minf(distance, at.distance_to(Farm.GRAVE))
	return _reading(distance)


func _cold_level(at: Vector3) -> int:
	if ghost.visible:
		return _reading(at.distance_to(ghost.position))
	return 1 if ghost_dispersed else mini(_reading(at.distance_to(ghost.position)), LURKING_COLD)


func _reading(distance: float) -> int:
	return 1 if is_inf(distance) else clampi(5 - int(distance / 1.9), 1, 5)


func _update_hud() -> void:
	var id := multiplayer.get_unique_id()
	var partner := peer_ids[1] if id == peer_ids[0] else peer_ids[0]
	hud.update_health(health[id])
	hud.update_equipment(kit)
	if kit == 1:
		var emf := _emf_level(local_hunter.position)
		var cold := _cold_level(local_hunter.position)
		var celsius := roundi(lerpf(Equipment.AMBIENT_CELSIUS, -1.0, (cold - 1) / 4.0))
		emf_level = emf
		local_hunter.equipment_view.set_emf(emf)
		local_hunter.equipment_view.set_cold(cold, celsius)
		if outcome == 0 and emf_sound.stream != null and not local_hunter.downed and emf > 1 and emf_cooldown == 0.0:
			emf_sound.volume_db = -24.0 + emf * 1.5
			emf_sound.pitch_scale = 0.8 + emf * 0.08
			emf_sound.play()
			emf_cooldown = 1.56 - emf * 0.24
	else:
		emf_level = 1
	var prompt := ""
	var revive_progress := -1.0
	var partner_distance := -1.0
	var bearing := 0.0
	if health[partner] == 0:
		var other: Hunter = hunters[partner]
		var offset := other.global_position - local_hunter.global_position
		partner_distance = offset.length()
		var local_offset := local_hunter.global_basis.inverse() * offset
		bearing = atan2(local_offset.x, -local_offset.z)
	if not local_hunter.downed and _downed_partner(id) != 0:
		prompt = "Segure [E] para reanimar o parceiro."
		revive_progress = revive_elapsed / REVIVE_SECONDS
	elif not local_hunter.downed:
		match _target_at(local_hunter.head.global_position, -local_hunter.camera.global_basis.z):
			0: prompt = "[E] Registrar diário do casarão"
			1: prompt = "[E] Registrar livro do celeiro"
			2:
				if not _grave_found():
					prompt = GRAVE_LOCKED
				elif grave_stage < 3:
					prompt = RITUAL_PROMPTS[grave_stage]
			3: prompt = "[E] Reabastecer no porta-malas"
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	var clues := PackedStringArray()
	if outcome == 0 and not _grave_found():
		clues.append("Geada, de novo. Confiram o porta-malas. Investiguem o casarão e o celeiro.")
	for i in range(CLUES.size()):
		if targets_checked[i]:
			clues.append(CLUES[i])
	var entries := PackedStringArray(["DIÁRIO DE CAMPO\n%s • %s" % [CASE_TITLE, CASE_LOCATION]])
	entries.append_array(clues)
	var deduction := DEDUCTION if _grave_found() else "Dedução pendente. Cruzem as pistas do casarão e do celeiro."
	var ritual := "Local do ritual ainda não confirmado."
	if outcome == 1:
		ritual = VICTORY + " " + VICTORY_HOOK
		entries.append(ritual)
	elif outcome == -1:
		ritual = DEFEAT
		entries.append(ritual)
	elif _grave_found():
		ritual = RITUAL_LOG[grave_stage]
		entries.append(deduction)
		entries.append(ritual)
	hud.update_journal("\n\n".join(entries), "\n\n".join(clues) if not clues.is_empty() else "Nenhuma pista registrada.", deduction, ritual)
