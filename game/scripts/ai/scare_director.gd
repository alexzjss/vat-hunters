## Ritmo dos sustos: quanto ela pode ser vista, quando calar e o que ainda não foi
## usado. Não sabe nada de cena; só decide se é hora e do quê.
extends RefCounted

const Profile := preload("res://scripts/ai/creature_profile.gd")

## Passado este tempo sem aparecer, mostrar-se vira prioridade.
const SEEN_EVERY := 60.0

var profile: Profile
var rng := RandomNumberGenerator.new()
var seen_goal := 7
var seen := 0
var seen_in_act := 0
var silence_left := 0.0
var gap_left := 20.0
## Sustos desta noite, e das anteriores: id -> lugares onde já aconteceu.
var used: Array[StringName] = []
var past: Dictionary = {}
var _places: Dictionary = {}
var _behind := false
## Tentativas seguidas que ninguém notou ou que a cena desfez.
var misses := 0
## Registro para depuração e testes: {at, id, seen, strong}.
var log_lines: Array[Dictionary] = []
var clock := 0.0
var act_clock := 0.0


func begin(of: Profile, seed_value: int, history: Dictionary) -> void:
	profile = of
	rng.seed = seed_value
	past = history.duplicate(true)
	_places.clear()
	used.clear()
	log_lines.clear()
	clock = 0.0
	act_clock = 0.0
	seen = 0
	seen_in_act = 0
	misses = 0
	seen_goal = rng.randi_range(profile.seen_min, profile.seen_max)
	silence_left = 0.0
	gap_left = rng.randf_range(profile.sign_gap.x, profile.sign_gap.y)


func tick(delta: float) -> void:
	clock += delta
	act_clock += delta
	silence_left = maxf(0.0, silence_left - delta)
	gap_left -= delta


func act_changed() -> void:
	seen_in_act = 0
	act_clock = 0.0


## Silêncio garantido: nada acontece, nem sinal.
func quiet() -> bool:
	return silence_left > 0.0


func ready() -> bool:
	return not quiet() and gap_left <= 0.0


## Ainda cabe uma aparição neste ato?
func may_be_seen(act: int) -> bool:
	return seen < _ceiling(act) and seen_in_act < profile.seen_per_act[act - 1]


## Os últimos atos têm aparições reservadas: ninguém gasta a noite no começo.
func _ceiling(act: int) -> int:
	return seen_goal - 2 * (3 - act)


## Candidatos em ordem sorteada, os mais adequados ao humor primeiro.
func choices(situation: StringName, act: int, mood: Profile.Mood) -> Array[Dictionary]:
	var taste: Dictionary = profile.taste[mood]
	var list: Array[Dictionary] = []
	# Atrasada nas aparições, aceita qualquer uma que a cena permita.
	var late := seen < _ceiling(act) and act_clock > SEEN_EVERY * (seen_in_act + 1) and situation != &"hiding"
	_behind = late
	for scare in profile.scares:
		if scare.id in used or not act in scare.acts:
			continue
		# Falhou em ser vista: o próximo é algo que se percebe sem olhar para ela.
		var plain: bool = misses > 0 and not scare.seen
		if not situation in scare.when and (&"hiding" in scare.when or situation == &"hiding" or not (late and scare.seen or plain)):
			continue
		# E não gasta o silêncio longo com algo em que ninguém a vê.
		if late and scare.strong and not scare.seen:
			continue
		if scare.seen and (not may_be_seen(act) or taste.seen <= 0.0):
			continue
		var weight: float = taste.seen if scare.seen else (taste.props if scare.props else taste.sign)
		if scare.seen and late:
			weight *= 50.0
		if plain:
			weight *= 5000.0
		# Um susto de outra noite pode voltar mudado, mas perde a vez para um novo.
		if past.has(String(scare.id)):
			weight *= 0.3
		# rng^(1/peso): sorteio sem repetição com pesos.
		list.append(scare.merged({"draw": pow(rng.randf(), 1.0 / maxf(weight, 0.01))}))
	list.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return one.draw > two.draw)
	return list


## Um susto já visto em outra noite não pode voltar ao mesmo lugar.
func fresh_place(scare: StringName, place: Vector3) -> bool:
	for old: Array in past.get(String(scare), []):
		if Vector2(old[0] - place.x, old[1] - place.z).length() < 4.0:
			return false
	return true


## O susto não aconteceu para ninguém: não gasta nada, e tenta outro logo.
func missed(wait: float) -> void:
	misses += 1
	gap_left = wait


func done(scare: Dictionary, place: Vector3) -> void:
	misses = 0
	if scare.id != &"hunt" and scare.id != &"bluff":
		used.append(scare.id)
	(_places.get_or_add(String(scare.id), []) as Array).append([snappedf(place.x, 0.1), snappedf(place.z, 0.1)])
	log_lines.append({"at": clock, "id": scare.id, "seen": scare.seen, "strong": scare.strong})
	if scare.seen:
		seen += 1
		seen_in_act += 1
	gap_left = rng.randf_range(profile.sign_gap.x, profile.sign_gap.y) * (0.5 if _behind and not scare.seen else 1.0)
	if scare.strong:
		hush()


func hush() -> void:
	silence_left = rng.randf_range(profile.silence.x, profile.silence.y)
	gap_left = maxf(gap_left, silence_left + rng.randf_range(2.0, 25.0))


## Lugares de todas as noites, para a próxima.
func history() -> Dictionary:
	var all := past.duplicate(true)
	for id: String in _places:
		(all.get_or_add(id, []) as Array).append_array(_places[id])
	return all
