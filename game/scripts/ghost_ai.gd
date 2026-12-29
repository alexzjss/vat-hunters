## Cérebro do fantasma. Só o anfitrião executa; os clientes recebem pose e visibilidade.
extends RefCounted

## HIDDEN ronda as coberturas sem ser visto, PEEK espia de uma delas e CHARGE investe.
enum State { HIDDEN, PEEK, CHARGE }
## DORMANT: sem pistas, só sinais (sussurros); nunca se mostra por conta própria.
## HUNT: já fere, mas só em emboscadas e pelas costas, com intervalos longos.
enum Phase { EARLY, MID, LATE, DORMANT, HUNT }
enum Cue { NONE, WHISPER, CHARGE, SCARE }

## Quinas, vãos de porta e beira do bosque: os únicos pontos em que ele espia.
const COVER: Array[Dictionary] = [
	{"kind": &"corner", "at": Vector3(-12.9, 0, 5.4)},
	{"kind": &"corner", "at": Vector3(-3.1, 0, 5.4)},
	{"kind": &"corner", "at": Vector3(-12.9, 0, -3.4)},
	{"kind": &"corner", "at": Vector3(-3.1, 0, -3.4)},
	{"kind": &"door", "at": Vector3(-8.7, 0, 4.4)},
	{"kind": &"corner", "at": Vector3(5.1, 0, -4.1)},
	{"kind": &"corner", "at": Vector3(14.9, 0, -4.1)},
	{"kind": &"corner", "at": Vector3(5.1, 0, -11.9)},
	{"kind": &"corner", "at": Vector3(14.9, 0, -11.9)},
	{"kind": &"door", "at": Vector3(9.0, 0, -5.1)},
	{"kind": &"door", "at": Vector3(23.4, 0, 15.2)},
	{"kind": &"corner", "at": Vector3(21.3, 0, 16.3)},
	{"kind": &"door", "at": Vector3(23.3, 0, -11.2)},
	{"kind": &"corner", "at": Vector3(21.2, 0, -10.2)},
	{"kind": &"corner", "at": Vector3(-4.6, 0, 18.9)},
	{"kind": &"tree", "at": Vector3(-19, 0, -8)},
	{"kind": &"tree", "at": Vector3(-19, 0, 8)},
	{"kind": &"tree", "at": Vector3(-19, 0, 19)},
	{"kind": &"tree", "at": Vector3(19, 0, -3)},
	{"kind": &"tree", "at": Vector3(19, 0, 4)},
	{"kind": &"tree", "at": Vector3(-6, 0, -17.5)},
	{"kind": &"tree", "at": Vector3(4, 0, -17.5)},
	{"kind": &"tree", "at": Vector3(-11, 0, 25.5)},
	{"kind": &"tree", "at": Vector3(8, 0, 25.5)},
	{"kind": &"tree", "at": Vector3(-31, 0, -31)},
]
## Por fase: pausas e distâncias em segundos e metros. "flank" = 1 investida pelas costas a cada N aparições.
const PHASES: Array[Dictionary] = [
	{"hide": Vector2(22, 38), "near": 12.0, "far": 26.0, "peek": 3.0, "tolerance": 0.4, "flee": 10.0,
		"ambush": 0.0, "flank": 0, "flank_at": 0.0, "charge": 1.5, "speed": 2.3, "rest": 20.0, "whisper": Vector2(9, 16)},
	{"hide": Vector2(9, 15), "near": 7.0, "far": 18.0, "peek": 5.0, "tolerance": 0.4, "flee": 2.0,
		"ambush": 6.0, "flank": 3, "flank_at": 4.5, "charge": 1.8, "speed": 3.0, "rest": 12.0, "whisper": Vector2(7, 12)},
	{"hide": Vector2(3, 6), "near": 5.0, "far": 16.0, "peek": 2.0, "tolerance": 1.2, "flee": 0.0,
		"ambush": 8.0, "flank": 2, "flank_at": 3.2, "charge": 4.5, "speed": 3.6, "rest": 5.0, "whisper": Vector2(4, 8)},
	{"hide": Vector2(22, 38), "near": 12.0, "far": 26.0, "peek": 3.0, "tolerance": 0.4, "flee": 10.0,
		"ambush": 0.0, "flank": 0, "flank_at": 0.0, "charge": 1.5, "speed": 2.3, "rest": 20.0, "whisper": Vector2(18, 30)},
	{"hide": Vector2(16, 26), "near": 6.0, "far": 18.0, "peek": 4.0, "tolerance": 0.4, "flee": 2.0,
		"ambush": 6.0, "flank": 3, "flank_at": 4.5, "charge": 3.5, "speed": 2.8, "rest": 30.0, "whisper": Vector2(6, 11)},
]
const LIGHT_LURE := 1.4
const CREEP_SPEED := 2.5
const LAIR_DISTANCE := 5.0
const SCARE_WINDUP := 0.7
const RETRY := 1.0
## Sentidos. Até onde percebe um caçador sem ouvir nada: com e sem lanterna.
const PERCEIVE_LIT := 28.0
const PERCEIVE_DARK := 10.0
## Barulho chama: peso na escolha da presa, memória do som e passo até ele.
const HEARD_LURE := 0.6
const HEARD_MEMORY := 8.0
const HEARD_SPEED := 3.5
## Sal e ferro, de leve: menos preferência e um pouco mais de distância.
const WARD_AVERSION := 1.25
const WARD_SPACE := 3.0
## Necessidade: defender os lugares da própria história.
const GUARD_RADIUS := 6.0
const GUARD_LURE := 0.5
## Raiva no máximo (todas as provas) encurta as pausas até esta fração.
const ANGRY_PAUSE := 0.75
## Entre quantos esconderijos mais próximos ele escolhe onde espiar.
const NEAR_CHOICES := 2

