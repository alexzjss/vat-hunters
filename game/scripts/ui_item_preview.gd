extends TextureRect

const Equipment := preload("res://scripts/equipment_view.gd")
const Models := preload("res://scripts/hero_model.gd")
const ItemProps := preload("res://scripts/item_props.gd")
const VIEW_SIZE := Vector2i(168, 100)
const ITEM_ROTATIONS := [
	Vector3(-12, -24, 9), Vector3(-10, 73, 5), Vector3(-15, 70, 13),
	Vector3(-11, -24, -5), Vector3(-9, -18, 0), Vector3(-14, 65, -16),
	Vector3(-14, 65, -16), Vector3(-18, -35, 62), Vector3(-18, 38, 8), Vector3(-13, -30, 6),
	Vector3(-12, 62, 8), Vector3(-10, -20, 6), Vector3(-10, 70, 10), Vector3(-14, 25, 0), Vector3(38, -25, 0),
	Vector3(-8, 80, 30), Vector3(-10, 150, 0), Vector3(-6, 78, 8),
	Vector3(-10, 60, 0), Vector3(28, -20, 0), Vector3(-12, -20, 0), Vector3(-10, -24, 6),
]


func build(slot: int) -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scene := SubViewport.new()
	scene.size = VIEW_SIZE
	scene.own_world_3d = true
	scene.transparent_bg = true
	scene.msaa_3d = Viewport.MSAA_2X
	scene.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(scene)

	var model := Models.load_model("equipment/" + Equipment.ITEM_ASSETS[slot])
	if model == null and slot == 1:
		model = Models.load_model("equipment/" + Equipment.SHOTGUN_FALLBACK)
	if model == null and slot == Equipment.UV_FLASHLIGHT_SLOT - 1:
		model = ItemProps.build("uv_flashlight")
	if model == null and slot == Equipment.RITUAL_CHALK_SLOT - 1:
		model = ItemProps.ritual_chalk()
	if model == null:
		model = ItemProps.build(Equipment.ITEM_ASSETS[slot])
	if model == null:
		return
	var display := Node3D.new()
	scene.add_child(display)
	display.add_child(model)
	if slot == 4:
		var lighter := Models.load_model("equipment/" + Equipment.LIGHTER_ASSET)
		if lighter != null:
			var fuel_bounds := Models.mesh_bounds(model)
			display.add_child(lighter)
			lighter.position += Vector3(fuel_bounds.end.x + fuel_bounds.size.x * 0.23, fuel_bounds.position.y + fuel_bounds.size.y * 0.28, fuel_bounds.end.z)
	display.rotation_degrees = ITEM_ROTATIONS[slot]
	var bounds := Models.mesh_bounds(display)
	if not bounds.has_volume():
		return
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(bounds.size.y, bounds.size.x * float(VIEW_SIZE.y) / VIEW_SIZE.x) * 1.15
	camera.position = bounds.get_center() + Vector3(0, 0, maxf(bounds.size.z, 1.0) * 2.0)
	scene.add_child(camera)
	camera.make_current()

	var environment := WorldEnvironment.new()
	var studio := Environment.new()
	studio.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	studio.ambient_light_color = Color("#DBE3EF")
	studio.ambient_light_energy = 0.68
	environment.environment = studio
	scene.add_child(environment)
	_light(scene, Vector3(-34, -32, 0), Color("#FFF2DB"), 1.65)
	_light(scene, Vector3(-17, 145, 0), Color("#B5CDEB"), 1.45)
	texture = scene.get_texture()
	scene.render_target_update_mode = SubViewport.UPDATE_ONCE


func _light(parent: SubViewport, orientation: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = orientation
	light.light_color = tint
	light.light_energy = energy
	parent.add_child(light)
