extends CharacterBody3D

const SPEED := 4.1
const FLASHLIGHT_ENERGY := 4.5
const FLASHLIGHT_FOG_ENERGY := 2.1
const FLASHLIGHT_BEAM_OPACITY := 0.105
const EYE_HEIGHT := 1.65
const Figure := preload("res://scripts/hunter_figure.gd")
const Audio := preload("res://scripts/case_audio.gd")
const EquipmentView := preload("res://scripts/equipment_view.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const GrassBody := preload("res://addons/open_grass/open_grass_body_3d.gd")

var is_local := false
var downed := false
var camera: Camera3D
var lamp: SpotLight3D
var lamp_beam: ShaderMaterial
var avatar: MeshInstance3D
var equipment_view: EquipmentView
var head: Node3D
var footstep: AudioStreamPlayer3D
var attack_sound: AudioStreamPlayer3D
var steps: Array[AudioStreamOggVorbis] = []
var shot: AudioStreamOggVorbis
var iron: AudioStreamOggVorbis
var last_step_position := Vector3.ZERO
var stride := 0.0
var step := 0
var figure: Figure
var kick := Vector3.ZERO
var kick_speed := Vector3.ZERO
var strafe := 0.0
var lamp_rest: Transform3D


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
	lamp.light_cull_mask = 1
	lamp.light_volumetric_fog_energy = FLASHLIGHT_FOG_ENERGY
	lamp.spot_range = 27
	lamp.spot_angle = 23
	lamp.shadow_enabled = true
	lamp.position = Vector3(0.18, -0.16, 0)
	head.add_child(lamp)
	lamp_beam = Atmosphere.add_beam(lamp, 10.0, FLASHLIGHT_BEAM_OPACITY)
	if is_local:
		_add_dust()
		equipment_view = EquipmentView.new()
		camera.add_child(equipment_view)

	avatar = MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.75
	avatar.mesh = body
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("#516573")
	avatar.material_override = coat
	avatar.position.y = 0.88
	avatar.visible = not is_local
	figure = Figure.new()
	figure.visible = not is_local
	add_child(figure)
	figure.setup(avatar, coat)
	if not is_local:
		lamp_rest = lamp.transform
		figure.top_level = true
		figure.global_transform = global_transform
		lamp.top_level = true
		lamp.global_transform = head.global_transform * lamp_rest
	for i in range(1, 4):
		var clip := Audio.clip("res://assets/audio/step_%d.ogg" % i)
		if clip != null:
			steps.append(clip)
	shot = Audio.clip("res://assets/audio/shotgun.ogg")
	iron = Audio.clip("res://assets/audio/iron.ogg")
	footstep = Audio.spatial(self, null, -15.0, 11.0, Vector3(0, 0.15, 0))
	attack_sound = Audio.spatial(self, null, -7.0, 30.0, Vector3(0, 1.35, 0))
	last_step_position = global_position


func _process(delta: float) -> void:
	if is_local:
		_move_camera(delta)
		return
	var blend := 1.0 - exp(-16.0 * delta)
	var aim := head.global_transform * lamp_rest
	if figure.global_position.distance_to(global_position) > 3.0:
		figure.global_transform = global_transform
		lamp.global_transform = aim
		return
	figure.global_transform = figure.global_transform.interpolate_with(global_transform, blend)
	lamp.global_transform = lamp.global_transform.interpolate_with(aim, blend)


func _move_camera(delta: float) -> void:
	if downed:
		kick = Vector3.ZERO
		kick_speed = Vector3.ZERO
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
		return
	var step_time := minf(delta, 1.0 / 30.0)
	kick_speed += (-kick * 150.0 - kick_speed * 17.0) * step_time
	kick += kick_speed * step_time
	var walk := minf(equipment_view.pace, 1.0)
	var phase := equipment_view.phase
	var chest := sin(equipment_view.breath_phase) * lerpf(0.0012, 0.006, equipment_view.fear)
	strafe = lerpf(strafe, (velocity * transform.basis).x / SPEED, 1.0 - exp(-8.0 * delta))
	camera.position = Vector3(cos(phase) * 0.014, sin(phase * 2.0) * 0.022, 0) * walk
	camera.rotation = kick + Vector3(chest, 0, cos(phase) * 0.008 * walk - strafe * 0.018)


func _physics_process(delta: float) -> void:
	if not is_local:
		_update_steps()
		return
	var movement := Vector2.ZERO
	if not downed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(movement.x, 0, movement.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	if not is_on_floor():
		velocity.y -= 17.0 * delta
	move_and_slide()
	equipment_view.feed_motion(Vector2(velocity.x, velocity.z).length() / SPEED if is_on_floor() else 0.0)
	_update_steps()


func _update_steps() -> void:
	if steps.is_empty():
		return
	var offset := global_position - last_step_position
	last_step_position = global_position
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
		kick_speed += Vector3(1.5, 0.12, -0.35) if slot == 2 else Vector3(-0.55, 0.35, 0.5)
	else:
		figure.attack(slot, head.rotation.x)
	var clip := shot if slot == 2 else iron
	if clip == null:
		return
	attack_sound.stream = clip
	attack_sound.volume_db = -7.0 if slot == 2 else -14.0
	attack_sound.play()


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
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.mesh = mote
	lamp.add_child(dust)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or downed or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		equipment_view.feed_motion(equipment_view.pace, event.screen_relative)
		rotate_y(-event.relative.x * 0.0025)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * 0.0025, -1.42, 1.42)


func set_downed(value: bool) -> void:
	if value and not downed:
		figure.rest()
	downed = value
	if equipment_view != null:
		equipment_view.visible = not value
	head.position.y = 0.48 if value else EYE_HEIGHT
	avatar.position.y = 0.36 if value else 0.88
	avatar.rotation.z = PI / 2.0 if value else 0.0
