extends "res://scripts/pilot_case.gd"

const Sawmill := preload("res://scripts/sawmill.gd")
const Flare := preload("res://scripts/flare.gd")

const CASE2_ID := "case_02_espreitador_da_nevoa"
const CASE2_TITLE := "O Espreitador da Névoa"
const CASE2_LOCATION := "Vale da Serraria"
const FLARE_SLOT := Equipment.FLARE_SLOT
const FLARE_STOCK := 3
const CASE2_CLUES := [
	"Escritório — livro-caixa: “A serra parou na noite do nevoeiro. O mestre de obras vendeu a mata ao consórcio VF-17 e nunca saiu do galpão.” Procurem o registro da serra.",
	"Galpão — registro de manutenção: “A lâmina-mãe manchou a névoa de vermelho. Ele anda dentro dela; só aparece quando a luz vermelha corta a fumaça.” Acendam sinalizadores antes do ataque.",
]
const CASE2_DEDUCTION := "Dedução: o Espreitador é a névoa que cobre o crime da serraria. O coração de névoa está sob a lâmina-mãe; sal, fogo e luz vermelha quebram o vínculo."
const HEART_LOCKED := "Faltam provas. Investiguem o escritório e o galpão da serra."
const CASE2_RITUAL_PROMPTS := ["[E] Abrir o poço da lâmina-mãe", "[4] + [E/Clique] Salgar o coração de névoa", "[5] + [E/Clique] Queimar o coração sob a luz do sinalizador"]
const CASE2_RITUAL_LOG := [
	"Poço da lâmina-mãe localizado. Abram a tampa de ferro.",
	"O coração de névoa pulsa no poço. Salguem-no [4] + [E/Clique].",
	"O sal prende a névoa. Um caçador mantém o sinalizador no Espreitador; o outro queima o coração [5] + [E/Clique].",
]
const CASE2_VICTORY := "Espreitador banido. A névoa recuou para o rio."
const CASE2_GUIDE := "WASD mover · Shift correr · mouse olhar\nSegure Q: roda de equipamento (ou 1–6 e 9)\nF lanterna\nClique usa o item (9 arremessa o sinalizador)\nE investigar/usar · segurar E reanimar\nA luz vermelha do sinalizador revela o Espreitador\n4/5+E ou clique salgam e queimam o coração de névoa\nTab/J dossiê de campo · Esc abrir ou fechar este menu"
const CASE2_HOOK := "A lâmina-mãe tinha o selo VF-17 gravado sob a ferrugem."
const CASE2_DEFEAT := "Os dois caçadores caíram. A serraria voltou a serrar sozinha na névoa."
const CASE2_DEFEAT_SOLO := "O caçador caiu. A serraria voltou a serrar sozinha na névoa."
const SAWMILL_COVER: Array[Dictionary] = [
	{"kind": &"corner", "at": Vector3(18.0, 0, 7.0)},
	{"kind": &"corner", "at": Vector3(30.0, 0, 7.0)},
	{"kind": &"corner", "at": Vector3(18.0, 0, 20.8)},
	{"kind": &"corner", "at": Vector3(30.0, 0, 20.8)},
	{"kind": &"door", "at": Vector3(24.0, 0, 20.9)},
	{"kind": &"corner", "at": Vector3(25.0, 0, -16.8)},
	{"kind": &"corner", "at": Vector3(31.0, 0, -16.8)},
	{"kind": &"corner", "at": Vector3(25.0, 0, -11.4)},
	{"kind": &"corner", "at": Vector3(31.0, 0, -11.4)},
	{"kind": &"door", "at": Vector3(28.0, 0, -11.1)},
	{"kind": &"tree", "at": Vector3(10.0, 0, -4.0)},
	{"kind": &"tree", "at": Vector3(8.0, 0, 20.0)},
	{"kind": &"tree", "at": Vector3(36.0, 0, 3.0)},
	{"kind": &"tree", "at": Vector3(38.0, 0, 24.0)},
	{"kind": &"tree", "at": Vector3(15.0, 0, 29.0)},
]

var flares: Dictionary = {}
var flare_sequence := 0
var flare_sync_timer := 0.0
var ghost_materials: Array[StandardMaterial3D] = []
var camouflage := 1.0


