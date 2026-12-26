extends SceneTree
# Prueba de cierre de Valdoria rehecha (Fase F):
# - la ciudad carga identica en dos procesos hijos (SHA-256 y posiciones),
# - puntos de aparicion validos (21),
# - navegacion Puerta Sur -> terraza del campanario y -> cima de la Colina,
# - colisiones sin huecos (casas, muros, calles, puentes y puertas),
# - nodos y presupuestos del manifiesto (las llamadas de dibujo reales se miden
#   en ventana real con tools/measure_fase_f.gd; en modo con ventana tambien se comprueban aqui).
# Uso: bash tools/test_city.sh (copia este archivo a game/_test_city.gd y lo ejecuta headless).

const Plan = preload("res://_city_plan.gd")
const CityE = preload("res://city_e.gd")
const WORLD_SHA := "7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392"
const DATA_SHA := "9e11063234f717daf539f291483083057ed62388226a0f36a1478134162da94b"
const PASSABLE_SOLIDS := ["puerta", "puerta_agua", "arco"]

var passed := 0
var failed := 0


func ok(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL %s%s" % [name, "" if detail == "" else " :: " + detail])


func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count_nodes(ch)
	return c


func _norm(v: float) -> float:
	return snappedf(v, 0.001)


func _positions_of(scene) -> Array:
	var out: Array = []
	for sp in scene.world.spots:
		out.append(["spot", str(sp[0]), _norm(float(sp[1])), _norm(float(sp[3])), _norm(float(sp[2]))])
	for v in CityE.visitable_list():
		var d: Array = v.get("door", [0, 0, 0])
		var f: Array = v.get("front", [0, 0, 0])
		out.append(["visitable", str(v.get("id", "")), _norm(float(d[0])), _norm(float(d[1])), _norm(float(d[2])), _norm(float(f[0])), _norm(float(f[1])), _norm(float(f[2]))])
	for s in CityE.signs():
		out.append(["sign", str(s.get("id", s.get("text", ""))), _norm(float(s.get("x", 0.0))), _norm(float(s.get("y", 0.0))), _norm(float(s.get("z", 0.0)))])
	for s2 in scene.world.solids:
		out.append(["solid", str(s2.get("name", "")), _norm(float(s2.get("x", 0.0))), _norm(float(s2.get("y", 0.0))), _norm(float(s2.get("z", 0.0))), bool(s2.get("disabled", false))])
	for f2 in scene.world.floors:
		out.append(["floor", str(f2.get("name", "")), _norm(float(f2.get("x", 0.0))), _norm(float(f2.get("y", 0.0))), _norm(float(f2.get("z", 0.0)))])
	return out


func _dir_hash(path: String) -> String:
	var names: Array = []
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".res") or f.ends_with(".tscn") or f.ends_with(".tres"):
			names.append(f)
	names.sort()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	for nm in names:
		var p := path.path_join(str(nm))
		hc.update((str(nm) + "\n").to_utf8_buffer())
		hc.update(FileAccess.get_file_as_bytes(p))
	return hc.finish().hex_encode()


func _snapshot(scene) -> Dictionary:
	var pos := _positions_of(scene)
	var meta_text := FileAccess.get_file_as_string("res://city_meta.json")
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	var tscn := FileAccess.get_file_as_bytes("res://city/city.tscn")
	var meshes_sha := _dir_hash("res://city/meshes")
	var core := {
		"spots": scene.world.spots.size(),
		"floors": scene.world.floors.size(),
		"solids": scene.world.solids.size(),
		"visitable": CityE.visitable_list().size(),
		"signs": CityE.signs().size(),
		"district": (CityE.fe().get("districts", []) as Array).size(),
		"meta_sha": Plan.sha256_text(meta_text),
		"cfg_sha": Plan.sha256_text(cfg_text),
		"tscn_sha": _sha_bytes(tscn),
		"meshes_sha": meshes_sha,
		"positions": pos,
	}
	var snap := core.duplicate(true)
	snap["hash"] = Plan.sha256_text(JSON.stringify(core, "", true))
	return snap


