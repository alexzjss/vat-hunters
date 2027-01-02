## Capturas da prova da estrada do C5, em OpenGL Compatibility:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot4 --path game --fixed-fps 60 --rendering-method gl_compatibility --script res://tools/estrada_capture.gd -- PASTA [nomes…]
extends SceneTree

const RideWorld := preload("res://scripts/cases/remanso/ride_world.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const DayCycle := preload("res://scripts/campaign/day_cycle.gd")

var world: RideWorld
var folder := ""


func _initialize() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	folder = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(960, 540)
	var cycle := DayCycle.new()
	root.add_child(cycle)
	cycle.hour = 22.0
	cycle.region = "baixada"
	world = RideWorld.new()
	world.name = "OpenWorld"
	root.add_child(world)
	world.setup(PackedInt32Array([1]))
	world.test_input = {"brake": 1.0, "handbrake": true}
	var ride := world.ride
	var P: Dictionary = ride.Phase
	world.seat_all([1, 0] as Array[int])
	world.car.lights_on = true
	ride.target = 1
	ride._pass_cool = 9999.0
	await _place(Ground.CURVE, -17.0)
	ride._rides = 0
	await shot("1_curva")
	ride._rides = 1
	ride.phase = P.TALK
	ride.seat = 1
	ride.on_curve = false
	ride.question = {"token": 901, "line": ride.Texts.FIRST[1][0], "gesture": ride.Texts.FIRST[1][1], "left": ride.Texts.FIRST[1][3], "right": ride.Texts.FIRST[1][2], "hot_left": false, "silence": ""}
	ride._wait = 0.0
	ride.force_look = 0.0
	ride._show()
	world.seats._look = Vector2(-0.5, -0.06)
	world.seats._idle = -999.0
	await shot("2_carona")
	world.seats._look = Vector2(-1.2, -0.12)
	await shot("2b_ao_lado")
	world.seats._look = Vector2(-0.5, -0.06)
	ride.seat = -1
	ride._show()
	world.seats._look = Vector2(-1.9, -0.1)
	await shot("2c_atras")
	ride.seat = 1
	ride._show()
	ride.given = 0.85
	world.seats._look = Vector2(0.0, -0.05)
	await shot("3_cedendo", 0.85)
	ride.question = {}
	ride._creep = 6.5
	ride.phase = P.STALL
	ride._show()
	# Com o farol morto só se vê a silhueta; aqui a lanterna a alcança.
	await shot("4_motor")
	ride.phase = P.THROWN
	ride._flights = 0
	ride.seat = 0
	ride.missing = 1
	world.seat_all([0, 0] as Array[int])
	ride._show()
	world.put_person(1, world.car.global_transform * Vector3(-3.4, 0.2, -1.2), world.car.global_rotation.y - 2.0)
	(world.hunters[1] as Node3D).lamp.show()
	await shot("5_troca")
	world.seat_all([1, 0] as Array[int])
	ride.missing = 0
	ride.phase = P.IDLE
	ride.lap = 2
	ride._show()
	await _place(Ground.BRIDGE, -26.0)
	await shot("6_ponte")
	await _place(Ground.MILL, -38.0)
	print("volta ", world.blocks._lap, " luz ", world.blocks._mill[0].visible, " ", world.blocks._mill[0].global_position, " carro ", world.car.global_position)
	await shot("7_serraria")
	await _place(Ground.GATE, -14.0)
	ride.phase = P.GATE
	ride._show()
	ride._clock = 0.0
	ride._wait = 99.0
	ride._say(ride.Texts.GATE, 0)
	await shot("8_portao")
	print("CAPTURAS OK")
	quit()


func _place(mark: Vector2, metres: float) -> void:
	# Nos passos da física: fora deles o corpo volta para onde estava.
	for i in range(3):
		await physics_frame
	world.put_car(Ground.pose(Ground.mark(mark) + metres).translated(Vector3(0, 0.12, 0)))
	for i in range(3):
		await physics_frame
	world.forest.look_from(world.car.global_position, true)
	world.undergrowth.look_from(world.car.global_position, true)
	world.seats._look = Vector2(0, -0.05)
	world.seats._idle = -999.0


func shot(name: String, given := 0.0) -> void:
	var wanted := OS.get_cmdline_user_args().slice(1)
	if not wanted.is_empty() and not name in wanted:
		return
	# Só os últimos quadros são desenhados; precisa de --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	for i in range(40):
		if i == 37:
			RenderingServer.render_loop_enabled = true
		world.ride.given = given
		world.ride._open_for = 0.0
		world.ride._clock = 0.1
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	print(name, " ", world.car.global_position.snapped(Vector3.ONE), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " triangulos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
