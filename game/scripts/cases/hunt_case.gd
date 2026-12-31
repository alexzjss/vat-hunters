## Base comum das caçadas novas: caçadores, poses, dano, resgate, maleta, HUD,
## áudio e tela final. Autoridade no anfitrião; cada caso estende e preenche os
## métodos marcados como ganchos. O Caso 1 continua em pilot_case.gd.
extends Node3D

signal leave_requested

const AtmospherePost := preload("res://scripts/atmosphere_post.gd")
const ShotgunAmmo := preload("res://scripts/shotgun_ammo.gd")
const SpiritBurst := preload("res://scripts/spirit_burst.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const Audio := preload("res://scripts/case_audio.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")
const TrunkCase := preload("res://scripts/trunk_case.gd")
const Defeat := preload("res://scripts/cinematics/defeat.gd")
const SoloRules := preload("res://scripts/cases/solo_rules.gd")
const Difficulty := preload("res://scripts/cases/difficulty.gd")

const ACT_USE := 0
const ACT_ATTACK := 1
const ACT_REVIVE := 2
const ACT_STOP_REVIVE := 3
const ACT_RELOAD := 5
const LOADOUT_LIMIT := 3
## Consumíveis repostos no porta-malas em cada dificuldade.
const STOCK_SCALE := [1.5, 1.0, 0.7]
const SPARE_SHELLS := [6, 0, -3]
const REVIVE_SECONDS := 2.5
const REVIVE_DISTANCE := 2.3
const SILENT_DB := -80.0

var peer_ids: PackedInt32Array
var case_seed := 0
var difficulty := Difficulty.CACADA
var hunters: Dictionary = {}
var health: Dictionary = {}
var supplies: Dictionary = {}
var loadout: Dictionary = {}
var cooldown: Dictionary = {}
var revive_time: Dictionary = {}
var outcome := 0
var _result_shown := false
## A abertura só roda quando o menu pede (`cinematics`); os testes a desligam.
var intro := false
## Cena de abertura ou de final em curso; a caçada fica parada enquanto isso.
var cine: Node3D
var _cine_ending := false
var _cine_hidden: Array[Node3D] = []
var _cine_votes: Dictionary = {}
var second_wind := true
var kit := 0
var local_hunter: Hunter
var trunk_case: TrunkCase
var hud: PilotUI
var atmosphere_post: AtmospherePost
var notice := ""
var notice_time := 0.0
var pose_timer := 0.0
var holding_revive := false
var revive_elapsed := 0.0
var emf_level := 1
var emf_sound: AudioStreamPlayer
var music_exploration: AudioStreamPlayer
var music_chase: AudioStreamPlayer
var music_banish: AudioStreamPlayer
var _chase_mix := 0.0
var _music_level := 1.0

var action: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var finish: PanelContainer
var finish_message: Label


# --- ganchos do caso ---

func case_title() -> String:
	return ""


func case_location() -> String:
	return ""


## Onde o caçador `index` chega.
func spawn_point(index: int) -> Vector3:
	return Vector3(index * 1.4, 0.05, 13.4)


## Itens na maleta, na ordem dos berços.
func trunk_slots() -> Array:
	return [1, 2, 3, 4, 5, 6]


## Ponto do porta-malas do Maverick.
func trunk_point() -> Vector3:
	return Vector3(-3, 1, 14.3)


func starting_supplies() -> Array:
	return []


func _build_case() -> void:
	pass


## Repõe o que os itens em `bag` consomem.
func _refill(_id: int, _bag: Array) -> void:
	pass


func _case_action(_id: int, _kind: int, _slot: int, _aim: Vector3) -> void:
	pass


func _update_case(_delta: float) -> void:
	pass


func _case_prompt() -> String:
	return ""


func _case_journal() -> Array:
	return ["", "", "", ""]


func _case_state() -> Dictionary:
	return {}


func _apply_case_state(_state: Dictionary) -> void:
	pass


func _result_text(_won: bool) -> String:
	return ""


func _threat_position() -> Vector3:
	return Vector3(0, -100, 0)


func _emf_distance(_at: Vector3) -> float:
	return INF


## Ninguém mais pode agir.
func _team_lost() -> bool:
	return Array(peer_ids).all(func(peer: int) -> bool: return health[peer] == 0)


## Barra de "segure [E]" do caso, de 0 a 1; negativa esconde.
func _case_progress() -> float:
	return -1.0


## Capturado: a posição é do host e não há reanimar nem porta-malas.
func _captive(id: int) -> bool:
	return (hunters[id] as Hunter).captive != &""


## Posições de caçadores aceitas pelo anfitrião.
func _pose_allowed(at: Vector3) -> bool:
	return absf(at.x) <= 40.0 and at.z >= -112.0 and at.z <= 34.0 and absf(at.y) <= 3.0


# --- ciclo ---

func _ready() -> void:
	Audio.ensure_buses()
	difficulty = Difficulty.clamped(difficulty)
	second_wind = difficulty != Difficulty.PESADELO
	_music_level = Audio.get_bus_linear(&"Music")
	_build_case()
	emf_sound = _audio_player("emf", &"SFX", SILENT_DB)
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
		hunter.equipment_slots = _equipment_slots()
		hunter.flare_enabled = true
		hunter.position = spawn_point(i)
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = starting_supplies()
		loadout[id] = []
		cooldown[id] = 0.0
		add_child(hunter)
		if hunter.is_local:
			local_hunter = hunter
	_build_trunk()
	_build_hud()
	_sync_hands()
	_sync_cursor()
	_after_ready()
	if intro:
		_start_cine(_intro_cine(), false)


func _equipment_slots() -> int:
	return Equipment.LEGACY_SLOTS


func _build_trunk() -> void:
	trunk_case = TrunkCase.new()
	trunk_case.slots = trunk_slots()
	add_child(trunk_case)
	var shell := StandardMaterial3D.new()
	shell.albedo_color = Color("#4a4d3c")
	shell.metallic = 0.7
	shell.roughness = 0.45
	trunk_case.build(shell)


func _after_ready() -> void:
	pass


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


func _build_hud() -> void:
	atmosphere_post = AtmospherePost.new()
	add_child(atmosphere_post)
	atmosphere_post.bind_camera(local_hunter.camera)
	hud = PilotUI.new()
	add_child(hud)
	hud.build(case_title(), case_location())
	hud.resume_requested.connect(_set_pause_open.bind(false))
	hud.leave_requested.connect(_on_leave_pressed)
	hud.volume_changed.connect(_save_mix_volume)
	hud.bind_wheel(_wheel_entries, func() -> int: return kit, _select_kit)
	action = hud.action
	journal_panel = hud.journal_panel
	pause_menu = hud.pause_menu
	finish = hud.finish
	finish_message = hud.finish_message


func _wheel_entries() -> Array:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	var entries := []
	for i in range(bag.size()):
		entries.append({"slot": bag[i], "note": _item_note(bag[i]), "key": i + 1})
	return entries


func _item_note(_slot: int) -> String:
	return ""


func _save_mix_volume(linear: float, bus: StringName) -> void:
	if bus == &"Music":
		_music_level = linear
	Audio.set_bus_linear(bus, linear)
	if Audio.save_settings(bus, linear) != OK:
		push_warning("Não foi possível salvar os ajustes de áudio.")


func _process(delta: float) -> void:
	var threat := _threat_position()
	var distance := local_hunter.camera.global_position.distance_to(threat)
	var near := outcome == 0 and distance < 14.0 and not local_hunter.downed
	atmosphere_post.advance(distance, near, delta)
	local_hunter.equipment_view.set_threat(1.0 - smoothstep(2.3, 13.0, distance) if near else 0.0)
	_chase_mix = move_toward(_chase_mix, 1.0 if near else 0.0, delta / 0.8)
	var score := 1.0 if outcome == 0 else 0.0
	music_exploration.volume_db = -16.0 + linear_to_db(maxf(0.0001, (1.0 - _chase_mix) * score))
	music_chase.volume_db = -10.0 + linear_to_db(maxf(0.0001, _chase_mix * score))
	for hunter: Hunter in hunters.values():
		var power := Atmosphere.flicker(Time.get_ticks_msec() / 1000.0, hunter.head.global_position.distance_to(threat),
			outcome == 0 and not hunter.downed) * (Hunter.CHEST_POWER if hunter.chest_lamp else 1.0) * hunter.lamp_fault * hunter.lamp_power
		hunter.lamp.light_energy = Hunter.FLASHLIGHT_ENERGY * power
		hunter.lamp.light_volumetric_fog_energy = Hunter.FLASHLIGHT_FOG_ENERGY * power
		hunter.lamp_beam.set_shader_parameter(&"strength", Hunter.FLASHLIGHT_BEAM_OPACITY * power)


func _physics_process(delta: float) -> void:
	if cine != null:
		if multiplayer.is_server() and cine.elapsed >= cine.duration():
			_finish_cine.rpc()
		return
	if outcome == 0:
		pose_timer += delta
		if pose_timer >= 0.05:
			pose_timer = 0.0
			if multiplayer.is_server():
				_apply_pose.rpc(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible)
			else:
				_receive_pose.rpc_id(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible)
		if multiplayer.is_server():
			for id in cooldown:
				cooldown[id] = maxf(0.0, cooldown[id] - delta)
			_update_revives(delta)
		_update_case(delta)
		if holding_revive:
			if local_hunter.downed or _downed_partner(multiplayer.get_unique_id()) == 0:
				_stop_revive()
			else:
				revive_elapsed = minf(REVIVE_SECONDS, revive_elapsed + delta)
	notice_time = maxf(0.0, notice_time - delta)
	_update_hud()


func _update_hud() -> void:
	var id := multiplayer.get_unique_id()
	var partner := 0
	if peer_ids.size() > 1:
		partner = peer_ids[1] if id == peer_ids[0] else peer_ids[0]
	hud.update_health(health[id])
	_update_reader()
	var prompt := ""
	var revive_progress := -1.0
	var partner_distance := -1.0
	var bearing := 0.0
	if partner != 0 and health[partner] == 0:
		var offset: Vector3 = (hunters[partner] as Hunter).global_position - local_hunter.global_position
		partner_distance = offset.length()
		var local_offset := local_hunter.global_basis.inverse() * offset
		bearing = atan2(local_offset.x, -local_offset.z)
	var cradle := _aimed_cradle()
	if not local_hunter.downed and _downed_partner(id) != 0:
		prompt = "Segure [E] para reanimar o parceiro."
		revive_progress = revive_elapsed / REVIVE_SECONDS
	elif cradle != 0:
		prompt = _cradle_prompt(cradle)
	elif not local_hunter.downed and outcome == 0:
		prompt = _case_prompt()
		if prompt.is_empty() and _aims_at_trunk():
			prompt = _trunk_prompt()
	trunk_case.highlight(cradle)
	if revive_progress < 0.0:
		revive_progress = _case_progress()
	local_hunter.equipment_view.visible = _hands_visible() and not local_hunter.downed and cradle == 0
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	var items: Array = supplies[id]
	hud.update_ammo(kit == 2 and not local_hunter.downed, items[0], items[3])
	var pages := _case_journal()
	hud.update_journal(pages[0], pages[1], pages[2], pages[3])


## Leitor EMF dos casos antigos: atividade e frio da criatura.
func _update_reader() -> void:
	if kit == 1:
		var emf := _reading(_emf_distance(local_hunter.position))
		var cold := _reading(local_hunter.position.distance_to(_threat_position()) * 0.6)
		var rose := emf > emf_level
		emf_level = emf
		local_hunter.equipment_view.set_emf(emf)
		local_hunter.equipment_view.set_cold(cold, roundi(lerpf(-8.0, -26.0, (cold - 1) / 4.0)))
		if outcome == 0 and emf_sound.stream != null and not local_hunter.downed and rose:
			emf_sound.volume_db = -24.0 + emf * 1.5
			emf_sound.pitch_scale = 0.8 + emf * 0.08
			emf_sound.play()
	else:
		emf_level = 1


func _reading(distance: float) -> int:
	return 1 if is_inf(distance) else clampi(5 - int(distance / 2.2), 1, 5)


# --- entrada ---

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("journal"):
		hud.set_journal_open(not journal_panel.visible)
		_sync_cursor()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and outcome == 0:
		_set_pause_open(not pause_menu.visible)
		get_viewport().set_input_as_handled()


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
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	for i in range(mini(bag.size(), loadout_limit())):
		if event.is_action_pressed("slot_%d" % (i + 1)):
			_select_kit(bag[i])
	if event.is_action_pressed("flashlight"):
		if kit == Equipment.FLASHLIGHT_SLOT:
			_set_flashlight(not local_hunter.lamp.visible)
		else:
			_select_kit(Equipment.FLASHLIGHT_SLOT)
	if event.is_action_pressed("reload"):
		_send_action(ACT_RELOAD)
	if event.is_action_pressed("defend"):
		var cradle := _aimed_cradle()
		if cradle != 0:
			_use_cradle(cradle)
		elif kit == Equipment.FLASHLIGHT_SLOT:
			_set_flashlight(not local_hunter.lamp.visible)
		elif kit != 0:
			if kit == 2 and supplies[multiplayer.get_unique_id()][0] == 0:
				local_hunter.play_dry_fire()
			_send_action(ACT_ATTACK)
	if event.is_action_pressed("interact"):
		if _downed_partner(multiplayer.get_unique_id()) != 0:
			holding_revive = true
			revive_elapsed = 0.0
			_send_action(ACT_REVIVE)
		elif _aims_at_trunk():
			_restock()
		else:
			_send_action(ACT_USE)


func _stop_revive() -> void:
	if holding_revive:
		holding_revive = false
		revive_elapsed = 0.0
		_send_action(ACT_STOP_REVIVE)


func _select_kit(slot: int) -> void:
	if slot == kit:
		return
	if slot != 0 and not slot in loadout.get(multiplayer.get_unique_id(), []):
		_show_notice("Você não pegou este item. Confiram o porta-malas.")
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	_sync_hands()
	if kit == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(true)


func _set_flashlight(on: bool) -> void:
	local_hunter.lamp.visible = on
	local_hunter.equipment_view.set_flashlight(on)


func _sync_hands() -> void:
	if local_hunter == null or local_hunter.equipment_view == null:
		return
	if kit != 0 and not kit in loadout.get(multiplayer.get_unique_id(), []):
		kit = 0
	local_hunter.equipment_view.visible = kit != 0 and not local_hunter.downed
	if kit != Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(false)


func _send_action(kind: int) -> void:
	var aim := -local_hunter.head.global_basis.z
	if multiplayer.is_server():
		_handle_action(1, kind, kit, aim)
	else:
		_request_action.rpc_id(1, kind, kit, aim)


@rpc("any_peer", "call_remote", "reliable")
func _request_action(kind: int, slot: int, aim: Vector3) -> void:
	if multiplayer.is_server():
		_handle_action(multiplayer.get_remote_sender_id(), kind, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if not hunters.has(id) or outcome != 0:
		return
	if kind == ACT_STOP_REVIVE:
		_stop_reviving(id)
		return
	if health[id] == 0 or not aim.is_finite() or absf(aim.length_squared() - 1.0) > 0.01:
		return
	aim = aim.normalized()
	if kind == ACT_REVIVE:
		if not _captive(id) and _downed_partner(id) != 0 and not revive_time.has(id):
			revive_time[id] = 0.0
			_set_revive_pose.rpc(id, true)
		return
	if kind == ACT_RELOAD:
		if slot == 2 and 2 in loadout[id] and cooldown[id] <= 0.0 and ShotgunAmmo.chamber_shells(supplies[id], 3):
			cooldown[id] = ShotgunAmmo.RELOAD_SECONDS
			_play_reload.rpc(id)
			_send_state()
			return
	if kind == ACT_ATTACK and (not slot in loadout[id] or cooldown[id] > 0.0):
		return
	_case_action(id, kind, slot, aim)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not hunters.has(id) or health[id] == 0 or outcome != 0:
		return
	if not at.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return
	if not _pose_allowed(at):
		return
	# Capturado só olha em volta; quem o move é o host.
	_apply_pose(id, (hunters[id] as Hunter).position if (hunters[id] as Hunter).frozen() else at, yaw, pitch, light)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: int, at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local or hunter.downed:
		return
	if not hunter.frozen():
		hunter.position = at
	hunter.rotation.y = yaw
	hunter.head.rotation.x = clampf(pitch, -1.42, 1.42)
	hunter.lamp.visible = light


# --- maleta ---

func _aimed_cradle() -> int:
	if trunk_case == null or local_hunter.downed or outcome != 0:
		return 0
	return trunk_case.slot_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z)


func _hands_visible() -> bool:
	return kit != 0 or local_hunter.working


func _trunk_prompt() -> String:
	return "[Clique] Pegar um item   ·   [E] Reabastecer"


func _aims_at_trunk() -> bool:
	return _aims_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z, trunk_point(), 3.0, 0.8)


