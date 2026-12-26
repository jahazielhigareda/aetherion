extends SceneTree
# Pruebas de Vecinos de Valdoria — Fases A–E (datos, escena, puertas, farolillos, clic en
# NPC/puerta, zona segura, sincronización, diálogos, misiones, minimapa, diario de misiones
# e interiores de las casas).
# Ejecutar: copiar a game/_test_npc.gd y lanzar con --headless --path game --script res://_test_npc.gd

const Neighbors = preload("res://neighbors.gd")
const Texts = preload("res://texts.gd")
const SaveGame = preload("res://save_game.gd")
const Quests = preload("res://quests.gd")
const BANDS := ["morning", "afternoon", "night"]
const QUEST_HOUSES := ["elyra", "theron", "nyssara", "lyria", "hao", "mei_tejedora"]
const CONV_HOUSES := ["mei_abuela", "lin", "wen", "bao", "chen", "pareja_puente"]
const NPC_IDS := ["elyra", "theron", "nyssara", "lyria", "hao", "mei_tejedora", "mei_abuela", "lin", "wen", "bao", "chen", "puente_a", "puente_b"]

var fails := 0
var checks := 0


func check(cond: bool, nm: String) -> void:
	checks += 1
	if cond:
		print("PASS ", nm)
	else:
		fails += 1
		print("FAIL ", nm)


func near(a: float, b: float, eps: float = 0.001) -> bool:
	return absf(a - b) <= eps


func vec_near(v: Vector2, x: float, z: float, eps: float = 0.001) -> bool:
	return absf(v.x - x) <= eps and absf(v.y - z) <= eps


func arr_vec(v) -> Vector2:
	if v is Array and v.size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return Vector2(INF, INF)


func rect_from(v) -> Rect2:
	if v is Array and v.size() == 4:
		return Rect2(float(v[0]), float(v[1]), float(v[2]) - float(v[0]), float(v[3]) - float(v[1]))
	return Rect2()


func find_entry(list: Array, id: String) -> Dictionary:
	for e in list:
		if e is Dictionary and str(e.get("id", "")) == id:
			return e
	return {}


func layout_has_text(lay: Dictionary, needle: String) -> bool:
	for key in ["title", "empty", "sections"]:
		for t in lay.get(key, []):
			var s := str(t.get("text", t.get("label", "")))
			if s.find(needle) >= 0:
				return true
	for r in lay.get("rows", []):
		var item: Dictionary = r.get("item", {})
		if str(item.get("title", "")).find(needle) >= 0 or str(item.get("giver", "")).find(needle) >= 0:
			return true
		for line in r.get("lines", []):
			if str(line).find(needle) >= 0:
				return true
	return false


func rect_world(o: Dictionary) -> Rect2:
	return Rect2(float(o.get("x", 0.0)), float(o.get("z", 0.0)), float(o.get("X", 0.0)) - float(o.get("x", 0.0)), float(o.get("Z", 0.0)) - float(o.get("z", 0.0)))


func footprint(h: Dictionary) -> Rect2:
	var c := arr_vec(h.get("center", []))
	var s := arr_vec(h.get("size", []))
	if not (is_inf(c.x) or is_inf(s.x)):
		return Rect2(c.x - s.x * 0.5, c.y - s.y * 0.5, s.x, s.y)
	return Rect2()


func in_bounds(p: Vector2, bx: Array, bz: Array) -> bool:
	if is_nan(p.x) or is_nan(p.y) or is_inf(p.x) or is_inf(p.y):
		return false
	return p.x >= float(bx[0]) - 0.001 and p.x <= float(bx[1]) + 0.001 and p.y >= float(bz[0]) - 0.001 and p.y <= float(bz[1]) + 0.001


func rect_in_bounds(r: Rect2, bx: Array, bz: Array) -> bool:
	return r.position.x >= float(bx[0]) - 0.001 and r.end.x <= float(bx[1]) + 0.001 and r.position.y >= float(bz[0]) - 0.001 and r.end.y <= float(bz[1]) + 0.001


func in_any_house(p: Vector2, fps: Dictionary) -> bool:
	for hid in fps.keys():
		var r: Rect2 = fps[hid]
		if p.x >= r.position.x - 0.001 and p.x <= r.end.x + 0.001 and p.y >= r.position.y - 0.001 and p.y <= r.end.y + 0.001:
			return true
	return false


func wall_matches(p: Vector2, r: Rect2, facing: int) -> bool:
	var eps := 0.01
	match facing:
		0:
			return absf(p.y - r.end.y) <= eps and p.x >= r.position.x - eps and p.x <= r.end.x + eps
		4:
			return absf(p.y - r.position.y) <= eps and p.x >= r.position.x - eps and p.x <= r.end.x + eps
		2:
			return absf(p.x - r.end.x) <= eps and p.y >= r.position.y - eps and p.y <= r.end.y + eps
		6:
			return absf(p.x - r.position.x) <= eps and p.y >= r.position.y - eps and p.y <= r.end.y + eps
	return false


func hour_for(band: String) -> float:
	match band:
		"morning":
			return 8.0
		"afternoon":
			return 14.0
	return 22.0


