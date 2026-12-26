extends SceneTree
# Sonda de capturas de la Fase B (Valdoria rehecha): samples.tscn (5 tipos) y relieve de city.tscn.
# Uso: MSYS2_ARG_CONV_EXCL='--path' tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_shot_city.gd

var out_dir := ""


func frames(n: int) -> void:
	for i in n:
		await process_frame


func shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		print("INFO captura %s: sin imagen" % nm)
		return
	var err := img.save_png(out_dir.path_join(nm))
	print("INFO captura %s (%dx%d, err %d)" % [nm, img.get_width(), img.get_height(), err])


func city_shot(cam: Camera3D, nm: String, from: Vector3, to: Vector3, fov_v: float) -> void:
	cam.fov = fov_v
	cam.position = from
	cam.look_at(to, Vector3.UP)
	cam.make_current()
	await frames(8)
	await shot(nm)


func _initialize() -> void:
	out_dir = OS.get_environment("CITY_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_shots_city")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== CAPTURAS FASE B == headless=", OS.has_feature("headless"), " display=", DisplayServer.get_name(), " out=", out_dir)
	# 1) Muestras: una casa de cada tipo.
	var sroot: Node = (load("res://city/samples.tscn") as PackedScene).instantiate()
	root.add_child(sroot)
	await frames(20)
	var scam := sroot.get_node_or_null("Camara") as Camera3D
	if scam != null:
		scam.make_current()
	await frames(6)
	await shot("faseB_tipos.png")
	sroot.queue_free()
	await frames(6)
	# 2) Relieve de la ciudad.
	var croot: Node = (load("res://city/city.tscn") as PackedScene).instantiate()
	root.add_child(croot)
	await frames(25)
	var cam := Camera3D.new()
	cam.near = 0.15
	cam.far = 1400.0
	croot.add_child(cam)
	await city_shot(cam, "faseB_aerea.png", Vector3(112.0, 105.0, 62.0), Vector3(0.0, 5.0, -136.0), 50.0)
	await city_shot(cam, "faseB_puente_canal.png", Vector3(-24.0, 7.2, -17.5), Vector3(0.0, 0.8, -33.5), 48.0)
	await city_shot(cam, "faseB_escalinatas.png", Vector3(31.0, 13.5, -137.0), Vector3(0.0, 8.2, -159.0), 48.0)
	await city_shot(cam, "faseB_colina.png", Vector3(-46.0, 29.0, -212.0), Vector3(0.0, 18.5, -266.0), 50.0)
	await city_shot(cam, "faseB_mercado.png", Vector3(-38.0, 8.6, -52.0), Vector3(4.0, 4.2, -86.0), 50.0)
	croot.queue_free()
	await frames(6)
	print("== FIN CAPTURAS ==")
	quit(0)
