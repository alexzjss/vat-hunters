## PROVA DA ESTRADA (C5). O corpo de Helena, sempre vestida: de pé na curva, sentada no
## Maverick, ao volante, e de pé no limite do farol com o motor morto. Poses paradas, em
## código; animação é da versão final.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const World := preload("res://scripts/world/world_data.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Dash := preload("res://scripts/car/car_dash.gd")

## Quadril em cada banco: atrás (inclinada entre os dois), volante e carona.
const HIPS := {-1: Vector3(0.0, 0.66, 0.62), 0: Vector3(-0.37, 0.64, 0.1), 1: Vector3(0.37, 0.64, 0.1)}
const TALL := 1.66
## Para onde ela vira o rosto, em graus: positivo é a esquerda do carro.
const GAZE := {-1: 14.0, 0: -48.0, 1: 74.0}

var _curve: Node3D
var _bride: Node3D
var _drowned: Node3D
var _mirror: Node3D
var _sitting: Dictionary = {}
var _heads: Dictionary = {}
var _car: RigidBody3D
var _mouth: AudioStreamPlayer3D
var _ears: AudioStreamPlayer
var _voices: Array[AudioStream] = []
var _syllables := 0
var _next := 0.0
var _clock := 0.0


func build(car: RigidBody3D) -> void:
	_car = car
	_curve = _standing("remanso_mulher")
	var at := Ground.pose(Ground.mark(Ground.CURVE))
	# Na beira de fora, virada para quem vem dos dois lados.
	var spot := at.origin - at.basis.x * 4.4
	_curve.position = Vector3(spot.x, World.height_at(spot.x, spot.z), spot.z)
	_curve.basis = Basis.looking_at(at.basis.x)
	_bride = _standing("remanso_mulher")
	_drowned = _standing("remanso_mulher_afogada")
	_mirror = _standing("remanso_mulher")
	for piece: Node in _mirror.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).layers = Dash.MIRROR_ONLY
		(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for where: int in HIPS:
		_sitting[where] = _seat(where)
	for i in range(1, 7):
		var clip := Audio.clip("res://assets/audio/porto/voz_vilma_%d.ogg" % i)
		if clip != null:
			_voices.append(clip)
	_mouth = Audio.spatial(car, null, 2.0, 14.0, Vector3(0.3, 1.1, 0.2), &"Voice")
	_ears = AudioStreamPlayer.new()
	_ears.bus = &"SFX"
	add_child(_ears)


func _standing(asset: String) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var body := HeroModel.load_model("characters/" + asset)
	if body != null and HeroModel.fit(body, 0.0, Vector3.AXIS_Y, TALL, Vector3.ZERO):
		holder.add_child(body)
		for piece: Node in body.find_children("*", "MeshInstance3D", true, false):
			var skin := (piece as MeshInstance3D).get_active_material(0) as BaseMaterial3D
			if skin != null:
				# O farol estoura o branco; mais escura, sobra o desenho do vestido.
				skin = skin.duplicate()
				skin.albedo_color = Color(0.36, 0.38, 0.41)
				(piece as MeshInstance3D).material_override = skin
	holder.hide()
	return holder


func _seat(where: int) -> Node3D:
	var holder := Node3D.new()
	_car.shell.add_child(holder)
	var body := HeroModel.load_model("characters/remanso_mulher")
	if body == null or not HeroModel.fit(body, 0.0, Vector3.AXIS_Y, TALL, Vector3.ZERO):
		return holder
	holder.add_child(body)
	var found := body.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return holder
	var bones := found[0] as Skeleton3D
	var lean := Vector3(0, 1, -0.34) if where == -1 else Vector3(0, 1, 0.1)
	Seated.aim(_car.shell, bones, "Spine", "Spine2", lean)
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		Seated.aim(_car.shell, bones, prefix + "UpLeg", prefix + "Leg", Vector3(side * 0.08, -0.06, -1.0))
		Seated.aim(_car.shell, bones, prefix + "Leg", prefix + "Foot", Vector3(0, -0.9, -0.42))
		Seated.aim(_car.shell, bones, prefix + "Arm", prefix + "ForeArm", Vector3(side * 0.16, -0.9, -0.3))
		Seated.aim(_car.shell, bones, prefix + "ForeArm", prefix + "Hand", Vector3(-side * 0.25, -0.12, -1.0))
	for part: Array in [["Spine2", 0.25], ["Neck", 0.35], ["Head", 0.4]]:
		_turn(bones, Seated.bone(bones, part[0]), deg_to_rad(GAZE[where] * part[1]))
	# A saia segue as pernas: seis tiras em volta do quadril.
	for strip in range(1, 7):
		Seated.aim(_car.shell, bones, "Skirt%d_1" % strip, "Skirt%d_2" % strip, Vector3(0, -0.12, -1.0))
		Seated.aim(_car.shell, bones, "Skirt%d_2" % strip, "Skirt%d_3" % strip, Vector3(0, -0.75, -0.65))
	# Só o rosto e as mãos pegam a luz da cabine; o corpo fica na sombra.
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://shaders/ride_shade.gdshader")
	shade.set_shader_parameter("top", HIPS[where].y + 0.47)
	for piece: Node in body.find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).material_overlay = shade
	var hips := Seated.bone(bones, "Hips")
	if hips >= 0:
		holder.position = HIPS[where] - Seated.relative(bones, holder) * bones.get_bone_global_pose(hips).origin
	for piece: Node in body.find_children("*", "MeshInstance3D", true, false):
		shade.set_shader_parameter("car_from_mesh", Projection(Seated.relative(piece as Node3D, _car.shell)))
	_heads[where] = [bones, Seated.bone(bones, "Head")]
	holder.hide()
	return holder


