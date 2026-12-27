extends RefCounted


static func clip(path: String) -> AudioStreamOggVorbis:
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var imported := ResourceLoader.load(path) as AudioStreamOggVorbis
		if imported != null:
			return imported
	if has_source:
		return AudioStreamOggVorbis.load_from_file(path)
	return null


static func spatial(parent: Node3D, clip: AudioStream, volume: float, reach: float, at := Vector3.ZERO) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = clip
	source.position = at
	source.volume_db = volume
	source.max_distance = reach
	source.unit_size = reach * 0.23
	parent.add_child(source)
	return source


static func loop(clip: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	if clip == null:
		return null
	var stream := clip.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	return stream