func _holder(slot: int) -> int:
	for id: int in loadout:
		if slot in loadout[id]:
			return id
	return 0


func _cradle_prompt(slot: int) -> String:
	var label: String = item_name(slot)
	var holder := _holder(slot)
	if holder == multiplayer.get_unique_id():
		return "[Clique] Devolver %s" % label
	if holder != 0:
		return "Com o parceiro: %s." % label
	return "[Clique] Pegar %s\n%s" % [label, item_hint(slot)]


func item_name(slot: int) -> String:
	return str(slot)


func item_hint(_slot: int) -> String:
	return ""


func _use_cradle(slot: int) -> void:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	var take := not slot in bag
	if take and _holder(slot) != 0:
		_show_notice("Com o parceiro: %s." % item_name(slot))
		return
	if take and bag.size() >= loadout_limit():
		_show_notice("Mãos cheias: no máximo %d itens. Devolvam um ao berço vazio." % loadout_limit())
		return
	if multiplayer.is_server():
		_apply_cradle(1, slot, take)
	else:
		_request_cradle.rpc_id(1, slot, take)


func _restock() -> void:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	if bag.is_empty():
		_show_notice("Cliquem em um item da maleta para pegar.")
	elif multiplayer.is_server():
		_apply_loadout(1, bag.duplicate())
	else:
		_request_loadout.rpc_id(1, bag.duplicate())


