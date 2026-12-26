extends SceneTree
# Sonda de capturas y rendimiento de la Fase E en ventana real 1280x720:
# juego integrado (preview.tscn) con HUD, minimapa nuevo, carteles, ambiente y poblacion.
# Uso: MSYS2_ARG_CONV_EXCL='--path' tools/Godot_v4.8-stable_win64_console.exe --path game --script res://probe_e.gd

const SHOTS := [
	{"nm": "valdoria_faseE_puerta_sur_dia.png", "pos": Vector3(0, 0, 22), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_plaza_alba_dia.png", "pos": Vector3(0, 0, 8), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_terraza_dia.png", "pos": Vector3(0, 1.8, -15.5), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_puente_mayor_dia.png", "pos": Vector3(0, 0.45, -33), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_mercado_dia.png", "pos": Vector3(0, 3.6, -71.5), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_mercado_noche.png", "pos": Vector3(0, 3.6, -71.5), "yaw": 0.0, "mode": "noche"},
	{"nm": "valdoria_faseE_oficios_dia.png", "pos": Vector3(0, 4.6, -104.5), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_colina_cima_dia.png", "pos": Vector3(-12.5, 18, -267.0), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_ribera_dia.png", "pos": Vector3(0, 0, -49.8), "yaw": 0.0, "mode": "dia"},
	{"nm": "valdoria_faseE_lluvia_mercado.png", "pos": Vector3(0, 3.6, -71.5), "yaw": 0.0, "mode": "lluvia"},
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


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	out_dir = OS.get_environment("CITY_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://../docs")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== CAPTURAS FASE E == headless=", OS.has_feature("headless"), " display=", DisplayServer.get_name(), " out=", out_dir)
	var SaveGame = load("res://save_game.gd")
	SaveGame.disabled = true
	var scene = (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await frames(20)
	scene.refresh(0.0)
	for s in SHOTS:
		var mode := str(s.get("mode", "dia"))
		if mode == "noche":
			scene.life.set_time(22.0)
			scene.life.set_weather("soleado")
		elif mode == "lluvia":
			scene.life.set_time(10.5)
			scene.life.set_weather("lluvia")
		else:
			scene.life.set_time(10.0)
			scene.life.set_weather("soleado")
		scene.warp_point(s["pos"])
		scene.yaw = float(s.get("yaw", 0.0))
		scene.facing = 4
		await frames(22)
		scene.refresh(0.0)
		await frames(4)
		var fps_acc := 0.0
		var draws := 0.0
		var prims := 0.0
		var samples := 12
		for k in samples:
			await process_frame
			fps_acc += Engine.get_frames_per_second()
			draws += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			prims += float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		await shot(str(s["nm"]), fps_acc / float(samples), draws / float(samples), prims / float(samples))
	scene.queue_free()
	await frames(4)
	print("== FIN CAPTURAS FASE E ==")
	quit(0)
