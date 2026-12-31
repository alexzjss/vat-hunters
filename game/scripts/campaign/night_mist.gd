extends RefCounted

## A névoa que devolve: na caçada, quem sai do local perde a vista e o rumo e, sem
## perceber, anda de volta. Não corta, não teleporta e não fere. Serve a pé e de carro.

## Da borda do local até a névoa fechada, e daí até o rumo virar.
const FADE := 28.0
const DEEP := 12.0
## Alcance da vista com a névoa fechada.
const SIGHT := 2.0

var center := Vector3.ZERO
var radius := 100.0
var active := false
## Interiores montados longe do mapa ({center, radius}): lá dentro não há névoa.
var rooms: Array = []
var _turned := {}


func close(at: Vector3, reach: float) -> void:
	center = at
	radius = reach
	active = true
	_turned.clear()


func open() -> void:
	active = false
	_turned.clear()


func indoors(at: Vector3) -> bool:
	return rooms.any(func(room: Dictionary) -> bool: return at.distance_to(room.center) <= float(room.radius))


## 0 dentro do local, 1 com a vista fechada.
func density(at: Vector3) -> float:
	if not active or indoors(at):
		return 0.0
	return smoothstep(0.0, FADE, _outside(at))


## Vira quem está fundo na névoa e indo para fora. `heading` é para onde anda; devolve
## quanto girar em torno de Y (0 na maior parte do tempo).
func turn(who: int, at: Vector3, heading: Vector3) -> float:
	if not active or indoors(at):
		return 0.0
	var out := _outside(at)
	if out < FADE:
		_turned.erase(who)
		return 0.0
	if out < FADE + DEEP or heading.length_squared() < 0.0001 or _turned.has(who):
		return 0.0
	var home := (center - at) * Vector3(1, 0, 1)
	if heading.dot(home) >= 0.0:
		return 0.0
	_turned[who] = true
	return heading.signed_angle_to(home, Vector3.UP)


## Ninguém passa daqui, nem insistindo depois de virado.
func hold_in(at: Vector3) -> Vector3:
	var limit := radius + FADE + DEEP + 4.0
	var flat := (at - center) * Vector3(1, 0, 1)
	if not active or flat.length() <= limit or indoors(at):
		return at
	var held := center + flat.normalized() * limit
	return Vector3(held.x, at.y, held.z)


func _outside(at: Vector3) -> float:
	return Vector2(at.x - center.x, at.z - center.z).length() - radius


## O mundo abafado: corta os agudos do ambiente e dos efeitos conforme a densidade.
static func muffle(amount: float) -> void:
	for bus: StringName in [&"Ambience", &"SFX"]:
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		var filter: AudioEffectLowPassFilter
		for slot in range(AudioServer.get_bus_effect_count(index)):
			if AudioServer.get_bus_effect(index, slot) is AudioEffectLowPassFilter:
				filter = AudioServer.get_bus_effect(index, slot)
		if filter == null:
			if amount <= 0.0:
				continue
			filter = AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(index, filter)
		filter.cutoff_hz = lerpf(20000.0, 420.0, sqrt(clampf(amount, 0.0, 1.0)))