func _ready() -> void:
	ammo_pocket = 4
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	farm = Sawmill.new()
	add_child(farm)
	ghost_spawn = Sawmill.grounded(Vector3(23, 1.2, 2))
	ghost = Node3D.new()
	ghost.name = "FogStalker"
	ghost.position = ghost_spawn
	_ghost_snapshot = ghost_spawn
	_ghost_visual_at = ghost_spawn
	add_child(ghost)
	ghost.hide()
	ghost_ai.cover = SAWMILL_COVER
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
		hunter.flare_enabled = true
		hunter.position = Sawmill.grounded(Vector3(-3.2 + i * 1.4, 0.05, 13.4))
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = [6, 1, 1, FLARE_STOCK, ShotgunAmmo.POCKET]
		cooldown[id] = 0.0
		add_child(hunter)
		hunter.weapon_fired.connect(_duck_music.bind(hunter))
		if hunter.is_local:
			local_hunter = hunter
	kit = 1
	_build_hud()
	_show_notice("Vale da Serraria. A névoa está parada. Confiram o porta-malas e levem sinalizadores.")
	_sync_cursor()


## A serraria tem só duas provas: mantém a escalada própria deste caso.
func _ghost_phase() -> GhostAI.Phase:
	if _grave_found() or grave_stage > 0:
		return GhostAI.Phase.LATE
	return GhostAI.Phase.MID if _checked(0) or _checked(1) else GhostAI.Phase.EARLY


func _build_hud() -> void:
	atmosphere_post = AtmospherePost.new()
	add_child(atmosphere_post)
	atmosphere_post.bind_camera(local_hunter.camera)
	hud = PilotUI.new()
	add_child(hud)
	hud.build(CASE2_TITLE, CASE2_LOCATION, FLARE_SLOT)
	hud.set_field_guide(CASE2_GUIDE)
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


func _build_ghost_visual() -> void:
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 2.05, Vector3.DOWN * 1.2):
		model.name = "fog_stalker_body"
		ghost.add_child(model)
		_make_stalker_camouflage(model)
		ghost_animator.bind(model)
		ghost_animator.update_ghost(1.0, CharacterAnimator.GhostPose.FLOAT, 0.0, 0.0)
	else:
		if model != null:
			model.free()
		var fallback := MeshInstance3D.new()
		var body := CapsuleMesh.new()
		body.height = 2.2
		body.radius = 0.36
		fallback.mesh = body
		ghost.add_child(fallback)
		_make_stalker_camouflage(fallback)
	for i in range(3):
		var wisp := MeshInstance3D.new()
		wisp.mesh = Atmosphere._soft_card(Vector2(1.4 + i * 0.35, 2.0 + i * 0.45), Color("#8397a8"), 0.18)
		wisp.position = Vector3(0, 0.25 + i * 0.35, 0.04 * i)
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(wisp)


func _make_stalker_camouflage(node: Node) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			var material := (source.duplicate() if source != null else StandardMaterial3D.new()) as StandardMaterial3D
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = Color(material.albedo_color.r * 0.38, material.albedo_color.g * 0.48, material.albedo_color.b * 0.58, 0.10)
			material.emission_enabled = true
			material.emission = Color("#40566b")
			material.emission_energy_multiplier = 0.18
			mesh.set_surface_override_material(surface, material)
			ghost_materials.append(material)
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.get_surface_override_material_count() == 0:
			var material := StandardMaterial3D.new()
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color = Color(0.12, 0.18, 0.24, 0.10)
			material.emission_enabled = true
			material.emission = Color("#40566b")
			mesh.material_override = material
			ghost_materials.append(material)


func _process(delta: float) -> void:
	super._process(delta)
	_update_camouflage(delta)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if multiplayer.is_server() and outcome == 0:
		_update_flares(delta)


func _update_camouflage(delta: float) -> void:
	var lit := _flare_lighting_stalker() != null
	camouflage = lerpf(camouflage, 0.0 if lit else 1.0, 1.0 - exp(-7.0 * delta))
	var alpha := lerpf(0.90, 0.075, camouflage)
	var emission := lerpf(0.55, 0.06, camouflage)
	for material in ghost_materials:
		var color := material.albedo_color
		color.a = alpha
		material.albedo_color = color
		material.emission_energy_multiplier = emission
		material.emission = Color("#6b1d18") if lit else Color("#40566b")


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
	for i in range(1, FLARE_SLOT + 1):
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
	if kit in [2, 3]:
		_send_action(1)
	elif kit in [4, 5]:
		_send_action(0)
	elif kit == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(not local_hunter.lamp.visible)
	elif kit == FLARE_SLOT:
		_throw_flare()


func _select_kit(slot: int) -> void:
	if slot > Equipment.FLASHLIGHT_SLOT and slot != FLARE_SLOT:
		return
	if slot == kit:
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	if kit == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(true)


