## Lanterna do caçador contra uma parede, com objeto fino e caixa no chão, para achar
## listras e sombra descolada. Mede a fração da parede que escurece só por ligar a sombra.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/lamp_shadow_lab.gd -- PASTA [bits16|bits32] [bias] [normal_bias] [grossura]
extends SceneTree

const Hunter := preload("res://scripts/hunter.gd")
const DISTANCES := [3.0, 5.0, 6.5, 8.0, 10.0, 12.0]
const TURNS := [0.0, 4.0, 10.0, 20.0, 50.0]

var hunter: Hunter
var wall: Node3D


func _initialize() -> void:
	_run.call_deferred()


func box(size: Vector3, at: Vector3, parent: Node) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.55, 0.52, 0.48)
	node.material_override = paint
	node.position = at
	parent.add_child(node)
	return node


func shot() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in range(4):
		await process_frame
	var image := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	image.convert(Image.FORMAT_RGB8)
	return image


func _run() -> void:
	# Quadros não desenhados saem de graça; vale só com --fixed-fps e sem partículas de GPU.
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(960, 540)
	if args.size() > 1:
		root.positional_shadow_atlas_16_bits = args[1] == "bits16"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.03, 0.03, 0.04)
	root.add_child(env)
	box(Vector3(40, 0.2, 60), Vector3(0, -0.1, 0), root)
	wall = Node3D.new()
	root.add_child(wall)
	var thick := float(args[4]) if args.size() > 4 else 0.3
	box(Vector3(14, 6, thick), Vector3(0, 3, -thick * 0.5), wall)
	box(Vector3(0.05, 2.6, 0.05), Vector3(-0.9, 1.3, 0.25), wall)
	box(Vector3(0.3, 0.3, 0.3), Vector3(0.7, 0.15, 0.6), wall)
	hunter = Hunter.new()
	hunter.is_local = true
	root.add_child(hunter)
	hunter.set_physics_process(false)
	hunter.lamp.show()
	if args.size() > 2:
		hunter.lamp.shadow_bias = float(args[2])
	if args.size() > 3:
		hunter.lamp.shadow_normal_bias = float(args[3])
	print("bias %.3f normal %.2f atlas %d 16 bits %s" % [hunter.lamp.shadow_bias, hunter.lamp.shadow_normal_bias, root.positional_shadow_atlas_size, root.positional_shadow_atlas_16_bits])
	for turn: float in TURNS:
		for distance: float in DISTANCES:
			wall.rotation_degrees.y = turn
			wall.position = Vector3(0, 0, -distance)
			hunter.position = Vector3.ZERO
			hunter.head.rotation.x = -0.05
			for i in range(3):
				await physics_frame
			var lit := await shot()
			hunter.lamp.shadow_enabled = false
			var bare := await shot()
			hunter.lamp.shadow_enabled = true
			lit.save_png("%s/%d_%02d.png" % [args[0], int(turn), int(distance)])
			print("parede %2d graus, %4.1f m: %5.1f%% escurecida" % [int(turn), distance, 100.0 * stripes(lit, bare)])
	quit()


## Só o miolo da luz, acima da mão e à direita da haste.
func stripes(lit: Image, bare: Image) -> float:
	var total := 0
	var dark := 0
	for x in range(500, 640, 2):
		for y in range(170, 262, 2):
			var clean := bare.get_pixel(x, y).get_luminance()
			if clean < 0.06:
				continue
			total += 1
			if lit.get_pixel(x, y).get_luminance() < clean * 0.92:
				dark += 1
	return float(dark) / maxi(total, 1)
