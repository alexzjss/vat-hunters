## Pegadas de dois tamanhos: a sola do sapato de quem ele veste e, quando ninguém
## olha, o pé descalço dele, maior. Reaproveita o rastro da Fazenda, no chão plano.
extends "res://scripts/spirit_tracks.gd"

const BARE_SCALE := 1.45

var _bare: StandardMaterial3D


func _init() -> void:
	super()
	name = "MetamorfoPrints"
	_bare = _material.duplicate()
	_bare.albedo_texture = _foot()
	for material: StandardMaterial3D in [_material, _left, _bare]:
		# Barro claro e molhado: no asfalto escuro a lama preta desaparecia.
		material.roughness = 0.16


func step_at(at: Vector3, yaw: float, side: int, bare: bool) -> void:
	var index := _next
	stamp(at, yaw, side, 0.0)
	if not bare:
		return
	var mark: MeshInstance3D = _prints[index].node
	mark.material_override = _bare.duplicate()
	mark.basis = mark.basis * Basis.from_scale(Vector3(BARE_SCALE, 1.0, BARE_SCALE))


## A rua é plana; a inclinação da Fazenda não vale aqui.
func _slope(_at: Vector3) -> Vector3:
	return Vector3.UP


## Sem a meia-ferradura do Peão: os dois pés têm a mesma sola.
func _sole(_shod: bool) -> ImageTexture:
	var image := super(false).get_image()
	image.clear_mipmaps()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var alpha := image.get_pixel(x, y).a
			image.set_pixel(x, y, Color(0.36, 0.26, 0.17, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Pé descalço: planta, arco estreito e cinco dedos.
func _foot() -> ImageTexture:
	var image := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	var toes := [Vector3(17, 22, 8), Vector3(29, 14, 6), Vector3(39, 15, 5.5), Vector3(48, 20, 5), Vector3(55, 28, 4.5)]
	for y in range(128):
		for x in range(64):
			var ball := Vector2((x - 33) / 21.0, (y - 52) / 21.0).length()
			var arch := Vector2((x - 39) / 11.0, (y - 80) / 30.0).length()
			var heel := Vector2((x - 33) / 15.0, (y - 108) / 17.0).length()
			var alpha := clampf((1.0 - minf(ball, minf(arch, heel))) * 4.0, 0.0, 1.0)
			for toe: Vector3 in toes:
				alpha = maxf(alpha, clampf(toe.z - Vector2(x - toe.x, y - toe.y).length(), 0.0, 1.0))
			image.set_pixel(x, y, Color(0.42, 0.23, 0.18, alpha))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
