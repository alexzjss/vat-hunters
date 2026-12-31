## Postura de cada morador da Fazenda sobre o esqueleto dos moradores: o que a pessoa
## faz com as mãos enquanto fala com você. Respiração e olhar vêm da base.
extends "res://scripts/creatures/townsfolk_rig.gd"

## braços: [frente, para dentro] em radianos para o esquerdo e o direito; cotovelos; coluna; cabeça.
const POSES := {
	# Seca as mãos no avental, atrás do balcão.
	"cida": {"arm": [0.12, 0.16], "in": [0.3, 0.34], "elbow": [1.05, 1.0], "spine": 0.07, "head": 0.0},
	# Ereta, mãos juntas diante da saia.
	"olivia": {"arm": [0.1, 0.12], "in": [0.34, 0.34], "elbow": [0.8, 0.78], "spine": -0.03, "head": -0.04},
	# A mão esquerda some atrás do corpo.
	"teresa": {"arm": [-0.62, 0.08], "in": [0.3, 0.05], "elbow": [0.45, 0.3], "spine": 0.05, "head": 0.1},
	# Esfrega a palma com o polegar da outra mão, sem perceber.
	"teresa_open": {"arm": [0.22, 0.3], "in": [0.22, 0.55], "elbow": [1.25, 1.1], "roll": [-1.6, 0.0], "spine": 0.09, "head": 0.28},
	# Ombros caídos, esfregando a mão que falta.
	"caio": {"arm": [0.18, 0.2], "in": [0.36, 0.36], "elbow": [1.05, 0.98], "spine": 0.14, "head": 0.16},
	# Curvo, punhos fechados ao lado do corpo.
	"norberto": {"arm": [0.06, 0.1], "in": [0.0, 0.0], "elbow": [0.3, 0.34], "spine": 0.2, "head": 0.1},
	# Muito curvo, mãos cruzadas na frente, de velório.
	"simao": {"arm": [0.3, 0.3], "in": [0.34, 0.34], "elbow": [0.75, 0.75], "spine": 0.26, "head": 0.16},
}
## O modelo nasce de pernas abertas; quem espera junta os pés.
const STANCE := 0.085

var who := ""
## Vira a cabeça para quem está perto (radianos, no espaço da figura).
var glance := 0.0
var _seen := 0.0


func animate(delta: float, speed: float) -> void:
	super(delta, speed)
	if skeleton == null or not POSES.has(who):
		return
	var pose: Dictionary = POSES[who]
	var breath := sin(_clock * 1.7) * 0.02
	# Um gesto pequeno e lento, para as mãos não virarem estátua.
	var fidget := sin(_clock * 0.9) * sin(_clock * 0.31)
	for side in range(2):
		var limb := "Left" if side == 0 else "Right"
		var way := -1.0 if side == 0 else 1.0
		var inward := Quaternion(Vector3.UP, way * float(pose["in"][side]) * 1.6)
		var lift := Quaternion(Vector3.RIGHT, float(pose.arm[side]) + breath + 0.05 * fidget * way)
		_turn(limb + "Arm", inward * lift * _arms[side])
		var bend := Quaternion((_arms[side].inverse() * Vector3.RIGHT).normalized(), float(pose.elbow[side]) + 0.07 * fidget)
		var twist := Quaternion((_arms[side].inverse() * Vector3.DOWN).normalized(), float(pose.get("roll", [0.0, 0.0])[side]))
		_turn(limb + "ForeArm", bend * twist)
		_turn(limb + "UpLeg", Quaternion(Vector3.FORWARD, way * STANCE))
		_turn(limb + "Foot", Quaternion(Vector3.FORWARD, -way * STANCE))
		_curl(limb, 0.75 if who == "norberto" else (0.12 if who == "teresa_open" and side == 0 else 0.35))
	_turn("Spine1", Quaternion(Vector3.RIGHT, -float(pose.spine) + breath))
	_seen = lerpf(_seen, clampf(glance, -0.9, 0.9), 1.0 - exp(-2.5 * delta))
	_turn("Head", Quaternion(Vector3.UP, _seen) * Quaternion(Vector3.RIGHT, -float(pose.head) + float(pose.spine) * 0.7))


## Onde está a palma, no espaço do esqueleto: [eixo dos nós dos dedos, normal da palma,
## meio da palma]. O polegar diz para que lado os dedos fecham.
func palm(limb: String) -> Array:
	var at := func(bone: String) -> Vector3: return skeleton.get_bone_global_rest(_bones[limb + "Hand" + bone]).origin
	var wrist: Vector3 = at.call("")
	var along: Vector3 = (at.call("Middle1") - wrist).normalized()
	var knuckles: Vector3 = (at.call("Index1") - at.call("Pinky1")).normalized()
	var thumb: Vector3 = at.call("Thumb3") - wrist
	var inward := knuckles.cross(along).normalized()
	if inward.dot(thumb) < 0.0:
		inward = -inward
		knuckles = -knuckles
	return [knuckles, inward, wrist.lerp(at.call("Middle1"), 0.62)]


## Dedos meio fechados: abertos, parecem manequim.
func _curl(limb: String, amount: float) -> void:
	if not _bones.has(limb + "HandThumb3"):
		return
	var axis: Vector3 = palm(limb)[0]
	for finger: String in ["Index", "Middle", "Ring", "Pinky"]:
		for joint in range(1, 4):
			var i: int = _bones.get("%sHand%s%d" % [limb, finger, joint], -1)
			if i < 0:
				continue
			var frame := skeleton.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion()
			var rest := skeleton.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(i, (rest * (frame.inverse() * Quaternion(axis, amount) * frame)).normalized())


## Um objeto preso à palma, com -Z saindo dela.
func on_palm(limb: String, thing: Node3D) -> void:
	var mount := BoneAttachment3D.new()
	mount.bone_name = PREFIX + limb + "Hand"
	skeleton.add_child(mount)
	var hand := palm(limb)
	var pose := Transform3D(Basis.looking_at(hand[1], hand[0]), hand[2])
	thing.transform = skeleton.get_bone_global_rest(_bones[limb + "Hand"]).affine_inverse() * pose
	mount.add_child(thing)
