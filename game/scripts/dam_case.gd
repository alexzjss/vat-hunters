extends Node3D

const SoloRules := preload("res://scripts/cases/solo_rules.gd")
const AtmospherePost := preload("res://scripts/atmosphere_post.gd")
const ShotgunAmmo := preload("res://scripts/shotgun_ammo.gd")
const SpiritBurst := preload("res://scripts/spirit_burst.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")

signal leave_requested

const Valley := preload("res://scripts/dam_valley.gd")
const TapeRecorder := preload("res://scripts/tape_recorder.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const StalkerAI := preload("res://scripts/stalker_ai.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")
const CASE_ID := "case_03_sombra_do_silencio"
const CASE_TITLE := "A Sombra do Silêncio"
const CASE_LOCATION := "Vale da Represa"
const SIGHT_ANGLE := 30.0
const LURKING_COLD := 3
var TARGETS: Array = []
const CLUES := [
	"Estação do guarda — diário: “Não é animal. Não enxerga, mas ouve tudo. O afogado da comporta voltou quando abriram a comporta velha. Corri uma vez e quase não conto a história. Som o atrai — fita, tiro, passo pesado.” Procurem o registro na sala de controle da barragem.",
	"Sala de controle — registro: “Afogamento de operário na tomada d'água, sem resgate do corpo. Ossos presos na grade de saída. Selo da concessionária: VF-17.” O ritual é na grade do canal de saída, abaixo da barragem."
]
const DEDUCTION := "Dedução: a Sombra é cega e caça pelo som; o afogado está preso na grade de saída. Isca sonora afasta, silêncio esconde. O ritual é lá."
const GRAVE_LOCKED := "Faltam provas. Investiguem a estação do guarda e a sala de controle."
const RITUAL_PROMPTS := ["[E] Abrir a grade e expor os ossos", "[4] + [E/Clique] Salgar os ossos", "[5] + [E/Clique] Queimar os ossos"]
const RITUAL_LOG := [
	"Grade de saída confirmada. Ela ouviu. Exponham os ossos.",
	"A água parada vibra. Salguem os ossos [4] + [E/Clique].",
	"O sal não silenciou. Queimem os ossos [5] + [E/Clique]."
]
const VICTORY := "A Sombra se desfez. O vale ficou em silêncio de verdade."
const VICTORY_HOOK := "O selo VF-17 aparece na concessão da represa e em outros três vales."
const DEFEAT_SOLO := "O caçador caiu. O silêncio do vale continua ouvindo."
const DEFEAT := "Os dois caçadores caíram. O silêncio do vale continua ouvindo."
const REVIVE_SECONDS := 2.5
const REVIVE_DISTANCE := 2.3
const SILENT_DB := -80.0
const EARLY_STALKING_RANGE := 7.0
const LATE_STALKING_RANGE := 18.0
const GHOST_EYE_HEIGHT := 1.2
const DECOY_NOISE := 6.5
const SPRINT_NOISE := 4.6
const WALK_NOISE := 1.15
const SHOT_NOISE := 26.0
const SHOT_NOISE_SECONDS := 1.6
const GHOST_WINDUP_RANGE := 3.2
const GHOST_WINDUP_SECONDS := 0.34
const GHOST_STRIKE_SECONDS := 0.56
const GUEST_SHOT_GRACE_MS := 250

class GhostPositionSample:
	var at: Vector3
	var timestamp_ms: int

	func _init(position: Vector3, time_ms: int) -> void:
		at = position
		timestamp_ms = time_ms

var peer_ids: PackedInt32Array
var hunters: Dictionary = {}
var health: Dictionary = {}
var supplies: Dictionary = {}
var decoy_at: Dictionary = {}
var decoy_nodes: Dictionary = {}
var shot_noise: Array = []
var last_positions: Dictionary = {}
var noise_windows := {}
var audible := {}
var revive_time: Dictionary = {}
var second_wind := true
var cooldown: Dictionary = {}
## Posição dos cartuchos do bolso dentro de supplies.
var ammo_pocket := 3
var targets_checked := [false, false]
var grave_stage := 0
var outcome := 0
var banished_for := 0.0
var ghost_dispersed := false
var ghost: Node3D
var ghost_spawn := Vector3(-14, 1.2, -18)
var farm: Valley
var local_hunter: Hunter
var kit := 1
var ghost_ai := StalkerAI.new()
var pose_timer := 0.0
var ghost_timer := 0.0
var attack_timer := 0.0
var ghost_animator := CharacterAnimator.new()
var _ghost_motion := Vector3.ZERO
var _ghost_snapshot := Vector3.ZERO
var _ghost_shot_history: Array[GhostPositionSample] = []
var _ghost_visual_at := Vector3.ZERO
var _ghost_visual_speed := 0.0
var _ghost_pose := CharacterAnimator.GhostPose.FLOAT
var _ghost_phase_left := 0.0
var _ghost_attack_target := 0
var holding_revive := false
var _ritual_animation_slot := 0
var _ritual_animation_stock := 0
var _ritual_animation_wait := 0.0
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
	farm = Valley.new()
	add_child(farm)
	TARGETS = [farm.station_clue, farm.control_clue, farm.REMAINS, farm.cache_clue]
	ghost_spawn = Valley.grounded(ghost_spawn)
	ghost = Node3D.new()
	ghost.name = "Ghost"
	ghost.position = ghost_spawn
	_ghost_snapshot = ghost_spawn
	_ghost_visual_at = ghost_spawn
	add_child(ghost)
	_build_ghost_visual()
	ghost.hide()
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
		hunter.position = Valley.grounded(Vector3(Valley.Terrain.SPAWN.x - 1.0 + i * 1.5, 0.05, Valley.Terrain.SPAWN.y - 3.5))
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = [6, 1, 1, ShotgunAmmo.POCKET]
		cooldown[id] = 0.0
		add_child(hunter)
		hunter.weapon_fired.connect(_duck_music.bind(hunter))
		if hunter.is_local:
			local_hunter = hunter
	_build_hud()
	_show_notice("Vale da Represa. Ela caça pelo som. Confiram o almoxarifado.")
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


func _build_ghost_visual() -> void:
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.DOWN * 1.2):
			model.name = "vengeful_ghost"
			ghost.add_child(model)
			ghost_animator.bind(model)
			ghost_animator.update_ghost(1.0, CharacterAnimator.GhostPose.FLOAT, 0.0, 0.0)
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
	for owner in decoy_at:
		var prop := decoy_nodes.get(owner) as Node3D
		if prop != null:
			for reel in prop.find_children("Reel*", "MeshInstance3D", false, false):
				(reel as Node3D).rotate_y(delta * 3.4)
	var manifested := outcome == 0 and ghost.visible
	if manifested:
		_update_ghost_visual(delta)
	var distance := local_hunter.camera.global_position.distance_to(ghost.global_position)
	atmosphere_post.advance(distance, manifested and not local_hunter.downed, delta)
	local_hunter.equipment_view.set_threat(1.0 - smoothstep(2.3, 13.0, distance) if manifested and not local_hunter.downed else 0.0)
	flicker_phase += delta
	farm.flicker_station(flicker_phase, ghost.global_position, manifested)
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


