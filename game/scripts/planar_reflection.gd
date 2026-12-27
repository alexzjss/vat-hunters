extends Node

const PUDDLE_LAYER := 1 << 3
const FIRST_PERSON_LAYER := 1 << 1

var plane_height := 0.0
var puddle_centers := PackedVector3Array()
var _source_viewport: Viewport
var _reflection_viewport: SubViewport
var _camera: Camera3D


func _ready() -> void:
	_source_viewport = get_viewport()
	_reflection_viewport = SubViewport.new()
	_reflection_viewport.world_3d = _source_viewport.find_world_3d()
	_reflection_viewport.use_hdr_2d = true
	_reflection_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_reflection_viewport)
	_camera = Camera3D.new()
	var environment := _reflection_viewport.world_3d.environment
	if environment != null:
		_camera.environment = environment.duplicate() as Environment
		_camera.environment.ssr_enabled = false
	_reflection_viewport.add_child(_camera)
	_camera.make_current()


func texture() -> ViewportTexture:
	return _reflection_viewport.get_texture()


func _process(_delta: float) -> void:
	var source := _source_viewport.get_camera_3d()
	if source == null:
		_reflection_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	var size := Vector2i(_source_viewport.get_visible_rect().size * 0.5).maxi(2)
	if _reflection_viewport.size != size:
		_reflection_viewport.size = size
	var pose := source.get_camera_transform()
	pose.origin.y = 2.0 * _plane_height_at(source.global_position) - pose.origin.y
	pose.basis = Basis(_mirror(pose.basis.x), -_mirror(pose.basis.y), _mirror(pose.basis.z))
	_camera.global_transform = pose
	_camera.keep_aspect = source.keep_aspect
	_camera.projection = source.projection
	_camera.fov = source.fov
	_camera.size = source.size
	_camera.frustum_offset = source.frustum_offset * Vector2(1.0, -1.0)
	_camera.near = source.near
	_camera.far = source.far
	_camera.cull_mask = source.cull_mask & ~(PUDDLE_LAYER | FIRST_PERSON_LAYER)
	_reflection_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _plane_height_at(position: Vector3) -> float:
	var height := plane_height
	var nearest := INF
	for center in puddle_centers:
		var distance := position.distance_squared_to(center)
		if distance < nearest:
			nearest = distance
			height = center.y
	return height


static func _mirror(axis: Vector3) -> Vector3:
	return Vector3(axis.x, -axis.y, axis.z)
