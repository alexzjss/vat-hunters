extends RefCounted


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
	var stream := clip.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	return stream