func _ghost_threat_level() -> int:
	if grave_stage > 0:
		return 2
	if targets_checked[0] or targets_checked[1]:
		return 1
	return 0


func _stalking_range() -> float:
	return LATE_STALKING_RANGE if _grave_found() else EARLY_STALKING_RANGE


func _update_music(delta: float) -> void:
	var chasing := outcome == 0 and ghost.visible and not local_hunter.downed \
		and local_hunter.position.distance_to(ghost.position - Vector3.UP * 1.2) \
			< _stalking_range()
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
	var target_db := -40.0 + emf_level * 3.0 if active else SILENT_DB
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
		else:
			_interpolate_ghost(delta)
		if holding_revive:
			if local_hunter.downed or _downed_partner(multiplayer.get_unique_id()) == 0:
				_stop_revive()
			else:
				revive_elapsed = minf(REVIVE_SECONDS, revive_elapsed + delta)
	notice_time = maxf(0, notice_time - delta)
	whisper_cooldown = maxf(0, whisper_cooldown - delta)
	_ritual_animation_wait = maxf(0.0, _ritual_animation_wait - delta)
	if _ritual_animation_wait == 0.0:
		_ritual_animation_slot = 0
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
	for i in range(1, Equipment.ITEM_ASSETS.size() + 1):
		if event.is_action_pressed("slot_%d" % i):
			_select_kit(i)
	if event.is_action_pressed("flashlight"):
		if kit == Equipment.FLASHLIGHT_SLOT:
			_set_flashlight(not local_hunter.lamp.visible)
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
	if kit in [2, 3, Equipment.TAPE_RECORDER_SLOT]:
		_send_action(1)
	elif kit in [4, 5]:
		_send_action(0)
	elif kit == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(not local_hunter.lamp.visible)


