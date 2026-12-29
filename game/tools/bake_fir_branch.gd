extends SceneTree

## Fotografa de cima um galho do pinheiro CC0 (fir_sapling, Poly Haven) e grava a
## textura usada nas árvores do menu. Rode com janela:
## godot --path game --script res://tools/bake_fir_branch.gd

const HeroModel := preload("res://scripts/hero_model.gd")
const OUT := "res://assets/textures/veg/fir_branch.png"
const SIZE := Vector2i(512, 384)
const TURN := -23.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var model := HeroModel.load_model("fir_sapling")
	view.add_child(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for i in range(mesh.mesh.get_surface_count()):
			var skin := (mesh.mesh.surface_get_material(i) as BaseMaterial3D).duplicate() as BaseMaterial3D
			skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.set_surface_override_material(i, skin)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 0.36
	camera.position = Basis(Vector3.UP, deg_to_rad(TURN)) * Vector3(0.235, 0, 0) + Vector3(0, 3, 0)
	camera.rotation_degrees = Vector3(-90, TURN, 0)
	view.add_child(camera)
	camera.make_current()
	for i in range(8):
		await process_frame
	var image := view.get_texture().get_image()
	# Recorte em forma de galho: estreito junto ao tronco e na ponta.
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			var u := (x + 0.5) / SIZE.x
			var v := absf((y + 0.5) / SIZE.y - 0.5)
			var half := lerpf(0.1, 0.5, smoothstep(0.0, 0.42, u)) * (1.0 - 0.85 * smoothstep(0.68, 1.0, u))
			var colour := image.get_pixel(x, y)
			colour.a *= 1.0 - smoothstep(half - 0.04, half, v)
			image.set_pixel(x, y, colour)
	image.fix_alpha_edges()
	image.save_png(OUT)
	print("gravado ", OUT)
	quit()