## Gira um osso em torno do eixo de pé do carro.
func _turn(bones: Skeleton3D, bone: int, angle: float) -> void:
	if bone < 0:
		return
	var up := (Seated.relative(bones, _car.shell).basis.inverse() * Vector3.UP).normalized()
	var now := bones.get_bone_global_pose(bone).basis.orthonormalized()
	var above := bones.get_bone_global_pose(bones.get_bone_parent(bone)).basis.orthonormalized()
	bones.set_bone_pose_rotation(bone, (above.inverse() * Basis(up, angle) * now).get_rotation_quaternion())


func face() -> Vector3:
	for where: int in _heads:
		if (_sitting[where] as Node3D).visible:
			var bones: Skeleton3D = _heads[where][0]
			return bones.global_transform * bones.get_bone_global_pose(_heads[where][1]).origin + Vector3(0, 0.07, 0)
	return _car.global_transform * Vector3(0.4, 1.2, 0.2)


func advance(delta: float, ride: Node3D) -> void:
	_clock += delta
	var phase: int = ride.phase
	var P: Dictionary = ride.Phase
	var inside: bool = phase in [P.TALK, P.DRAG, P.THROWN, P.WHEEL, P.TRIP]
	# Em dupla, só quem ela escolheu a vê; ao volante e na viagem aceita, os dois.
	var seen: bool = inside and (ride.target == ride.me() or phase != P.TALK or ride.missing != 0)
	for where: int in _sitting:
		(_sitting[where] as Node3D).visible = seen and ride.seat == where
	_curve.visible = ride.on_curve and phase == P.IDLE
	_mirror.visible = seen and ride.seat == -1
	if _mirror.visible:
		_mirror.global_transform = _car.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.12, -0.3, 5.2))
	var out: bool = phase == P.STALL and absf(_car.speed) < 1.5
	var gate: bool = phase == P.GATE
	var far: float = ride.creep()
	_bride.visible = out and far > 6.0
	_drowned.visible = out and far <= 6.0 or gate
	for body: Node3D in [_bride, _drowned]:
		if body.visible:
			var spot := _car.global_transform * Vector3(-0.9 if out else 0.9, 0, -(far + 2.2) if out else -5.2)
			body.global_position = Vector3(spot.x, World.height_at(spot.x, spot.z), spot.z)
			body.global_basis = Basis.looking_at(((_car.global_position - spot) * Vector3(1, 0, 1)).normalized())
	_mouth.position = HIPS[ride.seat] + Vector3(0, 0.55, -0.1)
	_next -= delta
	if _syllables > 0 and _next <= 0.0 and not _voices.is_empty():
		_syllables -= 1
		_next = randf_range(0.17, 0.3)
		_mouth.stream = _voices.pick_random()
		_mouth.pitch_scale = randf_range(0.9, 0.98)
		_mouth.play()


## Murmúrio no compasso da legenda. Timbre emprestado de outro caso até ela ter o seu.
func murmur(line: String) -> void:
	_syllables = clampi(line.length() / 7, 2, 12)
	_next = 0.15


func splash(kind: String) -> void:
	var clip: AudioStream = Audio.clip("res://assets/audio/hospital/splash_2.ogg") if kind == "water" else Audio.clip("res://assets/audio/wind.ogg")
	if clip != null and kind != "blink":
		_ears.stream = clip
		_ears.volume_db = -6.0
		_ears.play()
