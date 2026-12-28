extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const FarmTerrain := preload("res://scripts/farm_terrain.gd")
const Audio := preload("res://scripts/case_audio.gd")

const LIGHT_RADIUS := 8.0
const BURN_SECONDS := 34.0
const GRAVITY := 9.8
## Tempo do gesto de tirar a tampa e riscar antes de o sinalizador sair da mão.
const IGNITE_DELAY := 0.3
const SPUTTER_AT := BURN_SECONDS - 4.5
const ItemAudio := preload("res://scripts/item_audio.gd")

var flare_id := 0
## Altura do chão sob o sinalizador; cada mapa informa a sua.
var ground: Callable = FarmTerrain.height_at
var owner_id := 0
var velocity := Vector3.ZERO
var age := 0.0
var burning := true
var resting := false
var shell: Node3D
var light: OmniLight3D
var ember: MeshInstance3D
var smoke: CPUParticles3D
var sparks: CPUParticles3D
var hiss: AudioStreamPlayer3D
var _last_fall := 0.0
var _bounce_wait := 0.0
var _sputtering := false


func _ready() -> void:
	name = "Flare_%d" % flare_id
	shell = HeroModel.load_model("equipment/flare")
	if shell != null:
		shell.scale = Vector3.ONE * 1.35
		shell.rotation = Vector3(PI * 0.5, 0.2, 0.0)
		add_child(shell)
	else:
		var fallback := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.025
		mesh.bottom_radius = 0.025
		mesh.height = 0.24
		fallback.mesh = mesh
		var cardboard := StandardMaterial3D.new()
		cardboard.albedo_color = Color("#a31712")
		cardboard.roughness = 0.86
		fallback.material_override = cardboard
		fallback.rotation.x = PI * 0.5
		add_child(fallback)
	ember = MeshInstance3D.new()
	var coal := SphereMesh.new()
	coal.radius = 0.035
	coal.height = 0.07
	ember.mesh = coal
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("#ff2a1a")
	glow.emission_enabled = true
	glow.emission = Color("#ff1208")
	glow.emission_energy_multiplier = 4.5
	ember.material_override = glow
	ember.position = Vector3(0, 0.03, -0.13)
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ember)
	light = OmniLight3D.new()
	light.name = "FlareLight"
	light.position = Vector3(0, 0.12, -0.10)
	light.light_color = Color("#ff2818")
	light.light_energy = 6.5
	light.light_volumetric_fog_energy = 3.2
	light.omni_range = LIGHT_RADIUS
	light.omni_attenuation = 1.25
	light.shadow_enabled = true
	light.shadow_bias = 0.06
	Atmosphere.fade_light(light, LIGHT_RADIUS + 1.5)
	add_child(light)
	_build_smoke()
	_build_sparks()
	hiss = Audio.spatial(self, ItemAudio.looped("flare_hiss"), -5.0, 26.0)
	visible = false


func _process(delta: float) -> void:
	age += delta
	if burning and age >= BURN_SECONDS:
		extinguish()
	_update_sound(delta)
	if burning:
		var flicker := 0.82 + 0.13 * sin(age * 31.0) + 0.05 * sin(age * 57.0)
		if age >= SPUTTER_AT:
			flicker *= randf_range(0.25, 1.0)
		light.light_energy = 6.5 * flicker
		light.omni_range = LIGHT_RADIUS * (0.94 + 0.06 * sin(age * 2.3))
		ember.scale = Vector3.ONE * (0.88 + 0.16 * sin(age * 43.0))
		if shell != null and not resting:
			shell.rotate_z(delta * 7.0)


