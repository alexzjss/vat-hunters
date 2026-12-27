extends Node3D

const MODEL_DIR := "res://assets/models/equipment/"
const LIGHTER_AT := Vector3(-0.064, -0.069, 0.068)
const ITEM_AT := Vector3(0.21, -0.17, -0.46)
const LED_ON := Color("#8ffa80")
const LED_OFF := Color("#263b28")
const LOWERED := Vector3(0.015, -0.27, 0.065)
const WEIGHT := [0.7, 1.35, 1.65, 0.9, 1.2]

var items: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var flashlight_lens: StandardMaterial3D
var selected := 1
var em_level := 0
var motion: Tween
var transition: Tween
var muzzle_flash: Node3D
var fuel_flame: Node3D
var flashlight: Node3D
var shown := 0
var pace := 0.0
var phase := 0.0
var breath := 0.0
var lag := Vector3.ZERO
var look_delta := Vector2.ZERO
var dread := 0.0
var fear := 0.0
var breath_phase := 0.0
var bob_offset := Vector3.ZERO
var pump: Node3D
var pump_rest := Vector3.ZERO
var support: Node3D
var support_rest := Vector3.ZERO
var salt_spray: CPUParticles3D
var revive_hands: Node3D
var reviving := false
var revive_phase := 0.0
var flame_boost := 1.0


func _ready() -> void:
	var right_arm := _load_model("fp_arm_right")
	var left_arm := _load_model("fp_arm_left")
	_build_flashlight(left_arm)
	_build_emf(_item("LeitorEMF"))
	var shotgun := _item("EspingardaDeSal")
	_mount_model(shotgun, "salt_shotgun")
	_mount_arm(shotgun, left_arm, &"LeftArm", Vector3(-0.024, -0.052, -0.23))
	muzzle_flash = _flame(shotgun, Vector3(0, 0.027, -0.465), 0.090)
	muzzle_flash.rotation.x = -PI / 2.0
	muzzle_flash.hide()
	_mount_model(_item("BarraDeFerro"), "iron_bar")
	_mount_model(_item("Sal"), "ritual_salt")
	var fuel := _item("GasolinaIsqueiro")
	_mount_model(fuel, "gas_can")
	_mount_model(fuel, "lighter", LIGHTER_AT)
	_mount_arm(fuel, left_arm, &"LeftArm", Vector3(-0.077, -0.085, 0.085))
	fuel_flame = _flame(fuel, LIGHTER_AT + Vector3(0.003, 0.054, 0), 0.044)
	var grips := [
		Vector3(0.05, -0.047, 0.024), Vector3(0.026, -0.065, 0.067),
		Vector3(0.026, -0.085, 0.061), Vector3(0.051, -0.065, 0.028),
		Vector3(0.029, 0.087, -0.038),
	]
	for i in range(items.size()):
		_mount_arm(items[i], right_arm, &"RightArm", grips[i])
	_curl_fingers(fuel.get_node("RightArm") as Skeleton3D, 0.65)
	pump = shotgun.find_child("Ribbed sculpted walnut pump", true, false) as Node3D
	pump_rest = pump.position
	support = shotgun.get_node("LeftArm") as Node3D
	support_rest = support.position
	_salt_spray()
	_revive_hands(left_arm, right_arm)
	right_arm.free()
	left_arm.free()
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.07, 0.14, -0.20)
	fill.light_color = Color("#ffd8aa")
	fill.light_energy = 0.85
	fill.omni_range = 0.95
	fill.light_cull_mask = 2
	add_child(fill)
	_show_slot(1)
	set_emf(1)
	set_flashlight(true)


func select_slot(slot: int) -> void:
	if slot < 1 or slot > items.size() or slot == selected:
		return
	selected = slot
	_cancel_motion()
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	var old := items[shown - 1]
	transition.tween_property(old, "position", ITEM_AT + LOWERED, 0.085)
	transition.parallel().tween_property(old, "rotation:x", -0.30, 0.085)
	transition.tween_callback(_raise_slot.bind(slot))
	transition.tween_property(items[slot - 1], "position", ITEM_AT, 0.145).set_ease(Tween.EASE_OUT)
	transition.parallel().tween_property(items[slot - 1], "rotation:x", 0.0, 0.145)