@rpc("any_peer", "call_remote", "reliable")
func _request_cradle(slot: int, take: bool) -> void:
	if multiplayer.is_server():
		_apply_cradle(multiplayer.get_remote_sender_id(), slot, take)


func _apply_cradle(id: int, slot: int, take: bool) -> void:
	if not loadout.has(id):
		return
	var wanted: Array = loadout[id].duplicate()
	if take == (slot in wanted):
		return
	if take:
		wanted.append(slot)
	else:
		wanted.erase(slot)
	_apply_loadout(id, wanted)


@rpc("any_peer", "call_remote", "reliable")
func _request_loadout(slots: Array) -> void:
	if multiplayer.is_server():
		_apply_loadout(multiplayer.get_remote_sender_id(), slots)


func _apply_loadout(id: int, slots: Array) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0 or _captive(id):
		return
	var hunter: Hunter = hunters[id]
	var trunk := trunk_point()
	if Vector2(hunter.position.x - trunk.x, hunter.position.z - trunk.z).length() > 5.5:
		_notify(id, "O porta-malas fica na traseira do Maverick.")
		return
	var clean: Array = []
	for slot in slots:
		if slot is int and slot in trunk_slots() and not slot in clean:
			clean.append(slot)
	if clean.size() > loadout_limit():
		return
	for slot: int in clean:
		if not _holder(slot) in [0, id]:
			_notify(id, "Com o parceiro: %s." % item_name(slot))
			return
	if clean.size() > loadout[id].size():
		_play_gesture.rpc(id, &"pickup")
	loadout[id] = clean
	_refill(id, clean)
	_send_state()
	var picked := PackedStringArray()
	for slot in clean:
		picked.append(item_name(slot))
	_notify(id, "Carga: %s." % ("mãos vazias" if picked.is_empty() else ", ".join(picked)))


