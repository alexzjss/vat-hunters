## Revela as fotos da câmera instantânea: refaz o quadro de cada disparo numa
## vista à parte e guarda o retrato. Funciona igual nos dois computadores e para
## quem reconecta, porque só precisa do olho e da direção.
extends Node

const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const CameraTool := preload("res://scripts/investigation/tools/camera.gd")
const HANDS_LAYER := 1 << 1

signal developed(id: String, picture: Texture2D)

var _view: SubViewport
var _eye: Camera3D
var _queue: Array = []
var _busy := false


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(448, 336)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.world_3d = get_viewport().world_3d
	add_child(_view)
	_eye = Camera3D.new()
	_eye.fov = CameraTool.FOV
	_eye.cull_mask &= ~HANDS_LAYER
	_eye.cull_mask |= Townsfolk.PHOTO_LAYER
	_view.add_child(_eye)
	var flash := OmniLight3D.new()
	flash.light_energy = 2.4
	flash.omni_range = 9.0
	flash.light_color = Color("#eef2ff")
	flash.position = Vector3(0.15, 0.15, 0)
	flash.name = "Flash"
	flash.hide()
	_eye.add_child(flash)


func shoot(id: String, origin: Vector3, direction: Vector3) -> void:
	_queue.append([id, origin, direction])
	if not _busy:
		_develop()


func _develop() -> void:
	_busy = true
	while not _queue.is_empty():
		var shot: Array = _queue.pop_front()
		var up := Vector3.UP if absf(shot[2].y) < 0.98 else Vector3.FORWARD
		_eye.look_at_from_position(shot[1], shot[1] + shot[2], up)
		var flash: OmniLight3D = _eye.get_node("Flash")
		flash.show()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
			flash.hide()
			developed.emit(shot[0], null)
			continue
		await RenderingServer.frame_post_draw
		flash.hide()
		var image := _view.get_texture().get_image()
		developed.emit(shot[0], ImageTexture.create_from_image(image) if image != null else null)
	_busy = false
