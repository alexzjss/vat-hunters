extends RefCounted

const BUS_LAYOUT := preload("res://default_bus_layout.tres")
const BUSES := [&"Master", &"Music", &"Ambience", &"SFX", &"Ghost", &"Voice", &"UI"]
const SETTINGS_PATH := "user://audio_settings.cfg"
static var settings_path := SETTINGS_PATH


static func ensure_buses() -> void:
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.set_bus_layout(BUS_LAYOUT)
			return


static func set_bus_linear(bus_name: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var level := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, level)))
	AudioServer.set_bus_mute(index, level == 0.0)


static func get_bus_linear(bus_name: StringName) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1 or AudioServer.is_bus_mute(index):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(index))


static func load_settings() -> void:
	ensure_buses()
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	for bus: StringName in BUSES:
		var level: Variant = config.get_value("volume", bus, null) if config.has_section_key("volume", bus) else null
		if (level is float or level is int) and is_finite(float(level)):
			set_bus_linear(bus, float(level))


static func save_settings(bus: StringName, level: float) -> Error:
	var config := ConfigFile.new()
	if FileAccess.file_exists(settings_path):
		var loaded := config.load(settings_path)
		if loaded != OK:
			return loaded
	config.set_value("volume", bus, level)
	return config.save(settings_path)


static func clip(path: String) -> AudioStreamOggVorbis:
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var imported := ResourceLoader.load(path) as AudioStreamOggVorbis
		if imported != null:
			return imported
	if has_source:
		return AudioStreamOggVorbis.load_from_file(path)
	return null


static func spatial(parent: Node3D, clip: AudioStream, volume: float, reach: float, at := Vector3.ZERO,
		bus: StringName = &"SFX", max_db: float = 0.0, unit_size_override: float = -1.0) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = clip
	source.position = at
	source.volume_db = volume
	source.max_distance = reach
	source.unit_size = unit_size_override if unit_size_override > 0.0 else reach * 0.23
	source.bus = bus
	source.max_db = max_db
	parent.add_child(source)
	return source


static func loop(clip: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	if clip == null:
		return null
	var stream := clip.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	return stream


static func drone() -> AudioStreamWAV:
	const RATE := 22050
	const LENGTH := RATE * 12
	var pcm := PackedByteArray()
	pcm.resize(LENGTH * 2)
	for i in range(LENGTH):
		var t := float(i) / RATE
		var swell := 0.65 + 0.20 * sin(TAU * t / 12.0) + 0.15 * cos(TAU * t / 6.0)
		var tone := 0.28 * sin(TAU * 49.0 * t) + 0.20 * sin(TAU * 98.0 * t)
		tone += 0.23 * sin(TAU * 147.0 * t - 0.5) + 0.19 * sin(TAU * 196.0 * t + 0.8)
		tone += 0.14 * sin(TAU * 245.0 * t - 1.0) + 0.12 * sin(TAU * 294.0 * t + 0.3)
		pcm.encode_s16(i * 2, roundi(tone * swell * 22000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = LENGTH
	stream.data = pcm
	return stream