# --- solo e dificuldade ---

func loadout_limit() -> int:
	return SoloRules.LOADOUT_LIMIT if _solo() else LOADOUT_LIMIT


## Multiplica o passo da criatura.
func creature_pace() -> float:
	return SoloRules.pace(_solo()) * Difficulty.PACE[difficulty]


## Descanso da criatura entre um golpe e outro.
func creature_rest(seconds: float) -> float:
	return SoloRules.attack_rest(seconds, _solo()) * Difficulty.REST[difficulty]


func stock(amount: int) -> int:
	return maxi(1, roundi(amount * float(STOCK_SCALE[difficulty])))


func spare_shells() -> int:
	return ShotgunAmmo.POCKET + SPARE_SHELLS[difficulty]


## Golpe da criatura; erros dos próprios caçadores usam `damage` direto.
func creature_damage(id: int, amount: int) -> void:
	damage(id, roundi(amount * float(Difficulty.DAMAGE[difficulty]) / Difficulty.DAMAGE[Difficulty.CACADA]))


# --- dano e resgate ---

func _solo() -> bool:
	return peer_ids.size() == 1


func damage(id: int, amount: int) -> void:
	if health[id] == 0 or outcome != 0:
		return
	health[id] = maxi(0, health[id] - amount)
	if health[id] == 0:
		_stop_reviving(id)
		if _solo() and second_wind:
			second_wind = false
			health[id] = SoloRules.SECOND_WIND_HEALTH
			_notify(id, SoloRules.SECOND_WIND_NOTICE)
	if _team_lost():
		outcome = -1
	_send_state()


