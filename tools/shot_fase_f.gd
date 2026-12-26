extends SceneTree
# Fase F: capturas de referencia del juego integrado (preview.tscn, 1280x720):
# plano aereo dia/noche (camara libre) y una vista de cada uno de los 8 barrios con HUD.
# Uso: bash tools/shot_fase_f.sh

const AERIALS := [
	{"nm": "valdoria_faseF_aerea_dia.png", "pos": Vector3(0, 155, 85), "target": Vector3(0, 0, -135), "mode": "dia"},
	{"nm": "valdoria_faseF_aerea_noche.png", "pos": Vector3(0, 155, 85), "target": Vector3(0, 0, -135), "mode": "noche"},
]
const BARRIOS := [
	{"nm": "valdoria_faseF_puerta_sur_dia.png", "pos": Vector3(-96, 1.0, -9), "yaw": 1.5708},
	{"nm": "valdoria_faseF_barrio_viejo_dia.png", "pos": Vector3(-50, 1.0, -9), "yaw": -1.5708},
	{"nm": "valdoria_faseF_ribera_dia.png", "pos": Vector3(0, 0, -49.8), "yaw": 0.0},
	{"nm": "valdoria_faseF_mercado_dia.png", "pos": Vector3(0, 3.6, -75), "yaw": 0.0},
	{"nm": "valdoria_faseF_oficios_dia.png", "pos": Vector3(0, 4.6, -104.5), "yaw": 0.0},
	{"nm": "valdoria_faseF_campanas_dia.png", "pos": Vector3(2, 7.6, -132), "yaw": 0.0},
	{"nm": "valdoria_faseF_murallas_dia.png", "pos": Vector3(-147.4, 4.6, -92), "yaw": 0.0},
	{"nm": "valdoria_faseF_colina_alta_dia.png", "pos": Vector3(-12.5, 18, -267.0), "yaw": 0.0},
]

var out_dir := ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(nm: String, fps_acc: float, draws: float, prims: float) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("INFO captura %s: sin imagen" % nm)
		return
	var err := img.save_png(out_dir.path_join(nm))
	print("INFO captura %s (%dx%d, err %d) fps=%.1f draw_calls=%d prims=%d" % [nm, img.get_width(), img.get_height(), err, fps_acc, int(draws), int(prims)])


func _initialize() -> void:
	run()


func set_time(scene, mode: String) -> void:
	if mode == "noche":
		scene.life.set_time(22.0)
		scene.life.set_weather("soleado")
	else:
		scene.life.set_time(10.0)
		scene.life.set_weather("soleado")


func sample_shot(nm: String) -> void:
	var fps_acc := 0.0
	var draws := 0.0
	var prims := 0.0
	var samples := 12
	for k in samples:
		await process_frame
		fps_acc += Engine.get_frames_per_second()
		draws += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		prims += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	await shot(nm, fps_acc / float(samples), draws / float(samples), prims / float(samples))


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	out_dir = OS.get_environment("CITY_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://../docs")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== CAPTURAS FASE F == headless=", OS.has_feature("headless"), " display=", DisplayServer.get_name(), " out=", out_dir)
	var SaveGame = load("res://save_game.gd")
	SaveGame.disabled = true
	var scene = (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await frames(20)
	scene.refresh(0.0)
	# Aereas: se congela el proceso del juego y se coloca la camara libre.
	for a in AERIALS:
		set_time(scene, str(a["mode"]))
		scene.warp_point(Vector3(0, 0, 8))
		scene.yaw = 0.0
		scene.facing = 4
		await frames(18)
		scene.refresh(0.0)
		scene.set_physics_process(false)
		scene.set_process(false)
		scene.rig.lens.dof_blur_far_enabled = false
		scene.rig.lens.dof_blur_near_enabled = false
		scene.rig.blur = 0.0
		scene.cam.global_position = a["pos"]
		scene.cam.look_at(a["target"], Vector3.UP)
		scene.hud.near_hint = ""
		scene.hud.debug_line = str(scene.hud.debug_line).replace("Enfoque activado", "Enfoque apagado")
		scene.hud.queue_redraw()
		await frames(8)
		await sample_shot(str(a["nm"]))
		scene.set_physics_process(true)
		scene.set_process(true)
	# Barrios: camara de juego normal, de dia.
	for b in BARRIOS:
		set_time(scene, "dia")
		scene.warp_point(b["pos"])
		scene.yaw = float(b.get("yaw", 0.0))
		scene.facing = 4
		await frames(22)
		scene.refresh(0.0)
		await frames(4)
		await sample_shot(str(b["nm"]))
	scene.queue_free()
	await frames(4)
	print("== FIN CAPTURAS FASE F ==")
	quit(0)
