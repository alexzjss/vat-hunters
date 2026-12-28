extends RefCounted
## Fontes OFL dos documentos e das lápides; funcionam sem o cache de importação.

const DIR := "res://assets/fonts/%s.woff2"

static var _faces: Dictionary = {}


static func face(name: String) -> Font:
	if not _faces.has(name):
		_faces[name] = _load(DIR % name)
	return _faces[name]


static func _load(path: String) -> Font:
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var imported := ResourceLoader.load(path) as Font
		if imported != null:
			return imported
	var file := FontFile.new()
	if has_source and file.load_dynamic_font(path) == OK:
		return file
	return ThemeDB.fallback_font
