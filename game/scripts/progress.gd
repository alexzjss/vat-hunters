extends RefCounted

## Casos resolvidos neste computador: melhor tempo e menos quedas.

const PATH := "user://progress.cfg"
static var path := PATH


static func record(case_id: String, seconds: float, falls: int) -> void:
	var config := ConfigFile.new()
	config.load(path)
	var best: float = config.get_value(case_id, "best_seconds", 0.0)
	var fewest: int = config.get_value(case_id, "fewest_falls", -1)
	config.set_value(case_id, "solved", true)
	config.set_value(case_id, "best_seconds", seconds if best <= 0.0 else minf(best, seconds))
	config.set_value(case_id, "fewest_falls", falls if fewest < 0 else mini(fewest, falls))
	config.save(path)


## O que o quadro mostra de um caso; vazio enquanto não foi resolvido.
static func summary(case_id: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path) != OK or config.get_value(case_id, "solved", false) != true:
		return {}
	var entry := {}
	for key: String in ["best_seconds", "fewest_falls"]:
		entry[key] = config.get_value(case_id, key, 0)
	return entry


## Já fizeram esta viagem: nas próximas, a partida e a chegada são mais curtas.
static func travelled(case_id: String) -> bool:
	var config := ConfigFile.new()
	return config.load(path) == OK and config.get_value(case_id, "travelled", false) == true


static func mark_travelled(case_id: String) -> void:
	var config := ConfigFile.new()
	config.load(path)
	config.set_value(case_id, "travelled", true)
	config.save(path)


## A campanha não aproveita o progresso dos casos antigos.
static func erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func solved(case_id: String) -> bool:
	return not summary(case_id).is_empty()