func _throw_flare() -> void:
	var aim := -local_hunter.head.global_basis.z
	if multiplayer.is_server():
		_handle_action(1, 4, kit, aim)
	else:
		_request_action.rpc_id(1, 4, kit, aim)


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
	if kind == 4:
		if slot != FLARE_SLOT:
			return
		if items.size() < 4 or items[3] <= 0:
			_notify(id, "Sem sinalizadores. O porta-malas ainda é o almoxarifado.")
			return
		items[3] -= 1
		flare_sequence += 1
		_spawn_flare.rpc(flare_sequence, id, origin + aim * 0.42 - Vector3.UP * 0.08, aim * 11.5 + Vector3.UP * 2.4)
		_play_flare_throw.rpc(id)
		_notify(id, "Sinalizador aceso. Mantenham a luz vermelha na névoa.")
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
		var distance := 11.0 if slot == 2 else 2.8
		if _ghost_in_weapon_sight(origin, aim, distance, slot == 2 and not hunter.is_local):
			var flare := _flare_lighting_stalker()
			if flare == null:
				_notify(id, "O golpe atravessou a névoa. Só a luz vermelha revela o Espreitador.")
			elif flare.owner_id == id and not _solo():
				_notify(id, "O sinalizador precisa ficar com um caçador enquanto o outro ataca.")
			else:
				_spirit_hit.rpc(ghost.global_position, id)
				_play_impact.rpc(id, slot, ghost.global_position)
				banished_for = 8.0
				ghost_ai.vanish()
				_sync_apparition()
				_notify(id, "A luz vermelha prendeu a forma. A aparição recuou.")
		elif slot == 2:
			_notify(id, "Disparo de sal. Nenhuma reação.")
		_send_state()
		return
	if kind != 0:
		return
	match _target_at(origin, aim):
		0:
			targets_checked[0] = true
			_notify(id, "Livro-caixa do escritório registrado. VF-17 comprou a mata e o silêncio.")
		1:
			targets_checked[1] = true
			_notify(id, "Registro da serra arquivado. A luz vermelha revela o que a névoa esconde.")
		2:
			if not _grave_found():
				_notify(id, HEART_LOCKED)
				return
			if grave_stage == 0:
				grave_stage = 1
				_notify(id, CASE2_RITUAL_LOG[1])
			elif grave_stage == 1 and slot == 4 and items[1] > 0:
				items[1] -= 1
				grave_stage = 2
				_play_gesture.rpc(id, &"salt")
				_notify(id, CASE2_RITUAL_LOG[2])
			elif grave_stage == 2 and slot == 5 and items[2] > 0:
				var flare := _flare_lighting_stalker()
				if flare == null:
					_notify(id, "O coração apaga o fogo na névoa. Iluminem o Espreitador com um sinalizador.")
					return
				if flare.owner_id == id and not _solo():
					_notify(id, "Um caçador sustenta a luz; o outro precisa queimar o coração.")
					return
				items[2] -= 1
				grave_stage = 3
				_play_gesture.rpc(id, &"gas")
				outcome = 1
			else:
				_notify(id, "A ordem importa: expor, salgar, depois queimar sob a luz vermelha.")
				return
		3:
			supplies[id] = [6, 1, 1, FLARE_STOCK, ShotgunAmmo.POCKET]
			_notify(id, "Suprimentos conferidos: sal, gasolina e sinalizadores.")
		_:
			return
	_send_state()


func _update_flares(delta: float) -> void:
	flare_sync_timer += delta
	var send := flare_sync_timer >= 0.06
	if send:
		flare_sync_timer = 0.0
	for flare: Flare in flares.values():
		flare.server_step(delta, get_world_3d())
		if send:
			_move_flare.rpc(flare.flare_id, flare.position, flare.velocity, flare.resting)
		if flare.burning and flare.age >= Flare.BURN_SECONDS:
			_extinguish_flare.rpc(flare.flare_id)


func _flare_lighting_stalker() -> Flare:
	for flare: Flare in flares.values():
		if flare.lights_point(ghost.global_position):
			return flare
	return null


func _targets() -> Array[Vector3]:
	return [Sawmill.office_clue(), Sawmill.mill_clue(), Sawmill.ritual_heart(), Farm.TRUNK]


func _target_at(origin: Vector3, aim: Vector3) -> int:
	var targets := _targets()
	for i in range(targets.size()):
		if _aims_at(origin, aim, targets[i], 3.0, 0.78):
			return i
	return -1


func _grave_found() -> bool:
	return targets_checked[0] and targets_checked[1]


func _emf_level(at: Vector3) -> int:
	var distance := INF
	var targets := _targets()
	for i in range(CASE2_CLUES.size()):
		distance = minf(distance, at.distance_to(targets[i]) + 1.0)
	if _grave_found():
		distance = minf(distance, at.distance_to(Sawmill.ritual_heart()))
	return _reading(distance)