func _cancel_motion() -> void:
	if motion != null and motion.is_running():
		motion.kill()
	if transition != null and transition.is_running():
		transition.kill()
	muzzle_flash.hide()
	fuel_flame.show()
	flame_boost = 1.0
	pump.position = pump_rest
	support.position = support_rest


func _raise_slot(slot: int) -> void:
	_show_slot(slot)
	items[slot - 1].position += LOWERED
	items[slot - 1].rotation.x = -0.30


func _show_slot(slot: int) -> void:
	for i in range(items.size()):
		var item := items[i]
		item.position = ITEM_AT
		item.rotation = Vector3(0, 0.26 if i == 1 else 0.0, 0)
		item.visible = i == slot - 1
	shown = slot
	flashlight.visible = not slot in [2, 5]
	_apply_revive()


func feed_motion(speed_ratio: float, mouse_motion := Vector2.ZERO) -> void:
	pace = clampf(speed_ratio, 0.0, 1.6)
	look_delta += mouse_motion


func set_reviving(value: bool) -> void:
	var busy := motion != null and motion.is_running()
	value = value and not busy
	if value == reviving:
		return
	reviving = value
	revive_phase = 0.0
	if reviving:
		_apply_revive()
	else:
		revive_hands.hide()
		_show_slot(selected)


func _apply_revive() -> void:
	revive_hands.visible = reviving
	if reviving:
		items[shown - 1].hide()
		flashlight.hide()


func _process(delta: float) -> void:
	breath += delta
	phase += delta * 7.8 * maxf(pace, 0.5)
	fear = lerpf(fear, dread, 1.0 - exp(-2.5 * delta))
	breath_phase += delta * lerpf(1.6, 4.0, fear)
	var weight: float = WEIGHT[shown - 1]
	var bob := pace * 0.009 * (0.6 + 0.4 * weight)
	var chest := sin(breath_phase) * lerpf(0.004, 0.009, fear)
	bob_offset = bob_offset.lerp(Vector3(cos(phase) * bob, sin(phase * 2.0) * bob * 0.55 + chest, 0), 1.0 - exp(-13.0 / weight * delta))
	# Angular impulse and damping adapted from GDQuest's MIT arms_view.gd.
	lag += Vector3(look_delta.y, look_delta.x, look_delta.x * -0.38) * 0.001 * weight
	look_delta = Vector2.ZERO
	var limit := Vector3(0.14, 0.22, 0.10) * weight
	lag = lag.clamp(-limit, limit)
	rotation = lag
	position = bob_offset + Vector3(-lag.y * 0.11, lag.x * 0.09, 0) * weight
	lag = lag.lerp(Vector3.ZERO, 1.0 - exp(-10.0 / weight * delta))
	var pulse := 0.75 + sin(breath * (4.0 + em_level * 1.6)) * 0.24
	for i in mini(em_level, leds.size()):
		leds[i].emission_energy_multiplier = pulse * (0.8 + em_level * 0.15)
	if fuel_flame.visible:
		fuel_flame.scale = Vector3(1.0, 0.88 + sin(breath * 25.0) * 0.12, 1.0) * flame_boost
	if reviving:
		revive_phase += delta
		var press := pow(absf(sin(revive_phase * 5.5)), 2.0)
		revive_hands.position = Vector3(0, -0.14 - press * 0.06, -0.44 - press * 0.03)
		revive_hands.rotation.x = -0.25 - press * 0.12


func set_emf(level: int) -> void:
	level = clampi(level, 0, 5)
	if level == em_level:
		return
	em_level = level
	for i in range(leds.size()):
		leds[i].albedo_color = LED_ON if i < level else LED_OFF
		leds[i].emission_enabled = i < level


func set_flashlight(on: bool) -> void:
	flashlight_lens.emission_enabled = on


