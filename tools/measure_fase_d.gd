extends SceneTree
# Sonda de rendimiento de la Fase D (Valdoria rehecha) en ventana real.
# CITY_PD_VIEW filtra vistas por subcadena de id (desarrollo por barrios).
# Uso: MSYS2_ARG_CONV_EXCL='--path' tools/Godot_v4.8-stable_win64_console.exe --path game --script res://_measure_fase_d.gd
# Mide dia/noche/lluvia en varias vistas y compara con los presupuestos de game/city_config.json.

const VIEWS := [
	{"id": "aerea", "from": Vector3(96.0, 74.0, 34.0), "to": Vector3(-4.0, 9.0, -150.0), "fov": 52.0, "mode": "dia", "aerial": true},
	{"id": "eje_alba_dia", "from": Vector3(10.5, 8.2, 16.5), "to": Vector3(-1.5, 1.4, -12.5), "fov": 60.0, "mode": "dia", "aerial": false},
	{"id": "eje_muelle_dia", "from": Vector3(-6.5, 3.4, -32.2), "to": Vector3(2.5, 0.6, -26.2), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "eje_puente_lluvia", "from": Vector3(8.6, 2.8, -33.0), "to": Vector3(-1.0, 1.0, -38.2), "fov": 66.0, "mode": "lluvia", "aerial": false},
	{"id": "puerta_sur_esplanada_dia", "from": Vector3(67.0, 3.6, 11.6), "to": Vector3(110.0, 2.0, 7.2), "fov": 66.0, "mode": "dia", "aerial": false},
	{"id": "puerta_sur_calle_dia", "from": Vector3(60.0, 3.8, -9.0), "to": Vector3(128.0, 2.8, -9.0), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "puerta_sur_calle_noche", "from": Vector3(60.0, 3.8, -9.0), "to": Vector3(128.0, 2.8, -9.0), "fov": 64.0, "mode": "noche", "aerial": false},
	{"id": "oficios_calle_dia", "from": Vector3(-36.0, 6.4, -104.5), "to": Vector3(30.0, 5.8, -104.5), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "oficios_calle_noche", "from": Vector3(-36.0, 6.4, -104.5), "to": Vector3(30.0, 5.8, -104.5), "fov": 64.0, "mode": "noche", "aerial": false},
	{"id": "mercado_plaza_dia", "from": Vector3(3.6, 6.4, -71.2), "to": Vector3(-1.0, 4.6, -82.6), "fov": 66.0, "mode": "dia", "aerial": false},
	{"id": "mercado_calle_dia", "from": Vector3(32.0, 5.6, -76.5), "to": Vector3(-32.0, 5.2, -76.5), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "mercado_plaza_noche", "from": Vector3(3.6, 6.4, -71.2), "to": Vector3(-1.0, 4.6, -82.6), "fov": 66.0, "mode": "noche", "aerial": false},
	{"id": "ribera_canal_dia", "from": Vector3(-11.0, 3.6, -33.6), "to": Vector3(24.0, 1.4, -40.5), "fov": 66.0, "mode": "dia", "aerial": false},
	{"id": "ribera_puente_lluvia", "from": Vector3(10.5, 3.2, -33.0), "to": Vector3(-2.0, 1.0, -39.0), "fov": 66.0, "mode": "lluvia", "aerial": false},
	{"id": "colina_plaza_dia", "from": Vector3(5.2, 22.6, -281.0), "to": Vector3(-1.0, 15.0, -257.0), "fov": 66.0, "mode": "dia", "aerial": false},
	{"id": "colina_calle_dia", "from": Vector3(-46.0, 14.0, -214.25), "to": Vector3(30.0, 13.4, -214.25), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "colina_plaza_noche", "from": Vector3(5.2, 22.6, -281.0), "to": Vector3(-1.0, 15.0, -257.0), "fov": 66.0, "mode": "noche", "aerial": false},
	{"id": "colina_plaza_lluvia", "from": Vector3(5.2, 22.6, -281.0), "to": Vector3(-1.0, 15.0, -257.0), "fov": 66.0, "mode": "lluvia", "aerial": false},
	{"id": "viejo_calle_dia", "from": Vector3(-6.0, 3.4, -9.0), "to": Vector3(-48.0, 2.6, -9.0), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "viejo_calle_noche", "from": Vector3(-6.0, 3.4, -9.0), "to": Vector3(-48.0, 2.6, -9.0), "fov": 64.0, "mode": "noche", "aerial": false},
	{"id": "murallas_oeste_dia", "from": Vector3(-146.2, 7.4, -60.5), "to": Vector3(-142.2, 3.0, -86.0), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "murallas_este_dia", "from": Vector3(146.2, 5.8, -60.5), "to": Vector3(142.2, 2.2, -86.0), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "murallas_alta_dia", "from": Vector3(-146.2, 11.6, -155.5), "to": Vector3(-142.2, 8.2, -187.0), "fov": 64.0, "mode": "dia", "aerial": false},
	{"id": "murallas_oeste_noche", "from": Vector3(-146.2, 7.4, -90.5), "to": Vector3(-142.2, 3.8, -115.0), "fov": 64.0, "mode": "noche", "aerial": false},
]
const FRAMES := 300
const WARM_MS := 1100


