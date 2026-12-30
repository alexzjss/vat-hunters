extends Node3D

## O corpo da névoa que devolve, em volta de quem está nela: véus que passam perto e, no
## lugar dos sons do mundo, a própria respiração.

const MistShader := preload("res://shaders/weather_mist.gdshader")
const VEILS := 9
const NEAR := 5.5
const FAR := 9.5
const RATE := 22050

var _veils: Array[MeshInstance3D] = []
var _homes: Array[Vector3] = []
var _breath: AudioStreamPlayer
var _clock := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(VEILS):
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(10.0, 15.0), rng.randf_range(6.0, 8.5))
		var skin := ShaderMaterial.new()
		skin.shader = MistShader
		skin.set_shader_parameter(&"seed", rng.randf() * 20.0)
		skin.set_shader_parameter(&"strength", 0.0)
		var veil := MeshInstance3D.new()
		veil.mesh = quad
		veil.material_override = skin
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.hide()
		add_child(veil)
		_veils.append(veil)
		_homes.append(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / VEILS) * rng.randf_range(NEAR, FAR) + Vector3.UP * rng.randf_range(0.8, 3.0))
	_breath = AudioStreamPlayer.new()
	_breath.stream = _make_breath()
	# Fora dos canais que a névoa abafa.
	_breath.bus = &"Voice"
	_breath.volume_db = -60.0
	add_child(_breath)


## `amount`: a densidade onde a pessoa está; `tint`: a cor da névoa desta hora.
func follow(at: Vector3, amount: float, tint: Color, delta: float) -> void:
	_clock += delta
	global_position = at
	for i in range(_veils.size()):
		_veils[i].visible = amount > 0.02
		if amount <= 0.02:
			continue
		# Giram devagar em volta: dão rumo nenhum.
		_veils[i].position = _homes[i].rotated(Vector3.UP, _clock * (0.05 + 0.012 * i))
		var skin := _veils[i].material_override as ShaderMaterial
		skin.set_shader_parameter(&"strength", 1.1 * amount)
		skin.set_shader_parameter(&"tint", tint.lightened(0.07 + 0.035 * (i % 4)))
	var loud := lerpf(-60.0, -13.0, smoothstep(0.35, 0.95, amount))
	_breath.volume_db = move_toward(_breath.volume_db, loud, delta * 40.0)
	if _breath.volume_db > -55.0 and not _breath.playing:
		_breath.play()
	elif _breath.volume_db <= -55.0 and _breath.playing:
		_breath.stop()


## Inspira e expira em 4,4 s: ruído filtrado, mais agudo para dentro e mais grave para fora.
static func _make_breath() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var length := int(RATE * 4.4)
	var pcm := PackedByteArray()
	pcm.resize(length * 2)
	var low := 0.0
	var band := 0.0
	for i in range(length):
		var t := float(i) / RATE
		var drawing := t < 2.0
		var part := t / 1.5 if drawing else (t - 2.0) / 1.9
		var level := pow(sin(clampf(part, 0.0, 1.0) * PI), 1.6) * (0.55 if drawing else 0.8)
		var cut := 0.30 if drawing else 0.16
		low += cut * (rng.randf_range(-1.0, 1.0) - low - 0.55 * band)
		band += cut * low
		pcm.encode_s16(i * 2, clampi(roundi(low * level * 15000.0), -32000, 32000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = length
	stream.data = pcm
	return stream
