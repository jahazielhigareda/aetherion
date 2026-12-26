extends SceneTree
# Sonda de rendimiento de la Fase F (juego integrado, ventana real 1280x720):
# mide 5 lugares x dia/noche (plaza central/Plaza de Alba, Campanas, Mercado, Ribera,
# Colina alta) con HUD, minimapa, carteles y poblacion ambiental activos.
# Uso: bash tools/measure_fase_f.sh
# Filtro de desarrollo: CITY_F_VIEW=plaza (subcadena del id).

const VIEWS := [
	{"id": "plaza_central_dia", "name": "Plaza de Alba (plaza central)", "pos": Vector3(0, 0, 8), "yaw": 0.0, "time": 10.0, "mode": "dia", "kind": "alta"},
	{"id": "plaza_central_noche", "name": "Plaza de Alba (plaza central)", "pos": Vector3(0, 0, 8), "yaw": 0.0, "time": 22.0, "mode": "noche", "kind": "alta"},
	{"id": "campanas_dia", "name": "Barrio de las Campanas", "pos": Vector3(2, 7.6, -132.0), "yaw": 0.0, "time": 10.0, "mode": "dia"},
	{"id": "campanas_noche", "name": "Barrio de las Campanas", "pos": Vector3(2, 7.6, -132.0), "yaw": 0.0, "time": 22.0, "mode": "noche"},
	{"id": "mercado_dia", "name": "Mercado", "pos": Vector3(0, 3.6, -75.0), "yaw": 0.0, "time": 10.0, "mode": "dia"},
	{"id": "mercado_noche", "name": "Mercado", "pos": Vector3(0, 3.6, -75.0), "yaw": 0.0, "time": 22.0, "mode": "noche"},
	{"id": "ribera_dia", "name": "Ribera", "pos": Vector3(0, 0, -49.8), "yaw": 0.0, "time": 10.0, "mode": "dia"},
	{"id": "ribera_noche", "name": "Ribera", "pos": Vector3(0, 0, -49.8), "yaw": 0.0, "time": 22.0, "mode": "noche"},
	{"id": "colina_dia", "name": "Colina alta", "pos": Vector3(-12.5, 18.0, -270.0), "yaw": 0.0, "time": 10.0, "mode": "dia"},
	{"id": "colina_noche", "name": "Colina alta", "pos": Vector3(-12.5, 18.0, -270.0), "yaw": 0.0, "time": 22.0, "mode": "noche"},
	{"id": "plaza_central_lluvia_dia", "name": "Plaza de Alba (lluvia)", "pos": Vector3(0, 0, 8), "yaw": 0.0, "time": 10.0, "mode": "lluvia", "weather": "lluvia", "kind": "alta"},
	{"id": "campanas_lluvia_noche", "name": "Barrio de las Campanas (lluvia)", "pos": Vector3(2, 7.6, -132.0), "yaw": 0.0, "time": 22.0, "mode": "lluvia", "weather": "lluvia"},
	{"id": "mercado_lluvia_dia", "name": "Mercado (lluvia)", "pos": Vector3(0, 3.6, -75.0), "yaw": 0.0, "time": 10.0, "mode": "lluvia", "weather": "lluvia"},
	{"id": "ribera_lluvia_noche", "name": "Ribera (lluvia)", "pos": Vector3(0, 0, -49.8), "yaw": 0.0, "time": 22.0, "mode": "lluvia", "weather": "lluvia"},
]
const FRAMES := 300
const WARM_MS := 1100

var fails: Array = []


func _initialize() -> void:
	run()


# RAM total del proceso (WorkingSet y pico) leida del propio PID por PowerShell.
func _ram_info() -> Dictionary:
	var pid := OS.get_process_id()
	var out: Array = []
	var ps := "(Get-Process -Id %d | Select-Object WorkingSet64,PeakWorkingSet64 | ConvertTo-Json -Compress)" % pid
	OS.execute("powershell", ["-NoProfile", "-Command", ps], out, false)
	var txt := ""
	if not out.is_empty():
		txt = str(out[0]).strip_edges()
	var parsed = JSON.parse_string(txt) if txt.begins_with("{") else null
	if parsed is Dictionary:
		return {"working_set_mb": snappedf(float(parsed.get("WorkingSet64", 0)) / 1048576.0, 0.1), "peak_mb": snappedf(float(parsed.get("PeakWorkingSet64", 0)) / 1048576.0, 0.1)}
	return {"working_set_mb": 0.0, "peak_mb": 0.0}


