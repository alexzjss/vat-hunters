## O corpo visível de uma criatura: modelo, clipes, pés no chão, forma que surge e se
## desfaz, bafo, pegadas e voz. Lê só o "view" de hunt_sync.gd, igual nos dois lados.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
const FootGround := preload("res://scripts/ai/foot_ground.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Profile := preload("res://scripts/ai/creature_profile.gd")
const BodyShader := preload("res://shaders/ghost_body.gdshader")

## Recolher o braço dura isto nos clipes de golpe; o aviso estica ou encurta.
const STRIKE_WINDUP := 1.0
const FORM_SECONDS := 0.35
const FADE_SECONDS := 0.55
const ASH_SECONDS := 3.6
const LOOPED: Array[StringName] = [&"idle_guard", &"idle_slump", &"idle_still", &"walk", &"run", &"float", &"creep",
	&"door_hold", &"push", &"recoil", &"banish_held"]
const MARKS := 90
const MARK_LIFE := 45.0
const STRIDE := 0.75

## Pisou: lugar e força, para o som.
signal stepped(at: Vector3)

var profile: Profile
var clips := Animator.new()
var feet := FootGround.new()
## Devolve a altura do chão em um ponto.
var ground := Callable()
## Desliga o corpo sem perder o estado (a lembrança usa).
var muted := false

var _skins: Array[ShaderMaterial] = []
var _gone := 1.0
var _breath: CPUParticles3D
var _breath_wait := 1.0
var _marks: Array[MeshInstance3D] = []
var _mark_mesh := PlaneMesh.new()
var _from := Vector3.ZERO
var _side := 1.0
var _state := -1
var _clip := &""


func setup(of: Profile, asset: String, library: String, height: float) -> void:
	profile = of
	set_meta(&"feet_root", true)
	_mark_mesh.size = Vector2(0.13, 0.32)
	var model := HeroModel.load_model(asset)
	if model == null or not HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, height, Vector3.ZERO):
		return
	add_child(model)
	_dress(model)
	if clips.bind(model, library, LOOPED):
		clips.skeleton.add_child(feet)
		_add_breath()


func _dress(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var old := mesh.get_active_material(surface) as BaseMaterial3D
			if old == null:
				continue
			var skin := ShaderMaterial.new()
			skin.shader = BodyShader
			skin.set_shader_parameter(&"albedo_tex", old.albedo_texture)
			skin.set_shader_parameter(&"normal_tex", old.normal_texture)
			skin.set_shader_parameter(&"orm_tex", old.roughness_texture if old.roughness_texture != null else (old as Material).get("orm_texture"))
			skin.set_shader_parameter(&"tall", mesh.get_aabb().size.y)
			skin.set_shader_parameter(&"gone", 1.0)
			mesh.set_surface_override_material(surface, skin)
			_skins.append(skin)


func _add_breath() -> void:
	var mouth := BoneAttachment3D.new()
	mouth.bone_name = "mixamorig_Head"
	clips.skeleton.add_child(mouth)
	var fog := GradientTexture2D.new()
	var soft := Gradient.new()
	soft.set_color(0, Color(1, 1, 1, 0.42))
	soft.set_color(1, Color(1, 1, 1, 0))
	fog.gradient = soft
	fog.fill = GradientTexture2D.FILL_RADIAL
	fog.fill_from = Vector2(0.5, 0.5)
	fog.fill_to = Vector2(1.0, 0.5)
	fog.width = 48
	fog.height = 48
	var haze := StandardMaterial3D.new()
	haze.albedo_texture = fog
	haze.vertex_color_use_as_albedo = true
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	haze.roughness = 1.0
	var puff := QuadMesh.new()
	puff.size = Vector2(0.1, 0.1)
	puff.material = haze
	_breath = CPUParticles3D.new()
	_breath.mesh = puff
	_breath.amount = 18
	_breath.lifetime = 1.5
	_breath.one_shot = true
	_breath.emitting = false
	_breath.explosiveness = 0.55
	_breath.local_coords = false
	_breath.spread = 14.0
	_breath.gravity = Vector3(0, 0.12, 0)
	_breath.initial_velocity_min = 0.25
	_breath.initial_velocity_max = 0.55
	_breath.damping_min = 0.3
	_breath.damping_max = 0.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.6))
	_breath.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.78, 0.86, 0.92, 0.2))
	fade.set_color(1, Color(0.7, 0.78, 0.84, 0.0))
	_breath.color_ramp = fade
	add_child(_breath)
	_breath.set_meta(&"mouth", mouth)


## Rosto dele no mundo, para o agarrão.
func face_at() -> Vector3:
	if clips.skeleton == null:
		return global_position + Vector3.UP * 1.6
	var head := clips.skeleton.find_bone("mixamorig_Head")
	return (clips.skeleton.global_transform * clips.skeleton.get_bone_global_pose(head)).origin + Vector3.UP * 0.07