func _select_kit(slot: int) -> void:
	if slot > Equipment.FLASHLIGHT_SLOT and slot != Equipment.TAPE_RECORDER_SLOT:
		return
	if slot == kit:
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	_set_flashlight(kit == Equipment.FLASHLIGHT_SLOT)


func _set_flashlight(on: bool) -> void:
	local_hunter.lamp.visible = on
	local_hunter.equipment_view.set_flashlight(on)


func _send_action(kind: int) -> void:
	var aim := -local_hunter.head.global_basis.z
	if kind == 0 and ((kit == 4 and grave_stage == 1) or (kit == 5 and grave_stage == 2)):
		var id := multiplayer.get_unique_id()
		if _target_at(local_hunter.head.global_position, aim) == 2:
			_ritual_animation_slot = kit
			_ritual_animation_stock = supplies[id][kit - 3]
			_ritual_animation_wait = 1.6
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
	if absf(at.x) > 78 or at.z < -96 or at.z > 84 or absf(at.y - Valley.terrain_height(at.x, at.z)) > 3:
		return
	_apply_pose(id, at, yaw, pitch, light)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: int, at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local:
		return
	if not hunter.downed:
		# Keep network samples authoritative for interactions; Hunter smooths only its presentation.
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
		if slot == Equipment.TAPE_RECORDER_SLOT:
			_handle_decoy(id, hunter, origin, aim)
			return
		if not (slot in [2, 3]) or cooldown[id] > 0.0:
			return
		if slot == 2:
			if items[0] <= 0:
				_notify(id, "Sem cartuchos. O almoxarifado está no acampamento, junto à estrada." if items[ammo_pocket] == 0 else "Arma vazia. [R] recarrega.")
				_play_gesture.rpc(id, &"dry")
				return
			items[0] -= 1
		cooldown[id] = 0.85 if slot == 2 else 0.6
		_play_attack.rpc(id, slot)
		shot_noise.append({"at": hunter.position, "left": SHOT_NOISE_SECONDS if slot == 2 else 0.5})
		var distance := 11.0 if slot == 2 else 2.8
		if _ghost_in_weapon_sight(origin, aim, distance, slot == 2 and not hunter.is_local):
			_spirit_hit.rpc(ghost.global_position, id)
			_play_impact.rpc(id, slot, ghost.global_position)
			banished_for = 8.0
			ghost_ai.vanish()
			_sync_apparition()
			_notify(id, "A Sombra recuou. O silêncio ficou.")
		elif slot == 2:
			_notify(id, "Disparo de sal — e muito barulho. Nenhuma reação.")
		_send_state()
		return
	if kind != 0:
		return
	var target := _target_at(origin, aim)
	match target:
		0:
			targets_checked[0] = true
			_notify(id, "Diário do guarda registrado. Ela não enxerga — ela ouve.")
		1:
			targets_checked[1] = true
			_notify(id, "Registro da barragem arquivado. O corpo nunca foi resgatado.")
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
				_play_gesture.rpc(id, &"salt")
				_notify(id, RITUAL_LOG[2])
			elif grave_stage == 2 and slot == 5 and items[2] > 0:
				items[2] -= 1
				grave_stage = 3
				_play_gesture.rpc(id, &"gas")
				outcome = 1
			else:
				_notify(id, "A ordem importa: sal, depois fogo. Se faltar material, voltem ao acampamento.")
				return
		3:
			supplies[id] = [6, 1, 1, ShotgunAmmo.POCKET]
			_notify(id, "Suprimentos conferidos. Façam pouco barulho na volta.")
		_:
			return
	_send_state()


