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


static func drone() -> AudioStreamWAV:
	const RATE := 11025
	const LENGTH := RATE * 12
	var pcm := PackedByteArray()
	pcm.resize(LENGTH * 2)
	for i in range(LENGTH):
		var t := float(i) / RATE
		var swell := 0.65 + 0.20 * sin(TAU * t / 12.0) + 0.15 * cos(TAU * t / 6.0)
		var tone := 0.46 * sin(TAU * 49.0 * t) + 0.31 * sin(TAU * 55.25 * t) + 0.13 * sin(TAU * 98.0 * t)
		pcm.encode_s16(i * 2, roundi(tone * swell * 22000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = LENGTH
	stream.data = pcm
	return stream