var state := State.HIDDEN
var phase := Phase.EARLY
var cue := Cue.NONE
var timer: float = PHASES[Phase.EARLY].hide.x
var whisper_left: float = PHASES[Phase.EARLY].whisper.x
var windup := 0.0
var lunging := false
var attack_enabled := false
var seen_for := 0.0
var appearances := 0
var spot_kind := &""
var focus := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var cover: Array[Dictionary] = COVER
var guarded: Array[Vector3] = []
## Lugar para onde o rastro volta entre uma aparição e outra; INF quando não há.
var home := Vector3.INF
var anger := 0.0
var heard_at := Vector3.ZERO
var heard_left := 0.0
var return_left := 0.0


func shown() -> bool:
	return state != State.HIDDEN


func vanish(rest := 0.0) -> void:
	var pause: Vector2 = PHASES[phase].hide
	attack_enabled = false
	state = State.HIDDEN
	timer = rest if rest > 0.0 else rng.randf_range(pause.x, pause.y) * lerpf(1.0, ANGRY_PAUSE, anger)
	return_left = timer * 0.5
	seen_for = 0.0


## Um barulho (tiro, corrida) ouvido de onde ele está.
func hear(from: Vector3, at: Vector3, radius: float) -> void:
	if _flat_distance(from, at) <= radius:
		heard_at = at
		heard_left = HEARD_MEMORY


func strike() -> void:
	vanish(PHASES[phase].rest)


func scare() -> void:
	attack_enabled = false
	_begin_charge()


func charge() -> void:
	attack_enabled = true
	_begin_charge()


func _begin_charge() -> void:
	state = State.CHARGE
	timer = PHASES[phase].charge
	windup = 0.0
	cue = Cue.CHARGE


func _escalate() -> void:
	if phase == Phase.LATE or phase == Phase.HUNT:
		charge()
	else:
		scare()