## Larga ou recolhe o gravador. Largar: a isca cai à frente da mira, no chão.
## Recolher: mira na isca a menos de 2,6 m. O ruído contínuo atrai a Sombra.
func _handle_decoy(id: int, hunter: Hunter, origin: Vector3, aim: Vector3) -> void:
	var pickup := _aims_at_decoy(origin, aim)
	if pickup != 0:
		decoy_at.erase(pickup)
		_play_gesture.rpc(id, &"recorder_take")
		_sync_decoys()
		_notify(id, "Isca sonora recolhida. O vale voltou a escutar vocês.")
		return
	if decoy_at.has(id):
		_notify(id, "Seu gravador já está ligado no vale. Recolham-no antes de mudar a isca.")
		return
	var spot := origin + aim * 2.6 + Vector3.DOWN * 1.2
	var drop := Vector3(spot.x, Valley.terrain_height(spot.x, spot.z) + 0.12, spot.z)
	if Vector2(drop.x - hunter.position.x, drop.z - hunter.position.z).length() > 4.2:
		drop = Vector3(hunter.position.x, Valley.terrain_height(hunter.position.x, hunter.position.z) + 0.12, hunter.position.z) - hunter.global_basis.z * 1.1
		drop.y = Valley.terrain_height(drop.x, drop.z) + 0.12
	var probe := PhysicsShapeQueryParameters3D.new()
	var shell := SphereShape3D.new()
	shell.radius = 0.17
	probe.shape = shell
	probe.collision_mask = 1
	probe.transform = Transform3D(Basis.IDENTITY, drop + Vector3.UP * 0.06)
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(probe, 1).is_empty():
		drop = hunter.position - hunter.global_basis.z * 1.1
		drop.y = Valley.terrain_height(drop.x, drop.z) + 0.12
	decoy_at[id] = drop
	_play_gesture.rpc(id, &"recorder")
	_sync_decoys()
	_notify(id, "Gravador ligado. Estática e vozes — ela vai ouvir.")
	_send_state()


func _aims_at_decoy(origin: Vector3, aim: Vector3) -> int:
	for owner in decoy_at:
		if _aims_at(origin, aim, decoy_at[owner] + Vector3.UP * 0.1, 2.6, 0.5):
			return owner
	return 0


func _sync_decoys() -> void:
	_apply_decoys.rpc(decoy_at)
	_apply_decoys(decoy_at)


@rpc("authority", "call_remote", "reliable")
func _apply_decoys(deployed: Dictionary) -> void:
	decoy_at = deployed.duplicate()
	for owner in peer_ids:
		var active: bool = decoy_at.has(owner)
		if active and not decoy_nodes.has(owner):
			decoy_nodes[owner] = _build_decoy_prop()
		if decoy_nodes.has(owner):
			var prop: Node3D = decoy_nodes[owner]
			prop.visible = active
			if active:
				prop.position = decoy_at[owner]
				var player := prop.get_node_or_null("DecoySound") as AudioStreamPlayer3D
				if player != null and player.stream != null and not player.playing:
					player.play()
				var tape := prop.get_node_or_null("TapeHiss") as AudioStreamPlayer3D
				if tape != null and tape.stream != null and not tape.playing:
					tape.play()
			else:
				var silent := prop.get_node_or_null("DecoySound") as AudioStreamPlayer3D
				if silent != null:
					silent.stop()
				var quiet := prop.get_node_or_null("TapeHiss") as AudioStreamPlayer3D
				if quiet != null:
					quiet.stop()


