extends RefCounted

## Casos resolvidos neste computador, com o melhor tempo e o menor número de quedas.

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


static func solved(case_id: String) -> bool:
	var config := ConfigFile.new()
	return config.load(path) == OK and config.get_value(case_id, "solved", false) == true
