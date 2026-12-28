## Regras de cartuchos da espingarda, iguais nos quatro casos: 6 na arma, 6 no bolso.
extends RefCounted

const CHAMBER := 6
const POCKET := 6
const RELOAD_SECONDS := 1.5
const DRY_NOTICE := "Sem cartuchos. Voltem ao estoque de sal."

static var _click: AudioStreamWAV


## Move cartuchos do bolso para a arma. Devolve false se não há o que recarregar.
static func chamber_shells(items: Array, pocket: int) -> bool:
	var taken: int = mini(CHAMBER - int(items[0]), int(items[pocket]))
	if taken <= 0:
		return false
	items[0] += taken
	items[pocket] -= taken
	return true


## Clique seco gerado em código: não depende de asset importado.
static func click_stream() -> AudioStreamWAV:
	if _click == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 6
		var data := PackedByteArray()
		var frames := 660
		data.resize(frames * 2)
		for i in frames:
			var fade := pow(1.0 - float(i) / frames, 4.0)
			data.encode_s16(i * 2, int(rng.randf_range(-1.0, 1.0) * fade * 14000.0))
		_click = AudioStreamWAV.new()
		_click.format = AudioStreamWAV.FORMAT_16_BITS
		_click.mix_rate = 22050
		_click.data = data
	return _click