func _build_decoy_prop() -> Node3D:
	var prop := TapeRecorder.build()
	TapeRecorder.configure_world(prop)
	prop.scale = Vector3.ONE * 1.35
	add_child(prop)
	var sound := Audio.spatial(prop, Audio.loop(Audio.clip("res://assets/audio/radio_am.ogg")), -8.0, 21.0,
		Vector3.UP * 0.08, &"SFX", 0.0, 5.0)
	sound.name = "DecoySound"
	var hiss := Audio.spatial(prop, ItemAudio.looped("tape_hiss"), -10.0, 14.0, Vector3.UP * 0.08)
	hiss.name = "TapeHiss"
	return prop


func _ghost_in_weapon_sight(origin: Vector3, aim: Vector3, distance: float, allow_history: bool) -> bool:
	if not ghost.visible:
		return false
	if _aims_at_body(origin, aim, ghost.global_position, distance):
		return true
	if allow_history:
		var cutoff := Time.get_ticks_msec() - GUEST_SHOT_GRACE_MS
		for sample in _ghost_shot_history:
			if sample.timestamp_ms >= cutoff and _aims_at_body(origin, aim, sample.at, distance):
				return true
	return false



## O corpo tem quase 1,9 m: cabeça, peito e pernas contam como acerto.
func _aims_at_body(origin: Vector3, aim: Vector3, center: Vector3, distance: float) -> bool:
	for height: float in [0.0, 0.45, -0.65]:
		if _aims_at(origin, aim, center + Vector3.UP * height, distance, 0.7):
			return true
	return false

func _remember_ghost_position() -> void:
	var now := Time.get_ticks_msec()
	while not _ghost_shot_history.is_empty() and _ghost_shot_history[0].timestamp_ms < now - GUEST_SHOT_GRACE_MS:
		_ghost_shot_history.pop_front()
	_ghost_shot_history.append(GhostPositionSample.new(ghost.global_position, now))


