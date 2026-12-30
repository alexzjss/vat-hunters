extends RefCounted

## As três pastas de campanha no computador do anfitrião, mais o registro de quem joga
## como parceiro. Grava num arquivo temporário e troca, guardando a cópia anterior.

const State := preload("res://scripts/campaign/campaign_state.gd")
const SLOTS := 3
const RECORD := "parceiro"

static var folder := "user://campaigns"


static func path(slot: int) -> String:
	return folder.path_join("campanha_%d.dat" % (slot + 1))


static func write(slot: int, state: State) -> bool:
	state.saved_at = int(Time.get_unix_time_from_system())
	return _store(path(slot), state.to_dict())


## O arquivo, ou a cópia anterior se ele estiver estragado; null se não houver nenhum bom.
static func read(slot: int) -> State:
	for file: String in [path(slot), path(slot) + ".bak"]:
		var state: RefCounted = State.from_dict(_fetch(file))
		if state != null:
			return state
	return null


## Existe algo na pasta, mesmo que não dê para ler: nunca se cria por cima sem avisar.
static func occupied(slot: int) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")


static func erase(slot: int) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path(slot) + suffix):
			DirAccess.remove_absolute(path(slot) + suffix)


## A pasta mexida por último, ou -1.
static func latest() -> int:
	var best := -1
	var newest := -1
	for slot in range(SLOTS):
		var state := read(slot)
		if state != null and state.saved_at > newest:
			newest = state.saved_at
			best = slot
	return best


## O parceiro guarda o que venceu: casos e itens, para puxar para uma campanha dele.
static func record_win(case_id: String, items: Array[String]) -> void:
	var known := partner_record()
	if not case_id in known.solved:
		known.solved.append(case_id)
	for item in items:
		if not item in known.items:
			known.items.append(item)
	_store(folder.path_join(RECORD + ".dat"), known)


static func partner_record() -> Dictionary:
	var out := {"solved": [], "items": []}
	var data: Variant = _fetch(folder.path_join(RECORD + ".dat"))
	if data is Dictionary:
		for key: String in out:
			if data.get(key) is Array:
				out[key] = (data[key] as Array).filter(func(entry: Variant) -> bool: return entry is String)
	return out


static func _store(file: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var bytes := var_to_bytes(data)
	var out := FileAccess.open(file + ".tmp", FileAccess.WRITE)
	if out == null:
		return false
	out.store_string(bytes.hex_encode().sha256_text())
	out.store_buffer(bytes)
	out.close()
	# Confere o que chegou ao disco antes de trocar.
	if _fetch(file + ".tmp") == null:
		return false
	# Só um arquivo bom vira cópia: um estragado não apaga a cópia que ainda serve.
	if _fetch(file) != null:
		DirAccess.rename_absolute(file, file + ".bak")
	return DirAccess.rename_absolute(file + ".tmp", file) == OK


static func _fetch(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var bytes := FileAccess.get_file_as_bytes(file)
	if bytes.size() <= 64:
		return null
	var body := bytes.slice(64)
	if bytes.slice(0, 64).get_string_from_ascii() != body.hex_encode().sha256_text():
		return null
	return bytes_to_var(body)