func _count_nodes(n: Node, acc: Dictionary) -> void:
	acc["nodes"] += 1
	if n is MeshInstance3D:
		acc["mesh"] += 1
	if n is MultiMeshInstance3D:
		acc["multimesh"] += 1
	if n is OmniLight3D:
		acc["omni"] += 1
	if n is SpotLight3D:
		acc["spot"] += 1
	if n is DirectionalLight3D:
		acc["dir"] += 1
	for c in n.get_children():
		_count_nodes(c, acc)


func _count_visible_lights(n: Node, acc: Dictionary, scene_root: Node = null) -> void:
	# Solo el mundo principal: los SubViewport (interior de casa) tienen mundo propio.
	if n is SubViewport:
		return
	if n is OmniLight3D or n is SpotLight3D:
		acc["nodes"] += 1
		if n.is_visible_in_tree():
			acc["visible"] += 1
			acc["active"] += 1
			if scene_root != null and n.get_parent() == scene_root:
				acc["preserved"] += 1
			elif str(n.get_path()).find("CiudadNueva/Luces") >= 0:
				acc["city_new"] += 1
			else:
				acc["other"] += 1
	for c in n.get_children():
		_count_visible_lights(c, acc, scene_root)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	var flt := OS.get_environment("CITY_F_VIEW")
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://city_config.json"))
	var bud: Dictionary = cfg.get("budgets", {}) if typeof(cfg) == TYPE_DICTIONARY else {}
	print("== MEDICION FASE F == headless=", OS.has_feature("headless"), " display=", DisplayServer.get_name(), " renderer=", RenderingServer.get_current_rendering_method())
	var SaveGame = load("res://save_game.gd")
	SaveGame.disabled = true
	var t_load := Time.get_ticks_msec()
	var scene = (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await _frames(12)
	var qenv := OS.get_environment("CITY_F_QUALITY")
	if qenv != "":
		var ClientOptions = load("res://client_options.gd")
		ClientOptions.ensure_loaded()
		ClientOptions.data["hd2d_quality"] = clampi(int(qenv), 0, 2)
		ClientOptions.apply_quality(scene.rig)
		print("CALIDAD hd2d_quality=", ClientOptions.data["hd2d_quality"], " msaa=", root.msaa_3d, " scale3d=", root.scaling_3d_scale, " sombra_sol=", scene.rig.sun.shadow_enabled)
	var load_ms := Time.get_ticks_msec() - t_load
	scene.refresh(0.0)
	await _frames(10)
	var acc := {"nodes": 0, "mesh": 0, "multimesh": 0, "omni": 0, "spot": 0, "dir": 0}
	_count_nodes(root, acc)
	var vlights := {"nodes": 0, "active": 0, "visible": 0, "preserved": 0, "city_new": 0, "other": 0}
	_count_visible_lights(root, vlights, scene)
	var ram_load := _ram_info()
	print("CARGA load_ms=%d nodos=%d city_root=%s ram_load_mb=%.1f" % [load_ms, int(acc["nodes"]), str(scene.town.city_root != null), float(ram_load["working_set_mb"])])
	var results: Array = []
	for v in VIEWS:
		if flt != "" and str(v["id"]).find(flt) < 0:
			continue
		var mode := str(v["mode"])
		scene.life.set_weather(str(v.get("weather", "soleado")))
		scene.life.set_time(float(v["time"]))
		scene.warp_point(v["pos"])
		scene.yaw = float(v["yaw"])
		scene.facing = 4
		await _frames(10)
		scene.refresh(0.0)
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
		var proc_sum := 0.0
		var phys_sum := 0.0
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
			proc_sum += float(Performance.get_monitor(Performance.TIME_PROCESS))
			phys_sum += float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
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
			"id": str(v["id"]), "name": str(v["name"]), "mode": mode, "kind": str(v.get("kind", "walk")),
			"pos": [float(v["pos"].x), float(v["pos"].y), float(v["pos"].z)], "yaw": float(v["yaw"]),
			"fps_avg": snappedf(1000.0 / maxf(mean_ms, 0.001), 0.1),
			"fps_p1": snappedf(1000.0 / maxf(slow_mean_ms, 0.001), 0.1),
			"frame_ms_avg": snappedf(mean_ms, 0.001),
			"p95_ms": snappedf(p95_ms, 0.001),
			"dc_avg": snappedf(dc_sum / float(n), 0.1),
			"dc_peak": snappedf(dc_max, 0.0),
			"prim_avg": snappedf(prim_sum / float(n), 1.0),
			"prim_peak": snappedf(prim_max, 0.0),
			"obj_avg": snappedf(obj_sum / float(n), 0.1),
			"process_ms": snappedf(proc_sum / float(n) * 1000.0, 2),
			"physics_ms": snappedf(phys_sum / float(n) * 1000.0, 2),
			"video_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0, 0.1),
			"static_mb": snappedf(float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0, 0.1),
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		}
		# Presupuestos de game/city_config.json
		var vf: Array = []
		if float(res["fps_avg"]) < float(bud.get("fps_min", 60.0)):
			vf.append("fps_avg %.1f < %.0f" % [float(res["fps_avg"]), float(bud.get("fps_min", 60.0))])
		if float(res["fps_p1"]) < float(bud.get("fps_p1_low", 45.0)):
			vf.append("fps_p1 %.1f < %.0f" % [float(res["fps_p1"]), float(bud.get("fps_p1_low", 45.0))])
		if float(res["p95_ms"]) > float(bud.get("frame_p95_ms", 20.0)):
			vf.append("p95 %.2f ms > %.1f" % [float(res["p95_ms"]), float(bud.get("frame_p95_ms", 20.0))])
		var high: bool = str(v.get("kind", "walk")) == "alta"
		var dc_avg_lim: float = float(bud.get("draw_calls_aerial", 1800.0)) if high else float(bud.get("draw_calls_avg", 900.0))
		var dc_peak_lim: float = float(bud.get("draw_calls_aerial", 1800.0)) if high else float(bud.get("draw_calls_peak", 1400.0))
		var prim_avg_lim: float = float(bud.get("triangles_aerial", 1200000.0)) if high else float(bud.get("triangles_walk", 750000.0))
		var prim_peak_lim: float = float(bud.get("triangles_aerial", 1200000.0)) if high else float(bud.get("triangles_peak", 1000000.0))
		if float(res["dc_avg"]) > dc_avg_lim:
			vf.append("dc_avg %.0f > %.0f" % [float(res["dc_avg"]), dc_avg_lim])
		if float(res["dc_peak"]) > dc_peak_lim:
			vf.append("dc_peak %.0f > %.0f" % [float(res["dc_peak"]), dc_peak_lim])
		if float(res["prim_avg"]) > prim_avg_lim:
			vf.append("prim_avg %.0f > %.0f" % [float(res["prim_avg"]), prim_avg_lim])
		if float(res["prim_peak"]) > prim_peak_lim:
			vf.append("prim_peak %.0f > %.0f" % [float(res["prim_peak"]), prim_peak_lim])
		if float(res["video_mb"]) > float(bud.get("video_mb", 700.0)):
			vf.append("video %.1f MB > %.0f" % [float(res["video_mb"]), float(bud.get("video_mb", 700.0))])
		if float(res["static_mb"]) > float(bud.get("static_mb", 650.0)):
			vf.append("static %.1f MB > %.0f" % [float(res["static_mb"]), float(bud.get("static_mb", 650.0))])
		if float(res["nodes"]) > float(bud.get("nodes_total", 14000.0)):
			vf.append("nodes %d > %.0f" % [int(res["nodes"]), float(bud.get("nodes_total", 14000.0))])
		res["fails"] = vf
		if not vf.is_empty():
			fails.append({"id": str(v["id"]), "fails": vf})
		results.append(res)
		print("MEDICION %s (%s/%s) fps=%.1f p1=%.1f p95=%.2fms proc=%.2fms phys=%.2fms dc=%.0f/%.0f prim=%.0f/%.0f video=%.0fMB static=%.0fMB nodes=%d %s" % [
			str(res["id"]), mode, str(res["kind"]), float(res["fps_avg"]), float(res["fps_p1"]), float(res["p95_ms"]),
			float(res["process_ms"]), float(res["physics_ms"]),
			float(res["dc_avg"]), float(res["dc_peak"]), float(res["prim_avg"]), float(res["prim_peak"]),
			float(res["video_mb"]), float(res["static_mb"]), int(res["nodes"]), "OK" if vf.is_empty() else "FAIL " + str(vf)])
	var ram_end := _ram_info()
	var ram_peak: float = maxf(float(ram_end.get("peak_mb", 0.0)), float(ram_load.get("working_set_mb", 0.0)))
	print("RAM working_set_mb=%.1f peak_mb=%.1f budget_mb=%.0f" % [float(ram_end.get("working_set_mb", 0.0)), ram_peak, float(bud.get("ram_mb", 2500.0))])
	if ram_peak > float(bud.get("ram_mb", 2500.0)):
		fails.append({"id": "ram", "fails": ["ram_peak %.1f MB > %.0f MB" % [ram_peak, float(bud.get("ram_mb", 2500.0))]]})
	if float(load_ms) > float(bud.get("load_s", 5.0)) * 1000.0:
		fails.append({"id": "carga", "fails": ["load_ms %d > %.0f" % [load_ms, float(bud.get("load_s", 5.0)) * 1000.0]]})
	if int(vlights["active"]) > int(bud.get("lights_real_total", 25.0)):
		fails.append({"id": "luces", "fails": ["omni+spot activas %d > %d" % [int(vlights["active"]), int(bud.get("lights_real_total", 25.0))]]})
	if int(vlights["visible"]) > int(bud.get("lights_visible", 16.0)):
		fails.append({"id": "luces", "fails": ["omni+spot visibles %d > %d" % [int(vlights["visible"]), int(bud.get("lights_visible", 16.0))]]})
	if int(vlights["city_new"]) > int(bud.get("lights_real_valdoria", 14.0)):
		fails.append({"id": "luces", "fails": ["capa nueva %d > %d" % [int(vlights["city_new"]), int(bud.get("lights_real_valdoria", 14.0))]]})
	if int(vlights["preserved"]) > int(bud.get("lights_real_preserved", 6.0)):
		fails.append({"id": "luces", "fails": ["casco preservado %d > %d" % [int(vlights["preserved"]), int(bud.get("lights_real_preserved", 6.0))]]})
	var summary := {
		"fps_avg_min": 1e9, "fps_p1_min": 1e9, "p95_ms_max": 0.0, "dc_avg_max": 0.0, "dc_peak_max": 0.0,
		"prim_avg_max": 0.0, "prim_peak_max": 0.0, "video_mb_max": 0.0, "static_mb_max": 0.0,
	}
	var walk_dc_sum := 0.0
	var walk_n := 0
	var walk_dc_peak := 0.0
	var alta_dc_max := 0.0
	var alta_n := 0
	for r in results:
		if str(r.get("kind", "walk")) == "alta":
			alta_n += 1
			alta_dc_max = maxf(alta_dc_max, float(r["dc_avg"]))
		else:
			walk_n += 1
			walk_dc_sum += float(r["dc_avg"])
			walk_dc_peak = maxf(walk_dc_peak, float(r["dc_peak"]))
		summary["fps_avg_min"] = minf(float(summary["fps_avg_min"]), float(r["fps_avg"]))
		summary["fps_p1_min"] = minf(float(summary["fps_p1_min"]), float(r["fps_p1"]))
		summary["p95_ms_max"] = maxf(float(summary["p95_ms_max"]), float(r["p95_ms"]))
		summary["dc_avg_max"] = maxf(float(summary["dc_avg_max"]), float(r["dc_avg"]))
		summary["dc_peak_max"] = maxf(float(summary["dc_peak_max"]), float(r["dc_peak"]))
		summary["prim_avg_max"] = maxf(float(summary["prim_avg_max"]), float(r["prim_avg"]))
		summary["prim_peak_max"] = maxf(float(summary["prim_peak_max"]), float(r["prim_peak"]))
		summary["video_mb_max"] = maxf(float(summary["video_mb_max"]), float(r["video_mb"]))
		summary["static_mb_max"] = maxf(float(summary["static_mb_max"]), float(r["static_mb"]))
	for k in ["fps_avg_min", "fps_p1_min"]:
		summary[k] = snappedf(float(summary[k]), 0.1) if not results.is_empty() else 0.0
	for k in ["p95_ms_max"]:
		summary[k] = snappedf(float(summary[k]), 0.01)
	for k in ["video_mb_max", "static_mb_max"]:
		summary[k] = snappedf(float(summary[k]), 0.1)
	summary["prim_avg_max"] = snappedf(float(summary["prim_avg_max"]), 1.0)
	summary["prim_peak_max"] = snappedf(float(summary["prim_peak_max"]), 1.0)
	summary["dc_peak_max"] = snappedf(float(summary["dc_peak_max"]), 0.0)
	summary["dc_walk_mean"] = snappedf(walk_dc_sum / float(maxi(walk_n, 1)), 0.1)
	summary["dc_walk_peak"] = snappedf(walk_dc_peak, 0.0)
	summary["dc_alta_max"] = snappedf(alta_dc_max, 0.1)
	summary["views_walk"] = walk_n
	summary["views_alta"] = alta_n
	summary["load_ms"] = load_ms
	summary["nodes_scene_tree"] = int(acc["nodes"])
	summary["ram_working_set_mb"] = float(ram_end.get("working_set_mb", 0.0))
	summary["ram_peak_mb"] = ram_peak
	summary["budget_ok"] = fails.is_empty()
	print("MEDICION resumen=", summary)
	if not fails.is_empty():
		print("MEDICION incumplimientos=", fails)
	var out := {
		"probe": "measure_fase_f", "phase": "F", "display": DisplayServer.get_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"window": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"vsync": DisplayServer.window_get_vsync_mode(), "frames_per_view": FRAMES, "warmup_ms": WARM_MS,
		"load_ms": load_ms, "scene_nodes_counted": acc, "visible_lights": vlights,
		"lights_detail": {"nodes_main_world": int(vlights["nodes"]), "active": int(vlights["active"]), "visible": int(vlights["visible"]), "preserved": int(vlights["preserved"]), "city_new": int(vlights["city_new"]), "other": int(vlights["other"])}, "budgets": bud,
		"budget_note": "Plaza de Alba es vista alta (camara a ~14 m sobre la plaza, encuadre de toda la ciudad): se compara con el presupuesto de vista aerea (<=1800 dc, <=1,2 M prim). El resto son vistas a pie (<=900 dc de media, pico <=1400). El HUD se mide aparte (18,0 dc en Mercado dia, objetivo <=80 cumplido el 26/12/2026; ver docs/VALDORIA_RENDIMIENTO.md). Desde el 26/12/2026 la sonda incluye 4 vistas de lluvia (plaza, campanas, mercado y ribera) y la RAM total del proceso (WorkingSet y pico, presupuesto ram_mb 2500).",
		"ram": {"load": ram_load, "end": ram_end, "peak_mb": ram_peak, "budget_mb": float(bud.get("ram_mb", 2500.0))},
		"views": results, "summary": summary, "ok": fails.is_empty(), "fails": fails,
	}
	var out_path := OS.get_environment("CITY_F_OUT")
	if out_path == "":
		out_path = ProjectSettings.globalize_path("res://../backups/valdoria_rehecha_faseF_20261226/logs/medicion_faseF.json")
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var jf := FileAccess.open(out_path, FileAccess.WRITE)
	if jf != null:
		jf.store_string(JSON.stringify(out, "  ", true) + "\n")
		jf.close()
		print("MEDICION json=", out_path)
	else:
		print("MEDICION ERROR no se pudo escribir ", out_path)
	scene.queue_free()
	await _frames(4)
	print("== FIN MEDICION FASE F == ok=", fails.is_empty())
	quit(0 if fails.is_empty() else 1)