func _update_ghost(delta: float) -> void:
	for id in cooldown:
		cooldown[id] = maxf(0.0, cooldown[id] - delta)
	if banished_for > 0.0:
		banished_for -= delta
		if banished_for > 0.0:
			return
		_sync_apparition()
	attack_timer = maxf(0.0, attack_timer - delta)
	ghost_ai.threat_level = _ghost_threat_level()
	# --- ruído: passos, tiros e iscas alimentam a criatura cega ---
	var shots_left: Array = []
	for event: Dictionary in shot_noise:
		event.left = event.left - delta
		if event.left > 0.0:
			shots_left.append(event)
			_feed_noise(event.at, SHOT_NOISE)
	shot_noise = shots_left
	var hunter_close := INF
	var hunter_at := Vector3.ZERO
	var stalk_close := INF
	var stalk_at := Vector3.ZERO
	audible.clear()
	var now := Time.get_ticks_msec() / 1000.0
	for id in peer_ids:
		if health[id] == 0:
			last_positions[id] = hunters[id].position
			continue
		var hunter: Hunter = hunters[id]
		# Velocidade medida numa janela de ~0,25 s: amostras de rede chegam em
		# blocos e inflariam a velocidade do convidado se medidas por tick.
		var window: Dictionary = noise_windows.get(id, {"at": hunter.position, "t": now, "speed": 0.0})
		var elapsed: float = now - float(window.t)
		if elapsed >= 0.24:
			window.speed = Vector2(hunter.position.x - window.at.x, hunter.position.z - window.at.z).length() / elapsed
			window.at = hunter.position
			window.t = now
		noise_windows[id] = window
		var speed: float = window.speed
		var base := 0.0
		if speed > Hunter.SPEED + 0.6:
			base = SPRINT_NOISE
		elif speed > 0.45:
			base = WALK_NOISE * clampf(speed / Hunter.SPEED, 0.4, 1.0)
		var hunter_gap := hunter.position.distance_to(ghost.position)
		if hunter_gap < stalk_close:
			stalk_close = hunter_gap
			stalk_at = hunter.position
		if base <= 0.0:
			continue
		var loudness := _noise_at(hunter.position, base)
		if loudness >= StalkerAI.HEARING_FLOOR:
			audible[id] = true
			_feed_noise(hunter.position, base)
			if hunter_gap < hunter_close:
				hunter_close = hunter_gap
				hunter_at = hunter.position
	for id in decoy_at:
		_feed_noise(decoy_at[id], DECOY_NOISE)
	var pursuit_at := hunter_at if hunter_close != INF else stalk_at
	var at := ghost_ai.advance(delta * SoloRules.pace(_solo()), ghost.position, hunter_close, pursuit_at)
	at.y = Valley.terrain_height(at.x, at.z) + GHOST_EYE_HEIGHT
	ghost.position = at
	if ghost.visible != ghost_ai.shown():
		var toward := ghost_ai.focus - at
		ghost.rotation.y = atan2(-toward.x, -toward.z)
		_sync_apparition()
	if ghost_ai.cue == StalkerAI.Cue.ROAR:
		_ghost_cry.rpc()
	elif ghost_ai.cue == StalkerAI.Cue.GROWL:
		_ghost_whisper.rpc(at)
	# --- ataque: investida quando a investida sonora alcança um caçador ---
	var idle := CharacterAnimator.GhostPose.FLOAT
	var windup := CharacterAnimator.GhostPose.LUNGE_TELEGRAPH
	var strike := CharacterAnimator.GhostPose.LUNGE_STRIKE
	var nearest := _reachable_ghost_target()
	if _ghost_pose == windup and health.get(_ghost_attack_target, 0) == 0:
		_set_ghost_attack_pose.rpc(idle, 0)
	if _ghost_pose == idle and ghost_ai.state == StalkerAI.State.CHARGE and ghost_ai.attack_enabled and nearest != 0 \
			and _ghost_gap(hunters[nearest]) < GHOST_WINDUP_RANGE and attack_timer == 0.0:
		_ghost_phase_left = GHOST_WINDUP_SECONDS
		_set_ghost_attack_pose.rpc(windup, nearest)
	elif _ghost_pose == windup:
		_ghost_phase_left -= delta
		if _ghost_phase_left <= 0.0:
			_ghost_phase_left = GHOST_STRIKE_SECONDS
			_set_ghost_attack_pose.rpc(strike, _ghost_attack_target)
	elif _ghost_pose == strike:
		_ghost_phase_left -= delta
	if _ghost_attack_target != 0:
		var target: Hunter = hunters[_ghost_attack_target]
		var offset := target.position - ghost.position
		offset.y = 0.0
		var desired := offset.normalized() * 5.4 * SoloRules.pace(_solo()) if _ghost_pose == strike and offset.length() > 0.9 else Vector3.ZERO
		_ghost_motion = _ghost_motion.move_toward(desired, (21.0 if _ghost_pose == strike else 7.5) * delta)
		if not _ghost_motion.is_zero_approx():
			ghost.position += _ghost_motion * delta
			ghost.position.y = Valley.terrain_height(ghost.position.x, ghost.position.z) + GHOST_EYE_HEIGHT
		if _ghost_pose == strike and health[_ghost_attack_target] > 0 and _ghost_gap(target) < 1.2 \
				and attack_timer == 0.0 and _ghost_reaches(target):
			attack_timer = SoloRules.attack_rest(1.5, _solo())
			_ghost_phase_left = minf(_ghost_phase_left, 0.22)
			health[_ghost_attack_target] = maxi(0, health[_ghost_attack_target] - 25)
			if health[_ghost_attack_target] == 0:
				_stop_reviving(_ghost_attack_target)
			if health[_ghost_attack_target] == 0 and _solo() and second_wind:
				second_wind = false
				health[_ghost_attack_target] = SoloRules.SECOND_WIND_HEALTH
				_notify(_ghost_attack_target, SoloRules.SECOND_WIND_NOTICE)
			if _everyone_downed():
				outcome = -1
			_send_state()
	if _ghost_pose == strike and _ghost_phase_left <= 0.0:
		_set_ghost_attack_pose.rpc(idle, 0)
		if attack_timer > 0.0:
			ghost_ai.strike()
			_sync_apparition()
	ghost_timer += delta
	if ghost_timer >= 0.08:
		ghost_timer = 0.0
		_update_ghost_position.rpc(ghost.position)


