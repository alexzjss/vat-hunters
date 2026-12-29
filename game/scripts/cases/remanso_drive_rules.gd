## Regras da volta de carro do Caso 5, sem cena nem tela: direção semiguiada
## para o sul, a mulher que toma o volante e a resistência diante do casarão.
## Os números são de protótipo e ainda não foram calibrados em partida.
extends RefCounted

enum Stage { DRIVING, HAUNTED, RESIST, ESCAPED, TAKEN }
enum Step { WHEEL, RADIO, MIRROR, DOOR }

const START_Z := -163.0
## Onde ela surge no banco ao lado e onde o carro para sozinho.
const APPEARS_Z := -104.0
const STOP_Z := 17.0
const MAX_SPEED := 11.0
## No transe o carro não anda menos que isto.
const TRANCE_SPEED := 7.0
const ACCELERATION := 4.5
const BRAKING := 9.0
const STEER_SPEED := 2.6
const LANE_LIMIT := 2.9
const RESIST_SECONDS := 32.0
const WHEEL_SECONDS := 3.0
const DOOR_BLOWS := 3
## Falas por distância percorrida depois que ela surge.
const LINES := [
	[0.0, "Você voltou para me buscar."],
	[24.0, "Está tão frio lá fora. Me leva para casa."],
	[52.0, "As meninas já devem estar dormindo."],
	[80.0, "Ele disse que ia embora. Você não vai, vai?"],
	[104.0, "Fica comigo. Só esta noite."],
]

var stage := Stage.DRIVING
var x := 0.0
var z := START_Z
var speed := 0.0
## Lado para onde ela puxa o volante (-1 ou 1) enquanto se resiste.
var pull := 1.0
var step := Step.WHEEL
var wheel_time := 0.0
var door_blows := 0
var will := RESIST_SECONDS
var bumped := false
var line := ""


## Quanto ela já domina o carro, de 0 a 1.
func grip() -> float:
	if stage == Stage.DRIVING:
		return 0.0
	return clampf((z - APPEARS_Z) / (STOP_Z - APPEARS_Z), 0.0, 1.0)


func running() -> bool:
	return stage != Stage.ESCAPED and stage != Stage.TAKEN


## throttle e brake de 0 a 1; steer de -1 (esquerda) a 1 (direita).
func advance(delta: float, throttle: float, brake: float, steer: float) -> void:
	bumped = false
	match stage:
		Stage.DRIVING, Stage.HAUNTED:
			_drive(delta, throttle, brake, steer)
		Stage.RESIST:
			will -= delta
			# Segurar o volante é virar contra o puxão.
			if step == Step.WHEEL:
				wheel_time = maxf(0.0, wheel_time + (delta if steer * pull < -0.5 else -delta * 0.5))
				if wheel_time >= WHEEL_SECONDS:
					step = Step.RADIO
			if will <= 0.0:
				stage = Stage.TAKEN


func _drive(delta: float, throttle: float, brake: float, steer: float) -> void:
	var hold := grip()
	if throttle > 0.0:
		speed = minf(MAX_SPEED, speed + ACCELERATION * throttle * delta)
	else:
		speed = maxf(0.0, speed - 1.5 * delta)
	speed = maxf(0.0, speed - BRAKING * brake * (1.0 - hold) * delta)
	if stage == Stage.HAUNTED:
		speed = move_toward(speed, maxf(speed, TRANCE_SPEED), ACCELERATION * 1.5 * delta)
		# Freia sozinho para parar diante do casarão.
		var room := STOP_Z - z
		speed = minf(speed, sqrt(maxf(0.0, 2.0 * 3.0 * room)) + 0.6)
	# Indo para o sul, a direita do motorista é -x.
	var drift := sin(z * 0.11) * 0.55 * (0.35 + hold)
	x += (-steer * STEER_SPEED * (1.0 - hold * 0.6) + drift) * delta * clampf(speed / 4.0, 0.0, 1.0)
	if absf(x) > LANE_LIMIT:
		x = clampf(x, -LANE_LIMIT, LANE_LIMIT)
		bumped = speed > 3.0
		speed = minf(speed, 4.0)
	z = minf(STOP_Z, z + speed * delta)
	if stage == Stage.DRIVING and z >= APPEARS_Z:
		stage = Stage.HAUNTED
	if stage == Stage.HAUNTED:
		for entry: Array in LINES:
			if z - APPEARS_Z >= entry[0]:
				line = entry[1]
		if z >= STOP_Z - 0.05:
			z = STOP_Z
			speed = 0.0
			stage = Stage.RESIST
			pull = 1.0 if x >= 0.0 else -1.0
			line = "Chegamos. Entra comigo."


## Desligar o rádio, virar o retrovisor ou bater na porta.
func use(target: Step) -> bool:
	if stage != Stage.RESIST or target != step or step == Step.WHEEL:
		return false
	if step == Step.DOOR:
		door_blows += 1
		if door_blows >= DOOR_BLOWS:
			stage = Stage.ESCAPED
			line = ""
		return true
	step = (step + 1) as Step
	return true