func _initialize() -> void:
	run()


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


func _count_nodes(n: Node, acc: Dictionary) -> void:
	acc["nodes"] += 1
	if n is MeshInstance3D:
		acc["mesh"] += 1
	if n is MultiMeshInstance3D:
		acc["multimesh"] += 1
	if n is OmniLight3D:
		acc["omni"] += 1
	if n is GPUParticles3D:
		acc["particles"] += 1
	for c in n.get_children():
		_count_nodes(c, acc)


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
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(rain)
	return rain


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.size = Vector2i(1280, 720)
	print("== MEDICION FASE D == display=", DisplayServer.get_name(), " renderer=", RenderingServer.get_current_rendering_method(), " size=", DisplayServer.window_get_size(), " vsync=", DisplayServer.window_get_vsync_mode())
	var man = JSON.parse_string(FileAccess.get_file_as_string("res://city_meta.json"))
	var bud: Dictionary = (man as Dictionary).get("budgets", {}) if typeof(man) == TYPE_DICTIONARY else {}
	if bud.is_empty():
		bud = {"fps_min": 60.0, "fps_p1_low": 45.0, "fps_target": 75.0, "frame_p95_ms": 20.0, "draw_calls_avg": 900.0, "draw_calls_peak": 1400.0, "draw_calls_aerial": 1800.0, "triangles_walk": 750000.0, "triangles_aerial": 1200000.0, "triangles_peak": 1000000.0, "video_mb": 700.0, "static_mb": 650.0, "nodes_total": 14000.0, "load_s": 5.0}
	var t_load := Time.get_ticks_msec()
	var packed = load("res://city/city.tscn")
	var city: Node = (packed as PackedScene).instantiate()
	root.add_child(city)
	await process_frame
	var load_ms := Time.get_ticks_msec() - t_load
	print("MEDICION carga_ms=", load_ms)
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
	cam.near = 0.12
	cam.far = 1400.0
	city.add_child(cam)
	var rain := _make_rain(cam)
	var acc := {"nodes": 0, "mesh": 0, "multimesh": 0, "omni": 0, "particles": 0}
	_count_nodes(city, acc)
	print("MEDICION escena=", acc)

	var results: Array = []
	# Calentamiento inicial de shaders.
	apply_mode("dia", env, sky_mat, sun, orig, rain)
	cam.position = Vector3(64.0, 47.0, -84.0)
	cam.look_at(Vector3(-4.0, 9.0, -150.0), Vector3.UP)
	cam.make_current()
	var warm0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - warm0 < 1400:
		await process_frame
	var view_filter := OS.get_environment("CITY_PD_VIEW")
	for view in VIEWS:
		if view_filter != "" and not str(view["id"]).contains(view_filter):
			continue
		var res: Dictionary = await measure_view(view, env, sky_mat, sun, orig, rain, cam)
		results.append(res)

	# Presupuestos y resumen.
	var ok_all := true
	var fails: Array = []
	if float(load_ms) > float(bud.get("load_s", 5.0)) * 1000.0:
		ok_all = false
		fails.append("carga %d ms > %.0f ms" % [load_ms, float(bud.get("load_s", 5.0)) * 1000.0])
	var sum_dc_ground := 0.0
	var n_ground := 0
	for r in results:
		var aerial := bool(r["aerial"])
		if float(r["fps_avg"]) < float(bud.get("fps_min", 60.0)):
			ok_all = false
			fails.append("%s fps %.1f < %.0f" % [str(r["id"]), float(r["fps_avg"]), float(bud.get("fps_min", 60.0))])
		if float(r["fps_p1"]) < float(bud.get("fps_p1_low", 45.0)):
			ok_all = false
			fails.append("%s 1%% bajo %.1f < %.0f" % [str(r["id"]), float(r["fps_p1"]), float(bud.get("fps_p1_low", 45.0))])
		if float(r["p95_ms"]) > float(bud.get("frame_p95_ms", 20.0)):
			ok_all = false
			fails.append("%s p95 %.2f ms > %.0f" % [str(r["id"]), float(r["p95_ms"]), float(bud.get("frame_p95_ms", 20.0))])
		if float(r["video_mb"]) > float(bud.get("video_mb", 700.0)) or float(r["static_mb"]) > float(bud.get("static_mb", 650.0)):
			ok_all = false
			fails.append("%s memoria video %.0f / estatica %.0f" % [str(r["id"]), float(r["video_mb"]), float(r["static_mb"])])
		if int(r["nodes"]) > int(bud.get("nodes_total", 14000.0)):
			ok_all = false
			fails.append("%s nodos %d" % [str(r["id"]), int(r["nodes"])])
		if aerial:
			if float(r["dc_avg"]) > float(bud.get("draw_calls_aerial", 1800.0)):
				ok_all = false
				fails.append("aerea draw calls %.0f > %.0f" % [float(r["dc_avg"]), float(bud.get("draw_calls_aerial", 1800.0))])
			if float(r["prim_avg"]) > float(bud.get("triangles_aerial", 1200000.0)):
				ok_all = false
				fails.append("aerea primitivas %.0f > %.0f" % [float(r["prim_avg"]), float(bud.get("triangles_aerial", 1200000.0))])
		else:
			sum_dc_ground += float(r["dc_avg"])
			n_ground += 1
			if float(r["dc_avg"]) > float(bud.get("draw_calls_avg", 900.0)):
				ok_all = false
				fails.append("%s draw calls %.0f > %.0f" % [str(r["id"]), float(r["dc_avg"]), float(bud.get("draw_calls_avg", 900.0))])
			if float(r["dc_peak"]) > float(bud.get("draw_calls_peak", 1400.0)):
				ok_all = false
				fails.append("%s draw calls pico %.0f > %.0f" % [str(r["id"]), float(r["dc_peak"]), float(bud.get("draw_calls_peak", 1400.0))])
			if float(r["prim_avg"]) > float(bud.get("triangles_walk", 750000.0)):
				ok_all = false
				fails.append("%s primitivas %.0f > %.0f" % [str(r["id"]), float(r["prim_avg"]), float(bud.get("triangles_walk", 750000.0))])
	var summary := {
		"fps_avg_min": 99999.0, "fps_p1_min": 99999.0, "p95_ms_max": 0.0, "dc_avg_ground": 0.0, "dc_peak_max": 0.0,
		"prim_avg_ground_max": 0.0, "video_mb_max": 0.0, "static_mb_max": 0.0, "nodes_scene": int(acc["nodes"]),
	}
	var fps_vals: Array = []
	for r in results:
		summary["fps_avg_min"] = minf(float(summary["fps_avg_min"]), float(r["fps_avg"]))
		summary["fps_p1_min"] = minf(float(summary["fps_p1_min"]), float(r["fps_p1"]))
		summary["p95_ms_max"] = maxf(float(summary["p95_ms_max"]), float(r["p95_ms"]))
		summary["dc_peak_max"] = maxf(float(summary["dc_peak_max"]), float(r["dc_peak"]))
		summary["video_mb_max"] = maxf(float(summary["video_mb_max"]), float(r["video_mb"]))
		summary["static_mb_max"] = maxf(float(summary["static_mb_max"]), float(r["static_mb"]))
		if not bool(r["aerial"]):
			summary["prim_avg_ground_max"] = maxf(float(summary["prim_avg_ground_max"]), float(r["prim_avg"]))
		fps_vals.append(float(r["fps_avg"]))
	summary["dc_avg_ground"] = snappedf(sum_dc_ground / maxf(1.0, float(n_ground)), 0.1)
	summary["fps_avg_min"] = snappedf(float(summary["fps_avg_min"]), 0.1)
	summary["fps_p1_min"] = snappedf(float(summary["fps_p1_min"]), 0.1)
	summary["p95_ms_max"] = snappedf(float(summary["p95_ms_max"]), 0.01)
	summary["video_mb_max"] = snappedf(float(summary["video_mb_max"]), 0.1)
	summary["static_mb_max"] = snappedf(float(summary["static_mb_max"]), 0.1)
	summary["prim_avg_ground_max"] = snappedf(float(summary["prim_avg_ground_max"]), 1.0)
	summary["load_ms"] = load_ms
	summary["budget_ok"] = ok_all
	print("MEDICION resumen=", summary)
	if fails.size() > 0:
		print("MEDICION incumplimientos=", fails)
	var out := {
		"probe": "measure_fase_d", "phase": "D", "display": DisplayServer.get_name(),
		"renderer": RenderingServer.get_current_rendering_method(), "window": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"vsync": DisplayServer.window_get_vsync_mode(), "frames_per_view": FRAMES, "warmup_ms": WARM_MS,
		"load_ms": load_ms, "scene_nodes_counted": acc, "views": results, "summary": summary, "budgets": bud, "ok": ok_all, "fails": fails,
	}
	var out_path := OS.get_environment("CITY_PD_OUT")
	if out_path == "":
		out_path = ProjectSettings.globalize_path("res://_measure_fase_d.json")
	var jf := FileAccess.open(out_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(out, "  ", true) + "\n")
		jf.close()
		print("MEDICION json=", out_path)
	else:
		print("MEDICION ERROR no se pudo escribir ", out_path)
	city.queue_free()
	await process_frame
	print("== FIN MEDICION == ok=", ok_all)
	quit(0 if ok_all else 1)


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