func _update_revives(delta: float) -> void:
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


func _downed_partner(id: int) -> int:
	var hunter: Hunter = hunters[id]
	if hunter.captive != &"":
		return 0
	for partner in peer_ids:
		if partner != id and health[partner] == 0:
			var other: Hunter = hunters[partner]
			if hunter.position.distance_to(other.position) <= REVIVE_DISTANCE and _clear_line(hunter.head.global_position, other.head.global_position):
				return partner
	return 0


# --- mira ---

func _clear_line(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _aims_at(origin: Vector3, aim: Vector3, at: Vector3, max_range: float, radius: float) -> bool:
	var offset := at - origin
	var depth := aim.dot(offset)
	if depth <= 0.0 or offset.length() > max_range or (offset - depth * aim).length() > radius:
		return false
	# O alvo pode estar encostado num móvel: o raio para pouco antes dele.
	return _clear_line(origin, origin + offset * maxf(0.0, 1.0 - 0.25 / maxf(0.25, offset.length())))


# --- estado e eventos ---

func _send_state() -> void:
	var state := _case_state()
	_apply_state.rpc(outcome, health, supplies, loadout, state)
	_apply_state(outcome, health, supplies, loadout, state)


@rpc("authority", "call_remote", "reliable")
func _apply_state(result: int, hp: Dictionary, stock: Dictionary, kits: Dictionary, state: Dictionary) -> void:
	outcome = result
	health = hp
	supplies = stock
	loadout = kits
	var taken: Array = []
	for bag: Array in loadout.values():
		taken.append_array(bag)
	trunk_case.show_taken(taken)
	for id in peer_ids:
		(hunters[id] as Hunter).set_downed(health[id] == 0)
	var mine: Array = loadout.get(multiplayer.get_unique_id(), [])
	_settle_hand(mine)
	_sync_hands()
	_apply_case_state(state)
	# O anfitrião já gravou o resultado antes de chegar aqui.
	if result != 0 and not _result_shown:
		_result_shown = true
		for hunter: Hunter in hunters.values():
			hunter.reviving = false
		if result == 1 and music_banish.stream != null:
			music_banish.play()
		hud.show_result(result == 1, _result_text(result == 1))
		hud.finish_back.text = "Voltar para a estrada" if result == 1 and _has_ending() else "Voltar ao lobby"
		_sync_cursor()
		if result != 1:
			_play_defeat()


## O item na mão depois que a carga mudou.
func _settle_hand(mine: Array) -> void:
	if mine.is_empty():
		if kit != 0:
			kit = 0
			local_hunter.equipment_view.show_none()
	elif not kit in mine:
		kit = mine[0]
		local_hunter.equipment_view.select_slot(kit)
		_set_flashlight(kit == Equipment.FLASHLIGHT_SLOT)


# --- cenas de abertura e de final ---

## A cena de abertura do caso, ou nada.
func _intro_cine() -> Node3D:
	return null


func _has_ending() -> bool:
	return false


## A cena de final, montada a partir do que o anfitrião mandou em `_ending_data`.
func _ending_cine(_data: Dictionary) -> Node3D:
	return null


func _ending_data() -> Dictionary:
	return {}


## Depois da abertura: o primeiro aviso do caso.
func _after_intro() -> void:
	pass


## O carro estacionado e a maleta, que somem enquanto a cena usa o seu Maverick.
func _parked_nodes() -> Array:
	var world: Node = get("map")
	return [world.get_node_or_null("maverick_v8_gt") if world != null else null, trunk_case]


func _park_lights(power: float) -> void:
	var world: Node = get("map")
	if world != null and world.has_method("set_headlight_power"):
		world.set_headlight_power(power)


func _start_cine(scene: Node3D, ending: bool) -> void:
	if scene == null:
		return
	cine = scene
	_cine_ending = ending
	_cine_votes.clear()
	var hidden := _parked_nodes()
	hidden.append_array(hunters.values())
	for node: Node3D in hidden:
		if node != null and node.visible:
			node.hide()
			_cine_hidden.append(node)
	_park_lights(0.0)
	hud.hide()
	add_child(cine)
	cine.build(false, maxi(0, peer_ids.find(multiplayer.get_unique_id())), not _solo())
	cine.skip.held.connect(_on_cine_skip)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Pular: sozinho basta segurar; em dupla, os dois precisam.
func _on_cine_skip() -> void:
	if multiplayer.is_server():
		_vote_cine(multiplayer.get_unique_id())
	else:
		_request_cine_skip.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_cine_skip() -> void:
	if multiplayer.is_server():
		_vote_cine(multiplayer.get_remote_sender_id())


func _vote_cine(id: int) -> void:
	_cine_votes[id] = true
	if cine != null and _cine_votes.size() >= peer_ids.size():
		_finish_cine.rpc()


@rpc("authority", "call_local", "reliable")
func _finish_cine() -> void:
	if cine == null:
		return
	if _cine_ending:
		cine.set_process(false)
		cine.set_physics_process(false)
		leave_requested.emit()
		return
	cine.set_process(false)
	remove_child(cine)
	cine.queue_free()
	cine = null
	for node in _cine_hidden:
		node.show()
	_cine_hidden.clear()
	_park_lights(1.0)
	hud.show()
	local_hunter.camera.make_current()
	_sync_cursor()
	_after_intro()


## Pula a abertura sem esperar ninguém (testes).
func _end_intro() -> void:
	if cine != null and not _cine_ending:
		_finish_cine()


func _on_leave_pressed() -> void:
	if outcome == 1 and cine == null and _has_ending():
		if multiplayer.is_server():
			_begin_ending()
		else:
			_request_ending.rpc_id(1)
		return
	leave_requested.emit()


func _begin_ending() -> void:
	if outcome == 1 and cine == null:
		_start_ending.rpc(_ending_data())


@rpc("any_peer", "call_remote", "reliable")
func _request_ending() -> void:
	if multiplayer.is_server():
		_begin_ending()


@rpc("authority", "call_local", "reliable")
func _start_ending(data: Dictionary) -> void:
	if cine != null or outcome != 1:
		return
	finish.hide()
	pause_menu.hide()
	journal_panel.hide()
	_start_cine(_ending_cine(data), true)


## Onde o Maverick ficou: {"at", "yaw", "hidden"}. O fundo da cena de derrota é
## o que houver em volta.
func _defeat_spot() -> Dictionary:
	_park_lights(0.0)
	return {"at": Vector3(-3.0, 0.02, 16.43), "yaw": PI, "hidden": _parked_nodes()}


## O resultado já está na tela; a cena passa por cima e devolve a ele.
func _play_defeat() -> void:
	var spot := _defeat_spot()
	var hidden: Array = spot.hidden
	hidden.append_array(hunters.values())
	var scene := Defeat.new()
	scene.finished.connect(_sync_cursor)
	scene.play(self, hud, hidden, spot.at, spot.yaw)


func _notify(id: int, message: String) -> void:
	if id == multiplayer.get_unique_id():
		_show_notice(message)
	else:
		_show_notice.rpc_id(id, message)


func _notify_all(message: String) -> void:
	for id in peer_ids:
		_notify(id, message)


@rpc("authority", "call_remote", "reliable")
func _show_notice(message: String) -> void:
	notice = message
	notice_time = 4.0


@rpc("authority", "call_local", "reliable")
func _play_gesture(id: int, gesture: StringName) -> void:
	(hunters[id] as Hunter).play_gesture(gesture)


@rpc("authority", "call_local", "reliable")
func _play_attack(id: int, slot: int) -> void:
	(hunters[id] as Hunter).play_attack(slot)


@rpc("authority", "call_local", "reliable")
func _play_reload(id: int) -> void:
	(hunters[id] as Hunter).play_reload()


@rpc("authority", "call_local", "reliable")
func _spirit_hit(at: Vector3, shooter: int) -> void:
	SpiritBurst.spawn(self, at)
	if shooter == multiplayer.get_unique_id():
		hud.hit_marker()
