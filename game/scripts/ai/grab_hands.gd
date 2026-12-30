## As mãos do jogador no agarrão: seguram os antebraços dele, com o modelo do próprio
## caçador (fp_hunter_rig.gd). Filho da câmera; só existe enquanto dura.
extends Node3D

const HunterRig := preload("res://scripts/fp_hunter_rig.gd")
const View := preload("res://scripts/ai/creature_view.gd")
## Polegar a mindinho, cada um com as três juntas.
const CURL := Vector3(42, 58, 34)
const CLEAR := 0.05
## A manga dele é grossa: sem isto a palma para antes do pano.
const CLOSER := 0.03
## Sobem de fora do quadro neste tempo.
const RISE := 0.28

var _grips: Array = []
var _time := 0.0
var _slip := 0.0


func setup(asset: String) -> bool:
	var rig := HunterRig.new()
	if not rig.load_character(asset):
		return false
	for side: String in ["Left", "Right"]:
		_grips.append(rig.mount(self, side, Vector3(0, -0.5, -0.4), Vector3.FORWARD, Vector3.UP, CLEAR, CURL))
	rig.release_source()
	# As mãos em 1ª pessoa ficam na camada 2, como as do equipamento.
	var fill := OmniLight3D.new()
	fill.light_color = Color("#c4d2e2")
	fill.light_energy = 0.4
	fill.omni_range = 1.0
	fill.light_cull_mask = 2
	add_child(fill)
	hide()
	return true


func start() -> void:
	_time = 0.0
	show()


func stop() -> void:
	hide()


## "left" é o tempo que falta para a captura terminar.
func tick(delta: float, creature: View, left: float) -> void:
	if not visible or creature.clips.skeleton == null:
		return
	_time += delta
	var up := smoothstep(0.0, RISE, _time)
	# No fim a força acaba e as mãos escorregam.
	_slip = 1.0 - smoothstep(0.0, 0.7, left)
	for grip in _grips:
		# De frente, a mão direita do jogador pega o braço esquerdo dele.
		var his: String = "Left" if grip.side == "Right" else "Right"
		var wrist := to_local(creature.bone_at(his + "Hand"))
		var elbow := to_local(creature.bone_at(his + "ForeArm"))
		var along := (elbow - wrist).normalized()
		var sign_side := 1.0 if grip.side == "Right" else -1.0
		var hold := wrist.lerp(elbow, 0.55 - 0.4 * _slip)
		var outward := (Vector3(sign_side, 0.1, 0.0)).slide(along).normalized()
		var shake := Vector3(sin(_time * 41.0 + sign_side), sin(_time * 37.0), 0) * 0.004 * up
		grip.anchor = (hold + shake).lerp(Vector3(0.3 * sign_side, -0.75, -0.25), 1.0 - up)
		grip.anchor -= outward * CLOSER * up
		grip.inward = -outward
		# Dedos por cima do braço, polegar para o lado do jogador.
		grip.across = -along
		grip.pose(self, 0.55 * _slip)
