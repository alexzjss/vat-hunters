## Leitor EMF como rastreador. Lê pontos "emf" (marcas da criatura) e "noise"
## (fiação, rádio, gerador, motor), que se desligam. Só leitura local.
extends RefCounted

const REACH := 12.0
const PRESENCE := 10.0

var key := "emf"
var case: Node


## {level: 0 a 5, noise: bool}. O ruído tem zumbido próprio; a marca estala.
func reading(origin: Vector3, direction: Vector3) -> Dictionary:
	var best := 0.0
	var noise := false
	for id: String in case.points:
		var point: Dictionary = case.points[id]
		if not point.kind in ["emf", "noise"] or not case.enabled(id) or (point.kind == "noise" and not case.lit.get(id, true)):
			continue
		var offset: Vector3 = case.spot(id) - origin
		var distance := offset.length()
		if distance > REACH:
			continue
		var facing := 1.0 if distance < 0.6 else smoothstep(0.35, 0.985, direction.dot(offset / distance))
		var level: float = (1.0 - distance / REACH) * (0.25 + 0.75 * facing) * point.get("strength", 1.0)
		if level > best:
			best = level
			noise = point.kind == "noise"
	# À noite sente a criatura, mas sem apontar de onde.
	if case.night and case.creature_at.is_finite():
		var near: float = 1.0 - origin.distance_to(case.creature_at) / PRESENCE
		if near > best:
			best = near
			noise = false
	# O humor dela treme no ponteiro: quanto mais irritada, mais ele salta.
	var unrest: int = [0, 1, 2, 1][clampi(case.creature_mood, 0, 3)] if case.night and best > 0.03 and not noise else 0
	return {"level": clampi(ceili(best * 5.6), 0, 5) if best > 0.03 else 0, "noise": noise, "unrest": unrest}


func save() -> Dictionary:
	return {}


func restore(_state: Dictionary) -> void:
	pass