func _initialize() -> void:
	print("== PRUEBAS NPC (Fase A: datos) ==")
	Neighbors.reload()
	var d: Dictionary = Neighbors.data()
	var warns: Array = Neighbors.warnings()
	check(not d.is_empty() and int(d.get("version", 0)) == 1, "neighbors.json carga con version 1")
	check(warns.is_empty(), "validate() sin avisos (%s)" % str(warns))

	# ---------- 1. Ciudad nueva ----------
	var city: Dictionary = Neighbors.city()
	var bounds: Dictionary = city.get("bounds", {})
	var bx: Array = bounds.get("x", [0, 0])
	var bz: Array = bounds.get("z", [0, 0])
	check(str(city.get("id", "")) == "valdoria" and str(city.get("name", "")) == "Valdoria" and str(city.get("kind", "")) == "new_city", "ciudad nueva Valdoria definida por datos")
	check(near(float(bx[0]), -160.0) and near(float(bx[1]), 160.0) and near(float(bz[0]), 78.0) and near(float(bz[1]), 438.0), "límites de la ciudad: x[-160,160], z[78,438]")
	check(vec_near(arr_vec(city.get("entry", [])), 0.0, 78.0), "entrada al norte en (0, 78)")
	var river: Dictionary = city.get("river", {})
	var bridge: Dictionary = city.get("bridge", {})
	var river_rect := rect_from(river.get("rect", []))
	var bridge_rect := rect_from(bridge.get("rect", []))
	check(str(river.get("name", "")) != "" and str(bridge.get("name", "")) != "" and near(river_rect.position.y, 135.5) and near(river_rect.end.y, 145.5) and near(bridge_rect.position.x, -6.0) and near(bridge_rect.end.x, 6.0) and near(bridge_rect.position.y, 133.5) and near(bridge_rect.end.y, 147.5), "río z[135.5,145.5] y puente x[-6,6] z[133.5,147.5]")
	var streets = city.get("streets", [])
	var streets_ok: bool = streets is Array and streets.size() == 14
	if streets_ok:
		for st in streets:
			if not (st is Dictionary) or str(st.get("id", "")) == "" or str(st.get("name", "")) == "" or rect_from(st.get("rect", [])).size.x <= 0.0 or rect_from(st.get("rect", [])).size.y <= 0.0:
				streets_ok = false
	check(streets_ok, "14 calles con nombre y rectángulo válido")
	var pal_r := rect_from(city.get("palace", {}).get("rect", []))
	var plazas = city.get("plazas", [])
	var pl_ok: bool = plazas is Array and plazas.size() == 2
	if pl_ok:
		for pz in plazas:
			if not (pz is Dictionary) or rect_from(pz.get("rect", [])).size.x <= 0.0 or rect_from(pz.get("rect", [])).size.y <= 0.0:
				pl_ok = false
	check(pal_r.size.x >= 30.0 and pal_r.size.y >= 20.0 and pl_ok, "palacio y 2 plazas definidos por datos")
	var world = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	var no_overlap: bool = world is Dictionary
	if no_overlap:
		var city_rect := Rect2(float(bx[0]), float(bz[0]), float(bx[1]) - float(bx[0]), float(bz[1]) - float(bz[0]))
		for f in world.get("floors", []):
			if city_rect.intersects(rect_world(f)):
				no_overlap = false
		for s in world.get("solids", []):
			if city_rect.intersects(rect_world(s)):
				no_overlap = false
	check(no_overlap, "la ciudad nueva no se solapa con suelos ni sólidos de world.json")

	# ---------- 2. Franjas horarias ----------
	var bands_v: Dictionary = Neighbors.bands()
	var bands_ok: bool = bands_v.size() == 3
	for b in BANDS:
		var bv = bands_v.get(b, null)
		if not (bv is Dictionary) or str(bv.get("name", "")) == "":
			bands_ok = false
	check(bands_ok, "tres franjas con nombre: mañana, tarde y noche")
	check(near(float(bands_v.get("morning", {}).get("start", -1.0)), 6.0) and near(float(bands_v.get("morning", {}).get("end", -1.0)), 12.0) and near(float(bands_v.get("afternoon", {}).get("start", -1.0)), 12.0) and near(float(bands_v.get("afternoon", {}).get("end", -1.0)), 20.0) and near(float(bands_v.get("night", {}).get("start", -1.0)), 20.0) and near(float(bands_v.get("night", {}).get("end", -1.0)), 6.0), "franjas 06–12, 12–20 y 20–06")
	var band_hours := {0.0: "night", 5.99: "night", 6.0: "morning", 8.0: "morning", 11.99: "morning", 12.0: "afternoon", 14.0: "afternoon", 19.99: "afternoon", 20.0: "night", 22.0: "night", 23.99: "night", 24.0: "night", -1.0: "night"}
	var band_ok := true
	for h in band_hours.keys():
		if Neighbors.band_at(float(h)) != str(band_hours[h]):
			band_ok = false
	check(band_ok, "band_at acierta límites y horas de cada franja (incluye 24 y -1)")

	# ---------- 3. Barrios, casas y edificios ----------
	var districts_v: Dictionary = Neighbors.districts()
	var dist_ok: bool = districts_v.size() == 9
	for did in districts_v.keys():
		var dv = districts_v[did]
		if not (dv is Dictionary) or str(dv.get("name", "")) == "" or str(dv.get("desc", "")) == "":
			dist_ok = false
	check(dist_ok, "9 barrios con nombre y descripción")
	var houses_v: Dictionary = Neighbors.houses()
	var npcs_v: Dictionary = Neighbors.npcs()
	var places_v: Dictionary = Neighbors.places()
	var stalls_v: Dictionary = Neighbors.stalls()
	var q_count := 0
	var c_count := 0
	var v_count := 0
	for hid in houses_v.keys():
		var k := str(houses_v[hid].get("kind", ""))
		if k == "quest":
			q_count += 1
		elif k == "conversation":
			c_count += 1
		elif k == "vecina":
			v_count += 1
	check(houses_v.size() == 200 and q_count == 6 and c_count == 6 and v_count == 188 and houses_v.size() >= 200, "200 casas: 6 de misión, 6 de conversación y 188 casas vecinales (mínimo 200)")
	var q_ok := true
	for hid in QUEST_HOUSES:
		if str(houses_v.get(hid, {}).get("kind", "")) != "quest":
			q_ok = false
	var q_names_ok: bool = str(houses_v.get("elyra", {}).get("name", "")) == "Casa de Elyra" and str(houses_v.get("theron", {}).get("name", "")) == "Casa de Theron" and str(houses_v.get("nyssara", {}).get("name", "")) == "Casa de Nyssara" and str(houses_v.get("lyria", {}).get("name", "")) == "Casa de Lyria" and str(houses_v.get("hao", {}).get("name", "")) == "Casa de la familia Hao" and str(houses_v.get("mei_tejedora", {}).get("name", "")) == "Casa de la tejedora Mei"
	check(q_ok and q_names_ok, "casas de misión: Elyra, Theron, Nyssara, Lyria, familia Hao y tejedora Mei")
	var c_ok := true
	for hid in CONV_HOUSES:
		if str(houses_v.get(hid, {}).get("kind", "")) != "conversation":
			c_ok = false
	var c_names_ok: bool = str(houses_v.get("mei_abuela", {}).get("name", "")) == "Casa de la abuela Mei" and str(houses_v.get("lin", {}).get("name", "")) == "Casa de la familia Lin" and str(houses_v.get("wen", {}).get("name", "")) == "Casa del maestro Wen" and str(houses_v.get("bao", {}).get("name", "")) == "Casa del jardinero Bao" and str(houses_v.get("chen", {}).get("name", "")) == "Casa del guardia Chen" and str(houses_v.get("pareja_puente", {}).get("name", "")) == "Casa de la pareja del puente"
	check(c_ok and c_names_ok, "casas de conversación: abuela Mei, familia Lin, maestro Wen, jardinero Bao, guardia Chen y pareja del puente")
	var bsets := {}
	var b_ok := true
	for hid in QUEST_HOUSES + CONV_HOUSES:
		var bid := str(houses_v.get(hid, {}).get("building", ""))
		if bid == "" or bsets.has(bid):
			b_ok = false
		bsets[bid] = true
	var gen_building_ok := true
	for hid in houses_v.keys():
		if str(houses_v[hid].get("kind", "")) == "vecina" and str(houses_v[hid].get("building", "")) != "casa_vecinal":
			gen_building_ok = false
	check(b_ok and bsets.size() == 12 and gen_building_ok, "las 12 casas con vecino tienen edificio propio y las 188 vecinales usan casa_vecinal")
	var dcount := {}
	var d_ok := true
	for hid in houses_v.keys():
		var dd := str(houses_v[hid].get("district", ""))
		if not districts_v.has(dd):
			d_ok = false
		dcount[dd] = int(dcount.get(dd, 0)) + 1
	check(d_ok and dcount.size() == 9 and int(dcount.get("barrio_puerta", 0)) == 3 and int(dcount.get("barrio_oficios", 0)) == 3 and int(dcount.get("barrio_puente", 0)) == 3 and int(dcount.get("barrio_huertos", 0)) == 3 and int(dcount.get("barrio_mercado", 0)) == 56 and int(dcount.get("barrio_artesanos", 0)) == 56 and int(dcount.get("barrio_tejedores", 0)) == 56 and int(dcount.get("barrio_oeste", 0)) == 12 and int(dcount.get("barrio_este", 0)) == 8, "9 barrios: 4 antiguos con 3 casas con vecino y 5 nuevos con las 188 casas vecinales")

	# ---------- 4. NPC y aspecto ----------
	var npcs_keys_ok: bool = npcs_v.size() == 201
	for nid in NPC_IDS:
		if not npcs_v.has(nid):
			npcs_keys_ok = false
	for i in 188:
		if not npcs_v.has("vecino_%03d" % (i + 1)):
			npcs_keys_ok = false
	check(npcs_keys_ok, "201 NPC: los 13 del casco antiguo y un vecino (vecino_001..vecino_188) por cada casa vecinal")
	var class_ok := true
	for nid in QUEST_HOUSES:
		if str(npcs_v.get(nid, {}).get("class", "")) != "quest":
			class_ok = false
	for nid in ["mei_abuela", "lin", "wen", "bao", "chen", "puente_a", "puente_b"]:
		if str(npcs_v.get(nid, {}).get("class", "")) != "conversation":
			class_ok = false
	var vec_class_ok := true
	var vec_names := {}
	for i in 188:
		var vn: Dictionary = npcs_v.get("vecino_%03d" % (i + 1), {})
		if str(vn.get("class", "")) != "conversation" or str(vn.get("name", "")).strip_edges() == "" or str(vn.get("title", "")) == "":
			vec_class_ok = false
		vec_names[str(vn.get("name", ""))] = true
	var named_old := {}
	for nid in NPC_IDS:
		named_old[str(npcs_v.get(nid, {}).get("name", ""))] = true
	var vec_no_clash := true
	for nm in vec_names.keys():
		if named_old.has(nm):
			vec_no_clash = false
	check(class_ok and vec_class_ok, "clases correctas: quest y conversation (los 188 vecinos de barrio son conversation)")
	check(vec_names.size() == 188 and not vec_names.has("") and vec_no_clash, "los 188 vecinos de barrio tienen nombre propio único y distinto de los 13 del casco antiguo")
	check("service" in Neighbors.CLASSES and not npcs_v.has("torvald") and not npcs_v.has("maren"), "clase service permitida; Torvald y Maren no se duplican (siguen en data.json → npcs)")
	var name_specs := [
		["elyra", "Elyra", "Exploradora"], ["theron", "Theron", "Antiguo guerrero"],
		["nyssara", "Nyssara", "Hechicera"], ["lyria", "Lyria", "Viajera"],
		["hao", "Familia Hao", "Campesinos"], ["mei_tejedora", "Mei", "Tejedora"],
		["mei_abuela", "Mei", "Abuela"], ["lin", "Familia Lin", ""],
		["wen", "Wen", "Maestro"], ["bao", "Bao", "Jardinero"],
		["chen", "Chen", "Guardia"], ["puente_a", "Vecino del puente", ""],
		["puente_b", "Vecina del puente", ""],
	]
	var names_ok := true
	for spec in name_specs:
		var nd = npcs_v.get(spec[0], {})
		if str(nd.get("name", "")) != str(spec[1]) or str(nd.get("title", "")) != str(spec[2]):
			names_ok = false
	check(names_ok, "nombres y títulos coinciden con el encargo")
	var sheets_ok := true
	for nid in npcs_v.keys():
		var sh := str(npcs_v[nid].get("sheet", ""))
		if not (sh in Neighbors.VILLAGER_SHEETS) or not FileAccess.file_exists("res://assets/villager_%s.png" % sh):
			sheets_ok = false
	check(sheets_ok, "aspecto: todos usan las hojas de aldeano existentes (blue/red/purple/cream/gray)")
	var link_ok := true
	for nid in npcs_v.keys():
		var nd2 = npcs_v[nid]
		var hid := str(nd2.get("house", ""))
		if not houses_v.has(hid) or str(nd2.get("district", "")) != str(houses_v[hid].get("district", "")):
			link_ok = false
		var res = houses_v.get(hid, {}).get("residents", [])
		var listed := false
		if res is Array:
			for rid in res:
				if str(rid) == str(nid):
					listed = true
		if not listed:
			link_ok = false
	check(link_ok, "cada NPC pertenece a una casa existente, su barrio coincide y figura en residents")

	# ---------- 5. Huellas, puertas, ventanas y lugares ----------
	var fp_ok := true
	var fps := {}
	for hid in houses_v.keys():
		var hv2 = houses_v[hid]
		var r := footprint(hv2)
		fps[hid] = r
		if r.size.x <= 0.0 or r.size.y <= 0.0 or not rect_in_bounds(r, bx, bz):
			fp_ok = false
		for key3 in ["door", "window"]:
			var part = hv2.get(key3, {})
			var p := arr_vec(part.get("pos", []))
			var f := int(part.get("facing", -1))
			if not wall_matches(p, r, f):
				fp_ok = false
	check(fp_ok, "casas dentro de los límites; puerta y ventana en su pared con orientación correcta")
	var min_area := INF
	for hid in houses_v.keys():
		var hr := footprint(houses_v[hid])
		min_area = minf(min_area, hr.size.x * hr.size.y)
	check(min_area >= 200.0, "cada casa ocupa al menos 200 m² (mínimo %.1f m²)" % min_area)
	var overlap_ok := true
	var hkeys := houses_v.keys()
	for i in hkeys.size():
		for j in range(i + 1, hkeys.size()):
			if (fps[hkeys[i]] as Rect2).intersects(fps[hkeys[j]] as Rect2):
				overlap_ok = false
	check(overlap_ok, "las 200 casas no se solapan entre sí")
	var vecinas_ok := true
	for hid in houses_v.keys():
		var hv3: Dictionary = houses_v[hid]
		if str(hv3.get("kind", "")) == "vecina":
			var res3 = hv3.get("residents", null)
			var nid3 := str(hid).replace("vecina_", "vecino_")
			var ok_res3: bool = res3 is Array and (res3 as Array).size() == 1 and str((res3 as Array)[0]) == nid3 and npcs_v.has(nid3) and str(npcs_v[nid3].get("house", "")) == str(hid)
			if not ok_res3 or str(hv3.get("district", "")) in ["barrio_puerta", "barrio_oficios", "barrio_puente", "barrio_huertos"]:
				vecinas_ok = false
	check(vecinas_ok, "las 188 casas vecinales tienen cada una su vecino residente (vecino_NNN) y están en los 5 barrios nuevos")
	var places_ok: bool = places_v.size() == 12
	for pid in places_v.keys():
		var pv = places_v[pid]
		if not (pv is Dictionary) or str(pv.get("name", "")) == "" or not districts_v.has(str(pv.get("district", ""))):
			places_ok = false
			continue
		var p := arr_vec(pv.get("pos", []))
		if not in_bounds(p, bx, bz) or in_any_house(p, fps):
			places_ok = false
		if river_rect.has_point(p) and not bridge_rect.has_point(p):
			places_ok = false
	check(places_ok, "12 lugares con nombre, barrio y posición libre dentro de los límites (solo el puente cruza el río)")
	var st: Dictionary = stalls_v.get("puesto_mei", {})
	var st_pos := arr_vec(st.get("pos", []))
	check(stalls_v.size() == 1 and str(st.get("name", "")) == "Puesto de la tejedora Mei" and str(st.get("owner", "")) == "mei_tejedora" and str(st.get("district", "")) == "barrio_oficios" and in_bounds(st_pos, bx, bz) and not in_any_house(st_pos, fps) and not (river_rect.has_point(st_pos) and not bridge_rect.has_point(st_pos)), "puesto de la tejedora Mei con dueño, barrio y posición válidos")

	# ---------- 6. Horarios ----------
	var sch_ok := true
	for nid in npcs_v.keys():
		var nd3 = npcs_v[nid]
		var sch = nd3.get("schedule", null)
		if not (sch is Dictionary):
			sch_ok = false
			continue
		var outside_any := false
		for band in BANDS:
			var e = sch.get(band, null)
			if not (e is Dictionary):
				sch_ok = false
				continue
			var pl := str(e.get("place", ""))
			var ins := bool(e.get("inside", false))
			if ins:
				if pl != str(nd3.get("house", "")) or not houses_v.has(pl):
					sch_ok = false
			else:
				outside_any = true
				if not (places_v.has(pl) or stalls_v.has(pl) or houses_v.has(pl)):
					sch_ok = false
				if houses_v.has(pl) and pl != str(nd3.get("house", "")):
					sch_ok = false
				var offv = e.get("offset", null)
				if offv != null and not (offv is Array and (offv as Array).size() == 2):
					sch_ok = false
		var night = sch.get("night", {})
		if not outside_any or not (night is Dictionary) or not bool(night.get("inside", false)):
			sch_ok = false
	check(sch_ok, "cada NPC tiene las 3 franjas, noche en su casa, sale alguna franja y usa lugares existentes")
	var vec_sch_ok := true
	for i in 188:
		var vnid := "vecino_%03d" % (i + 1)
		var vhid := "vecina_%03d" % (i + 1)
		var vsch = npcs_v.get(vnid, {}).get("schedule", {})
		for bnd in ["morning", "afternoon"]:
			var ve = vsch.get(bnd, {})
			if not (ve is Dictionary) or bool(ve.get("inside", true)) or str(ve.get("place", "")) != vhid or not (ve.get("offset", null) is Array):
				vec_sch_ok = false
		var vn = vsch.get("night", {})
		if not (vn is Dictionary) or not bool(vn.get("inside", false)) or str(vn.get("place", "")) != vhid:
			vec_sch_ok = false
	check(vec_sch_ok, "los 188 vecinos de barrio salen de mañana y de tarde junto a su casa y duermen dentro de noche")
	var pos_ok := true
	var uniq_ok := true
	var seen := {"morning": {}, "afternoon": {}}
	for nid in npcs_v.keys():
		for band in BANDS:
			var s := Neighbors.schedule_for(str(nid), hour_for(band))
			var p: Vector2 = s.get("pos", Vector2.INF)
			if s.is_empty() or not in_bounds(p, bx, bz):
				pos_ok = false
				continue
			if not bool(s.get("inside", false)):
				if in_any_house(p, fps):
					pos_ok = false
				if band != "night":
					var key := "%d|%d" % [int(round(p.x * 100.0)), int(round(p.y * 100.0))]
					var bseen: Dictionary = seen[band]
					if bseen.has(key):
						uniq_ok = false
					bseen[key] = true
	check(pos_ok, "schedule_for da posiciones finitas dentro de la ciudad y fuera de casas al exterior")
	check(uniq_ok, "sin dos NPC en el mismo punto en la misma franja exterior")
	var vec_door_gap := true
	for i in 188:
		var vhid2 := "vecina_%03d" % (i + 1)
		var dpos := arr_vec(houses_v.get(vhid2, {}).get("door", {}).get("pos", []))
		for bnd2 in ["morning", "afternoon"]:
			var sp: Vector2 = Neighbors.schedule_for("vecino_%03d" % (i + 1), hour_for(bnd2)).get("pos", Vector2.INF)
			if sp.distance_to(dpos) < 3.76:
				vec_door_gap = false
	check(vec_door_gap, "los vecinos de barrio quedan a más de un alcance de diálogo de su puerta (no tapan entrar ni hablar)")
	var s1 := Neighbors.schedule_for("elyra", 8.0)
	var p1: Vector2 = s1.get("pos", Vector2.INF)
	check(str(s1.get("band", "")) == "morning" and str(s1.get("place", "")) == "puerta_ciudad" and not bool(s1.get("inside", true)) and vec_near(p1, 0.0, 81.75), "schedule_for(elyra, 8): mañana en la puerta (0, 81.75)")
	var s2 := Neighbors.schedule_for("elyra", 14.0)
	var p2: Vector2 = s2.get("pos", Vector2.INF)
	check(str(s2.get("band", "")) == "afternoon" and str(s2.get("place", "")) == "cruce_sur" and vec_near(p2, 0.0, 165.5), "schedule_for(elyra, 14): tarde en el cruce sur (0, 165.5)")
	var s3 := Neighbors.schedule_for("elyra", 22.0)
	var p3: Vector2 = s3.get("pos", Vector2.INF)
	check(str(s3.get("band", "")) == "night" and str(s3.get("place", "")) == "elyra" and bool(s3.get("inside", false)) and vec_near(p3, 67.5, 171.5), "schedule_for(elyra, 22): noche en casa (puerta 67.5, 171.5)")
	var s4 := Neighbors.schedule_for("mei_tejedora", 8.0)
	var p4: Vector2 = s4.get("pos", Vector2.INF)
	check(str(s4.get("place", "")) == "puesto_mei" and vec_near(p4, 10.5, 95.5), "schedule_for(mei_tejedora, 8): en su puesto (10.5, 95.5)")
	var s5 := Neighbors.schedule_for("nyssara", 8.0)
	var s5b := Neighbors.schedule_for("nyssara", 14.0)
	check(bool(s5.get("inside", false)) and str(s5.get("place", "")) == "nyssara" and str(s5b.get("place", "")) == "rincon_este", "Nyssara: mañana en casa, tarde en el rincón este")
	check(Neighbors.schedule_for("no_existe", 8.0).is_empty(), "schedule_for de NPC ausente devuelve {}")

	# ---------- 7. Residentes, ventana y farolillos ----------
	var res_couple := Neighbors.residents_of("pareja_puente")
	check(res_couple.size() == 2 and "puente_a" in res_couple and "puente_b" in res_couple, "residents_of(pareja_puente) = puente_a y puente_b")
	check(Neighbors.residents_of("no_existe").is_empty(), "residents_of de casa ausente devuelve []")
	check(Neighbors.present_at("elyra", 8.0) and not Neighbors.window_lit("elyra", 8.0), "Elyra a las 8: presente y ventana apagada")
	check(not Neighbors.present_at("elyra", 22.0) and Neighbors.window_lit("elyra", 22.0), "Elyra a las 22: en casa y ventana encendida")
	check(not Neighbors.present_at("nyssara", 8.0) and Neighbors.window_lit("nyssara", 8.0), "Nyssara a las 8: en casa, ventana encendida")
	check(Neighbors.present_at("nyssara", 14.0) and not Neighbors.window_lit("nyssara", 14.0), "Nyssara a las 14: fuera, ventana apagada")
	check(Neighbors.present_at("pareja_puente", 14.0) and Neighbors.window_lit("pareja_puente", 14.0), "pareja del puente a las 14: uno fuera y otra dentro")
	var all_lit := true
	var all_off := true
	for hid in QUEST_HOUSES + CONV_HOUSES:
		if not Neighbors.window_lit(str(hid), 22.0):
			all_lit = false
	for hid in houses_v.keys():
		if Neighbors.lantern_state(str(hid), 22.0) != "off":
			all_off = false
	check(all_lit and all_off, "a las 22 las 12 casas con vecino tienen ventana encendida y las 200 tienen el farolillo apagado")
	var lc_ok := true
	for hid in houses_v.keys():
		var lc: Dictionary = houses_v[hid].get("lantern", {})
		var kind := str(houses_v[hid].get("kind", ""))
		if str(lc.get("base", "")) != "white" or bool(lc.get("quest_available", false)) != (kind == "quest") or int(lc.get("sealed_until_stage", -1)) != 0:
			lc_ok = false
	check(lc_ok, "farolillo por datos: rojo en casas quest, blanco en conversación, sin sellos aún")
	check(Neighbors.lantern_state("elyra", 8.0) == "red" and Neighbors.lantern_for_npc("elyra", 8.0) == "red", "farolillo de Elyra de día: rojo (misión disponible)")
	check(Neighbors.lantern_state("elyra", 8.0, {"quest_available": false}) == "white", "quest_available=false en opts pone el farolillo en blanco")
	check(Neighbors.lantern_state("mei_abuela", 8.0) == "white" and Neighbors.lantern_state("mei_abuela", 22.0) == "off", "farolillo blanco (conversación) de día y apagado en casa")
	check(Neighbors.lantern_state("nyssara", 8.0) == "off" and Neighbors.lantern_state("nyssara", 14.0) == "red", "Nyssara: farolillo apagado dentro y rojo al salir")
	check(Neighbors.lantern_state("pareja_puente", 10.0) == "white" and Neighbors.lantern_state("pareja_puente", 14.0) == "white", "pareja del puente: farolillo blanco si queda alguien fuera")
	check(Neighbors.lantern_state("no_existe", 8.0) == "off" and Neighbors.lantern_for_npc("no_existe", 8.0) == "off", "casa o NPC ausente: farolillo apagado sin errores")

	# ---------- 8. Sello, estado del anfitrión y NPC ausente ----------
	var copy: Dictionary = d.duplicate(true)
	var copy_houses: Dictionary = copy["houses"]
	var elyra_house: Dictionary = copy_houses["elyra"]
	var elyra_lantern: Dictionary = elyra_house["lantern"]
	elyra_lantern["sealed_until_stage"] = 2
	var cw := Neighbors.apply_data(copy)
	check(cw.is_empty() and Neighbors.lantern_state("elyra", 8.0, {"story_stage": 0}) == "sealed" and Neighbors.lantern_state("elyra", 8.0, {"story_stage": 1}) == "sealed" and Neighbors.lantern_state("elyra", 8.0, {"story_stage": 2}) == "red", "puerta con sello hasta el tramo de historia 2 (sellada antes, roja al llegar)")
	Neighbors.reload()

	var st8 := Neighbors.state_at(8.0)
	var st14 := Neighbors.state_at(14.0)
	var st22 := Neighbors.state_at(22.0)
	check(str(st8.get("city", "")) == "valdoria" and str(st8.get("band", "")) == "morning" and (st8.get("npcs", {}) as Dictionary).size() == 201 and (st8.get("houses", {}) as Dictionary).size() == 200, "state_at(8): ciudad, banda mañana, 201 NPC y 200 casas")
	var ely8: Dictionary = st8["npcs"].get("elyra", {})
	var ely8_pos = ely8.get("pos", [0.0, 0.0])
	check(str(ely8.get("place", "")) == "puerta_ciudad" and not bool(ely8.get("inside", true)) and near(float(ely8_pos[0]), 0.0) and near(float(ely8_pos[1]), 81.75), "state_at(8) coloca a Elyra en la puerta (0, 81.75)")
	var st8b := Neighbors.state_at(8.0)
	check(st8 == st8b, "state_at es determinista (solo datos + hora del anfitrión)")
	var red8 := 0
	var white8 := 0
	var off8 := 0
	var valid_lanterns := true
	for hid in st8["houses"].keys():
		var l := str(st8["houses"][hid].get("lantern", ""))
		if not (l in Neighbors.LANTERN_STATES):
			valid_lanterns = false
		match l:
			"red":
				red8 += 1
			"white":
				white8 += 1
			"off":
				off8 += 1
	check(valid_lanterns and red8 == 5 and white8 == 194 and off8 == 1, "a las 8: 5 farolillos rojos, 194 blancos y 1 apagado (solo Nyssara dentro; los 188 vecinos de barrio ya salieron)")
	var red14 := 0
	var white14 := 0
	var off14 := 0
	for hid in st14["houses"].keys():
		match str(st14["houses"][hid].get("lantern", "")):
			"red":
				red14 += 1
			"white":
				white14 += 1
			"off":
				off14 += 1
	check(red14 == 6 and white14 == 194 and off14 == 0, "a las 14: 6 farolillos rojos, 194 blancos y 0 apagados (todos los vecinos están fuera)")
	var all_in22 := true
	var off22 := 0
	for nid in st22["npcs"].keys():
		if not bool(st22["npcs"][nid].get("inside", false)):
			all_in22 = false
	for hid in st22["houses"].keys():
		if str(st22["houses"][hid].get("lantern", "")) == "off":
			off22 += 1
	check(all_in22 and off22 == 200, "a las 22: los 201 NPC dentro y los 200 farolillos apagados")

	var miss: Dictionary = d.duplicate(true)
	var miss_npcs: Dictionary = miss["npcs"]
	miss_npcs.erase("elyra")
	var mw := Neighbors.apply_data(miss)
	var miss_warn := false
	for w in mw:
		if str(w).find("residente ausente") >= 0:
			miss_warn = true
	check(not mw.is_empty() and miss_warn, "NPC ausente: validate avisa del residente ausente")
	check(Neighbors.schedule_for("elyra", 8.0).is_empty() and Neighbors.lantern_for_npc("elyra", 8.0) == "off" and Neighbors.lantern_state("elyra", 8.0) == "off", "NPC ausente: horario vacío y farolillo apagado sin errores")
	var st_m := Neighbors.state_at(8.0)
	check((st_m.get("npcs", {}) as Dictionary).size() == 200 and (st_m.get("houses", {}) as Dictionary).size() == 200, "NPC ausente: state_at sigue funcionando con 200 NPC y 200 casas")
	var miss2: Dictionary = d.duplicate(true)
	var miss2_npcs: Dictionary = miss2["npcs"]
	var bao_def: Dictionary = miss2_npcs["bao"]
	bao_def["house"] = "casa_que_no_existe"
	var mw2 := Neighbors.apply_data(miss2)
	var hw := false
	for w2 in mw2:
		if str(w2).find("casa inexistente") >= 0:
			hw = true
	check(not mw2.is_empty() and hw and Neighbors.lantern_for_npc("bao", 10.0) == "off", "casa ausente: validate avisa y el farolillo queda apagado")
	Neighbors.reload()
	check(Neighbors.warnings().is_empty() and str(Neighbors.npc("elyra").get("name", "")) == "Elyra" and Neighbors.lantern_state("elyra", 8.0) == "red", "reload restaura los datos buenos")

	phase_c_data_tests()
	await phase_b_scene_tests()
	print("RESUMEN NPC checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)


func has_msg(scene, sub: String) -> bool:
	if scene.combat != null and scene.combat.message.find(sub) >= 0:
		return true
	for n in scene.notice_queue:
		if str(n[0]).find(sub) >= 0:
			return true
	return false


func clear_msg(scene) -> void:
	scene.combat.message = ""
	scene.combat.message_time = 0.0
	scene.notice_queue.clear()


func color_near(a: Color, b: Color, eps: float = 0.02) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps


func state_lantern_counts(st: Dictionary) -> Dictionary:
	var out := {"red": 0, "white": 0, "off": 0, "sealed": 0}
	var hs = st.get("houses", {})
	if hs is Dictionary:
		for hid in hs.keys():
			var l := str(hs[hid].get("lantern", "off"))
			if out.has(l):
				out[l] = int(out[l]) + 1
	return out


func town_lantern_counts(scene) -> Dictionary:
	var out := {"red": 0, "white": 0, "off": 0, "sealed": 0}
	for hid in scene.town.valdoria_houses.keys():
		var l := str(scene.town.valdoria_houses[hid].get("lantern_state", "off"))
		if out.has(l):
			out[l] = int(out[l]) + 1
	return out


func active_town_npcs(scene) -> int:
	var n := 0
	for nid in scene.town.valdoria_npcs.keys():
		if bool(scene.town.valdoria_npcs[nid].get("active", false)):
			n += 1
	return n


func _mei_topic(tid: String) -> Dictionary:
	var tps = Neighbors.npc("mei_abuela").get("topics", [])
	if tps is Array:
		for tp in tps:
			if tp is Dictionary and str(tp.get("id", "")) == tid:
				return tp
	return {}


func phase_c_data_tests() -> void:
	print("== PRUEBAS NPC (Fase C: diálogos y misiones, datos) ==")
	Neighbors.reload()
	var d: Dictionary = Neighbors.data()
	var qs: Dictionary = Neighbors.quests()
	check(qs.size() == 6, "6 misiones de Valdoria definidas")
	var quest_houses := ["elyra", "theron", "nyssara", "lyria", "hao", "mei_tejedora"]
	var all_ok := true
	var kinds_ok := true
	for hid in quest_houses:
		var qid := Neighbors.quest_id_for_house(hid)
		if qid == "" or Neighbors.quest_id_for_npc(hid) != qid:
			all_ok = false
			continue
		var q: Dictionary = Neighbors.quest(qid)
		if str(q.get("npc", "")) != hid or str(q.get("house", "")) != hid or str(q.get("title", "")) == "" or str(q.get("offer", "")) == "" or str(q.get("active", "")) == "" or str(q.get("ready", "")) == "" or str(q.get("claimed", "")) == "" or int(q.get("need", 0)) < 1 or int(q.get("reward_aureus", 0)) <= 0:
			all_ok = false
		if not (str(q.get("kind", "")) in ["lobo", "goblin", "orco", "trol", "jefe"]):
			kinds_ok = false
	check(all_ok and kinds_ok, "cada casa de misión (6) tiene misión con NPC, tipo de criatura, objetivo, recompensa y 4 textos")
	var conv_no_quest := true
	for hid in CONV_HOUSES:
		if Neighbors.quest_id_for_house(str(hid)) != "":
			conv_no_quest = false
	check(conv_no_quest and Neighbors.quest_id_for_house("no_existe") == "" and Neighbors.quest_id_for_npc("bao") == "", "casas de conversación sin misión y helpers vacíos para desconocidos")
	var greetings_ok := true
	var topics_ok := true
	for nid in Neighbors.npcs().keys():
		var nd: Dictionary = Neighbors.npc(str(nid))
		if str(nd.get("greet", "")).strip_edges() == "":
			greetings_ok = false
		var tps = nd.get("topics", [])
		if str(nd.get("class", "")) == "conversation":
			if not (tps is Array) or (tps as Array).size() < 2:
				topics_ok = false
			else:
				var seen_t := {}
				for tp in tps:
					if not (tp is Dictionary) or str(tp.get("id", "")) == "" or str(tp.get("label", "")) == "" or str(tp.get("text", "")) == "" or seen_t.has(str(tp.get("id", ""))):
						topics_ok = false
					seen_t[str(tp.get("id", ""))] = true
		elif not (tps is Array) or not (tps as Array).is_empty():
			topics_ok = false
	check(greetings_ok, "los 201 vecinos tienen saludo propio (greet)")
	check(topics_ok, "los vecinos de conversación (7 del casco antiguo y 188 de barrio) tienen 2 temas propios y los de misión ninguno")
	check(Neighbors.lantern_state("elyra", 8.0) == "red" and Neighbors.lantern_state("elyra", 8.0, {"quest_available_by_house": {"elyra": false}}) == "white" and Neighbors.lantern_state("theron", 8.0, {"quest_available_by_house": {"theron": false}}) == "white" and Neighbors.lantern_state("mei_abuela", 8.0, {"quest_available_by_house": {"elyra": false}}) == "white", "quest_available_by_house apaga el rojo por casa y deja el blanco de conversación")
	var base8 := Neighbors.state_at(8.0)
	var mod8 := Neighbors.state_at(8.0, {"quest_available_by_house": {"elyra": false, "theron": false}})
	check(str(mod8["houses"]["elyra"]["lantern"]) == "white" and str(mod8["houses"]["theron"]["lantern"]) == "white" and Neighbors.state_signature(base8) != Neighbors.state_signature(mod8), "state_at aplica opts por casa y la firma cambia al aceptar misiones")
	var bad: Dictionary = d.duplicate(true)
	var bad_q: Dictionary = bad["quests"]
	var bad_q1: Dictionary = bad_q["rastros_pinar"]
	bad_q1["need"] = 0
	bad_q1["offer"] = ""
	var bw := Neighbors.apply_data(bad)
	var bw_ok := false
	for w in bw:
		if str(w).find("need inválido") >= 0:
			bw_ok = true
	var bw_offer := false
	for w in bw:
		if str(w).find("falta offer") >= 0:
			bw_offer = true
	check(not bw.is_empty() and bw_ok and bw_offer, "validate avisa de misión con need inválido y sin oferta")
	var bad2: Dictionary = d.duplicate(true)
	var bad2_npcs: Dictionary = bad2["npcs"]
	var bad2_bao: Dictionary = bad2_npcs["bao"]
	bad2_bao.erase("topics")
	var bw2 := Neighbors.apply_data(bad2)
	var bw2_ok := false
	for w in bw2:
		if str(w).find("conversación sin temas") >= 0:
			bw2_ok = true
	check(bw2_ok, "validate avisa de vecino de conversación sin temas")
	Neighbors.reload()
	var Q = load("res://quests.gd").new()
	var engine_ok := true
	for qid2 in Neighbors.quests().keys():
		var sq := str(qid2)
		var qd: Dictionary = Neighbors.quest(sq)
		if not Q.accept(sq):
			engine_ok = false
			continue
		for i in int(qd.get("need", 1)):
			Q.add_kill(str(qd.get("kind", "")))
		if not Q.is_ready(sq):
			engine_ok = false
		var rw: int = Q.turn_in(sq)
		if rw != int(qd.get("reward_aureus", 0)) or Q.status(sq) != "done":
			engine_ok = false
	check(engine_ok, "el motor acepta, progresa por tipo de criatura y entrega las 6 misiones de Valdoria")
	var Q2 = load("res://quests.gd").new()
	check(not Q2.def_of("caza_grendar").is_empty() and Q2.accept("caza_grendar") and Q2.add_kill("orco").has("caza_grendar") and Q2.is_ready("caza_grendar"), "caza_grendar de data.json sigue funcionando con el motor combinado")
	var Q3 = load("res://quests.gd").new()
	Q3.accept("rastros_pinar")
	Q3.add_kill("goblin")
	check(Q3.kills("rastros_pinar") == 0 and not Q3.accept("rastros_pinar") and Q3.status("no_existe") == "" and not Q3.accept("no_existe"), "otro tipo de criatura no avanza, no se acepta dos veces y lo desconocido se rechaza")
	Q3.apply_state({"rastros_pinar": {"status": "active", "kills": 2}, "falsa": {"status": "done"}})
	check(Q3.is_ready("rastros_pinar") and not Q3.states.has("falsa"), "apply_state admite misiones de Valdoria y descarta ids falsos")
	var sanitized: Dictionary = SaveGame._sanitize_quests({"rastros_pinar": {"status": "active", "kills": 99}, "vieja_guardia": {"status": "raro", "kills": 1}, "no_existe": {"status": "done"}, "caza_grendar": {"status": "done", "kills": 1}})
	check(sanitized.has("rastros_pinar") and int(sanitized["rastros_pinar"]["kills"]) == 2 and str(sanitized["rastros_pinar"]["status"]) == "active" and sanitized.has("caza_grendar") and not sanitized.has("no_existe") and str(sanitized["vieja_guardia"]["status"]) == "none", "SaveGame sanea misiones de Valdoria y de data.json (topes y estados)")


func phase_b_scene_tests() -> void:
	print("== PRUEBAS NPC (Fase B: escena y juego) ==")
	SaveGame.disabled = true
	var scene = load("res://preview.tscn").instantiate()
	root.add_child(scene)
	for i in 8:
		await process_frame
	var town = scene.town
	if town.city_root != null:
		# Fase E: la Valdoria antigua (200 casas, palacio, puertas y minimapa viejos) fue
		# sustituida por la ciudad rehecha; su escena se prueba en tools/test_fase_e.gd.
		check(town.city_root.name == "CiudadNueva" and scene.world.floors.size() == 308 and town.valdoria_houses.is_empty(), "Fase E: ciudad rehecha activa; pruebas de escena de la Valdoria antigua omitidas (ver test_fase_e)")
		print("== PRUEBAS NPC Fase B (escena antigua): omitidas por Fase E ==")
		return
	var houses_def: Dictionary = Neighbors.houses()
	var places_def: Dictionary = Neighbors.places()
	var stalls_def: Dictionary = Neighbors.stalls()

	# ---------- 9. Estructura de la escena ----------
	var raw_world = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	var raw_floors: Array = raw_world.get("floors", []) if raw_world is Dictionary else []
	var raw_has_valdoria := false
	for rf in raw_floors:
		if str(rf.get("name", "")).find("Valdoria") >= 0 or str(rf.get("name", "")).find("Camino a Valdoria") >= 0:
			raw_has_valdoria = true
	check(not raw_has_valdoria and raw_floors.size() == 5, "world.json permanece intacto (5 suelos, sin Valdoria)")
	var vfloor_names: Array = []
	for fi in range(5, scene.world.floors.size()):
		vfloor_names.append(str(scene.world.floors[fi].get("name", "")))
	check(scene.world.floors.size() == 9 and vfloor_names == ["Camino a Valdoria", "Valdoria norte", "Valdoria sur", "Puente de Valdoria"], "Valdoria añade 4 suelos en memoria (%s)" % str(vfloor_names))
	check(town.valdoria_houses.size() == 200 and town.valdoria_npcs.size() == 201, "200 casas y 201 vecinos construidos en Valdoria")
	var style_counts := {1: 0, 2: 0, 3: 0, 4: 0}
	var styles_ok := true
	for hid_s in QUEST_HOUSES + CONV_HOUSES:
		var st_def: Dictionary = town.VALDORIA_HOUSE_STYLES.get(str(hid_s), {})
		var nfl := int(st_def.get("floors", 0))
		if style_counts.has(nfl):
			style_counts[nfl] += 1
		else:
			styles_ok = false
		if nfl >= 2 and town.valdoria_houses[str(hid_s)]["node"].get_node_or_null("Puerta_" + str(hid_s)) == null:
			styles_ok = false
	check(styles_ok and style_counts[1] >= 3 and style_counts[2] >= 3 and style_counts[3] >= 2 and style_counts[4] >= 1, "casas diversas de 1, 2, 3 y 4 pisos (%s)" % str(style_counts))
	var generic_nodes_ok := true
	for hid_s in houses_def.keys():
		if str(houses_def[hid_s].get("kind", "")) == "vecina":
			var gh: Dictionary = town.valdoria_houses.get(str(hid_s), {})
			if gh.is_empty() or not bool(gh.get("generic", false)) or gh.get("node") == null or not (gh.get("door_leaf") is Node3D) or gh.get("window_mat") == null or gh.get("lantern_mat") == null or not gh.has("door_world") or not (gh.get("door_out") is Vector2) or not (gh.get("door_right") is Vector2):
				generic_nodes_ok = false
	check(generic_nodes_ok, "las 188 casas vecinales tienen nodo, puerta practicable, ventana, farolillo (material) y datos de entrada")
	var pal_node: Node3D = town.get_node_or_null("Valdoria/PalacioValdoria")
	check(pal_node != null and pal_node.get_node_or_null("RotuloPalacio") is Label3D and town.blocked(-54.25, 93.0) and town.blocked(-54.25, 104.0) and not town.blocked(-54.25, 106.5), "palacio de Valdoria construido, con rótulo y huella bloqueada sin tapar la calle")
	check(town.npcs_named.size() == 2 and town.npcs_named.has("torvald") and town.npcs_named.has("maren"), "Torvald y Maren siguen en npcs_named (2)")
	var old_npc_count: int = town.npcs.size()
	check(old_npc_count == 8, "los aldeanos ambientales existentes siguen siendo 8 (%d)" % old_npc_count)
	var houses_nodes_ok := true
	for hid in QUEST_HOUSES + CONV_HOUSES:
		if not town.valdoria_houses.has(hid):
			houses_nodes_ok = false
			continue
		var h: Dictionary = town.valdoria_houses[hid]
		for key in ["node", "door_leaf", "window_mat", "lantern_mat", "lantern_light", "lantern_seal", "door_world", "lantern_world"]:
			if not h.has(key) or h[key] == null:
				houses_nodes_ok = false
		if not (h["door_leaf"] is Node3D) or not (h["lantern_light"] is OmniLight3D) or not (h["lantern_seal"] is Node3D):
			houses_nodes_ok = false
	check(houses_nodes_ok, "cada una de las 12 casas con vecino tiene puerta, ventana, farolillo (material, luz y sello) y rótulo")
	var npcs_nodes_ok := true
	for nid in Neighbors.npcs().keys():
		if not town.valdoria_npcs.has(nid):
			npcs_nodes_ok = false
			continue
		var e: Dictionary = town.valdoria_npcs[nid]
		if not (e.get("node") is Node3D) or not (e.get("sprite") is AnimatedSprite3D) or not (e.get("label") is Label3D):
			npcs_nodes_ok = false
	check(npcs_nodes_ok, "cada vecino tiene nodo, sprite de aldeano existente y etiqueta")

	# ---------- 10. Suelos, bloqueadores y caminata ----------
	check(not is_inf(scene.ground(0.0, 74.0, 0.0)) and near(float(scene.ground(0.0, 74.0, 0.0)), 0.0), "Camino a Valdoria (0,74) es suelo pisable a y=0")
	check(not is_inf(scene.ground(0.0, 90.0, 0.0)) and not is_inf(scene.ground(0.0, 115.0, 0.0)), "Valdoria norte y sur son suelo pisable")
	check(is_inf(scene.ground(10.0, 140.5, 0.0)), "el cauce del río (10,140.5) no tiene suelo")
	check(not is_inf(scene.ground(0.0, 140.5, 0.0)), "el puente (0,140.5) es suelo pisable")
	var fp_block_ok := true
	for hid in houses_def.keys():
		var hc := arr_vec(houses_def[hid].get("center", []))
		if not town.blocked(hc.x, hc.y):
			fp_block_ok = false
	check(fp_block_ok, "la huella de las 12 casas bloquea el paso")
	var approach_ok := true
	var door_world_ok := true
	for hid in houses_def.keys():
		var hv: Dictionary = houses_def[hid]
		var dp := arr_vec(hv.get("door", {}).get("pos", []))
		var dir := Vector2.ZERO
		match int(hv.get("door", {}).get("facing", 0)):
			0: dir = Vector2(0, 1)
			2: dir = Vector2(1, 0)
			4: dir = Vector2(0, -1)
			6: dir = Vector2(-1, 0)
		var front := dp + dir * 0.9
		if town.blocked(front.x, front.y) or is_inf(scene.ground(front.x, front.y, 0.0)):
			approach_ok = false
		var dw: Vector3 = town.valdoria_door_pos(str(hid))
		var off: Vector2 = Vector2(dw.x, dw.z) - dp
		if off.dot(dir) < 0.05 or off.length() > 0.4:
			door_world_ok = false
	check(approach_ok, "hay acceso libre y piso pisable frente a la puerta de cada casa")
	check(door_world_ok, "door_world de cada casa queda en el exterior de su puerta")
	check(not town.blocked(0.0, 78.0) and not town.blocked(6.5, 78.0) and town.blocked(8.0, 78.0) and town.blocked(10.0, 78.0), "puerta norte abierta en |x|<7 y bastiones/muralla bloqueados")
	check(town.blocked(10.0, 140.5) and not town.blocked(0.0, 140.5), "río bloqueado fuera del puente y puente libre")
	check(town.blocked(-159.5, 100.0) and town.blocked(159.5, 100.0) and town.blocked(0.0, 437.5) and not town.blocked(-79.5, 100.0) and not town.blocked(0.0, 192.5), "murallas nuevas (x ±160, z 438) bloquean y el antiguo muro interior queda abierto")
	check(not town.blocked(0.0, 93.0) and not town.blocked(0.0, 180.0), "plaza y calles libres")
	check(not town.blocked(10.5, 95.5) and town.blocked(10.5, 96.37), "puesto de Mei: punto de Mei libre y mostrador bloqueado")
	var places_free := true
	for pid in places_def.keys():
		var pp := arr_vec(places_def[pid].get("pos", []))
		if town.blocked(pp.x, pp.y) or is_inf(scene.ground(pp.x, pp.y, 0.0)):
			places_free = false
	for sid in stalls_def.keys():
		var sp := arr_vec(stalls_def[sid].get("pos", []))
		if town.blocked(sp.x, sp.y) or is_inf(scene.ground(sp.x, sp.y, 0.0)):
			places_free = false
	check(places_free, "los 12 lugares y el punto de Mei están libres y sobre suelo pisable")
	# Caminata real con walk(): camino, puerta, puente, río, muralla y casa.
	scene.warp_point(Vector3(0.0, 0.0, 77.0))
	scene.walk(Vector2(0.0, 1.0))
	scene.walk(Vector2(0.0, 1.0))
	check(scene.point.z > 78.5, "walk cruza el camino y la puerta norte hacia Valdoria (z=%.2f)" % scene.point.z)
	scene.warp_point(Vector3(0.0, 0.0, 132.8))
	for i in 19:
		scene.walk(Vector2(0.0, 0.8))
	check(scene.point.z > 147.4, "walk cruza el puente sobre el río (z=%.2f)" % scene.point.z)
	scene.warp_point(Vector3(10.0, 0.0, 134.5))
	scene.walk(Vector2(0.0, 1.2))
	check(scene.point.z <= 135.2, "walk no entra en el río fuera del puente (z=%.2f)" % scene.point.z)
	scene.warp_point(Vector3(20.0, 0.0, 79.05))
	scene.walk(Vector2(0.0, -1.0))
	check(scene.point.z >= 78.86, "walk no atraviesa la muralla norte (z=%.2f)" % scene.point.z)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	scene.walk(Vector2(0.0, 1.0))
	check(scene.point.z <= 171.19, "walk no atraviesa la pared de una casa (z=%.2f)" % scene.point.z)
	scene.warp_point(Vector3(67.5, 0.0, 171.1))
	check(scene._valdoria_walk_in_door() == "elyra", "la zona de entrada caminando detecta la puerta de Elyra")
	scene.warp_point(Vector3(0.0, 0.0, 93.0))
	check(scene._valdoria_walk_in_door() == "", "la zona de entrada caminando está vacía lejos de las puertas")
	scene.warp_point(Vector3(-18.0, 0.0, 209.1))
	check(scene._valdoria_walk_in_door() == "vecina_001", "la zona de entrada caminando también detecta una casa vecinal (vecina_001)")

	# ---------- 11. Horarios, farolillos de 4 estados y NPC visibles ----------
	scene.life.set_time(8.0)
	scene._valdoria_host_tick(0.0, true)
	var st8: Dictionary = Neighbors.state_at(scene.life.hour)
	check(str(scene.valdoria_state.get("band", "")) == "morning" and town_lantern_counts(scene) == state_lantern_counts(st8), "a las 8 el estado del anfitrión y los farolillos pintados coinciden (%s)" % str(town_lantern_counts(scene)))
	check(town_lantern_counts(scene).get("red", 0) == 5 and town_lantern_counts(scene).get("white", 0) == 194 and town_lantern_counts(scene).get("off", 0) == 1, "a las 8: 5 rojos, 194 blancos y 1 apagado en escena")
	var outside8 := 0
	for nid in Neighbors.npcs().keys():
		if not bool(st8["npcs"][nid].get("inside", true)):
			outside8 += 1
	check(active_town_npcs(scene) == outside8 and outside8 == 200, "a las 8 hay 200 vecinos visibles (solo Nyssara dentro)")
	var elyra_h: Dictionary = town.valdoria_houses["elyra"]
	var abuela_h: Dictionary = town.valdoria_houses["mei_abuela"]
	var nyssara_h: Dictionary = town.valdoria_houses["nyssara"]
	check(str(elyra_h["lantern_state"]) == "red" and bool(elyra_h["lantern_light"].visible) and color_near(elyra_h["lantern_light"].light_color, Color("ff5a45")), "Elyra de día: farolillo rojo con luz roja visible")
	check(color_near(elyra_h["lantern_mat"].emission, Color("ff5a45")) and float(elyra_h["lantern_mat"].emission_energy_multiplier) > 0.5, "material del farolillo rojo emite color rojo")
	check(str(abuela_h["lantern_state"]) == "white" and bool(abuela_h["lantern_light"].visible) and color_near(abuela_h["lantern_light"].light_color, Color("ffe6a8")), "abuela Mei de día: farolillo blanco con luz cálida")
	check(str(nyssara_h["lantern_state"]) == "off" and not bool(nyssara_h["lantern_light"].visible) and float(nyssara_h["lantern_mat"].emission_energy_multiplier) == 0.0 and not bool(nyssara_h["lantern_seal"].visible), "Nyssara dentro: farolillo apagado sin luz ni sello")
	check(not bool(elyra_h["window_lit"]) and float(elyra_h["window_mat"].emission_energy_multiplier) < 0.1 and bool(nyssara_h["window_lit"]) and float(nyssara_h["window_mat"].emission_energy_multiplier) > 0.2, "ventanas: Elyra fuera apagada, Nyssara dentro encendida")
	check(bool(elyra_h["present"]) and absf(float(elyra_h["door_leaf"].rotation.y)) > 0.2 and not bool(nyssara_h["present"]) and absf(float(nyssara_h["door_leaf"].rotation.y)) < 0.01, "puertas: Elyra entreabierta con gente fuera, Nyssara cerrada")
	check(town.has_interactive_npc("elyra") and not town.has_interactive_npc("nyssara") and town.has_interactive_npc("vecino_001") and town.has_interactive_npc("torvald") and town.has_interactive_npc("maren") and town.interactive_npc_ids().size() == 202, "NPC de Valdoria interactuables solo si están fuera (200 fuera, más Torvald y Maren)")
	var ely_npc: Dictionary = town.valdoria_npcs["elyra"]
	check(bool(ely_npc["node"].visible) and bool(ely_npc["active"]) and vec_near(Vector2(ely_npc["pos"].x, ely_npc["pos"].z), 0.0, 81.75, 0.01), "Elyra visible en la puerta (0, 81.75)")
	check(not bool(town.valdoria_npcs["nyssara"]["node"].visible) and not bool(town.valdoria_npcs["nyssara"]["active"]), "Nyssara oculta al estar dentro de su casa")
	var v1_npc: Dictionary = town.valdoria_npcs["vecino_001"]
	var v1_h: Dictionary = town.valdoria_houses["vecina_001"]
	var v1_st: Dictionary = Neighbors.schedule_for("vecino_001", 8.0)
	var v1_p: Vector2 = v1_st.get("pos", Vector2.INF)
	check(bool(v1_npc["node"].visible) and bool(v1_npc["active"]) and vec_near(Vector2(v1_npc["pos"].x, v1_npc["pos"].z), v1_p.x, v1_p.y, 0.01), "vecino_001 visible de mañana junto a su casa (%.2f, %.2f)" % [v1_p.x, v1_p.y])
	check(str(v1_h["lantern_state"]) == "white" and color_near(v1_h["lantern_mat"].emission, Color("ffe6a8")) and float(v1_h["lantern_mat"].emission_energy_multiplier) > 0.5 and not bool(v1_h["window_lit"]) and bool(v1_h["present"]) and absf(float(v1_h["door_leaf"].rotation.y)) > 0.2, "vecina_001 de día: farolillo blanco encendido, ventana apagada y puerta abierta con su vecino fuera")
	check(str(town.valdoria_npcs["vecino_001"]["label"].text) == str(Neighbors.npc("vecino_001").get("name", "")), "la etiqueta de vecino_001 lleva su nombre (%s)" % str(Neighbors.npc("vecino_001").get("name", "")))
	# Tarde.
	scene.life.set_time(14.0)
	scene._valdoria_host_tick(0.0, true)
	var st14: Dictionary = Neighbors.state_at(scene.life.hour)
	var tc14 := town_lantern_counts(scene)
	check(str(scene.valdoria_state.get("band", "")) == "afternoon" and tc14.get("red", 0) == 6 and tc14.get("white", 0) == 194 and tc14.get("off", 0) == 0, "a las 14: 6 farolillos rojos, 194 blancos y 0 apagados en escena")
	check(str(nyssara_h["lantern_state"]) == "red" and str(elyra_h["lantern_state"]) == "red" and str(abuela_h["lantern_state"]) == "white", "a las 14 Nyssara sale (rojo), Elyra sigue rojo y abuela Mei blanco")
	check(active_town_npcs(scene) == 200 and bool(town.valdoria_npcs["puente_a"]["active"]) and not bool(town.valdoria_npcs["puente_b"]["active"]), "pareja del puente a las 14: puente_a fuera y puente_b dentro (200 vecinos fuera en total)")
	var pareja_h: Dictionary = town.valdoria_houses["pareja_puente"]
	check(bool(pareja_h["window_lit"]) and bool(pareja_h["present"]) and absf(float(pareja_h["door_leaf"].rotation.y)) > 0.2, "pareja del puente: ventana encendida y puerta entreabierta (hay alguien fuera)")
	var ely14: Vector3 = town.valdoria_npcs["elyra"]["pos"]
	var ny14: Vector3 = town.valdoria_npcs["nyssara"]["pos"]
	check(vec_near(Vector2(ely14.x, ely14.z), 0.0, 165.5, 0.01) and vec_near(Vector2(ny14.x, ny14.z), 62.5, 103.0, 0.01), "posiciones de tarde: Elyra en cruce sur y Nyssara en rincón este")
	var v1_14: Dictionary = town.valdoria_npcs["vecino_001"]
	var v1_af: Vector2 = Neighbors.schedule_for("vecino_001", 14.0).get("pos", Vector2.INF)
	check(bool(v1_14["active"]) and vec_near(Vector2(v1_14["pos"].x, v1_14["pos"].z), v1_af.x, v1_af.y, 0.01) and v1_af.distance_to(v1_p) > 1.0, "vecino_001 cambia de lado de la puerta por la tarde (%.2f, %.2f)" % [v1_af.x, v1_af.y])
	# Noche.
	scene.life.set_time(22.0)
	scene._valdoria_host_tick(0.0, true)
	var tc22 := town_lantern_counts(scene)
	var all_lit22 := true
	var all_closed22 := true
	for hid in town.valdoria_houses.keys():
		if not bool(town.valdoria_houses[hid]["window_lit"]):
			all_lit22 = false
	for hid in town.valdoria_houses.keys():
		if absf(float(town.valdoria_houses[hid]["door_leaf"].rotation.y)) > 0.01:
			all_closed22 = false
	check(tc22.get("off", 0) == 200 and active_town_npcs(scene) == 0, "a las 22: 200 farolillos apagados y ningún vecino fuera")
	check(all_lit22 and all_closed22 and bool(nyssara_h["window_lit"]) and float(nyssara_h["window_mat"].emission_energy_multiplier) > 0.8, "a las 22: las ventanas de las 200 casas encendidas y las 200 puertas cerradas")
	var v1_h22: Dictionary = town.valdoria_houses["vecina_001"]
	check(bool(v1_h22["window_lit"]) and str(v1_h22["lantern_state"]) == "off" and float(v1_h22["lantern_mat"].emission_energy_multiplier) == 0.0 and absf(float(v1_h22["door_leaf"].rotation.y)) < 0.01 and not bool(town.valdoria_npcs["vecino_001"]["active"]) and float(v1_h22["window_mat"].emission_energy_multiplier) > 0.8, "de noche vecina_001: ventana encendida, farolillo apagado, puerta cerrada y vecino dentro")
	var any_light22 := false
	for hid in QUEST_HOUSES + CONV_HOUSES:
		if bool(town.valdoria_houses[hid]["lantern_light"].visible):
			any_light22 = true
	check(not any_light22 and not town.has_interactive_npc("elyra") and not town.has_interactive_npc("vecino_001"), "de noche no hay luces de farolillo ni NPC interactuables")

	# ---------- 12. Sello, estado inválido y robustez ----------
	var sealed_state: Dictionary = Neighbors.state_at(8.0)
	sealed_state["houses"]["elyra"] = {"lantern": "sealed", "window_lit": false, "present": false}
	sealed_state["npcs"]["elyra"] = {"band": "morning", "place": "elyra", "inside": true, "pos": [67.5, 171.5]}
	scene._apply_valdoria_state(sealed_state)
	check(str(elyra_h["lantern_state"]) == "sealed" and bool(elyra_h["lantern_light"].visible) and color_near(elyra_h["lantern_light"].light_color, Color("9a7cff")), "estado sellado: farolillo morado con luz")
	check(bool(elyra_h["lantern_seal"].visible) and absf(float(elyra_h["door_leaf"].rotation.y)) < 0.01 and not bool(town.valdoria_npcs["elyra"]["node"].visible), "estado sellado: sello visible, puerta cerrada y NPC oculto")
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	clear_msg(scene)
	scene.knock_door("elyra")
	check(has_msg(scene, "sellada") and has_msg(scene, "Casa de Elyra"), "llamar a puerta sellada avisa del sello")
	var bad_state: Dictionary = {"houses": {"elyra": {"lantern": "desconocido", "window_lit": "no", "present": true}}, "npcs": {"elyra": {"inside": false, "place": "puerta_ciudad", "pos": ["x", 2]}}}
	scene._apply_valdoria_state(bad_state)
	check(str(elyra_h["lantern_state"]) == "off" and absf(float(elyra_h["door_leaf"].rotation.y)) < 0.01 and not bool(town.valdoria_npcs["elyra"]["active"]) and not bool(elyra_h["lantern_seal"].visible) and not bool(elyra_h["window_lit"]), "estado inválido: farolillo apagado, puerta cerrada, ventana apagada y NPC oculto sin errores")
	# Restaurar el estado real de las 8.
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	check(str(elyra_h["lantern_state"]) == "red" and bool(town.valdoria_npcs["elyra"]["active"]) and not bool(elyra_h["lantern_seal"].visible), "recalcular estado restaura farolillo rojo y vecinos")

	# ---------- 13. Clic en NPC, diálogo de Valdoria y HUD ----------
	scene.warp_point(Vector3(0.0, 0.0, 80.5))
	await process_frame
	check(scene.nearest_npc() == "elyra" and scene.npc_def_for("elyra").get("title", "") == "Exploradora", "junto a la puerta el NPC más cercano es Elyra")
	check(scene.hud.near_hint.find("Elyra") >= 0 and scene.hud.near_hint.find("Exploradora") >= 0, "HUD muestra el aviso de hablar con Elyra (%s)" % scene.hud.near_hint)
	var head: Vector3 = scene.npc_pos("elyra") + Vector3(0, 1.0, 0)
	var sp_head: Vector2 = scene.cam.unproject_position(head)
	var clicked_npc: bool = scene.try_click_npc(sp_head)
	check(clicked_npc and scene.talk_npc_id == "elyra" and scene.npc_win.visible and scene.npc_win.npc_name == "Elyra" and scene.npc_win.npc_title == "Exploradora", "clic en Elyra abre su ventana de diálogo")
	check(scene.npc_win.body == str(Neighbors.npc("elyra").get("greet", "")), "saludo propio de Elyra en la ventana")
	var ely_ids: Array = []
	for o in scene.npc_win.options:
		ely_ids.append(str(o.get("id", "")))
	check(ely_ids.has("quest_offer") and ely_ids.has("bye") and not ely_ids.has("topic:valdoria"), "Elyra ofrece su misión y Adiós (%s)" % str(ely_ids))
	var ely_q_lbl := ""
	for o in scene.npc_win.options:
		if str(o.get("id", "")) == "quest_offer":
			ely_q_lbl = str(o.get("label", ""))
	check(ely_q_lbl.find("Rastros en el pinar") >= 0, "la opción de misión muestra el título (%s)" % ely_q_lbl)
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible and scene.talk_npc_id == "", "Adiós cierra el diálogo")
	scene.warp_point(Vector3(0.0, 0.0, 95.0))
	clear_msg(scene)
	scene.interact_npc("elyra")
	check(has_msg(scene, "demasiado lejos") and has_msg(scene, "Elyra"), "interactuar con Elyra de lejos avisa")
	clear_msg(scene)
	scene.interact_npc("nyssara")
	check(has_msg(scene, "No hay nadie cerca"), "un NPC dentro de casa no se puede hablar")
	# Vecino de barrio: diálogo propio con dos temas.
	scene.warp_point(Vector3(v1_p.x, 0.0, v1_p.y))
	await process_frame
	var v1_def: Dictionary = Neighbors.npc("vecino_001")
	var v1_nm := str(v1_def.get("name", ""))
	check(scene.nearest_npc() == "vecino_001" and scene.nearest_door() == "" and scene.hud.near_hint.find(v1_nm) >= 0, "junto al vecino de barrio el aviso es hablar con %s y no hay puerta cerca" % v1_nm)
	clear_msg(scene)
	scene.interact_npc()
	var v1_ids: Array = []
	for o in scene.npc_win.options:
		v1_ids.append(str(o.get("id", "")))
	check(scene.npc_win.visible and scene.talk_npc_id == "vecino_001" and scene.npc_win.npc_name == v1_nm and scene.npc_win.npc_title == str(v1_def.get("title", "")) and scene.npc_win.body == str(v1_def.get("greet", "")), "el vecino de barrio abre su saludo propio (%s)" % v1_nm)
	check(v1_ids == ["topic:casa", "topic:barrio", "bye"], "el vecino de barrio ofrece sus dos temas y Adiós (%s)" % str(v1_ids))
	scene.dialogue_choose("topic:casa")
	check(scene.npc_win.body == str(v1_def.get("topics", [])[0].get("text", "")) and scene.npc_win.options.size() == 2, "el tema de su casa muestra su texto con Volver y Adiós")
	scene.dialogue_choose("back")
	check(scene.npc_win.body == str(v1_def.get("greet", "")) and scene.npc_win.visible, "Volver regresa al saludo del vecino de barrio")
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible and scene.talk_npc_id == "", "Adiós cierra el diálogo del vecino de barrio")

	# ---------- 14. Puerta: entrar, salir y mensajes según estado ----------
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	await process_frame
	check(scene.nearest_door() == "elyra", "junto a la casa de Elyra se detecta su puerta")
	check(scene.hud.near_hint == Texts.t("valdoria.door_hint", {"house": "Casa de Elyra"}) and scene.hud.near_hint.find("entrar") >= 0, "HUD muestra el aviso de entrar por la puerta (%s)" % scene.hud.near_hint)
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active and scene.interior_house == "elyra" and has_msg(scene, "Entras en Casa de Elyra"), "de día la puerta de Elyra deja entrar en su casa (vacía)")
	scene.exit_house()
	await process_frame
	scene.yaw = PI
	scene.refresh(0.0)
	await process_frame
	var aim: Vector3 = scene.house_door_pos("elyra") + Vector3(0, 0.4, 0)
	var door_visible: bool = not scene.cam.is_position_behind(aim)
	var sp_door: Vector2 = scene.cam.unproject_position(aim)
	clear_msg(scene)
	var clicked_door: bool = scene.try_click_door(sp_door)
	check(door_visible and clicked_door and scene.interior_active and scene.interior_house == "elyra", "clic en la puerta de Elyra entra en la casa")
	scene.exit_house()
	scene.yaw = 0.0
	scene.refresh(0.0)
	scene.warp_point(Vector3(0.0, 0.0, 95.0))
	clear_msg(scene)
	scene.interact_door("elyra")
	check(has_msg(scene, "demasiado lejos"), "entrar por una puerta de lejos avisa")
	scene.life.set_time(22.0)
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	clear_msg(scene)
	scene.knock_door("elyra")
	check(has_msg(scene, "Casa de Elyra") and has_msg(scene, "luz en la ventana"), "llamar de noche avisa de la luz en la ventana")
	# Enter: con una puerta cerca, entra en la casa.
	scene.life.set_time(14.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(52.5, 0.0, 162.9))
	await process_frame
	clear_msg(scene)
	var ev := InputEventKey.new()
	ev.keycode = KEY_ENTER
	ev.pressed = true
	scene._unhandled_key_input(ev)
	var enter_npc: bool = scene.npc_win.visible
	if enter_npc:
		scene.dialogue_choose("bye")
	var enter_inside: bool = scene.interior_active and scene.interior_house == "lyria"
	check(enter_npc or enter_inside, "Enter con un NPC o una puerta cerca interactúa con lo más cercano")
	if scene.interior_active:
		scene.exit_house()
	# Puerta de la casa sin nadie fuera ni luz: mensaje de vacío al llamar.
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(0.0, 0.0, 90.0))
	clear_msg(scene)
	scene.knock_door("nyssara")
	check(has_msg(scene, "Casa de Nyssara") and has_msg(scene, "luz en la ventana"), "Nyssara dentro de día: su puerta avisa de la luz en la ventana")
	clear_msg(scene)
	scene.knock_door("mei_abuela")
	check(has_msg(scene, "Casa de la abuela Mei") and has_msg(scene, "No hay nadie") and has_msg(scene, "Cruce de la Calle del Sur"), "llamar a puerta de conversación con su vecina fuera usa el mensaje de fuera")
	# Casa vecinal: puerta libre, interior vacío de día y aviso de vecino en la calle.
	scene.warp_point(Vector3(-18.0, 0.0, 209.15))
	await process_frame
	check(scene.nearest_door() == "vecina_001" and scene.nearest_npc() == "", "junto a la puerta de vecina_001 se detecta la puerta y no a su vecino (está a un lado)")
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active and scene.interior_house == "vecina_001" and scene.interior_home_residents().is_empty(), "de día la puerta de una casa vecinal deja entrar (su vecino está fuera)")
	scene.exit_house(false)
	clear_msg(scene)
	scene.knock_door("vecina_001")
	check(has_msg(scene, "Casa vecinal 1") and has_msg(scene, "está en la calle"), "llamar a una casa vecinal con su vecino fuera avisa de que está en la calle")

	# ---------- 15. Zona segura de Valdoria ----------
	scene.warp_point(Vector3(0.0, 0.0, 90.0))
	await create_timer(0.15).timeout
	check(scene.is_safe_zone(scene.point) and scene.is_safe_zone(Vector3(0, 0, 78.0)) and scene.is_safe_zone(Vector3(0, 0, 190.0)) and not scene.is_safe_zone(Vector3(0, 0, 74.0)) and not scene.is_safe_zone(Vector3(0, 0, 40.0)), "zona segura: Valdoria sí; camino y Campos del Sur no")
	var hp_before: float = scene.combat.hp
	scene.combat.atk_cd = 0.0
	clear_msg(scene)
	scene.do_attack()
	check(has_msg(scene, "zona segura") and scene.combat.atk_cd == 0.0, "do_attack en Valdoria se bloquea con aviso y sin enfriamiento")
	check(scene.life.player_targets.is_empty(), "en zona segura el jugador local no es objetivo de criaturas (sin aggro)")
	clear_msg(scene)
	scene.life.attacks.append(9999.0)
	await create_timer(0.15).timeout
	check(scene.combat.hp == hp_before and scene.player_can_act() and scene.life.attacks.is_empty(), "el daño pendiente de criaturas se ignora en zona segura")
	clear_msg(scene)
	scene._on_creature_attacked_peer(1, 9999.0, "prueba")
	check(scene.life.attacks.is_empty(), "creature_attacked_peer rechaza daño al jugador local en zona segura")
	# Protección del anfitrión para un peer dentro de la ciudad.
	var old_mode: String = scene.net_mode
	scene.net_mode = "host"
	scene.peer_vitals[2] = {"state": "ALIVE", "protect_t": 0.0, "hp": 100.0, "hp_max": 100.0, "def": 0.0, "name": "Prueba"}
	scene.net_states[2] = {"pos": Vector3(0.0, 0.0, 90.0)}
	scene._host_damage_peer(2, 50.0)
	check(is_equal_approx(float(scene.peer_vitals[2]["hp"]), 100.0), "_host_damage_peer no daña a un jugador en zona segura")
	scene.peer_vitals.erase(2)
	scene.net_states.erase(2)
	scene.net_mode = old_mode
	# Fuera de Valdoria vuelve el comportamiento normal.
	scene.warp_point(Vector3(0.0, 0.0, 40.0))
	await create_timer(0.15).timeout
	var has_local_target := false
	for t in scene.life.player_targets:
		if int(t.get("pid", 0)) == 1:
			has_local_target = true
	check(not scene.is_safe_zone(scene.point) and has_local_target, "fuera de Valdoria el jugador vuelve a ser objetivo de criaturas")

	# ---------- 16. Firma, minimapa preparado y textos ----------
	var sig8 := Neighbors.state_signature(Neighbors.state_at(8.0))
	var sig9 := Neighbors.state_signature(Neighbors.state_at(9.5))
	var sig14 := Neighbors.state_signature(Neighbors.state_at(14.0))
	check(sig8 == sig9 and sig8 != sig14, "state_signature ignora la hora exacta y cambia con la franja")
	check(Neighbors.minimap_bounds_rect() == Rect2(-160.0, 78.0, 320.0, 360.0), "minimap_bounds_rect cubre Valdoria (320×360)")
	var icon_keys_ok := true
	for k in ["npc_quest", "npc_conversation", "npc_service", "house_quest", "house_conversation", "lantern_red", "lantern_white", "lantern_off", "lantern_sealed", "gate", "bridge"]:
		if not Neighbors.MINIMAP_ICONS.has(k) or str(Neighbors.MINIMAP_ICONS[k]) == "" or not Neighbors.MINIMAP_COLORS.has(k):
			icon_keys_ok = false
	check(icon_keys_ok, "MINIMAP_ICONS tiene iconos y colores para casas, NPC y 4 farolillos")
	var ic8: Array = Neighbors.minimap_icons_at(8.0)
	var ic14: Array = Neighbors.minimap_icons_at(14.0)
	var ic22: Array = Neighbors.minimap_icons_at(22.0)
	var count_ic := func(list: Array, typ: String) -> int:
		var n := 0
		for e in list:
			if str(e.get("type", "")) == typ:
				n += 1
		return n
	var ic_fields_ok := true
	for e in ic8:
		if e.get("pos") is not Array or (e["pos"] as Array).size() < 2 or str(e.get("icon", "")) == "" or e.get("color") is not Color:
			ic_fields_ok = false
	var ic_named_only := true
	for e in ic8:
		if str(e.get("type", "")) == "house" and str(e.get("kind", "")) == "vecina":
			ic_named_only = false
	check(ic_fields_ok and ic_named_only and count_ic.call(ic8, "house") == 12 and count_ic.call(ic8, "npc") == 12 and count_ic.call(ic14, "npc") == 12 and count_ic.call(ic22, "npc") == 0 and count_ic.call(ic8, "gate") == 1 and count_ic.call(ic8, "bridge") == 1, "minimap_icons_at devuelve 12 casas con vecino (sin iconos de las vecinales ni de sus vecinos), NPC solo fuera y puerta/puente")
	var ic_no_vec := true
	for e in ic8:
		if str(e.get("type", "")) == "npc" and str(e.get("id", "")).begins_with("vecino_"):
			ic_no_vec = false
		if str(e.get("type", "")) == "house" and str(e.get("kind", "")) == "vecina":
			ic_no_vec = false
	check(ic_no_vec, "el minimapa omite las 188 casas vecinales y los iconos de sus vecinos de barrio")
	var ic_ely := {}
	for e in ic8:
		if str(e.get("type", "")) == "house" and str(e.get("id", "")) == "elyra":
			ic_ely = e
		if str(e.get("type", "")) == "npc" and str(e.get("id", "")) == "nyssara":
			ic_fields_ok = false
	var ic_abuela := {}
	for e in ic8:
		if str(e.get("type", "")) == "house" and str(e.get("id", "")) == "mei_abuela":
			ic_abuela = e
	check(str(ic_ely.get("icon", "")) == "farolillo_rojo" and str(ic_ely.get("house_icon", "")) == "casa_mision" and str(ic_abuela.get("icon", "")) == "farolillo_blanco" and str(ic_abuela.get("house_icon", "")) == "casa_conversacion", "iconos de minimapa: Elyra rojo/misión y abuela Mei blanco/conversación")
	var ic_sealed_state: Dictionary = Neighbors.state_at(8.0)
	ic_sealed_state["houses"]["elyra"]["lantern"] = "sealed"
	var ic_sealed_ok := false
	for e in Neighbors.minimap_icons(ic_sealed_state):
		if str(e.get("type", "")) == "house" and str(e.get("id", "")) == "elyra":
			ic_sealed_ok = str(e.get("icon", "")) == "farolillo_sellado" and color_near(e["color"], Color("9a7cff"))
	check(ic_sealed_ok, "icono de minimapa sellado preparado (farolillo_sellado)")
	var txt_keys := ["valdoria.safe_zone", "valdoria.npc_greet", "valdoria.bye", "valdoria.door_hint", "valdoria.door.empty", "valdoria.door.inside", "valdoria.door.present", "valdoria.door.sealed", "valdoria.door.none", "valdoria.door.far"]
	var txt_ok := true
	for k in txt_keys:
		if not Texts.has(k) or Texts.is_empty_text(k):
			txt_ok = false
	check(txt_ok, "claves valdoria.* presentes y no vacías en es.json")
	check(Texts.t("valdoria.door.present", {"house": "Casa de Elyra", "npc": "Elyra", "place": "Puerta de la Ciudad"}) == "Llamas a la puerta de Casa de Elyra. No hay nadie en casa: Elyra está en Puerta de la Ciudad.", "Texts.t sustituye las variables del mensaje de puerta")

	# ---------- 17. Fase C: misiones, farolillos dinámicos y conversación ----------
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(0.0, 0.0, 80.5))
	await process_frame
	scene.interact_npc("elyra")
	check(scene.npc_win.visible and scene.talk_npc_id == "elyra" and scene.npc_win.body == str(Neighbors.npc("elyra").get("greet", "")), "Elyra abre su saludo propio")
	var c_ids: Array = []
	for o in scene.npc_win.options:
		c_ids.append(str(o.get("id", "")))
	check(c_ids.has("quest_offer") and c_ids.has("bye"), "opciones iniciales de Elyra: misión y Adiós (%s)" % str(c_ids))
	scene.dialogue_choose("quest_offer")
	var offer_ids: Array = []
	for o in scene.npc_win.options:
		offer_ids.append(str(o.get("id", "")))
	check(scene.npc_win.body == str(Neighbors.quest("rastros_pinar").get("offer", "")) and offer_ids == ["quest_accept", "back", "bye"], "la oferta de Elyra muestra su texto y opciones de aceptar, volver o salir")
	scene.dialogue_choose("quest_accept")
	check(scene.quests.status("rastros_pinar") == "active" and scene.npc_win.body.find("Misión aceptada") >= 0 and scene.npc_win.body.find("Rastros en el pinar") >= 0, "aceptar la misión de Elyra la deja activa y muestra confirmación")
	check(str(scene.town.valdoria_houses["elyra"]["lantern_state"]) == "white" and town_lantern_counts(scene).get("red", 0) == 4 and town_lantern_counts(scene).get("white", 0) == 195, "al aceptar la misión, el farolillo de Elyra pasa de rojo a blanco (%s)" % str(town_lantern_counts(scene)))
	scene.dialogue_choose("back")
	var info_lbl := ""
	for o in scene.npc_win.options:
		if str(o.get("id", "")) == "quest_info":
			info_lbl = str(o.get("label", ""))
	check(info_lbl.find("Rastros en el pinar") >= 0 and info_lbl.find("(0/2)") >= 0, "con la misión activa, Elyra muestra el progreso (%s)" % info_lbl)
	scene.dialogue_choose("quest_info")
	check(scene.npc_win.body.find("(0/2)") >= 0, "la ficha de misión en curso muestra 0/2")
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible and scene.talk_npc_id == "", "Adiós cierra el diálogo de Elyra")
	clear_msg(scene)
	scene._quest_kill(1, {"id": "lobo_1", "killed": true})
	check(scene.quests.kills("rastros_pinar") == 1 and has_msg(scene, "Rastros en el pinar (1/2)"), "derrotar un lobo avanza la misión de Elyra y avisa (1/2)")
	clear_msg(scene)
	scene._quest_kill(1, {"id": "lobo_2", "killed": true})
	check(scene.quests.is_ready("rastros_pinar") and has_msg(scene, "Vuelve con Elyra"), "derrotar el segundo lobo completa el objetivo y avisa de volver con Elyra")
	scene.interact_npc("elyra")
	var claim_lbl := ""
	for o in scene.npc_win.options:
		if str(o.get("id", "")) == "quest_claim":
			claim_lbl = str(o.get("label", ""))
	check(scene.npc_win.body == str(Neighbors.quest("rastros_pinar").get("ready", "")), "Elyra muestra el texto de misión lista para entregar")
	check(claim_lbl.find("Entregar misión") >= 0 and claim_lbl.find("+35 Aureus") >= 0, "Elyra ofrece entregar la misión con su recompensa (%s)" % claim_lbl)
	var aure0: int = scene.combat.aureus
	clear_msg(scene)
	scene.dialogue_choose("quest_claim")
	check(scene.quests.status("rastros_pinar") == "done" and scene.combat.aureus == aure0 + 35 and has_msg(scene, "Misión completada") and scene.npc_win.body == str(Neighbors.quest("rastros_pinar").get("claimed", "")), "entregar la misión la marca como hecha, paga 35 Aureus y muestra el texto final")
	check(str(scene.town.valdoria_houses["elyra"]["lantern_state"]) == "white" and town_lantern_counts(scene).get("red", 0) == 4, "la casa de Elyra sigue con farolillo blanco tras completar la misión")
	scene.dialogue_choose("bye")
	scene.interact_npc("elyra")
	var done_ids: Array = []
	for o in scene.npc_win.options:
		done_ids.append(str(o.get("id", "")))
	check(done_ids == ["bye"], "con la misión completada Elyra solo ofrece Adiós (%s)" % str(done_ids))
	scene.dialogue_choose("bye")
	# Aceptar otra misión cambia otro farolillo y la firma del estado.
	var sig_before := Neighbors.state_signature(scene.valdoria_state)
	scene.warp_point(Vector3(0.0, 0.0, 103.2))
	await process_frame
	scene.accept_quest("vieja_guardia")
	var sig_after := Neighbors.state_signature(scene.valdoria_state)
	check(scene.quests.status("vieja_guardia") == "active" and str(scene.town.valdoria_houses["theron"]["lantern_state"]) == "white" and sig_before != sig_after and town_lantern_counts(scene).get("red", 0) == 3 and town_lantern_counts(scene).get("white", 0) == 196, "aceptar la misión de Theron cambia su farolillo, el recuento y la firma (%s)" % str(town_lantern_counts(scene)))
	# Conversación: abuela Mei en el cruce sur (mañana).
	scene.warp_point(Vector3(0.8, 0.0, 165.1))
	await process_frame
	clear_msg(scene)
	scene.interact_npc()
	var mei_ids: Array = []
	for o in scene.npc_win.options:
		mei_ids.append(str(o.get("id", "")))
	check(scene.talk_npc_id == "mei_abuela" and scene.npc_win.body == str(Neighbors.npc("mei_abuela").get("greet", "")), "la abuela Mei abre su saludo propio")
	check(mei_ids.has("topic:valdoria") and mei_ids.has("topic:tejidos") and mei_ids.has("bye") and not mei_ids.has("quest_offer"), "la abuela Mei ofrece sus dos temas de conversación y Adiós (%s)" % str(mei_ids))
	scene.dialogue_choose("topic:valdoria")
	var tp0: Dictionary = _mei_topic("valdoria")
	check(scene.npc_win.body == str(tp0.get("text", "")) and scene.npc_win.options.size() == 2, "elegir un tema muestra su texto con Volver y Adiós")
	scene.dialogue_choose("back")
	check(scene.npc_win.body == str(Neighbors.npc("mei_abuela").get("greet", "")) and scene.npc_win.visible, "Volver regresa al saludo de la abuela Mei")
	scene.dialogue_choose("topic:tejidos")
	check(scene.npc_win.body == str(_mei_topic("tejidos").get("text", "")), "el segundo tema de Mei muestra su texto propio")
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible and scene.talk_npc_id == "", "Adiós cierra la conversación")
	# Todos los vecinos generan saludo y opciones coherentes con su clase.
	var all_dialogs_ok := true
	for nid in Neighbors.npcs().keys():
		scene.talk_npc_id = str(nid)
		scene.show_dialogue_node("greet")
		var nd: Dictionary = Neighbors.npc(str(nid))
		if not scene.npc_win.visible or scene.npc_win.body != str(nd.get("greet", "")):
			all_dialogs_ok = false
		var opt_ids: Array = []
		for o in scene.npc_win.options:
			opt_ids.append(str(o.get("id", "")))
		if not opt_ids.has("bye"):
			all_dialogs_ok = false
		if str(nd.get("class", "")) == "conversation":
			for tp in nd.get("topics", []):
				if not opt_ids.has("topic:" + str(tp.get("id", ""))):
					all_dialogs_ok = false
			if opt_ids.has("quest_offer"):
				all_dialogs_ok = false
		else:
			var qid3 := Neighbors.quest_id_for_npc(str(nid))
			var st3: String = scene.quests.status(qid3)
			if st3 == "none" and not opt_ids.has("quest_offer"):
				all_dialogs_ok = false
			if st3 == "active" and not scene.quests.is_ready(qid3) and not opt_ids.has("quest_info"):
				all_dialogs_ok = false
			if st3 == "active" and scene.quests.is_ready(qid3) and not opt_ids.has("quest_claim"):
				all_dialogs_ok = false
	scene.talk_npc_id = ""
	if scene.npc_win.visible:
		scene.npc_win.close()
	check(all_dialogs_ok, "todos los vecinos (201) generan su saludo y opciones: misión en casas de misión y temas en conversación")

	# ---------- 18. Fase D: minimapa y diario de misiones ----------
	var d_keys := ["minimap.title", "minimap.hint", "minimap.north", "minimap.legend_quest", "minimap.legend_talk", "minimap.legend_npc", "minimap.legend_you", "questlog.title", "questlog.active", "questlog.ready", "questlog.done", "questlog.empty", "questlog.empty_hint", "questlog.reward", "questlog.ready_tag", "questlog.close", "questlog.hint"]
	var d_keys_ok := true
	for k in d_keys:
		if not Texts.has(k) or Texts.is_empty_text(k):
			d_keys_ok = false
	check(d_keys_ok, "claves minimap.* y questlog.* presentes y no vacías en es.json")
	var d_hud = scene.hud
	var map_panel: Rect2 = d_hud.minimap_panel_rect(1280.0, 720.0)
	var map_rect: Rect2 = d_hud.minimap_map_rect(1280.0, 720.0)
	check(map_panel == Rect2(986.0, 354.0, 276.0, 244.0) and map_panel.position.x >= 0.0 and map_panel.end.x <= 1280.0 and map_panel.position.y > 300.0 and map_panel.end.y <= 600.0 and map_panel.encloses(map_rect), "minimapa: panel 276×244 abajo a la derecha, sin tapar tarjeta, ambiente ni ayuda (%s, %s)" % [str(map_panel), str(map_rect)])
	check(absf((map_rect.size.x / map_rect.size.y) - (320.0 / 360.0)) < 0.01, "minimapa: proporción del mapa coincide con la ciudad 320×360")
	var c_tl: Vector2 = d_hud.minimap_world_to_screen(Vector2(-160.0, 78.0), 1280.0, 720.0)
	var c_br: Vector2 = d_hud.minimap_world_to_screen(Vector2(160.0, 438.0), 1280.0, 720.0)
	var c_mid: Vector2 = d_hud.minimap_world_to_screen(Vector2(0.0, 258.0), 1280.0, 720.0)
	check(c_tl.distance_to(map_rect.position) < 0.01 and c_br.distance_to(map_rect.end) < 0.01 and c_mid.distance_to(map_rect.get_center()) < 0.01, "minimapa: esquinas noroeste/sureste y centro del mundo caen en el mapa")
	var river_map: Rect2 = d_hud.minimap_world_rect_to_screen(Neighbors.river_rect(), 1280.0, 720.0)
	var bridge_map: Rect2 = d_hud.minimap_world_rect_to_screen(Neighbors.bridge_rect(), 1280.0, 720.0)
	check(river_map.size.x > map_rect.size.x - 1.0 and river_map.size.y > 4.0 and bridge_map.size.x > 0.0 and bridge_map.size.x < river_map.size.x and absf(bridge_map.get_center().x - map_rect.get_center().x) < 0.5, "minimapa: río cruza el mapa y el puente queda centrado sobre él")
	scene.quests.apply_state({})
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.facing = 4
	scene.warp_point(Vector3(0.0, 0.0, 80.5))
	await process_frame
	scene.refresh(0.0)
	check(scene.minimap_on and d_hud.minimap_visible and d_hud.minimap_icons.size() == 26, "en Valdoria el minimapa se muestra con 26 iconos (12 casas, 12 NPC fuera, puerta y puente)")
	var m_houses := 0
	var m_npcs := 0
	var m_gate := 0
	var m_bridge := 0
	var m_ely := {}
	for e in d_hud.minimap_icons:
		match str(e.get("type", "")):
			"house":
				m_houses += 1
				if str(e.get("id", "")) == "elyra":
					m_ely = e
			"npc":
				m_npcs += 1
			"gate":
				m_gate += 1
			"bridge":
				m_bridge += 1
	check(m_houses == 12 and m_npcs == 12 and m_gate == 1 and m_bridge == 1 and str(m_ely.get("icon", "")) == "farolillo_rojo" and str(m_ely.get("house_icon", "")) == "casa_mision", "minimapa: iconos por tipo y casa de Elyra roja de misión")
	check(vec_near(d_hud.minimap_player, 0.0, 80.5) and d_hud.minimap_dir.distance_to(Vector2(0.0, -1.0)) < 0.01, "minimapa: jugador en (0, 80.5) mirando al norte")
	var ps: Vector2 = d_hud.minimap_player_screen(1280.0, 720.0)
	check(map_rect.has_point(ps) and absf(ps.x - map_rect.get_center().x) < 0.5 and ps.y < map_rect.position.y + 20.0, "minimapa: marcador del jugador dentro del mapa, cerca de la puerta norte")
	scene.toggle_minimap()
	check(not scene.minimap_on and not d_hud.minimap_visible, "toggle_minimap oculta el minimapa")
	scene.toggle_minimap()
	check(scene.minimap_on and d_hud.minimap_visible, "toggle_minimap vuelve a mostrarlo")
	scene.warp_point(Vector3(0.0, 0.0, 55.0))
	await process_frame
	check(not d_hud.minimap_visible, "fuera de Valdoria el minimapa se oculta")
	scene.warp_point(Vector3(0.0, 0.0, 80.5))
	await process_frame
	check(d_hud.minimap_visible, "al volver a Valdoria el minimapa reaparece")
	var k_ev := InputEventKey.new()
	k_ev.keycode = KEY_K
	k_ev.pressed = true
	scene._unhandled_key_input(k_ev)
	check(not scene.minimap_on and not d_hud.minimap_visible, "la tecla K oculta el minimapa")
	scene._unhandled_key_input(k_ev)
	check(scene.minimap_on and d_hud.minimap_visible, "la tecla K lo muestra otra vez")
	# Diario de misiones
	scene.close_talk()
	scene.toggle_quest_log()
	check(scene.quest_log_win.visible and scene.any_modal_open() and not d_hud.minimap_visible, "toggle_quest_log abre el diario, cuenta como modal y oculta el minimapa")
	var empty_entries: Dictionary = scene.quest_log_entries()
	var empty_lay: Dictionary = scene.quest_log_win.build_layout()
	check((empty_entries["active"] as Array).is_empty() and (empty_entries["ready"] as Array).is_empty() and (empty_entries["done"] as Array).is_empty() and empty_lay["empty"].size() == 2 and layout_has_text(empty_lay, "Todavía no tienes misiones activas") and layout_has_text(empty_lay, "Torvald"), "diario vacío: mensaje sin misiones activas y pista de dónde conseguirlas")
	var tab_ev := InputEventKey.new()
	tab_ev.keycode = KEY_TAB
	tab_ev.pressed = true
	scene._unhandled_key_input(tab_ev)
	check(not scene.quest_log_win.visible and not scene.any_modal_open() and d_hud.minimap_visible, "Tab cierra el diario y devuelve el minimapa")
	scene._unhandled_key_input(tab_ev)
	check(scene.quest_log_win.visible, "Tab vuelve a abrir el diario")
	scene.accept_quest("rastros_pinar")
	scene.accept_quest("vieja_guardia")
	scene.accept_quest("caza_grendar")
	var e3: Dictionary = scene.quest_log_entries()
	var er: Dictionary = find_entry(e3["active"], "rastros_pinar")
	var eg: Dictionary = find_entry(e3["active"], "caza_grendar")
	check((e3["active"] as Array).size() == 3 and (e3["ready"] as Array).is_empty() and str(er.get("giver", "")) == "Elyra" and str(er.get("giver_title", "")) == "Exploradora" and str(er.get("house", "")) == "Casa de Elyra" and int(er.get("reward", 0)) == 35 and int(er.get("need", 0)) == 2 and str(er.get("text", "")) == str(Neighbors.quest("rastros_pinar").get("active", "")) and str(eg.get("giver", "")) == "Torvald" and str(eg.get("house", "")) == "" and int(eg.get("reward", 0)) == 60, "diario: 3 misiones activas con dador, casa, recompensa y texto (Elyra y Torvald)")
	var lay3: Dictionary = scene.quest_log_win.build_layout()
	check(lay3["rows"].size() == 3 and (lay3["sections"] as Array).size() == 1 and str((lay3["sections"] as Array)[0].get("label", "")) == Texts.t("questlog.active", {"n": 3}) and layout_has_text(lay3, "Rastros en el pinar") and layout_has_text(lay3, "La amenaza de Grendar") and str(lay3.get("close", "")) == "Cerrar", "diario: sección EN CURSO (3), filas con títulos y botón Cerrar")
	check(float(lay3.get("content_bottom", 0.0)) <= scene.quest_log_win.close_rect().position.y - 4.0, "diario: las filas no pisan el botón Cerrar")
	scene._quest_kill(1, {"id": "lobo_1", "killed": true})
	var e_k1: Dictionary = scene.quest_log_entries()
	var er1: Dictionary = find_entry(e_k1["active"], "rastros_pinar")
	check(int(er1.get("kills", -1)) == 1 and int(er1.get("need", 0)) == 2 and (e_k1["ready"] as Array).is_empty(), "diario: un lobo deja Rastros en el pinar en 1/2")
	scene._quest_kill(1, {"id": "lobo_2", "killed": true})
	var e_k2: Dictionary = scene.quest_log_entries()
	var er2: Dictionary = find_entry(e_k2["ready"], "rastros_pinar")
	check((e_k2["active"] as Array).size() == 2 and (e_k2["ready"] as Array).size() == 1 and bool(er2.get("ready", false)) and int(er2.get("kills", 0)) == 2 and str(er2.get("text", "")) == str(Neighbors.quest("rastros_pinar").get("ready", "")), "diario: al llegar a 2/2 la misión pasa a LISTAS PARA ENTREGAR con su texto")
	var lay_k2: Dictionary = scene.quest_log_win.build_layout()
	var ready_row_ok := false
	for row in lay_k2["rows"]:
		if str((row.get("item", {}) as Dictionary).get("id", "")) == "rastros_pinar" and bool(row.get("ready", false)) and str(row.get("kind", "")) == "ready":
			ready_row_ok = true
	check(ready_row_ok and layout_has_text(lay_k2, "LISTAS PARA ENTREGAR"), "diario: la fila lista aparece en su sección con marca de lista")
	scene.claim_quest("rastros_pinar")
	var e_done: Dictionary = scene.quest_log_entries()
	var er_done: Dictionary = find_entry(e_done["done"], "rastros_pinar")
	var lay_done: Dictionary = scene.quest_log_win.build_layout()
	check((e_done["done"] as Array).size() == 1 and (e_done["ready"] as Array).is_empty() and (e_done["active"] as Array).size() == 2 and str(er_done.get("text", "")) == str(Neighbors.quest("rastros_pinar").get("claimed", "")) and layout_has_text(lay_done, "Completadas: 1"), "diario: misión entregada pasa a Completadas con su texto final")
	# Todas las misiones disponibles a la vez: 7 filas caben sin pisar el botón.
	var all_state := {}
	for qid in Quests.all_defs().keys():
		all_state[str(qid)] = {"status": "active", "kills": 0}
	scene.quests.apply_state(all_state)
	scene._valdoria_host_tick(0.0, true)
	var e_all: Dictionary = scene.quest_log_entries()
	var lay_all: Dictionary = scene.quest_log_win.build_layout()
	check((e_all["active"] as Array).size() == 7 and lay_all["rows"].size() == 7 and str((lay_all["sections"] as Array)[0].get("label", "")) == Texts.t("questlog.active", {"n": 7}) and float(lay_all.get("content_bottom", 0.0)) <= scene.quest_log_win.close_rect().position.y - 4.0, "diario: las 7 misiones en curso caben sin solaparse con Cerrar")
	scene.quest_log_win.on_press(scene.quest_log_win.close_rect().get_center())
	check(not scene.quest_log_win.visible and not scene.any_modal_open() and d_hud.minimap_visible, "clic en Cerrar cierra el diario y restaura el minimapa")

	# ---------- 19. Fase E: interiores de las casas ----------
	var e_keys := ["valdoria.interior.title", "valdoria.interior.enter", "valdoria.interior.exit", "valdoria.interior.exit_tag", "valdoria.interior.exit_hint", "valdoria.interior.talk_hint", "valdoria.interior.resident", "valdoria.interior.empty", "valdoria.interior.no_one", "valdoria.interior.controls"]
	var e_keys_ok := true
	for k in e_keys:
		if not Texts.has(k) or Texts.is_empty_text(k):
			e_keys_ok = false
	check(e_keys_ok, "claves valdoria.interior.* presentes y no vacías en es.json")
	check(Texts.t("valdoria.interior.title", {"house": "Casa de Elyra"}) == "Interior · Casa de Elyra" and Texts.t("valdoria.interior.resident", {"names": "Elyra"}) == "En casa: Elyra" and Texts.t("valdoria.interior.talk_hint", {"npc": "Elyra"}) == "Enter o clic: hablar con Elyra", "Texts.t sustituye casa, residentes y vecino en los textos de interior")
	scene.close_talk()
	scene.quests.apply_state({})
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	await process_frame
	var valdoria_point: Vector3 = scene.point
	check(scene.nearest_door() == "elyra" and scene.hud.near_hint == Texts.t("valdoria.door_hint", {"house": "Casa de Elyra"}), "puerta de Elyra: aviso de entrar en la casa")
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active and scene.interior_house == "elyra" and scene.interior_view.is_open() and scene.interior_view.visible, "entrar por la puerta abre el interior de Elyra")
	check(scene.point == valdoria_point and scene.is_safe_zone(scene.point), "el punto del jugador en Valdoria no cambia al entrar en la casa")
	check(scene.interior_home_residents().is_empty() and scene.interior_view.home_resident_ids().is_empty(), "de día, con Elyra fuera, la casa está vacía")
	check(scene.hud.env_title == "Interior · Casa de Elyra" and scene.hud.env_lines.has("No hay nadie en casa."), "HUD del interior: título de la casa y estado sin residentes")
	check(not scene.hud.minimap_visible and scene.hud.controls.size() == 1 and scene.hud.controls[0] == Texts.t("valdoria.interior.controls"), "el interior oculta el minimapa y muestra los controles propios")
	check(scene.hud.near_hint == Texts.t("valdoria.interior.exit_hint") and not scene.hud.amber_card_visible and scene.hud.amber_pointer.is_empty(), "interior vacío: aviso de salida y ayuda de Ámbar oculta")
	check(has_msg(scene, "Entras en Casa de Elyra") and scene.interior_view.blockers.size() > 0 and scene.interior_view.player_node != null and scene.interior_view.viewport != null and scene.interior_view.viewport.own_world_3d, "aviso de entrada y cuarto 3D propio con mobiliario y jugador")
	clear_msg(scene)
	scene.interact_npc("elyra")
	check(has_msg(scene, Texts.t("valdoria.interior.no_one")) and scene.interior_active and not scene.npc_win.visible, "interactuar con un residente ausente avisa y no abre diálogo")
	var enter_ev := InputEventKey.new()
	enter_ev.keycode = KEY_ENTER
	enter_ev.pressed = true
	scene._unhandled_key_input(enter_ev)
	await process_frame
	check(not scene.interior_active and not scene.interior_view.visible and scene.hud.minimap_visible, "Enter en una casa vacía sale y devuelve el HUD de Valdoria")
	check(has_msg(scene, "Sales de Casa de Elyra"), "salir avisa del nombre de la casa")
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active, "se vuelve a entrar por la puerta")
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	scene._unhandled_key_input(esc_ev)
	await process_frame
	check(not scene.interior_active and has_msg(scene, "Sales de Casa de Elyra"), "Esc sale del interior")

	# De noche Elyra está en casa: se ve, se mueve uno, se habla y se acepta su misión.
	scene.life.set_time(22.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	await process_frame
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active and scene.interior_home_residents() == ["elyra"] and scene.interior_view.home_resident_ids() == ["elyra"], "de noche Elyra está en su casa y se muestra")
	check(bool(scene.interior_view.resident_nodes["elyra"]["node"].visible) and scene.interior_view.resident_nodes["elyra"]["sprite"].sprite_frames.has_animation("idle_0"), "el residente usa su sprite de vecina con animación")
	check(scene.hud.env_lines.has("En casa: Elyra") and scene.hud.near_hint == Texts.t("valdoria.interior.talk_hint", {"npc": "Elyra"}), "HUD: Elyra en casa y aviso de hablar con ella")
	var p_start: Vector2 = scene.interior_view.player_pos
	scene.interior_view.tick(0.1, Vector2(0.0, -1.0))
	var p_moved: Vector2 = scene.interior_view.player_pos
	check(p_moved.y < p_start.y - 0.2 and absf(p_moved.x - p_start.x) < 0.01, "el jugador se mueve dentro de la casa con el vector de entrada")
	scene.interior_view.set_player_pos(Vector2(1.2, 0.55))
	scene.interior_view.tick(0.2, Vector2(0.0, -1.0))
	check(scene.interior_view.player_pos.distance_to(Vector2(1.2, 0.55)) < 0.01, "la mesa bloquea el paso dentro de la casa")
	scene.interior_view.set_player_pos(Vector2(0.0, 1.35))
	var enter_talk := InputEventKey.new()
	enter_talk.keycode = KEY_ENTER
	enter_talk.pressed = true
	scene._unhandled_key_input(enter_talk)
	await process_frame
	check(scene.npc_win.visible and scene.talk_npc_id == "elyra" and scene.npc_win.body == str(Neighbors.npc("elyra").get("greet", "")) and scene.interior_active, "Enter dentro de casa abre el diálogo de Elyra")
	var close_ev := InputEventKey.new()
	close_ev.keycode = KEY_ESCAPE
	close_ev.pressed = true
	scene._unhandled_key_input(close_ev)
	await process_frame
	check(not scene.npc_win.visible and scene.interior_active, "Esc cierra primero el diálogo sin salir de la casa")
	scene.close_talk()
	var rsp: Vector2 = scene.interior_view.resident_screen_pos("elyra")
	var esp: Vector2 = scene.interior_view.exit_screen_pos()
	check(rsp.x >= 0.0 and esp.x >= 0.0 and scene.interior_view.click_action(rsp) == "npc:elyra" and scene.interior_view.click_action(esp) == "exit", "clic sobre Elyra y clic en la alfombra de salida se detectan")
	scene.interior_view.set_player_pos(Vector2(0.0, 1.35))
	clear_msg(scene)
	var clicked_res: bool = scene.interior_click(rsp)
	check(clicked_res and scene.npc_win.visible and scene.talk_npc_id == "elyra", "clic en Elyra abre su diálogo desde el interior")
	scene.dialogue_choose("quest_offer")
	scene.dialogue_choose("quest_accept")
	check(scene.quests.status("rastros_pinar") == "active" and scene.npc_win.visible and scene.interior_active, "aceptar la misión de Elyra desde dentro de su casa funciona")
	scene.dialogue_choose("bye")
	scene.combat.atk_cd = 0.0
	scene.attack_t = 0.0
	scene.do_attack()
	check(scene.combat.atk_cd == 0.0 and scene.attack_t == 0.0, "atacar está bloqueado dentro de una casa")
	scene.interior_view.set_player_pos(Vector2(0.0, 2.78))
	await process_frame
	scene.refresh(0.0)
	check(scene.interior_view.near_exit() and scene.hud.near_hint == Texts.t("valdoria.interior.exit_hint"), "junto a la puerta interior el aviso es salir")
	clear_msg(scene)
	var clicked_exit: bool = scene.interior_click(esp)
	check(clicked_exit and not scene.interior_active and has_msg(scene, "Sales de Casa de Elyra"), "clic en la salida saca de la casa y avisa")
	# Entregar la misión también desde dentro (lista con 2/2).
	scene._quest_kill(1, {"id": "lobo_1", "killed": true})
	scene._quest_kill(1, {"id": "lobo_2", "killed": true})
	scene.interact_door()
	await process_frame
	scene.interior_view.set_player_pos(Vector2(0.0, 1.35))
	scene.interior_interact()
	var claim_ok := false
	for o in scene.npc_win.options:
		if str(o.get("id", "")) == "quest_claim":
			claim_ok = true
	check(scene.interior_active and scene.npc_win.visible and scene.talk_npc_id == "elyra" and claim_ok, "con la misión lista, hablar dentro de casa ofrece entregarla")
	scene.dialogue_choose("quest_claim")
	check(scene.quests.status("rastros_pinar") == "done" and scene.interior_active, "entregar la misión desde dentro la completa sin salir")
	scene.dialogue_choose("bye")

	# Todas las casas de noche: interiores, residentes y la pareja del puente.
	scene.exit_house(false)
	scene.quests.apply_state({})
	scene.life.set_time(22.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	var all_homes_ok := true
	var all_homes_detail := ""
	for hid in QUEST_HOUSES + CONV_HOUSES:
		if scene.interior_active:
			scene.exit_house(false)
		var entered: bool = scene.enter_house(str(hid))
		var expected: Array = Neighbors.residents_of(str(hid))
		var seen: Array = scene.interior_home_residents()
		var node_ids: Array = scene.interior_view.home_resident_ids()
		if not entered or not scene.interior_active or scene.interior_house != str(hid) or scene.interior_view.room_root == null or expected.size() != seen.size() or expected.size() != node_ids.size() or expected.is_empty():
			all_homes_ok = false
			all_homes_detail += "%s " % str(hid)
		for r in expected:
			if not seen.has(r) or not node_ids.has(r):
				all_homes_ok = false
				all_homes_detail += "%s(%s) " % [str(hid), str(r)]
		scene.exit_house(false)
	check(all_homes_ok, "de noche las 12 casas abren su interior y muestran a todos sus residentes (%s)" % all_homes_detail)
	scene.enter_house("vecina_001")
	await process_frame
	var v1_name := str(Neighbors.npc("vecino_001").get("name", ""))
	check(scene.interior_active and scene.interior_house == "vecina_001" and scene.interior_view.room_root != null and scene.hud.env_title == "Interior · Casa vecinal 1", "una casa vecinal también abre su interior (Casa vecinal 1)")
	check(scene.interior_home_residents() == ["vecino_001"] and scene.interior_view.home_resident_ids() == ["vecino_001"] and bool(scene.interior_view.resident_nodes["vecino_001"]["node"].visible), "de noche la casa vecinal 1 muestra a su vecino dentro (%s)" % v1_name)
	check(scene.hud.env_lines.has("En casa: " + v1_name), "el HUD del interior nombra al vecino de barrio (%s)" % v1_name)
	scene.interior_view.set_player_pos(Vector2(-0.55, -0.1))
	clear_msg(scene)
	scene.interior_interact()
	var v1_in_ids: Array = []
	for o in scene.npc_win.options:
		v1_in_ids.append(str(o.get("id", "")))
	check(scene.npc_win.visible and scene.talk_npc_id == "vecino_001" and scene.npc_win.body == str(Neighbors.npc("vecino_001").get("greet", "")) and v1_in_ids == ["topic:casa", "topic:barrio", "bye"], "dentro de una casa vecinal se habla con su vecino y ofrece sus dos temas (%s)" % str(v1_in_ids))
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible, "Adiós cierra el diálogo del vecino de barrio desde dentro")
	scene.exit_house(false)
	scene.enter_house("pareja_puente")
	await process_frame
	check(scene.interior_active and scene.interior_home_residents().size() == 2 and scene.interior_view.home_resident_ids().size() == 2, "la casa de la pareja del puente muestra a sus dos residentes")
	check(scene.interior_status_text().find("Vecino del puente") >= 0 and scene.interior_status_text().find("Vecina del puente") >= 0, "HUD interior nombra a los dos residentes (%s)" % scene.interior_status_text())
	check(bool(scene.interior_view.resident_nodes["puente_a"]["node"].visible) and bool(scene.interior_view.resident_nodes["puente_b"]["node"].visible), "ambos nodos de la pareja del puente están visibles")
	scene.exit_house(false)

	# Puerta sellada: no se entra.
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	var sealed_e: Dictionary = Neighbors.state_at(8.0)
	sealed_e["houses"]["elyra"] = {"lantern": "sealed", "window_lit": false, "present": false}
	scene._apply_valdoria_state(sealed_e)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	await process_frame
	clear_msg(scene)
	scene.interact_door()
	check(not scene.interior_active and has_msg(scene, "sellada") and not has_msg(scene, "Entras en"), "una puerta sellada no deja entrar y avisa del sello")
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)

	# Un warp cierra el interior.
	scene.life.set_time(22.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.warp_point(Vector3(67.5, 0.0, 170.6))
	await process_frame
	scene.interact_door()
	await process_frame
	check(scene.interior_active, "dentro de casa antes de teletransportarse")
	scene.warp_point(Vector3(0.0, 0.0, 90.0))
	await process_frame
	check(not scene.interior_active and not scene.interior_view.visible and scene.hud.minimap_visible, "teletransportarse cierra el interior y restaura el minimapa")

	# Palacio de Valdoria: puerta, salón del trono de lujo y salida.
	var p_keys := ["valdoria.palace.name", "valdoria.palace.door_hint", "valdoria.palace.enter", "valdoria.palace.exit", "valdoria.palace.status", "valdoria.palace.controls"]
	var p_keys_ok := true
	for k in p_keys:
		if not Texts.has(k) or Texts.is_empty_text(k):
			p_keys_ok = false
	check(p_keys_ok, "claves valdoria.palace.* presentes y no vacías en es.json")
	scene.close_talk()
	scene.quests.apply_state({})
	scene.life.set_time(8.0)
	scene._valdoria_sig = ""
	scene._valdoria_host_tick(0.0, true)
	scene.yaw = 0.0
	scene.warp_point(Vector3(-54.25, 0.0, 106.5))
	await process_frame
	check(scene.nearest_door() == "palacio" and scene.hud.near_hint == Texts.t("valdoria.palace.door_hint"), "junto al palacio el aviso es entrar en el Palacio de Valdoria")
	clear_msg(scene)
	scene.interact_door()
	await process_frame
	check(scene.interior_active and scene.interior_house == "palacio" and scene.interior_view.is_open() and has_msg(scene, "Entras en el Palacio de Valdoria") and scene.interior_home_residents().is_empty(), "la puerta del palacio abre su interior de lujo sin residentes")
	check(scene.hud.env_title == "Interior · Palacio de Valdoria" and scene.hud.env_lines.has("Salón del trono del Palacio de Valdoria.") and scene.hud.controls == [Texts.t("valdoria.palace.controls")] and not scene.hud.minimap_visible, "HUD del palacio: título, salón del trono, controles propios y minimapa oculto")
	var pal_root: Node3D = scene.interior_view.room_root
	var pal_nodes_ok: bool = pal_root != null
	if pal_nodes_ok:
		for pn in ["Trono", "PantallaDragon", "Columnas", "AlfombraImperial", "Tesoros", "Salida"]:
			if pal_root.get_node_or_null(str(pn)) == null:
				pal_nodes_ok = false
	check(pal_nodes_ok and pal_root.get_node("Trono").get_child_count() > 20 and pal_root.get_node("Columnas").get_child_count() > 40, "salón del trono del palacio con trono, pantalla de dragón, columnas imperiales, alfombra y tesoros")
	check(scene.interior_view.player_node != null and scene.interior_view.player_node.get_parent() == scene.interior_view.viewport and scene.interior_view.viewport.own_world_3d and scene.interior_view.fire_light != null, "el palacio usa su mundo 3D propio, con jugador, braseros encendidos y luz")
	scene.interior_view.set_player_pos(Vector2(0.0, -0.8))
	var pal_before: Vector2 = scene.interior_view.player_pos
	scene.interior_view.tick(0.2, Vector2(0.0, -1.0))
	check(scene.interior_view.player_pos.distance_to(pal_before) < 0.01, "el estrado del trono bloquea el paso en el palacio")
	scene.interior_view.set_player_pos(Vector2(0.0, 0.9))
	scene.interior_view.tick(0.15, Vector2(0.0, -1.0))
	check(scene.interior_view.player_pos.y < 0.9, "se puede caminar por el pasillo central del palacio")
	scene.interior_view.set_player_pos(Vector2(0.0, 2.78))
	await process_frame
	scene.refresh(0.0)
	check(scene.interior_view.near_exit() and scene.hud.near_hint == Texts.t("valdoria.interior.exit_hint"), "junto a la salida del palacio el aviso es salir")
	clear_msg(scene)
	var pal_esc := InputEventKey.new()
	pal_esc.keycode = KEY_ESCAPE
	pal_esc.pressed = true
	scene._unhandled_key_input(pal_esc)
	await process_frame
	check(not scene.interior_active and not scene.interior_view.visible and scene.hud.minimap_visible and has_msg(scene, "Sales del Palacio de Valdoria"), "Esc sale del palacio, avisa y devuelve el HUD de Valdoria")
	scene.yaw = 0.0
	scene.warp_point(Vector3(-54.25, 0.0, 106.5))
	await process_frame
	scene.refresh(0.0)
	await process_frame
	var pal_aim: Vector3 = scene.town.VALDORIA_PALACE_CLICK_POS
	var pal_clicked := false
	if scene.cam != null and not scene.cam.is_position_behind(pal_aim):
		pal_clicked = scene.try_click_door(scene.cam.unproject_position(pal_aim))
	await process_frame
	check(pal_clicked and scene.interior_active and scene.interior_house == "palacio", "clic en la puerta del palacio entra en su interior")
	scene.exit_house()
	await process_frame
	check(not scene.interior_active and has_msg(scene, "Sales del Palacio de Valdoria"), "exit_house cierra el palacio y avisa")

	# Palacio con vida: palaciegos con diálogo y objetos examinables.
	var pv_keys := [
		"valdoria.palace.examine_hint",
		"valdoria.palace.npc.emperador.name", "valdoria.palace.npc.emperador.title", "valdoria.palace.npc.emperador.greet",
		"valdoria.palace.npc.emperador.topic.valdoria.label", "valdoria.palace.npc.emperador.topic.valdoria.text",
		"valdoria.palace.npc.emperador.topic.trono.label", "valdoria.palace.npc.emperador.topic.trono.text",
		"valdoria.palace.npc.emperador.topic.favores.label", "valdoria.palace.npc.emperador.topic.favores.text",
		"valdoria.palace.npc.mayordomo.name", "valdoria.palace.npc.mayordomo.title", "valdoria.palace.npc.mayordomo.greet",
		"valdoria.palace.npc.mayordomo.topic.tesoros.label", "valdoria.palace.npc.mayordomo.topic.tesoros.text",
		"valdoria.palace.npc.mayordomo.topic.incienso.label", "valdoria.palace.npc.mayordomo.topic.incienso.text",
		"valdoria.palace.npc.guardia.name", "valdoria.palace.npc.guardia.title", "valdoria.palace.npc.guardia.greet",
		"valdoria.palace.npc.guardia.topic.orden.label", "valdoria.palace.npc.guardia.topic.orden.text",
		"valdoria.palace.obj.trono.name", "valdoria.palace.obj.trono.text",
		"valdoria.palace.obj.pantalla.name", "valdoria.palace.obj.pantalla.text",
		"valdoria.palace.obj.incensario.name", "valdoria.palace.obj.incensario.text",
		"valdoria.palace.obj.alfombra.name", "valdoria.palace.obj.alfombra.text",
		"valdoria.palace.obj.tesoros.name", "valdoria.palace.obj.tesoros.text",
	]
	var pv_keys_ok := true
	for k in pv_keys:
		if not Texts.has(k) or Texts.is_empty_text(k):
			pv_keys_ok = false
	check(pv_keys_ok and Texts.t("valdoria.palace.examine_hint", {"obj": "el trono"}) == "Enter o clic: examinar el trono", "claves de palaciegos y objetos examinables presentes y con aviso de examinar")
	scene.close_talk()
	clear_msg(scene)
	scene.enter_house("palacio")
	await process_frame
	var pal_life_root: Node3D = scene.interior_view.room_root
	var pal_life_ok: bool = pal_life_root != null and pal_life_root.get_node_or_null("Palaciegos") != null and pal_life_root.get_node("Palaciegos").get_child_count() == 4
	check(pal_life_ok and scene.interior_view.home_resident_ids().size() == 4 and scene.interior_home_residents().is_empty(), "el salón tiene cuatro palaciegos visibles sin cambiar los residentes de casa")
	check(scene._npc_display_name("palacio_emperador") == "Emperador Long" and Neighbors.npc("palacio_emperador").is_empty() and scene.interior_view.palace_npc_ids().size() == 4, "los palaciegos son datos locales del palacio, fuera de neighbors.json")
	scene.interior_view.set_player_pos(Vector2(1.2, -0.40))
	scene.refresh(0.0)
	check(scene.hud.near_hint == Texts.t("valdoria.interior.talk_hint", {"npc": "Emperador Long"}), "junto al estrado el aviso es hablar con el Emperador Long")
	clear_msg(scene)
	scene.interior_interact()
	await process_frame
	check(scene.npc_win.visible and scene.talk_npc_id == "palacio_emperador" and scene.npc_win.body == Texts.t("valdoria.palace.npc.emperador.greet") and scene.interior_active, "Enter ante el estrado abre el diálogo del Emperador Long")
	scene.dialogue_choose("topic:valdoria")
	check(scene.npc_win.body == Texts.t("valdoria.palace.npc.emperador.topic.valdoria.text") and scene.npc_win.options.size() == 2, "los temas del Emperador muestran su texto y ofrecen Volver y Adiós")
	scene.dialogue_choose("back")
	check(scene.npc_win.body == Texts.t("valdoria.palace.npc.emperador.greet") and scene.npc_win.options.size() == 4, "Volver devuelve al saludo con los tres temas del Emperador")
	scene.dialogue_choose("bye")
	check(not scene.npc_win.visible and scene.interior_active, "Adiós cierra el diálogo del Emperador sin salir del palacio")
	var guard_sp: Vector2 = scene.interior_view.resident_screen_pos("palacio_guardia_este")
	var guard_clicked: bool = scene.interior_click(guard_sp)
	check(guard_clicked and scene.npc_win.visible and scene.talk_npc_id == "palacio_guardia_este" and scene.npc_win.body == Texts.t("valdoria.palace.npc.guardia.greet"), "clic en un guardia imperial abre su diálogo")
	scene.dialogue_choose("bye")
	scene.interior_view.set_player_pos(Vector2(0.0, 0.62))
	scene.refresh(0.0)
	check(scene.hud.near_hint == Texts.t("valdoria.palace.examine_hint", {"obj": Texts.t("valdoria.palace.obj.alfombra.name")}), "sobre la alfombra el aviso es examinarla")
	clear_msg(scene)
	scene.interior_interact()
	await process_frame
	check(has_msg(scene, Texts.t("valdoria.palace.obj.alfombra.text")) and scene.interior_active and not scene.npc_win.visible, "Enter examina la alfombra imperial con un aviso y sin abrir diálogo")
	var pal_obj_ok := true
	for obj_id in ["trono", "pantalla", "incensario_este", "tesoros_oeste"]:
		var obj_def: Dictionary = scene.interior_view.palace_object_def(str(obj_id))
		var obj_sp: Vector2 = scene.interior_view.palace_object_screen_pos(str(obj_id))
		clear_msg(scene)
		var obj_clicked: bool = scene.interior_click(obj_sp)
		await process_frame
		if obj_def.is_empty():
			pal_obj_ok = false
		else:
			var obj_text := Texts.t(str(obj_def.get("text_key", "")))
			if not obj_clicked or not has_msg(scene, obj_text) or not scene.interior_active:
				pal_obj_ok = false
	check(pal_obj_ok, "clic en trono, pantalla, incensario y tesoros examina cada objeto del salón")
	scene.interior_view.set_player_pos(Vector2(-3.35, 1.30))
	scene.refresh(0.0)
	var steward_hint: String = scene.hud.near_hint
	scene.interior_interact()
	await process_frame
	check(steward_hint == Texts.t("valdoria.interior.talk_hint", {"npc": "Mayordomo Ren"}) and scene.npc_win.visible and scene.talk_npc_id == "palacio_mayordomo" and scene.npc_win.body == Texts.t("valdoria.palace.npc.mayordomo.greet"), "junto a la consola se habla con el mayordomo Ren")
	scene.dialogue_choose("bye")
	clear_msg(scene)
	scene.exit_house(false)
	await process_frame
	check(not scene.interior_active, "el palacio se cierra tras examinar los objetos")

	scene.queue_free()
	await process_frame