func _update_sound(delta: float) -> void:
	_bounce_wait = maxf(0.0, _bounce_wait - delta)
	if not visible and age >= IGNITE_DELAY:
		visible = true
		if burning and hiss.stream != null:
			hiss.play()
	# Vale para host e convidado: a queda que de repente para ou inverte é um quique.
	if visible and _last_fall < -1.6 and velocity.y > _last_fall * 0.4 and _bounce_wait == 0.0:
		_bounce_wait = 0.15
		ItemAudio.play_at(self, "flare_bounce", Vector3.ZERO, clampf(-12.0 - _last_fall, -12.0, -2.0), 22.0,
			randf_range(0.9, 1.15))
	_last_fall = velocity.y
	if burning and not _sputtering and age >= SPUTTER_AT:
		_sputtering = true
		ItemAudio.play_at(self, "flare_sputter", Vector3.ZERO, -3.0, 24.0, 1.0, 1.6)
		hiss.create_tween().tween_property(hiss, "volume_db", -22.0, BURN_SECONDS - SPUTTER_AT)


func server_step(delta: float, world: World3D) -> void:
	if resting or age < IGNITE_DELAY:
		return
	velocity.y -= GRAVITY * delta
	var motion := velocity * delta
	var target := position + motion
	var query := PhysicsRayQueryParameters3D.create(position, target, 1)
	var hit := world.direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		position = hit.position + hit.normal * 0.035
		var reflected := velocity.bounce(hit.normal)
		velocity = reflected * 0.32
		velocity = velocity.slide(hit.normal) * 0.58 if velocity.length() < 1.3 else reflected * 0.32
		if velocity.length() < 1.4:
			resting = true
			velocity = Vector3.ZERO
	else:
		position = target
	var floor_y: float = ground.call(position.x, position.z) + 0.055
	if position.y < floor_y:
		position.y = floor_y
		if absf(velocity.y) > 1.5:
			velocity.y = absf(velocity.y) * 0.22
			velocity.x *= 0.48
			velocity.z *= 0.48
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
			velocity.y = 0.0
			if Vector2(velocity.x, velocity.z).length() < 0.12:
				resting = true
				velocity = Vector3.ZERO


func extinguish() -> void:
	burning = false
	hiss.stop()
	light.hide()
	ember.hide()
	smoke.amount = 8
	sparks.emitting = false
	if shell != null:
		_tint_shell(Color("#211b18"))


func reveal_radius() -> float:
	return light.omni_range if burning else 0.0


func lights_point(at: Vector3) -> bool:
	return burning and global_position.distance_to(at) <= reveal_radius()


func _tint_shell(color: Color) -> void:
	for child in shell.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null:
				var burnt := material.duplicate() as StandardMaterial3D
				burnt.albedo_color = burnt.albedo_color.lerp(color, 0.72)
				mesh.set_surface_override_material(surface, burnt)


func _build_smoke() -> void:
	smoke = CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.amount = 44
	smoke.lifetime = 4.8
	smoke.preprocess = 4.8
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.08
	smoke.position = Vector3(0, 0.05, -0.12)
	smoke.direction = Vector3(0.18, 1.0, -0.08)
	smoke.spread = 18.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.22
	smoke.initial_velocity_max = 0.58
	smoke.scale_amount_min = 0.38
	smoke.scale_amount_max = 0.94
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.20, 0.68, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color(1, 1, 1, 0.48), Color(1, 1, 1, 0.30), Color.TRANSPARENT])
	smoke.color_ramp = fade
	smoke.mesh = Atmosphere._soft_card(Vector2(0.46, 0.46), Color("#c6b9ad"), 0.22)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)


func _build_sparks() -> void:
	sparks = CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = 20
	sparks.lifetime = 0.58
	sparks.preprocess = 0.58
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.025
	sparks.position = Vector3(0, 0.04, -0.13)
	sparks.direction = Vector3(0.2, 1.0, 0)
	sparks.spread = 46.0
	sparks.gravity = Vector3(0, -2.8, 0)
	sparks.initial_velocity_min = 0.7
	sparks.initial_velocity_max = 1.8
	sparks.scale_amount_min = 0.010
	sparks.scale_amount_max = 0.025
	var spark_material := StandardMaterial3D.new()
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_material.albedo_color = Color("#ffd7a0")
	spark_material.emission_enabled = true
	spark_material.emission = Color("#ff3a1c")
	spark_material.emission_energy_multiplier = 3.0
	var chip := SphereMesh.new()
	chip.radius = 0.5
	chip.height = 1.0
	chip.material = spark_material
	sparks.mesh = chip
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