func attack(slot: int) -> void:
	if not visible or slot != selected or not slot in [2, 3]:
		return
	_begin_action(slot)
	var item := items[slot - 1]
	if slot == 2:
		var stroke := Vector3(0, 0, 0.085)
		muzzle_flash.show()
		_pose(item, Vector3(0.022, 0.05, 0.14), Vector3(0.42, 0.03, -0.07), 0.055)
		motion.tween_callback(muzzle_flash.hide)
		_pose(item, Vector3(0.0, -0.012, 0.025), Vector3(0.07, 0.0, 0.05), 0.19)
		_pose(item, Vector3(-0.012, -0.022, 0.045), Vector3(0.04, 0.09, 0.2), 0.09)
		motion.parallel().tween_property(pump, "position", pump_rest + stroke, 0.09)
		motion.parallel().tween_property(support, "position", support_rest + stroke, 0.09)
		_pose(item, Vector3.ZERO, Vector3(-0.035, 0.0, -0.02), 0.1)
		motion.parallel().tween_property(pump, "position", pump_rest, 0.1)
		motion.parallel().tween_property(support, "position", support_rest, 0.1)
		_pose(item, Vector3.ZERO, Vector3.ZERO, 0.14)
	else:
		_pose(item, Vector3(0.07, 0.05, 0.09), Vector3(0.45, 0.2, -0.6), 0.12)
		_pose(item, Vector3(-0.13, -0.03, -0.2), Vector3(-0.75, -0.55, 0.5), 0.1, Tween.EASE_IN)
		motion.tween_interval(0.07)
		_pose(item, Vector3.ZERO, Vector3.ZERO, 0.34, Tween.EASE_IN_OUT)


func ritual(slot: int) -> void:
	if not visible or slot != selected or not slot in [4, 5]:
		return
	_begin_action(slot)
	var item := items[slot - 1]
	if slot == 4:
		_pose(item, Vector3(0.02, 0.04, 0.08), Vector3(0.4, 0.0, -0.25), 0.18)
		for i in range(2):
			_pose(item, Vector3(-0.14, 0.05, -0.14), Vector3(-1.25, 0.0, 0.35), 0.11, Tween.EASE_IN)
			motion.tween_callback(salt_spray.restart)
			_pose(item, Vector3(-0.02, 0.03, 0.01), Vector3(-0.2, 0.0, -0.1), 0.17)
	else:
		fuel_flame.hide()
		_pose(item, Vector3(-0.08, 0.07, 0.03), Vector3(0.1, -0.2, -0.15), 0.18)
		for i in range(2):
			_pose(item, Vector3(-0.08, 0.045, 0.03), Vector3(-0.08, -0.2, -0.02), 0.06)
			motion.tween_callback(fuel_flame.show)
			_pose(item, Vector3(-0.08, 0.072, 0.03), Vector3(0.12, -0.2, -0.17), 0.08)
			if i == 0:
				motion.tween_callback(fuel_flame.hide)
		motion.tween_property(self, "flame_boost", 1.6, 0.14)
		_pose(item, Vector3(-0.12, -0.05, -0.24), Vector3(-0.8, 0.0, 0.2), 0.22, Tween.EASE_IN)
		motion.tween_interval(0.18)
		motion.tween_property(self, "flame_boost", 1.0, 0.1)
	_pose(item, Vector3.ZERO, Vector3.ZERO, 0.28, Tween.EASE_IN_OUT)


func _begin_action(slot: int) -> void:
	if reviving:
		reviving = false
		revive_hands.hide()
	_cancel_motion()
	_show_slot(slot)
	motion = create_tween().set_trans(Tween.TRANS_QUAD)


func _pose(item: Node3D, offset: Vector3, angle: Vector3, time: float, ease_type := Tween.EASE_OUT) -> void:
	motion.tween_property(item, "position", ITEM_AT + offset, time).set_ease(ease_type)
	motion.parallel().tween_property(item, "rotation", angle, time).set_ease(ease_type)


func _salt_spray() -> void:
	var grain := BoxMesh.new()
	grain.size = Vector3.ONE * 0.007
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#efe8d4")
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grain.material = white
	salt_spray = CPUParticles3D.new()
	salt_spray.position = Vector3(0.05, -0.07, -0.55)
	salt_spray.mesh = grain
	salt_spray.layers = 2
	salt_spray.emitting = false
	salt_spray.one_shot = true
	salt_spray.explosiveness = 0.85
	salt_spray.amount = 70
	salt_spray.lifetime = 0.6
	salt_spray.direction = Vector3(-0.2, 0.1, -1.0)
	salt_spray.spread = 24.0
	salt_spray.initial_velocity_min = 0.7
	salt_spray.initial_velocity_max = 1.8
	salt_spray.gravity = Vector3(0, -3.2, 0)
	salt_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(salt_spray)


func _revive_hands(left_arm: Node3D, right_arm: Node3D) -> void:
	revive_hands = Node3D.new()
	revive_hands.name = "ReviveHands"
	add_child(revive_hands)
	_mount_arm(revive_hands, left_arm, &"LeftArm", Vector3(-0.012, 0.0, 0.0))
	_mount_arm(revive_hands, right_arm, &"RightArm", Vector3(0.012, 0.045, 0.01))
	revive_hands.hide()


