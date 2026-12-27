extends CanvasLayer

const HorrorPost := preload("res://shaders/horror_post.gdshader")
const HorrorGrade := preload("res://shaders/horror_grade.gdshader")
const PlanarReflection := preload("res://scripts/planar_reflection.gd")

var intensity := 0.0
var grade: ShaderMaterial
var atmosphere: ShaderMaterial


func _ready() -> void:
	layer = 0
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade = ShaderMaterial.new()
	grade.shader = HorrorPost
	overlay.material = grade
	add_child(overlay)


func bind_camera(camera: Camera3D) -> void:
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	surface.mesh = quad
	surface.position.z = -0.2
	surface.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.layers = PlanarReflection.FIRST_PERSON_LAYER
	atmosphere = ShaderMaterial.new()
	atmosphere.shader = HorrorGrade
	atmosphere.render_priority = -120
	surface.material_override = atmosphere
	camera.add_child(surface)


func advance(distance_to_ghost: float, manifested: bool, delta: float) -> void:
	var target := 1.0 - smoothstep(2.5, 13.0, distance_to_ghost) if manifested else 0.0
	intensity = move_toward(intensity, target, delta * (2.0 if target > intensity else 1.25))
	grade.set_shader_parameter(&"supernatural", intensity)
	atmosphere.set_shader_parameter(&"supernatural", intensity)