## Cada presa é {"at": pés, "ahead": para onde o corpo aponta, "lit": lanterna acesa, "sees": vê o fantasma}
## e, opcionalmente, "noise": alcance do barulho que faz, e "warded": carrega sal ou ferro.
## "sightline" recebe os pés da presa e um ponto e diz se há linha livre entre eles.
## Devolve a nova posição do fantasma, ainda sem ajuste ao relevo.
func advance(delta: float, at: Vector3, stage: Phase, preys: Array[Dictionary], sightline: Callable) -> Vector3:
	cue = Cue.NONE
	if stage != phase:
		phase = stage
		if state == State.HIDDEN:
			timer = minf(timer, PHASES[phase].hide.y)
		whisper_left = minf(whisper_left, PHASES[phase].whisper.y)
	if preys.is_empty():
		if shown():
			vanish()
		return at
	var rules := PHASES[phase]
	var target := preys[0]
	var best := INF
	var gap := INF
	var seen := false
	var perceived := false
	var trespass := false
	heard_left = maxf(0.0, heard_left - delta)
	return_left = maxf(0.0, return_left - delta)
	for prey in preys:
		var distance := _flat_distance(prey.at, at)
		gap = minf(gap, distance)
		seen = seen or prey.sees
		var weighed := distance / (LIGHT_LURE if prey.lit else 1.0)
		if float(prey.get("noise", 0.0)) >= distance and float(prey.get("noise", 0.0)) > 0.0:
			hear(at, prey.at, prey.noise)
			weighed *= HEARD_LURE
			perceived = true
		if distance <= (PERCEIVE_LIT if prey.lit else PERCEIVE_DARK):
			perceived = true
		if prey.get("warded", false):
			weighed *= WARD_AVERSION
		if guarded.any(func(place: Vector3) -> bool: return _flat_distance(place, prey.at) <= GUARD_RADIUS):
			weighed *= GUARD_LURE
			trespass = true
		if weighed < best:
			target = prey
			best = weighed
	focus = target.at
	timer -= delta
	match state:
		State.HIDDEN:
			if phase == Phase.DORMANT:
				timer = maxf(timer, RETRY)
			elif trespass:
				# Invadiram um lugar dele: a paciência acaba no dobro da velocidade.
				timer -= delta
			if timer <= 0.0:
				return _appear(at, target, preys, sightline)
			whisper_left -= delta
			if whisper_left <= 0.0:
				whisper_left = rng.randf_range(rules.whisper.x, rules.whisper.y)
				cue = Cue.WHISPER
			if heard_left > 0.0:
				return at.move_toward(_lair(at, {"at": heard_at}, preys), HEARD_SPEED * delta)
			if home.is_finite() and (return_left > 0.0 or not perceived):
				return at.move_toward(Vector3(home.x, at.y, home.z), CREEP_SPEED * delta)
			return at.move_toward(_lair(at, target, preys), CREEP_SPEED * delta)
		State.PEEK:
			var lies_in_wait: bool = phase == Phase.LATE or spot_kind != &"corner"
			if lies_in_wait and gap <= rules.ambush:
				_escalate()
			elif gap <= rules.flee:
				vanish()
			else:
				if seen:
					seen_for += delta
				if seen_for >= rules.tolerance or timer <= 0.0:
					if phase == Phase.LATE:
						_escalate()
					else:
						vanish()
		State.CHARGE:
			if windup > 0.0 or lunging:
				windup -= delta
				timer += delta
			elif timer <= 0.0:
				vanish()
			elif not attack_enabled:
				# Susto sem investida: corta de lado e mantém distância em vez de correr
				# direto para cima do jogador antes da fase agressiva.
				var offset := Vector3(at.x - target.at.x, 0, at.z - target.at.z)
				if offset.is_zero_approx():
					offset = Vector3.RIGHT
				var radial := offset.normalized()
				var tangent := radial.cross(Vector3.UP).normalized()
				var orbit_at := Vector3(target.at.x, at.y, target.at.z) + radial * 6.0 + tangent * 2.0
				return at.move_toward(orbit_at, rules.speed * delta)
			else:
				return at.move_toward(Vector3(target.at.x, at.y, target.at.z), rules.speed * delta)
	return at


func _appear(at: Vector3, target: Dictionary, preys: Array[Dictionary], sightline: Callable) -> Vector3:
	var rules := PHASES[phase]
	appearances += 1
	seen_for = 0.0
	if rules.flank > 0 and appearances % int(rules.flank) == 0:
		for turn: float in [0.0, 0.6, -0.6]:
			var behind: Vector3 = target.at - (target.ahead as Vector3).rotated(Vector3.UP, turn) * rules.flank_at
			if sightline.call(target.at, behind):
				_escalate()
				windup = SCARE_WINDUP
				cue = Cue.SCARE
				return behind
	var near: float = rules.near + (WARD_SPACE if target.get("warded", false) else 0.0)
	var peripheral: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for spot in cover:
		var offset: Vector3 = spot.at - target.at
		offset.y = 0.0
		var distance := offset.length()
		if distance < near or distance > rules.far or not sightline.call(target.at, spot.at):
			continue
		if preys.any(func(prey: Dictionary) -> bool: return _flat_distance(prey.at, spot.at) <= maxf(rules.flee, rules.ambush)):
			continue
		var facing: float = (target.ahead as Vector3).dot(offset.normalized())
		(peripheral if facing > 0.25 and facing < 0.85 else others).append(spot)
	var choices := peripheral if not peripheral.is_empty() else others
	if choices.is_empty():
		timer = RETRY
		return at
	# Ele surge perto de onde o rastro parou: quem lê as pegadas antecipa o lugar.
	choices.sort_custom(func(one: Dictionary, two: Dictionary) -> bool:
		return _flat_distance(one.at, at) < _flat_distance(two.at, at))
	var chosen := choices[rng.randi_range(0, mini(NEAR_CHOICES, choices.size()) - 1)]
	state = State.PEEK
	timer = rules.peek
	spot_kind = chosen.kind
	return chosen.at


func _lair(at: Vector3, target: Dictionary, preys: Array[Dictionary]) -> Vector3:
	var lair := at
	var best := INF
	for spot in cover:
		var distance := _flat_distance(target.at, spot.at)
		if distance < best and not preys.any(func(prey: Dictionary) -> bool: return _flat_distance(prey.at, spot.at) < LAIR_DISTANCE):
			lair = Vector3(spot.at.x, at.y, spot.at.z)
			best = distance
	return lair


func _flat_distance(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()
