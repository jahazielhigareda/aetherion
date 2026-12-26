extends SceneTree
# Sonda de capturas de la Fase C (Barrio de las Campanas): ventana real 1280x720.
# Uso: MSYS2_ARG_CONV_EXCL='--path' tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_shot_campanas.gd

const SHOTS := [
	{"nm": "faseC_aerea_dia.png", "from": Vector3(64.0, 47.0, -84.0), "to": Vector3(-4.0, 9.0, -150.0), "fov": 52.0, "mode": "dia"},
	{"nm": "faseC_plaza_dia.png", "from": Vector3(17.0, 9.35, -137.2), "to": Vector3(-11.5, 9.7, -131.8), "fov": 64.0, "mode": "dia"},
	{"nm": "faseC_calle_sur_este.png", "from": Vector3(50.0, 9.3, -146.0), "to": Vector3(-6.0, 9.1, -146.0), "fov": 64.0, "mode": "dia"},
	{"nm": "faseC_calle_sur_oeste.png", "from": Vector3(-112.0, 9.3, -146.0), "to": Vector3(-70.0, 9.1, -146.2), "fov": 64.0, "mode": "dia"},
	{"nm": "faseC_calle_norte.png", "from": Vector3(48.0, 10.9, -175.0), "to": Vector3(4.0, 10.5, -175.0), "fov": 64.0, "mode": "dia"},
	{"nm": "faseC_callejon.png", "from": Vector3(-68.5, 9.3, -133.4), "to": Vector3(-104.0, 9.1, -133.4), "fov": 68.0, "mode": "dia"},
	{"nm": "faseC_patio.png", "from": Vector3(5.6, 10.85, -187.0), "to": Vector3(11.0, 9.8, -180.0), "fov": 64.0, "mode": "dia"},
	{"nm": "faseC_cruce_escalera.png", "from": Vector3(8.5, 9.3, -149.0), "to": Vector3(-1.0, 8.5, -156.2), "fov": 66.0, "mode": "dia"},
	{"nm": "faseC_plaza_noche.png", "from": Vector3(17.0, 9.35, -137.2), "to": Vector3(-11.5, 9.7, -131.8), "fov": 64.0, "mode": "noche"},
	{"nm": "faseC_calle_sur_noche.png", "from": Vector3(50.0, 9.3, -146.0), "to": Vector3(-6.0, 9.1, -146.0), "fov": 64.0, "mode": "noche"},
	{"nm": "faseC_calle_sur_lluvia.png", "from": Vector3(50.0, 9.3, -146.0), "to": Vector3(-6.0, 9.1, -146.0), "fov": 64.0, "mode": "lluvia"},
	{"nm": "faseC_plaza_lluvia.png", "from": Vector3(17.0, 9.35, -137.2), "to": Vector3(-11.5, 9.7, -131.8), "fov": 64.0, "mode": "lluvia"},
	{"nm": "faseC_aerea_noche.png", "from": Vector3(64.0, 47.0, -84.0), "to": Vector3(-4.0, 9.0, -150.0), "fov": 52.0, "mode": "noche"},
]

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


func _find_env(n: Node) -> WorldEnvironment:
	if n is WorldEnvironment:
		return n as WorldEnvironment
	for c in n.get_children():
		var r := _find_env(c)
		if r != null:
			return r
	return null


func _find_sun(n: Node) -> DirectionalLight3D:
	if n is DirectionalLight3D:
		return n as DirectionalLight3D
	for c in n.get_children():
		var r := _find_sun(c)
		if r != null:
			return r
	return null


func _make_rain(cam: Camera3D) -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.name = "LluviaSonda"
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22.0, 0.4, 22.0)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 1.5
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 19.0
	pm.gravity = Vector3(0.0, -16.0, 0.0)
	pm.scale_min = 0.8
	pm.scale_max = 1.35
	rain.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.024, 0.62, 0.024)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.84, 0.92, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.material = mat
	rain.draw_pass_1 = bm
	rain.amount = 2400
	rain.lifetime = 0.85
	rain.preprocess = 0.65
	rain.local_coords = true
	rain.visibility_aabb = AABB(Vector3(-24.0, -24.0, -24.0), Vector3(48.0, 48.0, 48.0))
	rain.position = Vector3(0.0, 9.0, 0.0)
	rain.emitting = true
	rain.visible = false
	cam.add_child(rain)
	return rain