## Intensidade de um ruído de base `loudness` emitido em `at` no ouvido da Sombra.
func _noise_at(at: Vector3, loudness: float) -> float:
	var distance := Vector2(at.x - ghost.position.x, at.z - ghost.position.z).length()
	return loudness / maxf(1.0, distance * 0.55)


func _feed_noise(at: Vector3, loudness: float) -> void:
	ghost_ai.hear(at, _noise_at(at, loudness))


func _ghost_gap(hunter: Hunter) -> float:
	return hunter.position.distance_to(ghost.position - Vector3.UP * GHOST_EYE_HEIGHT)


func _nearest_ghost_target() -> int:
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		if health[id] == 0:
			continue
		var dist := _ghost_gap(hunters[id])
		if dist < gap:
			nearest = id
			gap = dist
	return nearest


## O raio parte do caçador para também barrar o golpe com o fantasma dentro da parede.
func _ghost_reaches(hunter: Hunter) -> bool:
	return _clear_line(hunter.position + Vector3.UP * GHOST_EYE_HEIGHT, ghost.position)


func _reachable_ghost_target() -> int:
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		if health[id] == 0 or not audible.get(id, false) or not _ghost_reaches(hunters[id]):
			continue
		var dist := _ghost_gap(hunters[id])
		if dist < gap:
			nearest = id
			gap = dist
	return nearest


func _interpolate_ghost(delta: float) -> void:
	ghost.position = ghost.position.lerp(_ghost_snapshot, 1.0 - exp(-13.0 * delta))


func _update_ghost_visual(delta: float) -> void:
	var velocity := ghost.position - _ghost_visual_at
	_ghost_visual_at = ghost.position
	var speed := Vector2(velocity.x, velocity.z).length() / maxf(delta, 0.0001)
	_ghost_visual_speed = lerpf(_ghost_visual_speed, minf(speed, 5.4), 1.0 - exp(-9.0 * delta))
	var nearest := _ghost_attack_target if _ghost_attack_target != 0 else _nearest_ghost_target()
	var look_pitch := 0.0
	if nearest != 0:
		var target: Hunter = hunters[nearest]
		if ghost.visible or _ghost_attack_target != 0:
			var look := target.head.global_position - ghost.global_position - Vector3.UP * 0.45
			var distance := Vector2(look.x, look.z).length()
			if distance > 0.10:
				var heading := atan2(-look.x, -look.z)
				ghost.rotation.y = rotate_toward(ghost.rotation.y, heading, 4.7 * delta)
				look_pitch = clampf(atan2(look.y, distance), -0.68, 0.68)
	ghost_animator.update_ghost(delta, _ghost_pose, _ghost_visual_speed / 3.0, look_pitch)


@rpc("authority", "call_remote", "unreliable_ordered")
func _update_ghost_position(at: Vector3) -> void:
	_ghost_snapshot = at


func _sync_apparition() -> void:
	_set_apparition.rpc(ghost.position, ghost.rotation.y, ghost_ai.shown(), banished_for > 0.0)


@rpc("authority", "call_local", "reliable")
func _set_ghost_attack_pose(pose: CharacterAnimator.GhostPose, target: int) -> void:
	_ghost_pose = pose
	_ghost_attack_target = target


@rpc("authority", "call_local", "reliable")
func _set_apparition(at: Vector3, yaw: float, seen: bool, dispersed: bool) -> void:
	var repelled := dispersed and not ghost_dispersed
	_ghost_shot_history.clear()
	ghost.position = at
	ghost.rotation.y = yaw
	_ghost_snapshot = at
	_ghost_visual_at = at
	_ghost_motion = Vector3.ZERO
	_ghost_visual_speed = 0.0
	_ghost_phase_left = 0.0
	_set_ghost_attack_pose(CharacterAnimator.GhostPose.FLOAT, 0)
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
		_ghost_snapshot = at
	_play_ghost(0.55)


