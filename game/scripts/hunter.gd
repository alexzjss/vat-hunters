extends CharacterBody3D

signal weapon_fired(slot: int)

const Settings := preload("res://scripts/game_settings.gd")
const SPEED := 4.1
const SPRINT_SPEED := 6.15
const FLASHLIGHT_ENERGY := 8.0
const FLASHLIGHT_FOG_ENERGY := 2.1
const CHEST_POWER := 0.45
const FLASHLIGHT_BEAM_OPACITY := 0.12
const EYE_HEIGHT := 1.65
const SNEAK_SPEED := 1.8
## Levando um peso com as duas mãos.
const HAUL_SPEED := 1.35
const BLACKOUT_WARNING := 0.45
var water_drag := 1.0
const WEAPON_OFFSET := Vector3(0, 1.35, 0)
const PlayerSettings := preload("res://scripts/player_settings.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ShotgunAmmo := preload("res://scripts/shotgun_ammo.gd")
const EquipmentView := preload("res://scripts/equipment_view.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Wear := preload("res://scripts/farm_wear.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const GrassBody := preload("res://addons/open_grass/open_grass_body_3d.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")

var is_local := false
var avatar_asset := ""
var equipment_slots := EquipmentView.FLASHLIGHT_SLOT
var flare_enabled := false
var downed := false
## Lanterna presa ao peito enquanto as mãos seguram outra coisa: facho mais fraco.
var chest_lamp := false:
	set(value):
		chest_lamp = value
		if is_local and lamp != null:
			lamp.position.y = -0.36 if value else -0.16
var reviving := false
## "" livre · "dragged" sendo arrastado · "caged" preso · "hidden" num esconderijo ·
## "memory" preso na lembrança (anda) · "seated" no carro. Fora de "memory", a posição é ditada pelo host.
var captive := &""
## Peso nas duas mãos: devagar, sem correr nem usar itens.
var burden := false
## Olhar preso em volta de `look_center` (radianos para cada lado); 0 é livre.
var look_center := 0.0
var look_limit := 0.0
## Fração da luz da lanterna durante uma falha; quem ilumina multiplica por isto.
var lamp_fault := 1.0
## Força da lanterna; a campanha dobra na noite quase breu.
var lamp_power := 1.0
var _blackout := 0.0
var _warning := 0.0
var _seat: Node3D
var _seat_yaw := 0.0
## Casos em que Ctrl anda sem barulho.
var can_sneak := false
## Para onde o corpo arrastado aponta os pés; o olhar gira sem virar o corpo.
var drag_yaw := 0.0
## Ocupado com as mãos (forçando ou abrindo uma gaiola): usa o gesto de socorro, sem o som.
var working := false
## Queda no agarrão (e o levantar): 0 a 1.
var _settle := 1.0
var _head_from := Vector3.ZERO
var _shake := Vector3.ZERO
var _shake_time := 0.0
var camera: Camera3D
var lamp: SpotLight3D
var lamp_beam: ShaderMaterial
var uv_lamp: SpotLight3D
var uv_lamp_beam: ShaderMaterial
var avatar: Node3D
var equipment_view: EquipmentView
var head: Node3D
var footstep: AudioStreamPlayer3D
var attack_sound: AudioStreamPlayer3D
var iron_sound: AudioStreamPlayer3D
var local_attack_sound: AudioStreamPlayer
var local_iron_sound: AudioStreamPlayer
var steps: Array[AudioStreamOggVorbis] = []
var shot: AudioStreamOggVorbis
var iron: AudioStreamOggVorbis
var last_step_position := Vector3.ZERO
var stride := 0.0
var step := 0
var animator := CharacterAnimator.new()
var _visual_at := Vector3.ZERO
var _visual_yaw := 0.0
var _visual_pitch := 0.0
var _lamp_rest: Transform3D
var _uv_lamp_rest: Transform3D
var _attack_flash: MeshInstance3D
var _attack_light: OmniLight3D
var _flash_time := 0.0
var _flash_slot := 0
var _was_reviving := false
var _lamp_was_on := false
var _uv_was_on := false


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.88
	add_child(collider)
	var grass_body := GrassBody.new()
	grass_body.radius = 0.65
	add_child(grass_body)

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.current = is_local
	head.add_child(camera)
	lamp = SpotLight3D.new()
	lamp.light_color = Color("#ffd6a2")
	lamp.light_energy = FLASHLIGHT_ENERGY
	lamp.light_cull_mask = 1 | Wear.PUDDLE_LAYER
	lamp.light_volumetric_fog_energy = FLASHLIGHT_FOG_ENERGY
	lamp.spot_range = 27
	lamp.spot_angle = 27
	lamp.shadow_enabled = true
	lamp.light_size = 0.08
	lamp.shadow_blur = 1.6
	Atmosphere.fade_light(lamp, 36.0)
	lamp.position = Vector3(-0.18, -0.16, 0)
	lamp.hide()
	head.add_child(lamp)
	_lamp_rest = lamp.transform
	lamp_beam = Atmosphere.add_beam(lamp, 10.0, FLASHLIGHT_BEAM_OPACITY)
	uv_lamp = SpotLight3D.new()
	uv_lamp.light_color = Color("#7d58ff")
	uv_lamp.light_energy = 2.9
	uv_lamp.light_cull_mask = 1 | Wear.PUDDLE_LAYER
	uv_lamp.light_volumetric_fog_energy = 1.4
	uv_lamp.spot_range = 13
	uv_lamp.spot_angle = 28
	uv_lamp.shadow_enabled = true
	uv_lamp.light_size = 0.06
	uv_lamp.shadow_blur = 1.2
	Atmosphere.fade_light(uv_lamp, 18.0)
	uv_lamp.position = Vector3(-0.18, -0.16, 0)
	uv_lamp.hide()
	head.add_child(uv_lamp)
	_uv_lamp_rest = uv_lamp.transform
	uv_lamp_beam = Atmosphere.add_beam(uv_lamp, 7.5, 0.13)
	if is_local:
		_add_dust()
		equipment_view = EquipmentView.new()
		equipment_view.slot_count = equipment_slots
		equipment_view.avatar_asset = avatar_asset
		equipment_view.flare_enabled = flare_enabled
		camera.add_child(equipment_view)

	_build_avatar()
	for i in range(1, 4):
		var clip := Audio.clip("res://assets/audio/step_%d.ogg" % i)
		if clip != null:
			steps.append(clip)
	shot = Audio.clip("res://assets/audio/shotgun.ogg")
	iron = Audio.clip("res://assets/audio/iron.ogg")
	footstep = Audio.spatial(self, null, -14.0, 11.0, Vector3(0, 0.15, 0))
	if is_local:
		local_attack_sound = _local_weapon(shot, -3.0)
		local_iron_sound = _local_weapon(iron, -6.0)
	else:
		attack_sound = _spatial_weapon(shot, -7.0)
		iron_sound = _spatial_weapon(iron, -14.0)
		_build_attack_flash()
	_visual_at = position
	_visual_yaw = rotation.y
	last_step_position = global_position


func _build_avatar() -> void:
	avatar = Node3D.new()
	avatar.name = "Avatar"
	avatar.position.y = 0.88
	avatar.visible = not is_local
	add_child(avatar)
	var model := HeroModel.load_model(avatar_asset) if not avatar_asset.is_empty() else null
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.82, Vector3.DOWN * 0.88):
			model.name = avatar_asset.get_file()
			avatar.add_child(model)
			animator.bind(model)
			animator.update_hunter(1.0, 0.0, 0.0, false, false)
			return
		model.free()
	var fallback := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.75
	fallback.mesh = body
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("#516573")
	fallback.material_override = coat
	avatar.add_child(fallback)


func _local_weapon(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	player.bus = &"SFX"
	player.max_polyphony = 3
	add_child(player)
	return player


func _spatial_weapon(stream: AudioStream, volume: float) -> AudioStreamPlayer3D:
	var player := Audio.spatial(self, stream, volume, 30.0, WEAPON_OFFSET)
	player.max_polyphony = 3
	return player


func _physics_process(delta: float) -> void:
	if not is_local:
		return
	if _seat != null:
		_ride()
		return
	if frozen():
		velocity = Vector3.ZERO
		return
	var movement := Vector2.ZERO
	if not downed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(movement.x, 0, movement.y)
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
	# Casos alagados: a água freia e Ctrl anda sem fazer barulho.
	if water_drag < 1.0:
		speed = SNEAK_SPEED if Input.is_key_pressed(KEY_CTRL) else speed * water_drag
	elif can_sneak and Input.is_key_pressed(KEY_CTRL):
		speed = SNEAK_SPEED
	if burden:
		speed = minf(speed, HAUL_SPEED)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= 17.0 * delta
	move_and_slide()
	equipment_view.feed_motion(Vector2(velocity.x, velocity.z).length() / SPEED if is_on_floor() else 0.0)
	_update_steps()


func _process(delta: float) -> void:
	var settling := _settle < 1.0
	_settle = minf(1.0, _settle + delta / 0.6)
	_update_shake(delta)
	_update_blackout(delta)
	if settling and captive != &"dragged":
		_place_head()
	if captive == &"dragged":
		_place_head()
		if is_local:
			avatar.rotation.y = angle_difference(rotation.y, drag_yaw)
	elif is_local:
		avatar.rotation.y = 0.0
	if is_local:
		equipment_view.set_reviving((reviving or working) and not downed)
		animator.update_hunter(delta, Vector2(velocity.x, velocity.z).length() / SPEED, head.rotation.x, downed, reviving or working)
		_update_revive_sound()
		return
	_update_revive_sound()
	_update_lamp_click()
	var weight := 1.0 - exp(-18.0 * delta)
	var previous := _visual_at
	if _visual_at.distance_to(position) > 2.5:
		_visual_at = position
		_visual_yaw = rotation.y
		_visual_pitch = head.rotation.x
		previous = position
	else:
		_visual_at = _visual_at.lerp(position, weight)
		_visual_yaw = lerp_angle(_visual_yaw, rotation.y, weight)
		_visual_pitch = lerpf(_visual_pitch, head.rotation.x, weight)
	var pose := Transform3D(Basis(Vector3.UP, _visual_yaw), _visual_at)
	var delta_pose := transform.affine_inverse() * pose
	avatar.position = delta_pose * (Vector3.UP * _avatar_height())
	avatar.rotation.y = angle_difference(rotation.y, drag_yaw if captive == &"dragged" else _visual_yaw)
	var visual_head := Transform3D(Basis(Vector3.RIGHT, _visual_pitch), head.position)
	lamp.transform = head.transform.affine_inverse() * delta_pose * visual_head * _lamp_rest
	uv_lamp.transform = head.transform.affine_inverse() * delta_pose * visual_head * _uv_lamp_rest
	var motion := _visual_at - previous
	var speed := Vector2(motion.x, motion.z).length() / maxf(delta, 0.0001)
	animator.update_hunter(delta, clampf(speed / SPEED, 0.0, SPRINT_SPEED / SPEED), _visual_pitch, downed, reviving or working)
	_update_steps()
	_update_attack_flash(delta)


func _update_steps() -> void:
	if steps.is_empty():
		return
	var feet := global_position if is_local else avatar.global_position
	var offset := feet - last_step_position
	last_step_position = feet
	var gap := Vector2(offset.x, offset.z).length()
	if downed or gap > 0.8 or (is_local and not is_on_floor()):
		stride = 0.0
		return
	stride += gap
	if stride >= 1.65:
		stride -= 1.65
		footstep.stream = steps[step]
		step = (step + 1) % steps.size()
		footstep.play()


func play_attack(slot: int) -> void:
	if equipment_view != null:
		equipment_view.attack(slot)
	if is_local:
		var player := local_attack_sound if slot == 2 else local_iron_sound
		if player.stream != null:
			player.play()
	else:
		var player := attack_sound if slot == 2 else iron_sound
		if player.stream != null:
			player.play()
		if slot == 2:
			ItemAudio.play_at(self, "shotgun_pump", WEAPON_OFFSET, -6.0, 16.0, 1.0, 0.2)
			ItemAudio.play_at(self, "shell_drop", Vector3(0.3, 0.05, 0), -10.0, 9.0, 1.0, 0.78)
		if slot in [2, 3, EquipmentView.SICKLE_SLOT]:
			animator.attack(3 if slot == EquipmentView.SICKLE_SLOT else slot)
			_flash_slot = slot
			_flash_time = 0.08 if slot == 2 else 0.24
			_update_attack_flash(0.0)
	if slot == 3 and is_inside_tree():
		var swing := create_tween()
		swing.tween_interval(0.22)
		swing.tween_callback(_strike_surface)
	weapon_fired.emit(slot)


## Barra batendo em parede, tronco ou móvel: estalo e faíscas no ponto atingido.
func _strike_surface() -> void:
	var from := head.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - head.global_basis.z * 2.1, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var at := to_local(hit.position)
	ItemAudio.play_at(self, "iron_wood", at, -2.0, 24.0, randf_range(0.92, 1.08))
	ItemFx.spray(self, at, Color("#ffc46a"), 0.012, 22, basis.inverse() * (hit.normal * 2.2), 0.35, 48.0, true)


## A entidade foi atingida (decidido pelo host).
func play_impact(slot: int, at: Vector3) -> void:
	var world := get_parent() as Node3D
	var point := world.to_local(at)
	if slot == 2:
		ItemAudio.play_at(world, "salt_sizzle", point, 2.0, 30.0)
	ItemAudio.play_at(world, "iron_spirit", point, 0.0, 34.0, 1.0 if slot == 3 else 0.82)
	ItemFx.puff(world, point, Color(0.2, 0.25, 0.3, 0.4), 0.55, 22, Vector3(0, 0.7, 0), 1.3)


## Ações cosméticas avisadas pelo host: o dono vê em primeira pessoa, o parceiro vê e ouve.
func play_gesture(gesture: StringName) -> void:
	if is_local:
		match gesture:
			&"pickup": equipment_view.play_pickup()
			&"recorder": equipment_view.play_recorder(true)
			&"recorder_take": equipment_view.play_recorder(false)
		return
	animator.gesture(gesture)
	match gesture:
		&"dry":
			ItemAudio.play_at(self, "shotgun_dry", WEAPON_OFFSET, -3.0, 12.0)
		&"pickup":
			ItemAudio.play_at(self, "pickup", WEAPON_OFFSET, -4.0, 14.0)
		&"recorder":
			ItemAudio.play_at(self, "tape_button", WEAPON_OFFSET, -3.0, 14.0)
		&"recorder_take":
			ItemAudio.play_at(self, "tape_clunk", WEAPON_OFFSET, -3.0, 14.0)
		&"flare":
			ItemAudio.play_at(self, "flare_cap", WEAPON_OFFSET, -3.0, 16.0)
			ItemAudio.play_at(self, "flare_strike", WEAPON_OFFSET, -2.0, 24.0, 1.0, 0.07)
		&"chalk":
			for i in range(3):
				ItemAudio.play_at(self, "chalk_%d" % (i + 1), Vector3(0, 0.2, -0.4), -2.0, 16.0, 1.0, 0.28 + i * 0.24)
		# Sal e fogo soam na própria cova; aqui só o corpo se move.


func _update_revive_sound() -> void:
	if reviving and not downed and not _was_reviving:
		if is_local:
			ItemAudio.play(self, "revive", -5.0)
		else:
			ItemAudio.play_at(self, "revive", Vector3.UP * 0.5, -4.0, 14.0)
	_was_reviving = reviving and not downed


func _update_lamp_click() -> void:
	if lamp.visible != _lamp_was_on or uv_lamp.visible != _uv_was_on:
		ItemAudio.play_at(self, "flash_click", WEAPON_OFFSET, -5.0, 10.0)
	_lamp_was_on = lamp.visible
	_uv_was_on = uv_lamp.visible


## Sequência de cartuchos entrando na recarga.
func play_shell_sound(shells: int) -> void:
	var player: Node = AudioStreamPlayer.new() if is_local else AudioStreamPlayer3D.new()
	player.set(&"stream", ShotgunAmmo.click_stream())
	player.set(&"bus", &"SFX")
	add_child(player)
	for i in range(shells):
		player.call(&"play")
		await get_tree().create_timer(0.28).timeout
		if not is_instance_valid(player):
			return
	player.queue_free()


func play_reload() -> void:
	if equipment_view != null:
		equipment_view.reload()
	play_shell_sound(3)


func play_dry_fire() -> void:
	if equipment_view != null:
		equipment_view.dry_fire()


func _build_attack_flash() -> void:
	var glow := Gradient.new()
	glow.set_color(0, Color.WHITE)
	glow.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = glow
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_attack_flash = MeshInstance3D.new()
	_attack_flash.mesh = quad
	_attack_flash.material_override = material
	_attack_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	avatar.add_child(_attack_flash)
	_attack_flash.hide()
	_attack_light = OmniLight3D.new()
	_attack_light.light_color = Color("#ffd09b")
	_attack_light.omni_range = 3.2
	_attack_flash.add_child(_attack_light)


func _update_attack_flash(delta: float) -> void:
	_flash_time = maxf(0.0, _flash_time - delta)
	_attack_flash.visible = _flash_time > 0.0
	if not _attack_flash.visible:
		return
	var shotgun := _flash_slot == 2
	var progress := 1.0 - _flash_time / (0.08 if shotgun else 0.24)
	var material := _attack_flash.material_override as StandardMaterial3D
	var tint := Color("#ffe1ad") if shotgun else Color("#c9e4f4")
	tint.a = 1.0 - progress if shotgun else 0.6 * sin(progress * PI)
	material.albedo_color = tint
	_attack_flash.position = Vector3(0.21, 0.51, -0.89) if shotgun else Vector3(lerpf(0.62, -0.42, progress), 0.33, -0.65 - 0.24 * sin(progress * PI))
	_attack_flash.scale = Vector3(0.36, 0.36, 1.0) if shotgun else Vector3(0.28, 0.085, 1.0)
	_attack_light.light_energy = 2.0 * tint.a if shotgun else 0.0


func _add_dust() -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var falloff := Gradient.new()
	falloff.set_color(0, Color.WHITE)
	falloff.set_color(1, Color(1, 1, 1, 0))
	var speck := GradientTexture2D.new()
	speck.gradient = falloff
	speck.width = 16
	speck.height = 16
	speck.fill = GradientTexture2D.FILL_RADIAL
	speck.fill_from = Vector2(0.5, 0.5)
	speck.fill_to = Vector2(1.0, 0.5)
	material.albedo_texture = speck
	var mote := QuadMesh.new()
	mote.size = Vector2(0.014, 0.014)
	mote.material = material

	var dust := CPUParticles3D.new()
	dust.position.z = -3.1
	dust.local_coords = true
	dust.amount = 50
	dust.lifetime = 3.5
	dust.preprocess = 3.5
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(0.68, 0.55, 1.65)
	dust.direction = Vector3(0.65, 0.48, -0.1)
	dust.spread = 45.0
	dust.gravity = Vector3(0, 0.012, 0)
	dust.initial_velocity_min = 0.035
	dust.initial_velocity_max = 0.16
	dust.scale_amount_min = 0.35
	dust.scale_amount_max = 1.15
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 0.71, 1.0])
	fade.colors = PackedColorArray([
		Color(0.84, 0.76, 0.63, 0.0), Color(0.84, 0.76, 0.63, 0.22),
		Color(0.84, 0.76, 0.63, 0.18), Color(0.84, 0.76, 0.63, 0.0),
	])
	dust.color_ramp = fade
	dust.mesh = mote
	Atmosphere._add_drifting_particles(lamp, dust, 0.05)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or downed or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		equipment_view.feed_motion(equipment_view.pace, event.screen_relative)
		# Atribuir o ângulo reconstrói a base; rotate_y acumularia erro e distorceria a mira.
		var look: Vector2 = event.relative * PlayerSettings.look_speed()
		if Settings.get_value("invert_y"):
			look.y = -look.y
		rotation.y = wrapf(rotation.y - look.x, -PI, PI)
		if look_limit > 0.0:
			var side := clampf(angle_difference(look_center, rotation.y), -look_limit, look_limit)
			rotation.y = wrapf(look_center + side, -PI, PI)
		head.rotation.x = clampf(head.rotation.x - look.y, -1.42, 1.42)