func _initialize() -> void:
	run()


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	out_dir = OS.get_environment("CITY_OUT")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://_shots_city")
	DirAccess.make_dir_recursive_absolute(out_dir)
	print("== CAPTURAS FASE C == headless=", OS.has_feature("headless"), " display=", DisplayServer.get_name(), " out=", out_dir)
	var city: Node = (load("res://city/city.tscn") as PackedScene).instantiate()
	root.add_child(city)
	await frames(25)
	var we := _find_env(city)
	var sun := _find_sun(city)
	var env: Environment = we.environment if we != null else null
	var sky_mat: ProceduralSkyMaterial = null
	if env != null and env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		sky_mat = env.sky.sky_material as ProceduralSkyMaterial
	var orig := {}
	if env != null:
		orig["ambient"] = env.ambient_light_energy
		orig["fog_col"] = env.fog_light_color
		orig["fog_dens"] = env.fog_density
		orig["glow_int"] = env.glow_intensity
		orig["exposure"] = env.tonemap_exposure
	if sky_mat != null:
		orig["sky_top"] = sky_mat.sky_top_color
		orig["sky_hor"] = sky_mat.sky_horizon_color
		orig["gnd_bot"] = sky_mat.ground_bottom_color
		orig["gnd_hor"] = sky_mat.ground_horizon_color
	if sun != null:
		orig["sun_e"] = sun.light_energy
		orig["sun_col"] = sun.light_color
	var cam := Camera3D.new()
	cam.name = "CamaraSonda"
	cam.near = 0.12
	cam.far = 1400.0
	city.add_child(cam)
	var rain := _make_rain(cam)
	for s in SHOTS:
		apply_mode(str(s["mode"]), env, sky_mat, sun, orig, rain)
		cam.fov = float(s["fov"])
		cam.position = s["from"]
		cam.look_at(s["to"], Vector3.UP)
		cam.make_current()
		await frames(14)
		await shot(str(s["nm"]))
	city.queue_free()
	await frames(6)
	print("== FIN CAPTURAS == out=", out_dir)
	quit(0)


func apply_mode(mode: String, env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D, orig: Dictionary, rain: GPUParticles3D) -> void:
	if env != null and not orig.is_empty():
		env.ambient_light_energy = float(orig["ambient"])
		env.fog_light_color = orig["fog_col"]
		env.fog_density = float(orig["fog_dens"])
		env.glow_intensity = float(orig["glow_int"])
		env.tonemap_exposure = float(orig["exposure"])
	if sky_mat != null and not orig.is_empty():
		sky_mat.sky_top_color = orig["sky_top"]
		sky_mat.sky_horizon_color = orig["sky_hor"]
		sky_mat.ground_bottom_color = orig["gnd_bot"]
		sky_mat.ground_horizon_color = orig["gnd_hor"]
	if sun != null and not orig.is_empty():
		sun.light_energy = float(orig["sun_e"])
		sun.light_color = orig["sun_col"]
	if rain != null:
		rain.visible = false
	if mode == "noche":
		if sky_mat != null:
			sky_mat.sky_top_color = Color("0c1428")
			sky_mat.sky_horizon_color = Color("253255")
			sky_mat.ground_bottom_color = Color("10141f")
			sky_mat.ground_horizon_color = Color("232b40")
		if env != null:
			env.ambient_light_energy = 0.34
			env.fog_light_color = Color(0.06, 0.08, 0.15)
			env.fog_density = 0.0014
			env.glow_intensity = 0.28
		if sun != null:
			sun.light_energy = 0.15
			sun.light_color = Color("8ea6d6")
	elif mode == "lluvia":
		if sky_mat != null:
			sky_mat.sky_top_color = Color("4b5666")
			sky_mat.sky_horizon_color = Color("8a95a3")
			sky_mat.ground_bottom_color = Color("454a52")
			sky_mat.ground_horizon_color = Color("7a838e")
		if env != null:
			env.ambient_light_energy = 0.48
			env.fog_light_color = Color(0.62, 0.67, 0.72)
			env.fog_density = 0.0026
		if sun != null:
			sun.light_energy = 0.55
			sun.light_color = Color("cfd8e2")
		if rain != null:
			rain.visible = true
