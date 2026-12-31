extends CanvasLayer

## O que sai do rádio PX: chiado, murmúrio sem palavras e legenda. Uma fila: nada se
## atropela. Cada fala tem uma chave, pronta para a gravação do Alex.

const Audio := preload("res://scripts/case_audio.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

## Gravações, quando existirem: <pasta>/<caso>_<transmissão>_<fala>.ogg
const VOICES := "res://assets/audio/voice/radio/"
const GAP := 0.7
const RATE := 22050

signal finished

var speaking := false
var _queue: Array[Dictionary] = []
var _left := 0.0
var _rest := 0.0
var _glitch := 0.0
var _subtitle: Label
var _static: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _murmur: AudioStreamWAV
## A segunda voz de um chamado: som e legenda próprios, mais baixos.
var _under: AudioStreamPlayer
var _under_text: Label
var _under_wait := 0.0
var _under_left := 0.0
var _under_line := ""


func _ready() -> void:
	layer = 6
	_subtitle = Sign.text(Control.new(), "", 22)
	var holder := _subtitle.get_parent() as Control
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_subtitle.offset_left = 160
	_subtitle.offset_right = -160
	_subtitle.offset_top = -190
	_subtitle.offset_bottom = -110
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	_subtitle.add_theme_constant_override("outline_size", 8)
	Audio.ensure_buses()
	_static = AudioStreamPlayer.new()
	_static.stream = Audio.loop(Audio.clip("res://assets/audio/radio_am.ogg"))
	_static.bus = &"Voice"
	_static.volume_db = -60.0
	add_child(_static)
	if _static.stream != null:
		_static.play()
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"Voice"
	_voice.volume_db = -12.0
	add_child(_voice)
	_under = AudioStreamPlayer.new()
	_under.bus = &"Voice"
	_under.volume_db = -24.0
	add_child(_under)
	_under_text = Sign.text(holder, "", 16, Color(1, 1, 1, 0.45))
	_under_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_under_text.offset_top = -100
	_under_text.offset_bottom = -72
	_under_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_under_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_under_text.add_theme_constant_override("outline_size", 6)


## Uma transmissão do chamado de um caso.
func play_call(case_id: String, index: int, again := false) -> void:
	var lines := CallBook.broadcast(case_id, index, again)
	var caller := CallBook.caller(case_id)
	var under := CallBook.under(case_id, again)
	for i in range(lines.size()):
		say(caller, lines[i], VOICES + "%s_%s%d_%d.ogg" % [case_id, "volta_" if again else "", index, i], hash(caller))
		if not under.is_empty() and i == mini(int(under.get("during", 0)), lines.size() - 1):
			_queue.back().under = {"line": under.line, "at": under.get("at", 0.8), "voice": VOICES + case_id + "_fundo.ogg"}


## Qualquer fala. `who` vazio é pensamento: só a legenda, sem rádio.
func say(who: String, line: String, voice := "", pitch_seed := 0) -> void:
	_queue.append({"who": who, "line": line, "voice": voice, "seed": pitch_seed})
	speaking = true


## Falha de rádio pedida pelos encontros da estrada.
func glitch(seconds: float) -> void:
	_glitch = maxf(_glitch, seconds)


func clear() -> void:
	_queue.clear()
	_left = 0.0
	_rest = 0.0
	_subtitle.text = ""
	_voice.stop()
	_stop_under()
	speaking = false


func _process(delta: float) -> void:
	_glitch = maxf(0.0, _glitch - delta)
	var on_air := _glitch > 0.0 or (_left > 0.0 and _subtitle.has_meta(&"radio"))
	_static.volume_db = move_toward(_static.volume_db, -16.0 if on_air else -60.0, delta * 160.0)
	_advance_under(delta)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_subtitle.text = ""
			_voice.stop()
			_rest = GAP
		return
	_rest -= delta
	if _rest > 0.0:
		return
	if _queue.is_empty():
		if speaking:
			speaking = false
			finished.emit()
		return
	_start(_queue.pop_front())


func _start(entry: Dictionary) -> void:
	var line: String = entry.line
	_left = clampf(1.4 + line.length() * 0.062, 2.2, 9.0)
	if String(entry.who).is_empty():
		_subtitle.text = line
		_subtitle.remove_meta(&"radio")
		return
	_subtitle.text = "%s: %s" % [String(entry.who).to_upper(), line]
	_subtitle.set_meta(&"radio", true)
	var recorded := Audio.clip(entry.voice) if not String(entry.voice).is_empty() else null
	if recorded != null:
		_voice.stream = recorded
		_voice.pitch_scale = 1.0
		_left = recorded.get_length() + 0.3
	else:
		if _murmur == null:
			_murmur = _make_murmur()
		_voice.stream = _murmur
		_voice.pitch_scale = 0.85 + 0.4 * (absi(int(entry.seed)) % 100) / 100.0
	_voice.play()
	if entry.has("under"):
		_begin_under(entry.under)


func _begin_under(under: Dictionary) -> void:
	_stop_under()
	var recorded := Audio.clip(under.voice)
	if recorded == null and _murmur == null:
		_murmur = _make_murmur()
	_under.stream = recorded if recorded != null else _murmur
	_under.pitch_scale = 1.0 if recorded != null else 0.72
	_under_line = under.line
	_under_wait = maxf(float(under.at), 0.01)
	_under_left = recorded.get_length() if recorded != null else clampf(1.2 + _under_line.length() * 0.07, 2.0, 8.0)
	# A fala de cima espera a de baixo acabar.
	_left = maxf(_left, _under_wait + _under_left)


## Sempre do mesmo ponto e do mesmo tamanho: é a repetição exata que se estranha.
func _advance_under(delta: float) -> void:
	if _under_wait > 0.0:
		_under_wait -= delta
		if _under_wait <= 0.0:
			_under_text.text = _under_line
			_under.play()
	elif _under_left > 0.0:
		_under_left -= delta
		if _under_left <= 0.0:
			_stop_under()


func _stop_under() -> void:
	_under_wait = 0.0
	_under_left = 0.0
	_under_text.text = ""
	_under.stop()


## Voz abafada sem palavras: sílabas de duas ressonâncias, com pausas de frase.
static func _make_murmur() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var length := RATE * 8
	var pcm := PackedByteArray()
	pcm.resize(length * 2)
	var at := 0
	var phase := 0.0
	while at < length:
		var span := int(rng.randf_range(0.09, 0.22) * RATE)
		var pitch := rng.randf_range(128.0, 176.0)
		var low := rng.randf_range(320.0, 640.0)
		var high := rng.randf_range(900.0, 1500.0)
		for i in range(mini(span, length - at)):
			var t := float(i) / span
			phase = fmod(phase + (pitch * (1.0 - 0.12 * t)) / RATE, 1.0)
			var body := 0.0
			for harmonic in range(1, 11):
				var hz := pitch * harmonic
				var gain := exp(-pow((hz - low) / 170.0, 2.0)) + 0.35 * exp(-pow((hz - high) / 220.0, 2.0))
				body += sin(TAU * phase * harmonic) * gain
			pcm.encode_s16((at + i) * 2, clampi(roundi(body * sin(PI * t) * 9000.0), -32000, 32000))
		at += span + int((rng.randf_range(0.25, 0.5) if rng.randf() < 0.14 else rng.randf_range(0.01, 0.05)) * RATE)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = length
	stream.data = pcm
	return stream
