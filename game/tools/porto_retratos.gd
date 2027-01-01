## Tira os retratos de estúdio de Porto Amaro (assets/textures/porto/retrato_*.jpg), com janela:
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --script res://tools/porto_retratos.gd
## Rode de novo quando um rosto mudar. `-- PASTA` grava também a versão invertida, para conferir.
extends SceneTree

const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const WHO := ["lurdes", "moraes", "otavio", "jonas", "portraitist"]
const SIZE := Vector2i(560, 720)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Numa janela própria: a do jogo estica a imagem.
	var room := SubViewport.new()
	room.size = SIZE
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(room)
	var stage := Node3D.new()
	room.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#3b332a")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#cbbfa8")
	world.environment.ambient_light_energy = 0.55
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.5, PI - 0.6, 0)
	key.light_energy = 1.1
	stage.add_child(key)
	# O letreiro do estúdio: lido ao contrário, entrega o retrato impresso do avesso.
	var sign_text := Label3D.new()
	sign_text.text = "FOTO"
	sign_text.font_size = 70
	sign_text.pixel_size = 0.0009
	sign_text.modulate = Color("#b9a67e")
	sign_text.position = Vector3(-0.33, 1.8, 0.6)
	sign_text.rotation.y = PI
	stage.add_child(sign_text)
	var eye := Camera3D.new()
	eye.fov = 34.0
	stage.add_child(eye)
	var extra := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	for who: String in WHO:
		for mirrored: bool in ([false, true] if extra != "" else [false]):
			var person := Folk.figure(who, mirrored)
			stage.add_child(person)
			var tall: float = Folk.FACES[who][1]
			eye.look_at_from_position(Vector3(0, tall - 0.2, -1.2), Vector3(0, tall - 0.24, 0))
			person.get_meta(&"rig").animate(1.0, 0.0)
			sign_text.position.y = tall + 0.02
			for i in range(6):
				await process_frame
			await RenderingServer.frame_post_draw
			var image := room.get_texture().get_image()
			if mirrored:
				image.save_jpg("%s/%s_copia.jpg" % [extra, who], 0.9)
			else:
				# Papel velho: sépia, com a borda um pouco escura.
				for y in range(image.get_height()):
					for x in range(image.get_width()):
						var c := image.get_pixel(x, y)
						var v := c.get_luminance()
						var edge := Vector2(float(x) / image.get_width() - 0.5, float(y) / image.get_height() - 0.5).length()
						var old := Color(v * 1.06 + 0.03, v * 0.94 + 0.02, v * 0.76 + 0.01).lerp(c, 0.25)
						image.set_pixel(x, y, old * (1.0 - maxf(0.0, edge - 0.42) * 0.9))
				image.save_jpg("res://assets/textures/porto/retrato_%s.jpg" % who, 0.88)
				if extra != "":
					image.save_jpg("%s/%s.jpg" % [extra, who], 0.9)
			person.free()
	print("RETRATOS OK")
	quit()
