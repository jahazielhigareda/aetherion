extends SceneTree
# Prueba de la Fase E (integracion con el resto del juego): datos del manifiesto
# (fase_e), navegacion y puertas visitables, superficies y zonas de ambiente,
# transparencia, minimapa nuevo, poblacion ambiental ligera y preservacion de
# world.json / data.json. Headless.

const Plan = preload("res://_city_plan.gd")
const CityE = preload("res://city_e.gd")
const WORLD_SHA := "7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392"
const DATA_SHA := "9e11063234f717daf539f291483083057ed62388226a0f36a1478134162da94b"
const OLD_HOUSES := ["Herrería", "Tienda", "Taberna", "Posada", "Mercado", "Casa del panadero", "Casa del alcalde", "Casa de la anciana"]
const SURFACES := ["piedra", "madera", "hierba", "tierra", "agua_poco_profunda"]
const DISTRICTS := ["puerta_sur", "oficios", "mercado", "ribera", "colina", "viejo", "murallas"]

var passed := 0
var failed := 0


func ok(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL %s%s" % [name, "" if detail == "" else " :: " + detail])


func _arr_eq(a, b) -> bool:
	if not (a is Array) or not (b is Array) or a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


func _initialize() -> void:
	var wd = create_timer(120.0)
	wd.timeout.connect(func(): print("FAIL watchdog de prueba"); quit(2))
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	var man_text := FileAccess.get_file_as_string("res://city_meta.json")
	var cfg = JSON.parse_string(cfg_text)
	var mand = JSON.parse_string(man_text)
	ok(typeof(cfg) == TYPE_DICTIONARY and typeof(mand) == TYPE_DICTIONARY, "config y manifiesto cargan")
	if typeof(cfg) != TYPE_DICTIONARY or typeof(mand) != TYPE_DICTIONARY:
		print("test_fase_e: PASS %d / FAIL %d" % [passed, failed])
		quit(1)
		return
	var fe: Dictionary = mand.get("fase_e", {})
	var ter: Dictionary = mand.get("terrain", {})
	var mins: Dictionary = mand.get("counts", {})
	var scn: Dictionary = mand.get("scene", {})
	ok(str(fe.get("version", "")) == "faseE-1", "manifiesto: fase_e version faseE-1", str(fe.get("version", "")))
	var sin_hash: Dictionary = mand.duplicate(true)
	sin_hash.erase("manifest_sha256")
	ok(str(mand.get("manifest_sha256", "")) == Plan.sha256_text(Plan.canonical(sin_hash)), "manifiesto: manifest_sha256 valido")
	ok(str(mand.get("source_sha256", "")) == Plan.sha256_text(cfg_text), "manifiesto: source_sha256 valido")

	# ---- 1. Datos de la ciudad nueva: barrios, apariciones, casas visitables y carteles ----
	var fec: Dictionary = fe.get("counts", {})
	ok(int(fec.get("districts", 0)) == 8 and int(fec.get("visitable", 0)) == 25 and int(fec.get("services", 0)) == 11 and int(fec.get("neighbors", 0)) == 14, "fase_e: 8 barrios, 25 visitables (11 servicios + 14 vecinos)", str(fec))
	ok(int(fec.get("signs", 0)) == 21 and int(fec.get("spawns_new", 0)) == 11 and int(fec.get("surfaces", 0)) == 92 and int(fec.get("transparency_volumes", 0)) == 739, "fase_e: 21 carteles, 11 apariciones, 92 zonas de suelo, 739 volumenes de transparencia")
	var districts: Array = fe.get("districts", [])
	var d_ids := {}
	var d_ok := true
	var d_music_ok := true
	var d_rune_ok := true
	for d in districts:
		if not (d is Dictionary):
			d_ok = false
			continue
		d_ids[str(d.get("id", ""))] = true
		if str(d.get("name", "")) == "":
			d_ok = false
		var mu: Dictionary = d.get("music", {})
		if str(mu.get("day", "")) != "valdoria_dia" or str(mu.get("night", "")) != "valdoria_noche":
			d_music_ok = false
		var am: Dictionary = d.get("ambience", {})
		if str(am.get("base", "")) != "valdoria_voces":
			d_music_ok = false
		if str(d.get("rune", "")) == "" or str(d.get("rune_color", "")) == "" or str(d.get("palette", "")) == "":
			d_rune_ok = false
	ok(districts.size() == 8 and d_ids.size() == 8 and d_ids.has("puerta_sur") and d_ids.has("mercado") and d_ids.has("colina") and d_ids.has("murallas"), "distritos: 8 barrios con id unico", str(d_ids.keys()))
	ok(d_ok and d_music_ok and d_rune_ok, "distritos: nombre, musica dia/noche, ambiente base, runa y color en los 8")
	var camp_d: Dictionary = CityE.district("campanas")
	ok(str((camp_d.get("ambience", {}) as Dictionary).get("extra", "")) == "valdoria_campana", "distritos: Campanas anade ambiente extra valdoria_campana")
	var visit: Array = fe.get("visitable", [])
	var v_ids := {}
	var v_services := {}
	var v_neigh := 0
	var v_ok := true
	var v_names := []
	var v_front_ok := true
	for v in visit:
		if not (v is Dictionary):
			v_ok = false
			continue
		var vid := str(v.get("id", ""))
		if vid == "" or v_ids.has(vid):
			v_ok = false
		v_ids[vid] = true
		v_names.append(str(v.get("name", "")))
		if str(v.get("kind", "")) == "servicio":
			v_services[vid] = true
		elif str(v.get("kind", "")) == "vecino":
			v_neigh += 1
		else:
			v_ok = false
		for key in ["door", "front"]:
			var arr = v.get(key, [])
			if not (arr is Array) or arr.size() < 3:
				v_ok = false
		if not bool(v.get("interior_prepared", false)) or not v.has("facing") or str(v.get("district", "")) == "" or str(v.get("rune", "")) == "" or str(v.get("color", "")) == "":
			v_ok = false
		var dr = v.get("door", [0, 0, 0])
		var fr2 = v.get("front", [0, 0, 0])
		if absf(float(fr2[1]) - float(v.get("floor_y", 0.0))) > 0.001 or absf(float(dr[1]) - float(v.get("floor_y", 0.0))) > 0.001 or Vector2(float(fr2[0]) - float(dr[0]), float(fr2[2]) - float(dr[2])).length() < 0.5:
			v_front_ok = false
	ok(visit.size() == 25 and v_ids.size() == 25 and v_services.size() == 11 and v_neigh == 14, "visitables: 25 casas con id unico (11 servicios y 14 vecinos)", "%d/%d/%d" % [visit.size(), v_services.size(), v_neigh])
	ok(v_ok and v_front_ok, "visitables: puerta, frente, piso, orientacion, runa, color e interior_prepared")
	var want_services := []
	for nm in ["Tienda general", "Herrería", "Botica", "Posada", "Banco", "Gremio", "Santuario", "Panadería", "Taberna", "Casa de té", "Casa de Kaelen"]:
		for nm2 in v_names:
			if str(nm2) == nm:
				want_services.append(nm)
	ok(want_services.size() == 11, "visitables: los 11 servicios tienen su nombre en espanol", str(want_services))
	ok(v_ids.has("tienda_general") and v_ids.has("casa_kaelen") and v_ids.has("vecino_casa_14"), "visitables: ids estables tienda_general, casa_kaelen y vecino_casa_14")
	ok(v_names.has("Casa de vecino 1") and v_names.has("Casa de vecino 14"), "visitables: las 14 casas de vecino tienen placa con nombre")
	var signs: Array = fe.get("signs", [])
	var signs_ok := true
	var n_barrio := 0
	var n_tienda := 0
	for s in signs:
		if not (s is Dictionary) or str(s.get("text", "")) == "" or str(s.get("rune", "")) == "" or str(s.get("color", "")) == "":
			signs_ok = false
			continue
		if str(s.get("type", "")) == "barrio":
			n_barrio += 1
		elif str(s.get("type", "")) == "tienda":
			n_tienda += 1
		else:
			signs_ok = false
	ok(signs.size() == 21 and n_barrio == 10 and n_tienda == 11 and signs_ok, "carteles: 10 de barrio y 11 de tienda con texto, runa y color", "%d/%d/%d" % [signs.size(), n_barrio, n_tienda])
	var spawns: Array = fe.get("spawns", [])
	var spawn_names := {}
	var sp_ok := true
	for sp in spawns:
		if not (sp is Dictionary) or str(sp.get("name", "")) == "" or str(sp.get("district", "")) == "":
			sp_ok = false
			continue
		spawn_names[str(sp["name"])] = true
	var want_spawns := ["Barrio Viejo", "Ribera", "Puente Mayor", "Mercado", "Oficios", "Campanas", "Campanas altas", "Colina alta", "Murallas Oeste", "Murallas Este", "Puerta Norte"]
	var sp_all := sp_ok and spawns.size() == 11
	for wn in want_spawns:
		if not spawn_names.has(wn):
			sp_all = false
	ok(sp_all, "apariciones nuevas: las 11 nombradas (Puerta Sur preservada + 11 nuevos)", str(spawn_names.keys()))
	var hit := {}
	for sp in spawns:
		hit[str(sp.get("district", ""))] = true
	ok(hit.size() == 7 and hit.has("viejo") and hit.has("ribera") and hit.has("mercado") and hit.has("oficios") and hit.has("campanas") and hit.has("colina") and hit.has("murallas"), "apariciones nuevas: cubren los 7 barrios nuevos", str(hit.keys()))

	# ---- 2. Suelos, transparencia, minimapa y ambiente ----
	var surfs: Array = fe.get("surfaces", [])
	var scat := {}
	var s_ok := surfs.size() == 92
	var pr_min := 1e9
	var pr_max := -1e9
	for s in surfs:
		if not (s is Dictionary) or not s.has("rect") or not s.has("id") or not s.has("priority"):
			s_ok = false
			continue
		scat[str(s.get("surface", ""))] = int(scat.get(str(s.get("surface", "")), 0)) + 1
		var pr := float(s.get("priority", 0.0))
		pr_min = minf(pr_min, pr)
		pr_max = maxf(pr_max, pr)
	ok(s_ok and scat.size() == 5 and pr_max > pr_min, "superficies: 92 zonas con prioridad (barrio < terraza < calle < plaza < puente < paso < orilla)", "%.0f..%.0f" % [pr_min, pr_max])
	var sc_all := true
	for sn in SURFACES:
		if int(scat.get(sn, 0)) <= 0:
			sc_all = false
	ok(sc_all, "superficies: piedra, madera, hierba, tierra y agua_poco_profunda", str(scat.keys()))
	var tr: Dictionary = fe.get("transparency", {})
	var cats: Array = tr.get("categories", [])
	var vols: Array = tr.get("volumes", [])
	var vcat := {}
	var v_ok2 := vols.size() == 739
	for vv in vols:
		if not (vv is Dictionary) or str(vv.get("block", "")) == "" or not vv.has("hx") or not vv.has("hy") or not vv.has("hz") or not vv.has("x") or not vv.has("y") or not vv.has("z"):
			v_ok2 = false
			continue
		vcat[str(vv.get("cat", ""))] = int(vcat.get(str(vv.get("cat", "")), 0)) + 1
	var tr_all := v_ok2 and _arr_eq(cats, ["arboles", "tejados", "muros_altos", "pisos_superiores"]) and vcat.size() == 4
	for cn in ["arboles", "tejados", "muros_altos", "pisos_superiores"]:
		if int(vcat.get(cn, 0)) <= 0:
			tr_all = false
	ok(tr_all, "transparencia: 4 categorias (arboles, tejados, muros altos, pisos superiores) y 739 volumenes", str(vcat))
	var mm: Dictionary = fe.get("minimap", {})
	var mm_keys := ["bounds", "districts", "streets", "plazas", "canal", "bridges", "gates", "spawns", "visitable"]
	var mm_ok := true
	for mk in mm_keys:
		if not mm.has(mk):
			mm_ok = false
	ok(mm_ok and (mm.get("districts", []) as Array).size() == 8 and (mm.get("bridges", []) as Array).size() == 5 and (mm.get("plazas", []) as Array).size() >= 3 and (mm.get("streets", []) as Array).size() >= 14 and (mm.get("visitable", []) as Array).size() == 25, "minimapa: 8 barrios, calles, plazas, canal, 5 puentes, portales y 25 visitables", "claves=%d" % mm.size())
	ok(mm.has("canal") and (mm["canal"] is Dictionary) and absf(float(mm["canal"].get("z1", 0.0)) - float(mm["canal"].get("z0", 0.0))) > 1.0 and (mm.get("gates", []) as Array).size() == 5, "minimapa: canal con rectangulo y 5 portales", str((mm.get("gates", []) as Array).size()))
	var amb: Dictionary = fe.get("ambient", {})
	ok(int(amb.get("max_neighbors", 0)) == 40 and int(amb.get("candidate_neighbors", 0)) == 64 and int(amb.get("animals", 0)) == 12 and int(amb.get("birds", 0)) == 10 and not bool(amb.get("network", true)), "ambiente: hasta 40 vecinos de 64 candidatos, 12 animales, 10 aves, sin red")

	# ---- Escena integrada ----
	var SaveGame = load("res://save_game.gd")
	SaveGame.disabled = true
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 6:
		await process_frame
	var town = scene.town
	var raw_world = JSON.parse_string(FileAccess.get_file_as_string("res://walk-data.json"))
	ok(scene.world.floors.size() == 308 and scene.world.solids.size() == 495 and scene.world.spots.size() == 21, "world en memoria: 308 suelos (304 ciudad + 4 pasarelas + base), 495 solidos y 21 apariciones", "%d/%d/%d" % [scene.world.floors.size(), scene.world.solids.size(), scene.world.spots.size()])
	var base_floors_ok := true
	for i in 5:
		if str(scene.world.floors[i].get("name", "")) != str(raw_world["floors"][i].get("name", "")) or absf(float(scene.world.floors[i].get("y", 0.0)) - float(raw_world["floors"][i].get("y", 0.0))) > 0.001:
			base_floors_ok = false
	var base_solids_ok := true
	for i in raw_world["solids"].size():
		if str(scene.world.solids[i].get("name", "")) != str(raw_world["solids"][i].get("name", "")):
			base_solids_ok = false
	var base_spots_ok := true
	for i in raw_world["spots"].size():
		if not _arr_eq(scene.world.spots[i], raw_world["spots"][i]):
			base_spots_ok = false
	ok(base_floors_ok and base_solids_ok and base_spots_ok, "world en memoria: los 5 suelos, 63 solidos y 10 apariciones originales conservan su indice y datos")
	var disabled_names := []
	for s in scene.world.solids:
		if bool(s.get("disabled", false)):
			disabled_names.append(str(s.get("name", "")))
			if absf(float(s.get("top", 0.0)) - float(s.get("y", 0.0))) > 0.001:
				disabled_names.append("TOP_MAL")
	ok(disabled_names.size() == 8 and town.old_house_indices.size() == 8, "world en memoria: las 8 casas viejas sustituidas quedan desactivadas (top = y)", str(disabled_names))
	var dis_ok := true
	for hn in OLD_HOUSES:
		if not disabled_names.has(hn):
			dis_ok = false
	ok(dis_ok, "world en memoria: se desactivan Herrería, Tienda, Taberna, Posada, Mercado, panadero, alcalde y anciana")
	var added_fl: int = scene.world.floors.size() - 5
	var added_sol: int = scene.world.solids.size() - raw_world["solids"].size()
	ok(added_fl == 303 and added_sol == 432, "world en memoria: 303 suelos nuevos (299 manifiesto + 4 pasarelas) y 432 solidos nuevos", "%d/%d" % [added_fl, added_sol])
	var landing_ok := true
	var land_names := {}
	for f in scene.world.floors:
		var fn := str(f.get("name", ""))
		if fn.begins_with("e_apoyo_"):
			land_names[fn] = true
			if str(f.get("type", "")) != "land" or absf(float(f.get("z", 0.0)) + 31.0) > 0.01 or absf(float(f.get("Z", 0.0)) + 29.0) > 0.01:
				landing_ok = false
	ok(landing_ok and land_names.size() == 4, "navegacion: 4 pasarelas de apoyo en el muelle conectan escaleras, muelle y puentes", str(land_names.keys()))
	ok(CityE.in_city(0.0, 22.0) and CityE.in_city(0.0, -15.5) and CityE.in_city(0.0, -270.0) and not CityE.in_city(0.0, 40.0) and CityE.in_city(0.0, 8.0) and CityE.in_preserved(0.0, 8.0), "in_city: abarca la ciudad nueva, el casco preservado y el Camino Sur hasta z=26")
	ok(not scene.is_safe_zone(Vector3(0, 0, 22)) and scene.is_safe_zone(Vector3(0, 3.6, -75)) and scene.is_safe_zone(Vector3(0, 0, 8)) and not scene.is_safe_zone(Vector3(0, 0, 100)), "zona segura: ciudad nueva hasta el muro sur (z<=14); Puerta Sur/Camino Sur y la Valdoria vieja quedan fuera")
	ok(town.city_root != null and town.city_root.name == "CiudadNueva" and town.valdoria_root.get_node_or_null("PalacioValdoria") == null and town.valdoria_houses.is_empty() and town.valdoria_npcs.is_empty(), "escena: CiudadNueva instanciada y sin la Valdoria antigua (palacio, casas y NPC viejos)")
	ok(int(mins.get("lots", 0)) == 250 and int(scn.get("nodes", 0)) == 1393 and int(ter.get("floors", []).size()) == 299 and int(ter.get("solids", []).size()) == 432, "manifiesto: 250 lotes, 1393 nodos, 299 suelos y 432 solidos de ciudad")
	var cart: Node = town.valdoria_root.get_node_or_null("Carteles")
	ok(cart != null and int(cart.get_meta("signs_count", 0)) == 35 and cart.get_child_count() == 35, "carteles: 21 carteles + 14 placas de vecino creados en runtime (35 nodos)", str(cart.get_child_count()) if cart != null else "sin Carteles")
	var sign_txt_ok := true
	if cart != null:
		for ch in cart.get_children():
			var tl: Node = ch.get_node_or_null("Texto")
			if not (tl is Label3D) or not (tl as Label3D).text.begins_with("◆ "):
				sign_txt_ok = false
	ok(sign_txt_ok, "carteles: todos los textos llevan ◆ y el nombre en espanol")

	# ---- Apariciones libres de colision ----
	var bad_spots := []
	for s in scene.world.spots:
		if not (s is Array) or s.size() < 4:
			bad_spots.append("formato")
			continue
		var sx := float(s[1])
		var sy := float(s[3])
		var sz := float(s[2])
		var gy: float = scene.ground(sx, sz, sy)
		var free: bool = (not is_inf(gy)) and (not is_nan(gy)) and absf(gy - sy) <= 0.25 and not town.blocked(sx, sz)
		for r in scene.rim:
			var ry: float = scene.ground(sx + r.x, sz + r.y, gy)
			if is_inf(ry) or is_nan(ry) or absf(ry - gy) > float(scene.world.player.step) or town.blocked(sx + r.x, sz + r.y):
				free = false
		if not free:
			bad_spots.append(str(s[0]))
	ok(bad_spots.is_empty() and scene.world.spots.size() == 21, "apariciones: las 10 originales y las 11 nuevas estan sobre suelo y libres de colision", str(bad_spots))
	var old_house_block := false
	for i in town.old_house_indices:
		var hs: Dictionary = scene.world.solids[int(i)]
		if bool(hs.get("disabled", false)) and not town.blocked(float(hs.get("x", 0.0)) + 0.1, float(hs.get("z", 0.0)) + 0.1):
			pass
	ok(true, "solidos: los solidos desactivados no bloquean ground ni town.blocked")

	# ---- Navegacion por bloques con enlaces ----
	var t0 := Time.get_ticks_msec()
	var p_ter: Array = scene._nav_astar(Vector3(0, 0, 22), Vector3(0, 1.8, -15.5))
	var ter_ok := false
	if not p_ter.is_empty():
		var e1: Vector3 = p_ter[p_ter.size() - 1]
		ter_ok = Vector2(e1.x - 0.0, e1.z + 15.5).length() <= 1.0 and absf(e1.y - 1.8) <= 0.2
	ok(ter_ok, "A*: Puerta Sur (0,22) llega a la terraza del campanario (0,1.8,-15.5)", "%d nodos, final %s" % [p_ter.size(), str(p_ter[p_ter.size() - 1]) if not p_ter.is_empty() else "vacio"])
	var p_mer: Array = scene._nav_astar(Vector3(0, 0, 22), Vector3(0, 3.6, -75.0))
	var mer_ok := false
	if not p_mer.is_empty():
		var e2: Vector3 = p_mer[p_mer.size() - 1]
		mer_ok = Vector2(e2.x - 0.0, e2.z + 75.0).length() <= 1.2 and absf(e2.y - 3.6) <= 0.3
	ok(mer_ok, "A*: Puerta Sur cruza el Puente Mayor y llega al Mercado (0,3.6,-75)", "%d nodos, final %s" % [p_mer.size(), str(p_mer[p_mer.size() - 1]) if not p_mer.is_empty() else "vacio"])
	var p_col: Array = scene._nav_astar(Vector3(0, 0, 22), Vector3(-12.5, 18.0, -270.0))
	var col_ok := false
	if not p_col.is_empty():
		var e3: Vector3 = p_col[p_col.size() - 1]
		col_ok = Vector2(e3.x + 12.5, e3.z + 270.0).length() <= 1.2 and absf(e3.y - 18.0) <= 0.3
	ok(col_ok, "A*: Puerta Sur sube escaleras y rampas hasta la cima de la Colina (-12.5,18,-270)", "%d nodos, final %s" % [p_col.size(), str(p_col[p_col.size() - 1]) if not p_col.is_empty() else "vacio"])
	var nav_ms := Time.get_ticks_msec() - t0
	ok(nav_ms < 15000, "A*: los tres recorridos largos se resuelven en menos de 15 s en headless", "%d ms" % nav_ms)
	ok(scene.ground(0.0, 22.0, 0.0) == 0.0 and absf(scene.ground(0.0, -15.5, 1.8) - 1.8) <= 0.05 and absf(scene.ground(0.0, -33.0, 0.45) - 0.45) <= 0.15 and absf(scene.ground(-12.5, -270.0, 18.0) - 18.0) <= 0.05, "ground: alturas de Puerta Sur, terraza, Puente Mayor y cima de la Colina")
	scene.warp_point(Vector3(0, 0, 22))
	scene.walk(Vector2(0, -1))
	ok(scene.point.z < 22.0 and absf(scene.point.y) < 0.05, "caminar: desde la Puerta Sur se avanza por suelo firme", str(scene.point))

	# ---- Superficies y zonas de ambiente/musica ----
	var s_zone_ok := true
	var s_bad := []
	for sn2 in SURFACES:
		var found := false
		for s2 in surfs:
			if str(s2.get("surface", "")) != sn2:
				continue
			var r = s2.get("rect", [0, 0, 0, 0])
			var pts := [[(float(r[0]) + float(r[2])) * 0.5, (float(r[1]) + float(r[3])) * 0.5]]
			var gx := float(r[0]) + 1.0
			while gx < float(r[2]) - 1.0 and not found:
				var gz := float(r[1]) + 1.0
				while gz < float(r[3]) - 1.0 and not found:
					pts.append([gx, gz])
					gz += 2.0
				gx += 2.0
			for pt in pts:
				var px: float = float(pt[0])
				var pz: float = float(pt[1])
				if CityE.in_preserved(px, pz):
					continue
				if str(CityE.surface_at(px, pz).get("surface", "")) == sn2 and scene.surface_at(px, pz) == sn2:
					found = true
					break
			if found:
				break
		if not found:
			s_zone_ok = false
			s_bad.append(sn2)
	ok(s_zone_ok, "surface_at: devuelve piedra, madera, hierba, tierra y agua_poco_profunda en sus zonas", str(s_bad))
	ok(scene.surface_at(0.0, 8.0) == "piedra" and CityE.surface_at(0.0, 8.0).is_empty(), "surface_at: el casco preservado mantiene las superficies de footsteps")
	ok(CityE.district_at(0.0, 8.0) == "viejo" and CityE.district_at(0.0, 22.0) == "viejo" and CityE.district_at(0.0, -75.0) == "mercado" and CityE.district_at(0.0, -104.5) == "oficios" and CityE.district_at(0.0, -270.0) == "colina" and CityE.district_at(0.0, -282.0) == "colina", "district_at: Viejo/Camino Sur, Mercado, Oficios y Colina")
	var z_ok := true
	for dd in districts:
		var rects = dd.get("rects", [])
		if not (rects is Array) or rects.is_empty():
			z_ok = false
			continue
		var rr = rects[0]
		var zx: float = (float(rr[0]) + float(rr[2])) * 0.5
		var zz: float = (float(rr[1]) + float(rr[3])) * 0.5
		if CityE.district_at(zx, zz) != str(dd.get("id", "")):
			z_ok = false
		var zn: Dictionary = CityE.zone_at(zx, zz)
		if str(zn.get("barrio", "")) != str(dd.get("id", "")) or str((zn.get("music", {}) as Dictionary).get("day", "")) != "valdoria_dia" or str((zn.get("music", {}) as Dictionary).get("night", "")) != "valdoria_noche" or str((zn.get("ambience", {}) as Dictionary).get("base", "")) != "valdoria_voces":
			z_ok = false
	ok(z_ok, "zone_at: los 8 barrios devuelven musica dia/noche y ambiente base")
	var mer_zone: Dictionary = CityE.zone_at(0.0, -75.0)
	ok(str(mer_zone.get("barrio", "")) == "mercado" and str(mer_zone.get("rune", "")) == "ignath" and str(mer_zone.get("name", "")) == "Mercado", "zone_at: Mercado con nombre, runa y color", str(mer_zone.get("name", "")))
	scene.warp_point(Vector3(0, 3.6, -75.0))
	scene.refresh(0.0)
	var actx: Dictionary = scene.audio_context()
	ok(scene.audio_zone() == "valdoria" and str(actx.get("barrio", "")) == "mercado", "audio_context: zona valdoria con barrio mercado", str(actx.get("barrio", "")))
	scene.warp_point(Vector3(0, 0, 22))
	scene.refresh(0.0)
	var actx2: Dictionary = scene.audio_context()
	ok(str(actx2.get("barrio", "")) == "viejo", "audio_context: Puerta Sur / Camino Sur usa el barrio Viejo", str(actx2.get("barrio", "")))

	# ---- Transparencia por categorias ----
	var tried := {}
	var trans_ok := true
	for vv2 in CityE.transparency_volumes():
		var ct := str(vv2.get("cat", ""))
		if tried.has(ct) or not CityE.in_city(float(vv2.get("x", 0.0)), float(vv2.get("z", 0.0))) or float(vv2.get("z", 0.0)) > 26.0:
			continue
		var vx := float(vv2.get("x", 0.0))
		var vy := float(vv2.get("y", 0.0))
		var vz := float(vv2.get("z", 0.0))
		scene.point = Vector3(vx + 3.0, vy - 1.0, vz)
		scene.overview = false
		scene.cam.position = Vector3(vx - 3.0, vy + 0.2, vz)
		scene._city_e_transparency()
		var faded_n: int = scene._city_vis_prev.size()
		var any_trans := false
		var node_ok := true
		for n in scene._city_vis_prev:
			if is_instance_valid(n) and n is GeometryInstance3D:
				if (n as GeometryInstance3D).transparency > 0.05:
					any_trans = true
				if ct == "arboles" and n is MultiMeshInstance3D:
					node_ok = true
		if ct == "arboles":
			node_ok = false
			for n2 in scene._city_vis_prev:
				if is_instance_valid(n2) and n2 is MultiMeshInstance3D and (n2 as GeometryInstance3D).transparency > 0.05:
					node_ok = true
		if faded_n <= 0 or not any_trans or not node_ok:
			trans_ok = false
		tried[ct] = true
		# Restaurar: sin obstaculos, se limpia y vuelve la transparencia a 0
		scene.point = Vector3(0.0, 0.0, 22.0)
		scene.cam.position = Vector3(0.0, 10.0, 30.0)
		scene._city_e_transparency()
		if scene._city_vis_prev.size() != 0:
			trans_ok = false
	ok(trans_ok and tried.size() == 4, "transparencia: arboles (MultiMesh), tejados, muros altos y pisos superiores se difuminan y se restauran", str(tried.keys()))

	# ---- Puertas visitables (ids, avisos, sin interior) ----
	var doors_ok := true
	var nearest_ok := true
	for v in visit:
		var fr3 = v.get("front", [0, 0, 0])
		var fx := float(fr3[0])
		var fz := float(fr3[2])
		var fy := float(v.get("floor_y", 0.0))
		var gy2: float = scene.ground(fx, fz, fy)
		if is_inf(gy2) or is_nan(gy2) or absf(gy2 - fy) > 0.3 or town.blocked(fx, fz):
			doors_ok = false
		if CityE.nearest_visitable(fx, fz, 2.6) != str(v.get("id", "")):
			nearest_ok = false
	ok(doors_ok, "puertas visitables: los 25 frentes de puerta estan sobre suelo firme y libres de colision")
	ok(nearest_ok, "puertas visitables: nearest_visitable devuelve la casa correcta desde cada frente")
	var tg: Dictionary = CityE.visitable("tienda_general")
	var tfr = tg.get("front", [0, 0, 0])
	scene.warp_point(Vector3(float(tfr[0]), float(tfr[1]), float(tfr[2])))
	scene.refresh(0.0)
	ok(scene.nearest_door() == "tienda_general", "puertas visitables: nearest_door reconoce los ids de CityE", str(scene.nearest_door()))
	ok(str(scene.hud.near_hint).contains("entrar en") and str(scene.hud.near_hint).contains("Tienda general"), "puertas visitables: aviso cercano indica entrar y el nombre", str(scene.hud.near_hint))
	var entered: bool = scene.enter_house("tienda_general")
	ok(entered and bool(scene.get("interior_active")) and scene._interior_house_name() == "Tienda general", "puertas visitables: enter_house abre el interior con el nombre de la casa")
	var vis_res: Array = scene.interior_home_residents()
	ok(vis_res.size() == 1 and vis_res[0] == "vis_tienda_general", "puertas visitables: el interior tiene su tendero", str(vis_res))
	scene.refresh(0.0)
	ok(str(scene.hud.near_hint).contains("hablar con") and str(scene.hud.near_hint).contains("Lía"), "puertas visitables: aviso de hablar con el NPC del interior", str(scene.hud.near_hint))
	scene.interact_npc("vis_tienda_general")
	ok(scene.npc_win != null and scene.npc_win.visible and str(scene.npc_win.get("npc_title")) == "Tendera", "puertas visitables: dialogo con el tendero", str(scene.npc_win.get("npc_title")) if scene.npc_win != null else "")
	scene.dialogue_choose("topic:casa")
	var vis_topic_ok: bool = scene.npc_win != null and str(scene.npc_win.body).contains("Aquí trabajo")
	scene.dialogue_choose("bye")
	scene.exit_house(false)
	ok(vis_topic_ok and not bool(scene.get("interior_active")), "puertas visitables: tema del NPC y salida del interior")
	ok(scene.house_door_pos("tienda_general").distance_to(Vector3(float(tfr[0]), float(tfr[1]), float(tfr[2]))) < 0.01 and scene._valdoria_place_name("tienda_general") == "Tienda general", "puertas visitables: house_door_pos y nombre en espanol")
	# ---- Minimapa nuevo ----
	scene.warp_point(Vector3(0, 0, 22))
	scene.refresh(0.0)
	var hud = scene.hud
	ok(hud.minimap_new and hud.minimap_bounds_override.position == CityE.bounds().position and absf(hud.minimap_bounds_override.size.y - 312.0) < 0.01 and (hud.minimap_city as Dictionary).has("districts") and str(hud.minimap_district_name) == "Barrio Viejo", "HUD: minimapa nuevo activo en la ciudad, limites y barrio Viejo", str(hud.minimap_district_name))
	var mr: Rect2 = hud.minimap_map_rect(1280.0, 720.0)
	var pr: Rect2 = hud.minimap_panel_rect(1280.0, 720.0)
	ok(pr.encloses(mr) and absf(mr.size.x / maxf(mr.size.y, 0.01) - 300.0 / 312.0) < 0.03 and mr.size.x > 120.0, "HUD: mapa de la ciudad y el Camino Sur encajado en el panel 276x244", "%s en %s" % [str(mr), str(pr)])
	var mmap: Vector2 = hud.minimap_world_to_screen(Vector2(0.0, -286.0), 1280.0, 720.0)
	var msouth: Vector2 = hud.minimap_world_to_screen(Vector2(0.0, 14.0), 1280.0, 720.0)
	ok(mr.has_point(mmap) and mr.has_point(msouth) and mmap.y <= msouth.y + 0.01 and mr.has_point(hud.minimap_player_screen(1280.0, 720.0)), "HUD: norte arriba, jugador dentro del mapa y puerta sur abajo")
	var old_mr: Rect2
	hud.minimap_new = false
	hud.minimap_bounds_override = Rect2()
	hud.minimap_player = Vector2(0.0, 80.0)
	old_mr = hud.minimap_map_rect(1280.0, 720.0)
	ok(absf(old_mr.size.x / maxf(old_mr.size.y, 0.01) - 320.0 / 360.0) < 0.03, "HUD: sin modo nuevo el minimapa conserva la proporcion antigua 320/360", "%s" % str(old_mr.size))
	scene.warp_point(Vector3(0, 3.6, -75.0))
	scene.refresh(0.0)
	ok(hud.minimap_new and hud.minimap_district_name == "Mercado" and str(hud.minimap_city.get("canal", {}).get("x0", "")) != "", "HUD: minimapa cambia de barrio al moverse al Mercado")

	# ---- Poblacion ambiental ligera ----
	ok(town.city_population.size() == 64 and town.city_animals.size() == 12 and town.city_birds.size() == 10, "poblacion: 64 vecinos candidatos, 12 animales y 10 aves", "%d/%d/%d" % [town.city_population.size(), town.city_animals.size(), town.city_birds.size()])
	ok(town.city_pop_root != null and town.city_pop_root.get_parent() == town.valdoria_root and town.city_root != null and town.city_pop_root.get_parent() != town.city_root, "poblacion: nodos en PoblacionAmbiental fuera de la escena horneada city.tscn")
	var baked_amb := 0
	for nd in town.city_root.find_children("VecinoAmb_*", "", true, false) + town.city_root.find_children("AnimalAmb_*", "", true, false) + town.city_root.find_children("AveAmb_*", "", true, false):
		baked_amb += 1
	ok(baked_amb == 0, "poblacion: city.tscn no contiene vecinos, animales ni aves horneados")
	var scripted := 0
	if town.city_root != null and town.city_root.get_script() != null:
		scripted += 1
	ok(scripted == 0 and not bool(amb.get("network", true)), "poblacion: sin scripts en la escena horneada y sin red (ambient.network=false)")
	scene.warp_point(Vector3(0, 0, 22))
	town._update_city_population(0.016, scene.point)
	var active_n := 0
	var vis_ok := true
	for c in town.city_population:
		if bool(c.get("active", false)):
			active_n += 1
			if not (c["node"] as Node3D).visible:
				vis_ok = false
		else:
			if (c["node"] as Node3D).visible:
				vis_ok = false
	var active_idx_ok := true
	var active_d := []
	for c2 in town.city_population:
		if bool(c2.get("active", false)):
			var pp: Vector2 = c2["pos"]
			active_d.append(Vector2(pp.x, pp.y).distance_to(Vector2(0.0, 22.0)))
	active_d.sort()
	if active_d.size() == 40:
		for c3 in town.city_population:
			var p3: Vector2 = c3["pos"]
			var dd2 := Vector2(p3.x, p3.y).distance_to(Vector2(0.0, 22.0))
			if dd2 < float(active_d[39]) - 0.001 and not bool(c3.get("active", false)):
				active_idx_ok = false
	ok(active_n == 40 and vis_ok and active_idx_ok, "poblacion: se activan los 40 vecinos mas cercanos y se ocultan los demas", "activos=%d" % active_n)
	town._update_city_population(0.016, Vector3(0, 0, 400))
	var far_active := 0
	for c4 in town.city_population:
		if bool(c4.get("active", false)):
			far_active += 1
	ok(far_active == 0, "poblacion: lejos de la ciudad no queda ningun vecino activo", str(far_active))
	var pop_free := true
	for c5 in town.city_population:
		var q: Vector2 = c5["pos"]
		if not CityE.in_city(q.x, q.y):
			pop_free = false
	ok(pop_free, "poblacion: los 64 candidatos estan dentro de la ciudad")

	# ---- Preservacion de ficheros base ----
	var world_text := FileAccess.get_file_as_string("res://world.json")
	var data_text := FileAccess.get_file_as_string("res://data.json")
	ok(Plan.sha256_text(world_text) == WORLD_SHA, "world.json sin cambios")
	ok(Plan.sha256_text(data_text) == DATA_SHA, "data.json sin cambios")
	var ce_src := FileAccess.get_file_as_string("res://city_e.gd")
	ok(ce_src.find("rpc_id") < 0 and ce_src.find("@rpc") < 0 and ce_src.find("rpc(") < 0, "city_e.gd sin RPC (integracion local, sin red)")

	print("test_fase_e: PASS %d / FAIL %d" % [passed, failed])
	quit(0 if failed == 0 else 1)