func _sha_bytes(b: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(b)
	return hc.finish().hex_encode()


func _load_scene() -> Node:
	var SaveGame = load("res://save_game.gd")
	SaveGame.disabled = true
	var sc = (load("res://preview.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 8:
		await process_frame
	return sc


func _child_snapshot(out_path: String) -> void:
	var sc = await _load_scene()
	var snap := _snapshot(sc)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(snap, "", true))
		f.close()
		print("SNAPSHOT hash=%s positions=%d" % [str(snap["hash"]), (snap["positions"] as Array).size()])
		quit(0)
	else:
		print("SNAPSHOT ERROR no se pudo escribir ", out_path)
		quit(1)


func _walk_y(scene, x: float, z: float) -> float:
	# Busca una altura de suelo pisable entre los suelos que cubren el punto.
	for f in scene.world.floors:
		if not scene.inside(f, x, z):
			continue
		var fy: float = scene.level(f, x, z)
		var gy: float = scene.ground(x, z, fy + 0.05)
		if not is_inf(gy) and not is_nan(gy) and absf(gy - fy) <= 0.3:
			return gy
	return INF


func _floor_under(scene, x: float, z: float) -> bool:
	for f in scene.world.floors:
		if scene.inside(f, x, z):
			return true
	return false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var si := args.find("--snapshot")
	if si >= 0 and si + 1 < args.size():
		await _child_snapshot(args[si + 1])
		return
	var wd = create_timer(180.0)
	wd.timeout.connect(func(): print("FAIL watchdog de prueba"); quit(2))
	await run_all()


func run_all() -> void:
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	var man_text := FileAccess.get_file_as_string("res://city_meta.json")
	var cfg = JSON.parse_string(cfg_text)
	var mand = JSON.parse_string(man_text)
	ok(typeof(cfg) == TYPE_DICTIONARY and typeof(mand) == TYPE_DICTIONARY, "config y manifiesto cargan")
	if typeof(cfg) != TYPE_DICTIONARY or typeof(mand) != TYPE_DICTIONARY:
		print("test_city: PASS %d / FAIL %d" % [passed, failed])
		quit(1)
		return

	var sc = await _load_scene()
	var town = sc.town
	var parent_snap := _snapshot(sc)

	# ---- 1. Dos procesos hijos cargan la ciudad identica ----
	var tmpl := OS.get_temp_dir().path_join("valdoria_test_city_%d" % OS.get_process_id())
	var f1 := tmpl + "_1.json"
	var f2 := tmpl + "_2.json"
	var exe := OS.get_executable_path()
	var proj := ProjectSettings.globalize_path("res://")
	var out1: Array = []
	var out2: Array = []
	var rc1 := OS.execute(exe, ["--headless", "--path", proj, "--script", "res://_test_city.gd", "--", "--snapshot", f1], out1, true)
	var rc2 := OS.execute(exe, ["--headless", "--path", proj, "--script", "res://_test_city.gd", "--", "--snapshot", f2], out2, true)
	var s1 = JSON.parse_string(FileAccess.get_file_as_string(f1)) if FileAccess.file_exists(f1) else null
	var s2 = JSON.parse_string(FileAccess.get_file_as_string(f2)) if FileAccess.file_exists(f2) else null
	ok(rc1 == 0 and rc2 == 0 and typeof(s1) == TYPE_DICTIONARY and typeof(s2) == TYPE_DICTIONARY, "determinismo: dos procesos hijos cargan la ciudad (rc %d/%d)" % [rc1, rc2], str(out1) + " " + str(out2))
	var same_hash := typeof(s1) == TYPE_DICTIONARY and typeof(s2) == TYPE_DICTIONARY and str(s1.get("hash", "")) == str(s2.get("hash", "")) and str(s1.get("hash", "")) == str(parent_snap.get("hash", ""))
	ok(same_hash and str(parent_snap.get("hash", "")).length() == 64, "determinismo: mismo SHA-256 de la ciudad en dos procesos (y en el proceso de prueba)", str(parent_snap.get("hash", "")))
	var same_pos := false
	if typeof(s1) == TYPE_DICTIONARY and typeof(s2) == TYPE_DICTIONARY:
		var pp = JSON.parse_string(JSON.stringify(parent_snap.get("positions", [])))
		var j1 := JSON.stringify(s1.get("positions", []))
		var j2 := JSON.stringify(s2.get("positions", []))
		var jp := JSON.stringify(pp)
		same_pos = j1 == j2 and j1 == jp
		if not same_pos:
			print("DBG pos j1==j2:", j1 == j2, " j1==jp:", j1 == jp, " len ", j1.length(), " ", j2.length(), " ", jp.length())
			var a1: Array = s1.get("positions", [])
			var ap: Array = pp as Array
			for di in range(mini(a1.size(), ap.size())):
				if JSON.stringify(a1[di]) != JSON.stringify(ap[di]):
					print("DBG diff ", di, " child=", JSON.stringify(a1[di]), " parent=", JSON.stringify(ap[di]))
					break
	ok(same_pos and (parent_snap.get("positions", []) as Array).size() == 870, "determinismo: mismas posiciones de apariciones, visitables, carteles, solidos y suelos", "%d posiciones" % (parent_snap.get("positions", []) as Array).size())
	if FileAccess.file_exists(f1):
		DirAccess.remove_absolute(f1)
	if FileAccess.file_exists(f2):
		DirAccess.remove_absolute(f2)

	# ---- 2. Manifiesto, hashes y preservacion ----
	ok(int(cfg.get("seed", 0)) == 20261225, "semilla fija 20261225 en city_config.json")
	var sin_hash: Dictionary = mand.duplicate(true)
	sin_hash.erase("manifest_sha256")
	ok(str(mand.get("manifest_sha256", "")) == Plan.sha256_text(Plan.canonical(sin_hash)), "manifiesto: manifest_sha256 valido", str(mand.get("manifest_sha256", "")))
	ok(str(mand.get("source_sha256", "")) == Plan.sha256_text(cfg_text), "manifiesto: source_sha256 valido")
	ok(Plan.sha256_text(FileAccess.get_file_as_string("res://world.json")) == WORLD_SHA, "world.json sin cambios")
	ok(Plan.sha256_text(FileAccess.get_file_as_string("res://data.json")) == DATA_SHA, "data.json sin cambios")
	ok(town.city_root != null and town.city_root.name == "CiudadNueva" and town.city_population.size() == 64 and town.city_animals.size() == 12 and town.city_birds.size() == 10, "escena integrada: CiudadNueva y poblacion ambiental (64/12/10)")

	# ---- 3. Nodos y presupuestos ----
	var bud: Dictionary = cfg.get("budgets", {})
	var scn: Dictionary = mand.get("scene", {})
	var nodes_city := _count_nodes(town.city_root)
	var nodes_val := _count_nodes(town.valdoria_root)
	var nodes_all := _count_nodes(root)
	var nodes_manifest := int(scn.get("nodes", 0))
	ok(nodes_manifest == 1393 and absf(nodes_city - 1393.0) <= 8.0, "nodos: city.tscn con 1393 nodos de manifiesto", "city_root=%d manifiesto=%d" % [nodes_city, nodes_manifest])
	ok(float(nodes_val) <= float(bud.get("nodes_valdoria", 9000.0)) and float(nodes_all) <= float(bud.get("nodes_total", 14000.0)) and float(nodes_all) < float(bud.get("nodes_total", 14000.0)), "presupuesto de nodos: Valdoria %d <= %d y total %d <= %d" % [nodes_val, int(bud.get("nodes_valdoria", 0.0)), nodes_all, int(bud.get("nodes_total", 0.0))])
	ok(float(bud.get("draw_calls_avg", 0.0)) == 900.0 and float(bud.get("draw_calls_peak", 0.0)) == 1400.0 and float(bud.get("draw_calls_aerial", 0.0)) == 1800.0 and float(bud.get("hud_draw_calls", 0.0)) == 80.0, "presupuesto de llamadas de dibujo declarado (900 media / 1400 pico / 1800 aerea / 80 HUD)")
	var headless := OS.has_feature("headless") or DisplayServer.get_name() == "headless"
	if headless:
		print("INFO llamadas de dibujo: modo headless no las mide; las comprueba tools/measure_fase_f.gd en ventana real")
	else:
		for i in 30:
			await process_frame
		var dc := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var pr := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		ok(dc <= float(bud.get("draw_calls_peak", 1400.0)) and pr <= float(bud.get("triangles_peak", 1000000.0)), "llamadas de dibujo reales en la vista inicial: %d <= pico %d y primitivas %d" % [int(dc), int(bud.get("draw_calls_peak", 0.0)), int(pr)], "dc=%d prim=%d" % [int(dc), int(pr)])

	# ---- 4. Puntos de aparicion validos ----
	var bad_spots := []
	var walk_spots := []
	for s in sc.world.spots:
		var sx := float(s[1])
		var sy := float(s[3])
		var sz := float(s[2])
		var gy: float = sc.ground(sx, sz, sy)
		var free: bool = (not is_inf(gy)) and (not is_nan(gy)) and absf(gy - sy) <= 0.25 and not town.blocked(sx, sz)
		for r in sc.rim:
			var ry: float = sc.ground(sx + r.x, sz + r.y, gy)
			if is_inf(ry) or is_nan(ry) or absf(ry - gy) > float(sc.world.player.step) or town.blocked(sx + r.x, sz + r.y):
				free = false
		if not free:
			bad_spots.append(str(s[0]))
		else:
			walk_spots.append(str(s[0]))
	ok(bad_spots.is_empty() and sc.world.spots.size() == 21, "apariciones: las 21 (10 base + 11 nuevas) estan sobre suelo y libres de colision", str(bad_spots))
	var new_sp_bad := []
	for sp in CityE.new_spawns():
		var px := float(sp.get("x", 0.0))
		var py := float(sp.get("y", 0.0))
		var pz := float(sp.get("z", 0.0))
		var gy2: float = sc.ground(px, pz, py)
		if is_inf(gy2) or is_nan(gy2) or absf(gy2 - py) > 0.25 or town.blocked(px, pz):
			new_sp_bad.append(str(sp.get("name", "?")))
	ok(new_sp_bad.is_empty() and CityE.new_spawns().size() == 11, "apariciones nuevas: las 11 plazas, puentes y barrios son validas", str(new_sp_bad))

	# ---- 5. Navegacion Puerta Sur -> terraza y cima ----
	var t0 := Time.get_ticks_msec()
	var routes := [
		["terraza del campanario", Vector3(0, 1.8, -15.5), 1.0, 0.2],
		["cima de la Colina alta", Vector3(-12.5, 18.0, -270.0), 1.2, 0.3],
	]
	for rt in routes:
		var target: Vector3 = rt[1]
		var path: Array = sc._nav_astar(Vector3(0, 0, 22), target)
		var end_ok := false
		var seg_ok := not path.is_empty()
		if not path.is_empty():
			var e: Vector3 = path[path.size() - 1]
			end_ok = Vector2(e.x - target.x, e.z - target.z).length() <= float(rt[2]) and absf(e.y - target.y) <= float(rt[3])
			for i in range(1, path.size()):
				if not sc._nav_segment_clear(path[i - 1], path[i]):
					seg_ok = false
					break
		ok(end_ok and seg_ok and path.size() >= 2, "navegacion: Puerta Sur llega a %s con todos los tramos libres" % str(rt[0]), "%d nodos, final %s" % [path.size(), str(path[path.size() - 1]) if not path.is_empty() else "vacio"])
	var nav_ms := Time.get_ticks_msec() - t0
	ok(nav_ms < 20000, "navegacion: los dos recorridos largos terminan en menos de 20 s headless", "%d ms" % nav_ms)
	ok(not is_inf(_walk_y(sc, 0.0, 22.0)) and not is_inf(_walk_y(sc, 0.0, -15.5)) and not is_inf(_walk_y(sc, -12.5, -270.0)), "navegacion: inicio Puerta Sur, terraza y cima tienen suelo pisable")

	# ---- 6. Colisiones sin huecos ----
	var solid_bad := []
	var solid_bad_corners := []
	var kinds := {}
	var checked_solids := 0
	for sd in sc.world.solids:
		if bool(sd.get("disabled", false)):
			continue
		var kind := str(sd.get("kind", ""))
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		if PASSABLE_SOLIDS.has(kind):
			continue
		var sx0 := float(sd.get("x", 0.0))
		var sz0 := float(sd.get("z", 0.0))
		var sx1 := float(sd.get("X", 0.0))
		var sz1 := float(sd.get("Z", 0.0))
		var cx := (sx0 + sx1) * 0.5
		var cz := (sz0 + sz1) * 0.5
		var hx := (sx1 - sx0) * 0.5
		var hz := (sz1 - sz0) * 0.5
		var snm := str(sd.get("name", ""))
		if snm == "":
			snm = kind
		if hx <= 0.0 or hz <= 0.0:
			solid_bad.append("%s:area" % snm)
			continue
		var by := float(sd.get("y", 0.0))
		var topp := float(sd.get("top", by + 1.0))
		var probe_y := by + clampf((topp - by) * 0.5, 0.08, 0.5)
		var blocked_center: bool = is_inf(sc.ground(cx, cz, probe_y)) or town.blocked(cx, cz)
		if not blocked_center:
			solid_bad.append("%s:%s" % [snm, kind])
		checked_solids += 1
		var inset := 0.72
		for sgn in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
			var px2: float = cx + float(sgn[0]) * hx * inset
			var pz2: float = cz + float(sgn[1]) * hz * inset
			if not (is_inf(sc.ground(px2, pz2, probe_y)) or town.blocked(px2, pz2)):
				solid_bad_corners.append("%s@%.1f,%.1f" % [snm, px2, pz2])
	ok(checked_solids >= 450 and solid_bad.is_empty(), "colisiones: los %d solidos opacos bloquean en su centro (casas, muros, murallas, pretiles, barandillas, pabellon)" % checked_solids, str(solid_bad) + " kinds=" + str(kinds))
	ok(solid_bad_corners.is_empty(), "colisiones: las 4 esquinas interiores de cada solido opaco bloquean (sin huecos en casas ni muros)", str(solid_bad_corners.slice(0, 8)))

	# Calles del minimapa: suelo continuo cada 2 m y sin obstaculos en el eje.
	var street_gaps := []
	var street_blocked := []
	var street_samples := 0
	for st in (CityE.minimap_data().get("streets", []) as Array):
		var x0 := float(st.get("x0", 0.0))
		var x1 := float(st.get("x1", 0.0))
		var z0 := float(st.get("z0", 0.0))
		var z1 := float(st.get("z1", 0.0))
		var long_x := (x1 - x0) >= (z1 - z0)
		var length := (x1 - x0) if long_x else (z1 - z0)
		var inner := maxf(1.0, length - 6.0)
		var n := maxi(2, int(floor(inner / 2.0)))
		var offs := [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]
		var alongs := [0.0, 0.8, -0.8, 1.6, -1.6]
		for k in range(n):
			var t := (float(k) + 0.5) / float(n)
			var px3: float = lerpf(x0 + 3.0, x1 - 3.0, t) if long_x else (x0 + x1) * 0.5
			var pz3: float = (z0 + z1) * 0.5 if long_x else lerpf(z0 + 3.0, z1 - 3.0, t)
			var has_floor := false
			var has_free := false
			for off in offs:
				var qx0: float = px3 + (0.0 if long_x else float(off))
				var qz0: float = pz3 + (float(off) if long_x else 0.0)
				if _floor_under(sc, qx0, qz0):
					has_floor = true
			for al in alongs:
				for off in offs:
					var qx: float = px3 + ((float(al) if long_x else 0.0) + (0.0 if long_x else float(off)))
					var qz: float = pz3 + ((float(off) if long_x else 0.0) + (float(al) if not long_x else 0.0))
					if not is_inf(_walk_y(sc, qx, qz)) and not town.blocked(qx, qz):
						has_free = true
			if has_floor:
				street_samples += 1
			if not has_floor:
				street_gaps.append("%s@%.1f,%.1f" % [str(st.get("id", "?")), px3, pz3])
			elif not has_free:
				street_blocked.append("%s@%.1f,%.1f" % [str(st.get("id", "?")), px3, pz3])
	ok(street_gaps.is_empty() and street_samples > 200, "colisiones: las 22 calles del minimapa tienen suelo continuo sin huecos (%d muestras cada 2 m)" % street_samples, str(street_gaps.slice(0, 8)))
	ok(street_blocked.is_empty(), "colisiones: los ejes de calle no quedan tapados por solidos (sin muros cruzados)", str(street_blocked.slice(0, 8)))

	# Puentes y portales: paso libre en su centro.
	var bridge_bad := []
	for br in (CityE.minimap_data().get("bridges", []) as Array):
		var bx := float(br.get("x", 0.0))
		var bz := (float(br.get("z0", 0.0)) + float(br.get("z1", 0.0))) * 0.5
		var gy5: float = _walk_y(sc, bx, bz)
		if is_inf(gy5) or town.blocked(bx, bz):
			bridge_bad.append(str(br.get("id", "?")))
	ok(bridge_bad.is_empty() and (CityE.minimap_data().get("bridges", []) as Array).size() == 5, "colisiones: los 5 puentes tienen paso libre en su centro", str(bridge_bad))
	var gate_bad := []
	var gate_land := 0
	for gt in (CityE.minimap_data().get("gates", []) as Array):
		if bool(gt.get("water", false)):
			continue
		gate_land += 1
		var gx := float(gt.get("x", 0.0))
		var gz := float(gt.get("z", 0.0))
		var gside := str(gt.get("side", ""))
		# El centro exacto del portal esta en el muro; se prueba el paso interior.
		var probe := Vector2(gx, gz)
		if gside == "north":
			probe.y += 1.5
		elif gside == "south":
			probe.y -= 1.5
		elif gside == "east":
			probe.x -= 1.5
		elif gside == "west":
			probe.x += 1.5
		var gy6: float = _walk_y(sc, probe.x, probe.y)
		if is_inf(gy6) or town.blocked(probe.x, probe.y):
			gate_bad.append(str(gt.get("id", "?")))
	ok(gate_bad.is_empty() and gate_land == 3, "colisiones: los 3 portales terrestres (norte, este y oeste) tienen paso interior libre", str(gate_bad))

	# Cierre perimetral: fuera de los limites no hay suelo pisable.
	var leaks := []
	for pt in [[151.0, -100.0], [-151.0, -100.0], [80.0, 16.0], [-80.0, 16.0], [0.0, -288.0]]:
		if not is_inf(_walk_y(sc, float(pt[0]), float(pt[1]))):
			leaks.append(str(pt))
	ok(leaks.is_empty(), "colisiones: cierre perimetral sin fugas fuera de la ciudad", str(leaks))

	# Huecos de suelo en los frentes de las 25 casas visitables y en las 4 pasarelas.
	var front_bad := []
	for v in CityE.visitable_list():
		var fr: Array = v.get("front", [0, 0, 0])
		var gy7: float = sc.ground(float(fr[0]), float(fr[2]), float(fr[1]))
		if is_inf(gy7) or is_nan(gy7) or absf(gy7 - float(fr[1])) > 0.3 or town.blocked(float(fr[0]), float(fr[2])):
			front_bad.append(str(v.get("id", "?")))
	ok(front_bad.is_empty(), "colisiones: los 25 frentes visitables son pisables y no estan bloqueados", str(front_bad))
	var landing_bad := []
	for fl in sc.world.floors:
		if str(fl.get("name", "")).begins_with("e_apoyo_"):
			var lx := (float(fl.get("x", 0.0)) + float(fl.get("X", 0.0))) * 0.5
			var lz := (float(fl.get("z", 0.0)) + float(fl.get("Z", 0.0))) * 0.5
			if is_inf(_walk_y(sc, lx, lz)) or town.blocked(lx, lz):
				landing_bad.append(str(fl.get("name", "?")))
	ok(landing_bad.is_empty(), "colisiones: las 4 pasarelas del muelle son pisables", str(landing_bad))

	print("INFO nodos: city_root=%d valdoria=%d escena_total=%d manifiesto=%d" % [nodes_city, nodes_val, nodes_all, nodes_manifest])
	print("test_city: PASS %d / FAIL %d" % [passed, failed])
	quit(0 if failed == 0 else 1)