func _build_flashlight(left_arm: Node3D) -> void:
	flashlight = Node3D.new()
	flashlight.name = "Lanterna"
	flashlight.position = Vector3(-0.22, -0.17, -0.49)
	flashlight.rotation.y = -0.18
	add_child(flashlight)
	var model := _mount_model(flashlight, "flashlight")
	flashlight_lens = _emissive_material(model, &"Lens", Color("#ffd194"))
	_mount_arm(flashlight, left_arm, &"LeftArm", Vector3(-0.007, -0.027, 0.055))


func _build_emf(item: Node3D) -> void:
	var model := _mount_model(item, "emf_reader")
	for i in range(5):
		var led := _emissive_material(model, "Led%d" % i, LED_ON)
		led.albedo_color = LED_OFF
		leds.append(led)
	var legend := model.find_child("LCD legend", true, false) as MeshInstance3D
	if legend != null:
		legend.hide()
	var label := Label3D.new()
	label.text = "EMF / mG"
	label.font_size = 52
	label.pixel_size = 0.00019
	label.outline_size = 0
	label.modulate = Color("#1b291f")
	label.position = Vector3(0, 0.006, 0.039)
	label.layers = 2
	item.add_child(label)


func _emissive_material(model: Node3D, mesh_name: String, color: Color) -> StandardMaterial3D:
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mesh != null:
		var original := mesh.get_active_material(0) as StandardMaterial3D
		if original != null:
			var material := original.duplicate() as StandardMaterial3D
			material.emission = color
			mesh.set_surface_override_material(0, material)
			return material
	push_error("Equipment model %s lacks material on %s" % [model.name, mesh_name])
	return StandardMaterial3D.new()


func _item(item_name: String) -> Node3D:
	var item := Node3D.new()
	item.name = item_name
	add_child(item)
	items.append(item)
	return item


func _load_model(asset: String) -> Node3D:
	var path := MODEL_DIR + asset + ".glb"
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			return document.generate_scene(state) as Node3D
	push_error("Could not load equipment model " + path)
	return Node3D.new()


func _mount_model(parent: Node3D, asset: String, at := Vector3.ZERO) -> Node3D:
	var model := _load_model(asset)
	model.name = asset
	model.position += at
	parent.add_child(model)
	_configure_meshes(model)
	return model


func _mount_arm(parent: Node3D, prototype: Node3D, arm_name: StringName, grip: Vector3) -> void:
	var source := prototype.find_child("Skeleton3D", true, false) as Skeleton3D
	if source == null:
		push_error("Equipment model lacks skeleton: " + String(arm_name))
		return
	var arm := source.duplicate(0) as Skeleton3D
	arm.name = arm_name
	arm.transform = prototype.transform * source.transform
	arm.position += grip
	parent.add_child(arm)
	_configure_meshes(arm)


func _curl_fingers(arm: Skeleton3D, angle: float) -> void:
	var knuckles := Vector3(0.81, -0.03, -0.58).normalized()
	for finger: String in ["index", "middle", "ring", "pinky"]:
		for joint in range(1, 3):
			var bone := arm.find_bone("%s_%d" % [finger, joint])
			var axis := (arm.get_bone_global_rest(bone).basis.inverse() * knuckles).normalized()
			var rest := arm.get_bone_rest(bone).basis.get_rotation_quaternion()
			arm.set_bone_pose_rotation(bone, rest * Quaternion(axis, angle))


func _configure_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		node.layers = 2
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_configure_meshes(child)


func _flame(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var effect := Node3D.new()
	effect.position = at
	parent.add_child(effect)
	for i in range(2):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#ed802d" if i == 0 else "#fff1ba")
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 1.3
		var flame := SphereMesh.new()
		flame.radius = size * (0.22 if i == 0 else 0.13)
		flame.height = size * (1.0 if i == 0 else 0.63)
		var mesh := MeshInstance3D.new()
		mesh.mesh = flame
		mesh.material_override = material
		mesh.position.y = flame.height * 0.46
		effect.add_child(mesh)
	_configure_meshes(effect)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb16b")
	light.light_energy = 0.42
	light.omni_range = 0.53
	light.light_cull_mask = 2
	effect.add_child(light)
	return effect