func set_downed(value: bool) -> void:
	downed = value
	if downed:
		reviving = false
	_place_head()
	avatar.position.y = _avatar_height()
	avatar.rotation.z = PI / 2.0 if value and not animator.is_bound() else 0.0


## Parado por alguém ou por algo: não anda por conta própria.
func frozen() -> bool:
	return not captive in [&"", &"memory"]


func is_seated() -> bool:
	return _seat != null


## Senta no banco (origem no assento, frente em -Z) sem física e girando com ele;
## null levanta onde estiver. Quem senta decide onde o caçador fica de pé.
func set_seated(seat: Node3D) -> void:
	_seat = seat
	velocity = Vector3.ZERO
	for shape: CollisionShape3D in find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred(&"disabled", seat != null)
	if seat != null:
		_seat_yaw = seat.global_rotation.y
		rotation.y = _seat_yaw
		_ride()
	_place_head()


func _ride() -> void:
	if not is_instance_valid(_seat):
		set_seated(null)
		return
	global_position = _seat.global_position
	var yaw := _seat.global_rotation.y
	rotation.y = wrapf(rotation.y + angle_difference(_seat_yaw, yaw), -PI, PI)
	_seat_yaw = yaw
	velocity = Vector3.ZERO


## A lanterna zumbe, falha e volta. Chamado nos dois computadores.
func blackout(seconds: float) -> void:
	_blackout = clampf(seconds, 0.1, 2.0) + BLACKOUT_WARNING
	_warning = BLACKOUT_WARNING
	if is_inside_tree():
		if is_local:
			ItemAudio.play(self, "flash_buzz", -4.0, 0.8)
		else:
			ItemAudio.play_at(self, "flash_buzz", WEAPON_OFFSET, -4.0, 10.0, 0.8)