func _apply_state(clues: Array, stage: int, result: int, hp: Dictionary, stock: Dictionary, kits: Dictionary, reserve: int) -> void:
	if _ritual_animation_slot != 0 and stage >= _ritual_animation_slot - 2:
		var slot := _ritual_animation_slot
		var id := multiplayer.get_unique_id()
		if stage == slot - 2 and stock[id][slot - 3] < _ritual_animation_stock:
			local_hunter.equipment_view.play_ritual(slot)
		_ritual_animation_slot = 0
	while _recorded_clues.size() < clues.size():
		_recorded_clues.append(false)
	for i in range(clues.size()):
		if clues[i] and not _recorded_clues[i]:
			hud.flag_clue()
		_recorded_clues[i] = clues[i]
	targets_checked = clues
	loadout = kits
	trunk_shells = reserve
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
		for hunter: Hunter in hunters.values():
			hunter.reviving = false
		hud.show_result(result == 1, CASE2_VICTORY + "\n" + CASE2_HOOK if result == 1 else (CASE2_DEFEAT_SOLO if _solo() else CASE2_DEFEAT))
		_sync_cursor()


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
			0: prompt = "[E] Registrar livro-caixa do escritório"
			1: prompt = "[E] Registrar manutenção da serra"
			2:
				if not _grave_found():
					prompt = HEART_LOCKED
				elif grave_stage < 3:
					prompt = CASE2_RITUAL_PROMPTS[grave_stage]
			3: prompt = "[E] Reabastecer no porta-malas"
	if kit == FLARE_SLOT and prompt.is_empty() and outcome == 0:
		var stock: Array = supplies[id]
		prompt = "[Clique] Arremessar sinalizador (%d)" % (stock[3] if stock.size() > 3 else 0)
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	hud.update_ammo(kit == 2 and not local_hunter.downed, supplies[id][0], supplies[id][ammo_pocket])
	var clues := PackedStringArray()
	if outcome == 0 and not _grave_found():
		clues.append("A névoa cobriu a serraria. Confiram o porta-malas. Investigem o escritório e o galpão da serra.")
	for i in range(CASE2_CLUES.size()):
		if targets_checked[i]:
			clues.append(CASE2_CLUES[i])
	var entries := PackedStringArray(["DIÁRIO DE CAMPO\n%s • %s" % [CASE2_TITLE, CASE2_LOCATION]])
	entries.append_array(clues)
	var deduction := CASE2_DEDUCTION if _grave_found() else "Dedução pendente. Cruzem o livro-caixa com o registro da serra."
	var ritual := "Local do ritual ainda não confirmado."
	if outcome == 1:
		ritual = CASE2_VICTORY + " " + CASE2_HOOK
		entries.append(ritual)
	elif outcome == -1:
		ritual = CASE2_DEFEAT_SOLO if _solo() else CASE2_DEFEAT
		entries.append(ritual)
	elif _grave_found():
		ritual = CASE2_RITUAL_LOG[grave_stage]
		entries.append(deduction)
		entries.append(ritual)
	hud.update_journal("\n\n".join(entries), "\n\n".join(clues) if not clues.is_empty() else "Nenhuma pista registrada.", deduction, ritual)


@rpc("authority", "call_local", "reliable")
func _spawn_flare(flare_number: int, thrower: int, at: Vector3, initial_velocity: Vector3) -> void:
	var flare := Flare.new()
	flare.flare_id = flare_number
	flare.owner_id = thrower
	flare.position = at
	flare.velocity = initial_velocity
	add_child(flare)
	flares[flare_number] = flare


@rpc("authority", "call_remote", "unreliable_ordered")
func _move_flare(flare_number: int, at: Vector3, motion: Vector3, resting: bool) -> void:
	var flare := flares.get(flare_number) as Flare
	if flare == null:
		return
	flare.position = at
	flare.velocity = motion
	flare.resting = resting


@rpc("authority", "call_local", "reliable")
func _extinguish_flare(flare_number: int) -> void:
	var flare := flares.get(flare_number) as Flare
	if flare != null:
		flare.extinguish()


@rpc("authority", "call_local", "reliable")
func _play_flare_throw(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.throw_flare()
	else:
		hunter.play_gesture(&"flare")


func _wheel_entries() -> Array:
	var slots := range(1, Equipment.FLASHLIGHT_SLOT + 1)
	slots.append_array([FLARE_SLOT])
	return PilotUI.wheel_entries(slots, supplies.get(multiplayer.get_unique_id(), []))