func measure_view(view: Dictionary, env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D, orig: Dictionary, rain: GPUParticles3D, cam: Camera3D) -> Dictionary:
	apply_mode(str(view["mode"]), env, sky_mat, sun, orig, rain)
	cam.fov = float(view["fov"])
	cam.position = view["from"]
	cam.look_at(view["to"], Vector3.UP)
	cam.make_current()
	var warm_until := Time.get_ticks_msec() + WARM_MS
	while Time.get_ticks_msec() < warm_until:
		await process_frame
	var n := FRAMES
	var times: Array = []
	var dc_sum := 0.0
	var dc_max := 0.0
	var prim_sum := 0.0
	var prim_max := 0.0
	var obj_sum := 0.0
	var t_last := Time.get_ticks_usec()
	for i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - t_last) / 1000.0
		t_last = now
		times.append(dt)
		var dc := float(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var pr := float(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		var ob := float(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		dc_sum += dc
		dc_max = maxf(dc_max, dc)
		prim_sum += pr
		prim_max = maxf(prim_max, pr)
		obj_sum += ob
	times.sort()
	var mean_ms := 0.0
	for t in times:
		mean_ms += float(t)
	mean_ms /= float(n)
	var p95_ms := float(times[clampi(int(ceil(0.95 * float(n))) - 1, 0, n - 1)])
	var slow_n: int = maxi(1, int(ceil(float(n) * 0.01)))
	var slow_sum := 0.0
	for i in range(n - slow_n, n):
		slow_sum += float(times[i])
	var slow_mean_ms := slow_sum / float(slow_n)
	var res := {
		"id": str(view["id"]), "mode": str(view["mode"]), "aerial": bool(view["aerial"]),
		"from": [float(view["from"].x), float(view["from"].y), float(view["from"].z)],
		"to": [float(view["to"].x), float(view["to"].y), float(view["to"].z)], "fov": float(view["fov"]),
		"fps_avg": snappedf(1000.0 / maxf(mean_ms, 0.001), 0.1),
		"fps_p1": snappedf(1000.0 / maxf(slow_mean_ms, 0.001), 0.1),
		"frame_ms_avg": snappedf(mean_ms, 0.001),
		"p95_ms": snappedf(p95_ms, 0.001),
		"dc_avg": snappedf(dc_sum / float(n), 0.1),
		"dc_peak": snappedf(dc_max, 0.0),
		"prim_avg": snappedf(prim_sum / float(n), 1.0),
		"prim_peak": snappedf(prim_max, 0.0),
		"obj_avg": snappedf(obj_sum / float(n), 0.1),
		"video_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0, 0.1),
		"static_mb": snappedf(float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0, 0.1),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	}
	print("MEASURE %s mode=%s fps=%.1f p1=%.1f p95=%.2fms dc=%.0f/%.0f prim=%.0f/%.0f video=%.0fMB static=%.0fMB nodes=%d" % [
		str(res["id"]), str(res["mode"]), float(res["fps_avg"]), float(res["fps_p1"]), float(res["p95_ms"]),
		float(res["dc_avg"]), float(res["dc_peak"]), float(res["prim_avg"]), float(res["prim_peak"]),
		float(res["video_mb"]), float(res["static_mb"]), int(res["nodes"])])
	return res