func _play_ghost(pitch: float) -> void:
	if outcome == 0 and ghost_sound.stream != null:
		ghost_sound.pitch_scale = pitch
		ghost_sound.play()
		whisper_cooldown = 9.0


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
	if _ritual_animation_slot != 0 and stage >= _ritual_animation_slot - 2:
		var slot := _ritual_animation_slot
		var id := multiplayer.get_unique_id()
		if stage == slot - 2 and stock[id][slot - 3] < _ritual_animation_stock:
			local_hunter.equipment_view.play_ritual(slot)
		_ritual_animation_slot = 0
	for i in range(clues.size()):
		if clues[i] and not _recorded_clues[i]:
			hud.flag_clue()
		_recorded_clues[i] = clues[i]
	targets_checked = clues
	grave_stage = stage
	outcome = result
	health = hp
	supplies = stock
	farm.show_remains(stage)
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		hunter.set_downed(health[id] == 0)
	if result != 0:
		ghost.hide()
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


func _emf_level(at: Vector3) -> int:
	var distance := INF
	for i in range(CLUES.size()):
		distance = minf(distance, at.distance_to(TARGETS[i]) + 1.0)
	if _grave_found():
		distance = minf(distance, at.distance_to(Valley.REMAINS))
	return _reading(distance)


func _cold_level(at: Vector3) -> int:
	if ghost.visible:
		return _reading(at.distance_to(ghost.position))
	return 1 if ghost_dispersed else mini(_reading(at.distance_to(ghost.position)), LURKING_COLD)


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
		var celsius := roundi(lerpf(Equipment.AMBIENT_CELSIUS, -1.0, (cold - 1) / 4.0))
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
			0: prompt = "[E] Registrar diário do guarda-florestal"
			1: prompt = "[E] Registrar livro da sala de controle"
			2:
				if not _grave_found():
					prompt = GRAVE_LOCKED
				elif grave_stage < 3:
					prompt = RITUAL_PROMPTS[grave_stage]
			3: prompt = "[E] Reabastecer no almoxarifado"
	if prompt.is_empty() and kit == Equipment.TAPE_RECORDER_SLOT and not local_hunter.downed:
		var aim_head := -local_hunter.head.global_basis.z
		if _aims_at_decoy(local_hunter.head.global_position, aim_head) != 0:
			prompt = "[Clique] Recolher a isca sonora"
		elif not decoy_at.has(multiplayer.get_unique_id()):
			prompt = "[Clique] Largar o gravador e ligar a isca"
		else:
			prompt = "Sua isca já está ligada no vale."
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	hud.update_ammo(kit == 2 and not local_hunter.downed, supplies[id][0], supplies[id][ammo_pocket])
	var clues := PackedStringArray()
	if outcome == 0 and not _grave_found():
		clues.append("Ela caça pelo som. Confiram o almoxarifado. Investiguem a estação do guarda e a sala de controle.")
	for i in range(CLUES.size()):
		if targets_checked[i]:
			clues.append(CLUES[i])
	var entries := PackedStringArray(["DIÁRIO DE CAMPO\n%s • %s" % [CASE_TITLE, CASE_LOCATION]])
	entries.append_array(clues)
	var deduction := DEDUCTION if _grave_found() else "Dedução pendente. Cruzem as pistas da estação e da sala de controle."
	var ritual := "Local do ritual ainda não confirmado."
	if outcome == 1:
		ritual = VICTORY + " " + VICTORY_HOOK
		entries.append(ritual)
	elif outcome == -1:
		ritual = DEFEAT_SOLO if _solo() else DEFEAT
		entries.append(ritual)
	elif _grave_found():
		ritual = RITUAL_LOG[grave_stage]
		entries.append(deduction)
		entries.append(ritual)
	hud.update_journal("\n\n".join(entries), "\n\n".join(clues) if not clues.is_empty() else "Nenhuma pista registrada.", deduction, ritual)


func _wheel_entries() -> Array:
	var slots := range(1, Equipment.FLASHLIGHT_SLOT + 1)
	slots.append_array([Equipment.TAPE_RECORDER_SLOT])
	return PilotUI.wheel_entries(slots, supplies.get(multiplayer.get_unique_id(), []))
