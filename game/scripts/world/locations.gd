## Os lugares do mapa. Contrato da B1 com as outras seções: cada lugar é
## {id, name, center, radius, parking, region}, com `id` igual ao do case_catalog.gd.
## `areas` traz todas as áreas do lugar ({name, center, radius}): a Fazenda também abre
## na vila de São Brás do Vau.
## `parking` é um Transform3D com o carro de frente para o lugar (-Z).
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")
const STATION := "posto"

static var _all: Array[Dictionary] = []


static func all() -> Array[Dictionary]:
	if _all.is_empty() and World.ready():
		for entry: Dictionary in World.layout.places:
			var center := ground(entry.center[0], entry.center[1])
			var node := ground(entry.node[0], entry.node[1])
			# `area`: o círculo do caso, quando não é o do centro da planta.
			var area: Dictionary = entry.get("area", {"center": entry.center, "radius": entry.radius})
			var middle := ground(area.center[0], area.center[1])
			var toward := (center - node) * Vector3(1, 0, 1)
			# No posto o pátio é ao lado das bombas; nos casos, na entrada da área.
			var park := node + toward.normalized() * (toward.length() - 11.0 if entry.id == STATION else minf(toward.length() * 0.5, 55.0))
			if entry.has("park"):
				park = Vector3(entry.park[0], 0, entry.park[1])
			park.y = World.height_at(park.x, park.z)
			if entry.has("face"):
				toward = Vector3(entry.face[0], 0, entry.face[1])
			_all.append({"id": entry.id, "name": entry.name, "center": middle, "radius": float(area.radius),
				"areas": _areas(entry, middle, float(area.radius)), "parking": Transform3D(Basis.looking_at(toward.normalized()), park), "region": entry.region})
	return _all


static func _areas(entry: Dictionary, middle: Vector3, radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": entry.name, "center": middle, "radius": radius}]
	for extra: Dictionary in World.layout.reserved:
		if extra.get("case", "") == entry.id:
			out.append({"name": extra.name, "center": ground(extra.center[0], extra.center[1]), "radius": float(extra.radius)})
	return out


static func find(id: String) -> Dictionary:
	for place: Dictionary in all():
		if place.id == id:
			return place
	return {}


## O lugar em que o ponto está, ou {}.
static func at(point: Vector3) -> Dictionary:
	for place: Dictionary in all():
		for area: Dictionary in place.areas:
			if Vector2(point.x - area.center.x, point.z - area.center.z).length() < area.radius:
				return place
	return {}


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, World.height_at(x, z), z)
