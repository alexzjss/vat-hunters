extends CharacterBody3D

const SPEED := 4.1
const EYE_HEIGHT := 1.65

var is_local := false
var downed := false
var camera: Camera3D
var lamp: SpotLight3D
var avatar: MeshInstance3D
var head: Node3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.88
	add_child(collider)

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.current = is_local
	head.add_child(camera)
	lamp = SpotLight3D.new()
	lamp.light_color = Color("#ffd6a2")
	lamp.light_energy = 3.8
	lamp.spot_range = 27
	lamp.spot_angle = 23
	lamp.shadow_enabled = true
	head.add_child(lamp)

	avatar = MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.75
	avatar.mesh = body
	var coat := StandardMaterial3D.new()
	coat.albedo_color = Color("#516573")
	avatar.material_override = coat
	avatar.position.y = 0.88
	avatar.visible = not is_local
	add_child(avatar)


func _physics_process(delta: float) -> void:
	if not is_local:
		return
	var movement := Vector2.ZERO
	if not downed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		movement = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := transform.basis * Vector3(movement.x, 0, movement.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	if not is_on_floor():
		velocity.y -= 17.0 * delta
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or downed or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * 0.0025)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * 0.0025, -1.42, 1.42)


func set_downed(value: bool) -> void:
	downed = value
	head.position.y = 0.48 if value else EYE_HEIGHT
	avatar.position.y = 0.36 if value else 0.88
	avatar.rotation.z = PI / 2.0 if value else 0.0