func bone_at(bone: String) -> Vector3:
	return (clips.skeleton.global_transform * clips.skeleton.get_bone_global_pose(clips.skeleton.find_bone("mixamorig_" + bone))).origin


func height_at(at: Vector3) -> float:
	return float(ground.call(at)) if ground.is_valid() else 0.0


func draw(view: Dictionary, delta: float) -> void:
	var at := Vector3(view.at.x, height_at(view.at), view.at.z)
	if position.distance_to(at) > 1.5:
		position = at
		rotation.y = view.yaw
	position = position.lerp(at, minf(1.0, delta * 14.0))
	rotation.y = lerp_angle(rotation.y, view.yaw, minf(1.0, delta * 7.0))
	_form(view, delta)
	_animate(view)
	_breathe(view, delta)
	_leave_marks(view, delta)


## Surge depressa, some mais devagar; no banimento a cinza sobe dos pés.
func _form(view: Dictionary, delta: float) -> void:
	var ending: bool = view.clip == &"banish_dissolve"
	if ending:
		_gone = minf(1.0, _gone + delta / ASH_SECONDS) if clips.player != null and clips.player.current_animation_position > 1.4 else _gone
	elif view.shown and not muted:
		_gone = maxf(0.0, _gone - delta / FORM_SECONDS)
	else:
		_gone = minf(1.0, _gone + delta / FADE_SECONDS)
	visible = _gone < 1.0 and not muted
	for skin in _skins:
		skin.set_shader_parameter(&"gone", _gone)
		skin.set_shader_parameter(&"rise", 1.0 if ending or _state == Brain.State.BANISH else 0.0)
		skin.set_shader_parameter(&"frost", 0.75 if view.act == 3 else 0.35)


func _animate(view: Dictionary) -> void:
	if clips.player == null:
		return
	if not view.shown:
		return
	feet.weight = 0.0 if view.clip == &"float" else 1.0
	var clip: StringName = profile.clips.get(view.clip, view.clip)
	var speed := 1.0
	if view.clip in Brain.STRIKES and view.state == Brain.State.WARN:
		speed = STRIKE_WINDUP / maxf(profile.warning[view.act - 1], 0.1)
	elif view.clip == &"walk":
		speed = 1.0 if view.state == Brain.State.SHOW else 1.9
	elif view.clip == &"creep":
		speed = 2.3
	elif view.clip == &"door":
		speed = 2.2
	elif view.clip == &"scream":
		speed = 1.7
	if view.get("frozen", false):
		clips.player.speed_scale = 0.0
		return
	var fresh: bool = view.clip != _clip or view.state != _state and view.state in [Brain.State.WARN, Brain.State.SHOW,
		Brain.State.HURT, Brain.State.GRAB]
	clips.play(clip, 0.22, speed, fresh and not view.state in [Brain.State.STRIKE, Brain.State.RECOVER] and not clip in LOOPED)
	_state = view.state
	_clip = view.clip


func _breathe(view: Dictionary, delta: float) -> void:
	if _breath == null:
		return
	_breath_wait -= delta
	if _breath_wait > 0.0 or not visible or _gone > 0.1:
		return
	_breath_wait = 1.4 if view.mood == Profile.Mood.FURIOUS else 2.7
	var mouth := _breath.get_meta(&"mouth") as Node3D
	var ahead := -global_basis.z
	_breath.global_position = mouth.global_position + ahead * 0.17 - Vector3.UP * 0.02
	_breath.direction = _breath.global_basis.inverse() * (ahead + Vector3.DOWN * 0.15)
	_breath.restart()


## Pegadas por onde ele passa, visto ou não; somem com o tempo.
func _leave_marks(view: Dictionary, delta: float) -> void:
	for mark in _marks:
		var paint := mark.material_override as StandardMaterial3D
		paint.albedo_color.a = maxf(0.0, paint.albedo_color.a - delta * 0.75 / MARK_LIFE)
	var at: Vector3 = view.at
	var way := at - _from
	if way.length() < STRIDE:
		return
	_from = at
	if way.length() > 2.5 or view.clip == &"float":
		return
	_side = -_side
	var mark: MeshInstance3D
	if _marks.size() < MARKS:
		mark = MeshInstance3D.new()
		mark.mesh = _mark_mesh
		mark.top_level = true
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 0.2
		mark.material_override = paint
		get_parent().add_child(mark)
	else:
		mark = _marks.pop_front()
	_marks.append(mark)
	(mark.material_override as StandardMaterial3D).albedo_color = Color(0.02, 0.015, 0.012, 0.75)
	mark.rotation.y = atan2(-way.x, -way.z)
	mark.position = Vector3(at.x, height_at(at) + 0.03, at.z) + way.normalized().cross(Vector3.UP) * 0.13 * _side
	stepped.emit(mark.position)
