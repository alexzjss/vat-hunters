## O jeito de cada um na Mina do Corvo, sobre a base dos moradores da Fazenda: o que as mãos
## fazem, quanto a pessoa se curva e se encara quem chega.
extends "res://scripts/cases/fazenda/villager_rig.gd"

## braços: [frente, para dentro] do esquerdo e do direito; cotovelos; coluna; cabeça; dedos; quanto olha para quem chega.
const WAYS := {
	# Mãos cruzadas diante da barriga, prestativo. Olha nos olhos tempo demais.
	"davi": {"arm": [0.08, 0.1], "in": [0.34, 0.34], "elbow": [0.78, 0.76], "spine": 0.03, "head": 0.05, "curl": 0.3, "look": 1.0},
	# Mãos nos bolsos do casaco, peito para fora.
	"baltazar": {"arm": [-0.2, -0.2], "in": [0.1, 0.1], "elbow": [0.62, 0.62], "spine": -0.05, "head": -0.04, "curl": 0.8, "look": 0.7},
	# Braços cruzados por cima do avental.
	"zulmira": {"arm": [0.1, 0.05], "in": [0.44, 0.46], "elbow": [1.3, 1.22], "spine": 0.06, "head": 0.08, "curl": 0.5, "look": 0.55},
	# Encolhido, uma mão segurando o pulso da outra. Não encara.
	"inacio": {"arm": [0.06, 0.12], "in": [0.32, 0.38], "elbow": [0.68, 0.86], "spine": 0.13, "head": 0.24, "curl": 0.55, "look": 0.2},
	# Mãos enfiadas debaixo dos braços, ombros no alto.
	"beto": {"arm": [0.02, 0.06], "in": [0.5, 0.5], "elbow": [1.42, 1.34], "spine": 0.12, "head": 0.1, "curl": 0.7, "look": 0.85},
	# Abraçada ao próprio corpo, sem forças.
	"nora": {"arm": [0.02, 0.06], "in": [0.46, 0.46], "elbow": [1.2, 1.08], "spine": 0.15, "head": 0.16, "curl": 0.45, "look": 0.7},
	# Pendurado: braços soltos, cabeça tombada.
	"lauro": {"arm": [0.12, -0.1], "in": [0.0, 0.0], "elbow": [0.12, 0.2], "spine": 0.0, "head": 0.3, "curl": 0.55, "look": 0.0, "still": true},
}

## Sentada, com as pernas dobradas; `knee` em radianos.
var seat := -1.0
var knee := 0.2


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
	var rest := 1.0 - _gait
	var breath := sin(_clock * 1.7) * 0.02
	var fidget := sin(_clock * 0.9) * sin(_clock * 0.31)
	for side in range(2):
		var limb := "Left" if side == 0 else "Right"
		var turn := -1.0 if side == 0 else 1.0
		if rest > 0.5:
			var inward := Quaternion(Vector3.UP, turn * float(way["in"][side]) * 1.6)
			var lift := Quaternion(Vector3.RIGHT, float(way.arm[side]) + breath + 0.05 * fidget * turn)
			_turn(limb + "Arm", inward * lift * _arms[side])
			_turn(limb + "ForeArm", Quaternion((_arms[side].inverse() * Vector3.RIGHT).normalized(), float(way.elbow[side]) + 0.06 * fidget))
			if seat < 0.0:
				_turn(limb + "UpLeg", Quaternion(Vector3.FORWARD, turn * STANCE))
				_turn(limb + "Foot", Quaternion(Vector3.FORWARD, -turn * STANCE))
		if seat >= 0.0:
			_turn(limb + "UpLeg", Quaternion(Vector3.FORWARD, turn * 0.1) * Quaternion(Vector3.RIGHT, seat))
			_turn(limb + "Leg", Quaternion(Vector3.RIGHT, -knee))
			_turn(limb + "Foot", Quaternion.IDENTITY)
		_curl(limb, way.curl)
	_turn("Spine1", Quaternion(Vector3.RIGHT, -float(way.spine) + breath))
	_seen = lerpf(_seen, clampf(glance * float(way.look), -1.0, 1.0), 1.0 - exp(-2.5 * delta))
	_turn("Head", Quaternion(Vector3.UP, _seen) * Quaternion(Vector3.RIGHT, -float(way.head) + float(way.spine) * 0.7))