func _update_blackout(delta: float) -> void:
	if _blackout <= 0.0:
		return
	_blackout = maxf(0.0, _blackout - delta)
	_warning = maxf(0.0, _warning - delta)
	# Primeiro pisca, avisando; só depois apaga.
	lamp_fault = 0.35 + 0.65 * absf(sin(_warning * 41.0)) if _warning > 0.0 else 0.0
	if _blackout == 0.0:
		lamp_fault = 1.0


## Prende ou solta o caçador. Arrastado, ele fica deitado de costas; preso, sentado.
func set_captive(mode: StringName) -> void:
	# A câmera cai e levanta em vez de pular.
	_head_from = head.position
	_settle = 0.0 if is_local else 1.0
	working = false
	captive = mode
	animator.captive_pose = mode
	velocity = Vector3.ZERO
	_place_head()
	if mode != &"dragged":
		_set_shake(Vector3.ZERO)
	# No arrasto o próprio dono vê o peito e as pernas; cabeça e braços somem
	# porque a câmera e as mãos em 1ª pessoa já os representam.
	if is_local:
		avatar.visible = mode == &"dragged"
		animator.hide_bones(["Neck", "LeftShoulder", "RightShoulder"], mode == &"dragged")


func _place_head() -> void:
	var height := 0.48 if downed else EYE_HEIGHT
	if captive == &"dragged":
		# A cabeça fica na ponta do corpo, não importa para onde se olhe.
		_move_head(Basis(Vector3.UP, angle_difference(rotation.y, drag_yaw)) * Vector3(0, 0.7, 0.28))
		return
	if _seat != null:
		height = 0.78
	elif captive in [&"caged", &"hidden"]:
		height = 1.0
	_move_head(Vector3(0, height, 0))


func _move_head(target: Vector3) -> void:
	head.position = target if _settle >= 1.0 else _head_from.lerp(target, smoothstep(0.0, 1.0, _settle))


## Solavancos do arrasto: balançam a mira (a arma acompanha).
func _update_shake(delta: float) -> void:
	if captive != &"dragged":
		return
	_shake_time += delta
	var t := _shake_time
	# O tranco do puxão: o mundo tomba enquanto o corpo cai.
	var yank := sin(_settle * PI)
	_set_shake(Vector3(sin(t * 7.3) * 0.030 + sin(t * 13.1) * 0.012 - yank * 0.35, sin(t * 4.9) * 0.045 + sin(t * 11.0) * 0.014,
		sin(t * 3.7) * 0.07 + yank * 0.5))


func _set_shake(value: Vector3) -> void:
	head.rotation += value - _shake
	_shake = value


func _avatar_height() -> float:
	return 0.36 if downed and not animator.is_bound() else 0.88
