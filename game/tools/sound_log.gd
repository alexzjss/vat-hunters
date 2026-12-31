extends RefCounted
## Anota em <pasta>/sons.txt cada som tocado na área de teste enquanto se grava, com o
## quadro, o volume pela distância, o tom e o lado. tools/animacoes/mixar.py junta ao vídeo.

const Lab := preload("res://scripts/ai/lab/ai_lab.gd")

var lab: Lab
var frame := 0
var recording := false
var _file: FileAccess
var _humming := false


func _init(target: Lab, folder: String) -> void:
	lab = target
	_file = FileAccess.open(folder + "/sons.txt", FileAccess.WRITE)
	lab.child_entered_tree.connect(_heard)


## Chamar a cada quadro gravado.
func tick(count: int) -> void:
	frame = count
	recording = true
	if lab._hum.playing != _humming:
		_humming = lab._hum.playing
		_file.store_line("%d %s %.2f 1.0 0.0" % [frame, "hum_on" if _humming else "hum_off", lab._hum.volume_db])


func _heard(node: Node) -> void:
	var voice := node as AudioStreamPlayer3D
	if voice == null or not recording:
		return
	var offset := lab.camera.to_local(voice.position)
	var gain := minf(voice.volume_db + linear_to_db(voice.unit_size / maxf(offset.length(), 0.01)), voice.max_db)
	_file.store_line("%d %s %.2f %.3f %.2f" % [frame, lab._streams.find_key(voice.stream), gain, voice.pitch_scale,
		offset.normalized().x])
	_file.flush()
