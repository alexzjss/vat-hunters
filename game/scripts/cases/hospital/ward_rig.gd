## O jeito de cada um no Hospital São Lázaro, sobre a base dos moradores da Fazenda.
extends "res://scripts/cases/fazenda/villager_rig.gd"

## braços: [frente, para dentro] do esquerdo e do direito; cotovelos; coluna; cabeça; dedos; quanto olha para quem chega.
const WAYS := {
	# Mãos juntas diante do avental, inclinada para quem fala.
	"dalva": {"arm": [0.1, 0.14], "in": [0.34, 0.36], "elbow": [0.92, 0.9], "spine": 0.09, "head": 0.06, "curl": 0.35, "look": 1.0},
	# Uma mão segura o próprio pulso. Olha para a máquina.
	"prates": {"arm": [0.05, 0.1], "in": [0.32, 0.36], "elbow": [0.7, 0.82], "spine": 0.16, "head": 0.2, "curl": 0.6, "look": 0.3},
	# Braços cruzados, ombros altos.
	"ivone": {"arm": [0.08, 0.06], "in": [0.46, 0.46], "elbow": [1.32, 1.24], "spine": 0.02, "head": 0.0, "curl": 0.6, "look": 0.8},
	"rubens": {"arm": [0.3, 0.34], "in": [0.24, 0.26], "elbow": [1.0, 1.05], "spine": 0.1, "head": 0.14, "curl": 0.5, "look": 0.7},
	"amadeu": {"arm": [0.02, 0.1], "in": [0.05, 0.3], "elbow": [0.2, 0.8], "spine": 0.12, "head": 0.1, "curl": 0.5, "look": 0.6},
	"neide": {"arm": [0.02, 0.04], "in": [0.4, 0.42], "elbow": [1.1, 1.0], "spine": 0.08, "head": 0.1, "curl": 0.4, "look": 0.7},
	"lia": {"arm": [-0.22, -0.22], "in": [0.02, 0.02], "elbow": [0.16, 0.16], "play": 1.0, "spine": -0.03, "head": -0.1, "curl": 0.3, "look": 1.0},
	# De rosto na parede, contando.
	"lia_count": {"arm": [0.9, 0.9], "in": [0.62, 0.62], "elbow": [1.6, 1.6], "spine": 0.12, "head": 0.3, "curl": 0.3, "look": 0.0},
	"tino": {"arm": [-0.1, -0.1], "in": [0.04, 0.04], "elbow": [0.22, 0.22], "play": 1.5, "spine": 0.02, "head": -0.12, "curl": 0.5, "look": 1.0},
	# Dedo nos lábios; o outro braço colado ao corpo.
	"couto": {"arm": [0.0, 0.42], "in": [0.02, 0.8], "elbow": [0.08, 1.8], "spine": -0.02, "head": 0.1, "curl": 0.8, "look": 0.0, "still": true},
	"couto_moved": {"arm": [0.75, 0.42], "in": [0.05, 0.8], "elbow": [0.3, 1.8], "spine": -0.02, "head": -0.05, "curl": 0.3, "look": 0.0, "still": true},
}


func animate(delta: float, speed: float) -> void:
	var way: Dictionary = WAYS.get(who, {})
	if way.is_empty():
		super(delta, speed)
		return
	if way.has("still"):
		_clock = 0.0
	# A caminhada é a da base; parado, cada um tem a sua pose.
	var name := who
	who = ""
	super(delta, speed)
	who = name
	if skeleton == null:
		return
	var breath := 0.0 if way.has("still") else sin(_clock * 1.7) * 0.02
	var fidget := 0.0 if way.has("still") else sin(_clock * 0.9) * sin(_clock * 0.31)
	for side in range(2):
		var limb := "Left" if side == 0 else "Right"
		var turn := -1.0 if side == 0 else 1.0
		if _gait < 0.5:
			var inward := Quaternion(Vector3.UP, turn * float(way["in"][side]) * 1.6)
			var lift := Quaternion(Vector3.RIGHT, float(way.arm[side]) + breath + 0.05 * fidget * turn)
			_turn(limb + "Arm", inward * lift * _arms[side])
			_turn(limb + "ForeArm", Quaternion((_arms[side].inverse() * Vector3.RIGHT).normalized(), float(way.elbow[side]) + 0.06 * fidget))
			_turn(limb + "UpLeg", Quaternion(Vector3.FORWARD, turn * STANCE))
			_turn(limb + "Foot", Quaternion(Vector3.FORWARD, -turn * STANCE))
		_curl(limb, way.curl)
	# Criança não fica quieta: balança o corpo, e os braços vão atrás.
	var swing := sin(_clock * 1.9 * float(way.get("play", 0.0))) * (0.11 if way.has("play") else 0.0) * (0.6 + 0.4 * sin(_clock * 0.37))
	if way.has("play") and _gait < 0.5:
		for side in range(2):
			var limb := "Left" if side == 0 else "Right"
			_turn(limb + "Arm", Quaternion(Vector3.RIGHT, float(way.arm[side]) + swing * (2.0 if side == 0 else -2.0)) * _arms[side])
	_turn("Spine1", Quaternion(Vector3.UP, swing * 1.4) * Quaternion(Vector3.RIGHT, -float(way.spine) + breath))
	_seen = lerpf(_seen, clampf(glance * float(way.look), -1.0, 1.0), 1.0 - exp(-2.5 * delta))
	_turn("Head", Quaternion(Vector3.UP, _seen) * Quaternion(Vector3.RIGHT, -float(way.head) + float(way.spine) * 0.7))
