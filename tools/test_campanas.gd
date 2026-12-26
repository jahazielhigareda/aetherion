extends SceneTree
# Prueba de la Fase C: puerta de calidad del Barrio de las Campanas (6 criterios),
# geometria, manifiesto, plaza y escena. Recalcula los criterios desde el manifiesto.

const Plan = preload("res://_city_plan.gd")
const Check = preload("res://_city_barrio_check.gd")

const PROP_KINDS := ["banco", "barril", "bolardo", "carreta", "cesta", "columna_avisos", "estatua", "farol_piedra",
	"farolillo", "incensario", "jardinera", "leon", "macetero", "poste_caballos", "pozo", "puesto", "rejilla"]
const STREET_IDS := ["calle_campanas_sur", "calle_campanas_norte", "callejon_campanas_sur_oeste", "callejon_campanas_sur_este",
	"calle_mayor_alta", "calle_sec56_alta_oeste", "calle_sec56_alta_este", "calle_sec96_alta_oeste", "calle_sec96_alta_este",
	"paseo_campanas_sur_oeste", "paseo_campanas_sur_este", "paseo_campanas_oeste_baja", "paseo_campanas_este_baja",
	"paseo_campanas_oeste_alta", "paseo_campanas_este_alta"]
const ROWS_EXPECTED := {"cp_baja_norte": 13, "cp_baja_sur": 13, "cp_alta_norte": 12, "cp_alta_sur": 12}
const VIS_IDS := ["ribera", "mercado", "oficios", "campanas_plaza", "campanas_alta", "colina_1", "colina_2", "colina_3"]
const Z0 := -192.0
const Z1 := -118.0
const WORLD_SHA := "7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392"

var n_pass := 0
var n_fail := 0
var fails: Array = []


func ok(cond: bool, name: String, detail := "") -> void:
	if cond:
		n_pass += 1
	else:
		n_fail += 1
		var msg: String = name + ((" :: " + detail) if detail != "" else "")
		fails.append(msg)
		printerr("FAIL " + msg)


func _init() -> void:
	run()
	print("test_campanas: PASS %d / FAIL %d" % [n_pass, n_fail])
	if n_fail > 0:
		for f in fails:
			print("  FALLO: " + str(f))
	quit(0 if n_fail == 0 else 1)


func _overlap_area(a: Array, b: Array) -> float:
	var x0: float = maxf(float(a[0]), float(b[0]))
	var z0: float = maxf(float(a[1]), float(b[1]))
	var x1: float = minf(float(a[2]), float(b[2]))
	var z1: float = minf(float(a[3]), float(b[3]))
	if x1 <= x0 or z1 <= z0:
		return 0.0
	return (x1 - x0) * (z1 - z0)


func _in_rect(r: Array, x: float, z: float, m := 0.0) -> bool:
	return x >= float(r[0]) - m and x <= float(r[2]) + m and z >= float(r[1]) - m and z <= float(r[3]) + m


func _combo(h: Dictionary) -> Array:
	return [int(h["type"]), int(h["variant"]), str(h["palette"]), str(h["roof"]), str(h["state"])]


func _walk(n: Node, st: Dictionary) -> void:
	st["nodes"] = int(st["nodes"]) + 1
	if n.get_script() != null:
		st["scripts"] = int(st["scripts"]) + 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		st["mesh"] = int(st["mesh"]) + 1
		if mi.mesh != null:
			if str(mi.mesh.resource_path).begins_with("res://city/meshes/") and FileAccess.file_exists(str(mi.mesh.resource_path)):
				st["ext"] = int(st["ext"]) + 1
			if mi.mesh.get_surface_count() == 0:
				st["empty"] = int(st["empty"]) + 1
			for s in mi.mesh.get_surface_count():
				st["tris"] = int(st["tris"]) + int(mi.mesh.surface_get_array_len(s) / 3)
	if n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		st["mm"] = int(st["mm"]) + 1
		if mmi.multimesh != null:
			if mmi.multimesh.instance_count > 0 and mmi.multimesh.mesh != null:
				st["mm_ok"] = int(st["mm_ok"]) + 1
			if mmi.multimesh.buffer.size() > 0:
				st["mm_buf"] = int(st["mm_buf"]) + 1
	if n is OccluderInstance3D:
		var oc := n as OccluderInstance3D
		if oc.occluder != null:
			st["occ"] = int(st["occ"]) + 1
	if n is OmniLight3D:
		st["omni"] = int(st["omni"]) + 1
		(st["omni_names"] as Array).append(str(n.name))
	if n is StaticBody3D:
		st["sb"] = int(st["sb"]) + 1
	if n is CollisionShape3D:
		st["cs"] = int(st["cs"]) + 1
	if n is DirectionalLight3D:
		st["sun"] = int(st["sun"]) + 1
	if n is WorldEnvironment:
		st["we"] = int(st["we"]) + 1
	for c in n.get_children():
		_walk(c, st)


func run() -> void:
	# ---------------- Config y manifiesto ----------------
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	ok(not cfg_text.is_empty(), "config: existe game/city_config.json")
	var cfg = JSON.parse_string(cfg_text)
	ok(typeof(cfg) == TYPE_DICTIONARY, "config: JSON valido")
	var man_text := FileAccess.get_file_as_string("res://city_meta.json")
	ok(not man_text.is_empty(), "manifiesto: existe game/city_meta.json")
	var man = JSON.parse_string(man_text)
	ok(typeof(man) == TYPE_DICTIONARY, "manifiesto: JSON valido")
	if typeof(cfg) != TYPE_DICTIONARY or typeof(man) != TYPE_DICTIONARY:
		return
	var cfgd: Dictionary = cfg
	var mand: Dictionary = man
	ok(str(mand.get("phase", "")) == "D" and str(mand.get("version", "")) == "faseD-1", "manifiesto: phase D / version faseD-1 (Campanas incluido en la ciudad de Fase D)", "%s %s" % [str(mand.get("version", "")), str(mand.get("phase", ""))])
	ok(str(mand.get("source_sha256", "")) == Plan.sha256_text(cfg_text), "manifiesto: source_sha256 = SHA-256 de city_config.json")
	var sin_hash: Dictionary = mand.duplicate(true)
	sin_hash.erase("manifest_sha256")
	ok(str(mand.get("manifest_sha256", "")) == Plan.sha256_text(Plan.canonical(sin_hash)), "manifiesto: manifest_sha256 valido")
	var world_text := FileAccess.get_file_as_string("res://world.json")
	ok(Plan.sha256_text(world_text) == WORLD_SHA, "world.json sin cambios")
	var camp: Dictionary = mand.get("campanas", {})
	var ter: Dictionary = mand.get("terrain", {})
	ok(typeof(camp) == TYPE_DICTIONARY and not camp.is_empty(), "manifiesto: seccion campanas presente")
	if camp.is_empty():
		return
	var houses: Array = camp.get("houses", [])
	ok(houses.size() == 50 and str(camp.get("district", "")) == "campanas", "campanas: 50 casas en el distrito", str(houses.size()))
	ok(int((mand.get("counts", {}) as Dictionary).get("campanas_houses", 0)) == 50, "manifiesto: counts.campanas_houses = 50")

	# ---------------- Casas frente a lotes y config ----------------
	var lots_by_id := {}
	var camp_lots := 0
	for lot in mand.get("lots", []):
		if str(lot.get("district", "")) == "campanas":
			camp_lots += 1
			lots_by_id[str(lot["id"])] = lot
	ok(camp_lots == 50 and lots_by_id.size() == 50, "lotes: 50 lotes de campanas en el manifiesto", str(camp_lots))
	var district_cfg := {}
	for d in cfgd.get("districts", []):
		if str(d.get("id", "")) == "campanas":
			district_cfg = d
	var pal_ids := {}
	for p in cfgd.get("palettes", []):
		pal_ids[str(p["id"])] = true
	var det_pool := {}
	for dname in cfgd.get("details", []):
		det_pool[str(dname)] = true
	var camp_pals: Array = district_cfg.get("palettes", [])
	var rows_seen := {}
	var rooms_ok := true
	var fields_ok := true
	var palette_ok := true
	var row_ok := true
	var tri_sum := 0
	var win_tot := 0
	var win_lit := 0
	var pot_min := 999
	var det_min := 999
	var matched := 0
	var detail_bad := ""
	for h in houses:
		var hid := str(h.get("id", ""))
		if not lots_by_id.has(hid):
			fields_ok = false
			continue
		var lot: Dictionary = lots_by_id[hid]
		matched += 1
		var rect: Array = h.get("rect", [])
		if rect.size() != 4:
			fields_ok = false
			continue
		if str(h.get("row", "")) != str(lot.get("row", "")):
			row_ok = false
		rows_seen[str(h["row"])] = int(rows_seen.get(str(h["row"]), 0)) + 1
		if int(h["type"]) != int(lot["type"]) or int(h["variant"]) != int(lot["variant"]) or str(h["palette"]) != str(lot["palette"]) or str(h["state"]) != str(lot["state"]) or str(h["roof"]) != str(lot["roof"]) or int(h["storeys"]) != int(lot["storeys"]) or int(h["bays"]) != int(lot["bays"]) or int(h["facing"]) != int(lot["facing"]):
			fields_ok = false
		if absf(float(h["floor_y"]) - float(lot["floor_y"])) >= 0.011 or absf(float(h["center"][0]) - float(lot["center"][0])) >= 0.011 or absf(float(h["center"][1]) - float(lot["center"][1])) >= 0.011 or absf(float(h["door"][0]) - float(lot["door"][0])) >= 0.011 or absf(float(h["door"][1]) - float(lot["door"][1])) >= 0.011 or absf(float(rect[0]) - float(lot["rect"][0])) >= 0.011 or absf(float(rect[1]) - float(lot["rect"][1])) >= 0.011 or absf(float(rect[2]) - float(lot["rect"][2])) >= 0.011 or absf(float(rect[3]) - float(lot["rect"][3])) >= 0.011:
			fields_ok = false
		if float(rect[0]) < -150.0 or float(rect[2]) > 150.0 or float(rect[1]) < Z0 - 0.01 or float(rect[3]) > Z1 + 0.01:
			fields_ok = false
		if float(rect[2]) - float(rect[0]) <= 0.5 or float(rect[3]) - float(rect[1]) <= 0.5:
			fields_ok = false
		var fy := float(h["floor_y"])
		var row := str(h["row"])
		if not ((row.begins_with("cp_baja") and absf(fy - 7.6) < 0.01) or (row.begins_with("cp_alta") and absf(fy - 9.2) < 0.01)):
			rooms_ok = false
		if not camp_pals.has(str(h["palette"])) or not pal_ids.has(str(h["palette"])):
			palette_ok = false
		if int(h["facing"]) != 0 and int(h["facing"]) != 4:
			fields_ok = false
		if float(h["top_y"]) < 2.0 or int(h["tris"]) <= 0:
			fields_ok = false
		var dl: Array = h.get("details_list", [])
		var dset := {}
		for dn in dl:
			dset[str(dn)] = true
			if not det_pool.has(str(dn)):
				detail_bad = str(dn)
		if int(h["details"]) != dl.size() or dset.size() != dl.size() or int(h["details"]) > det_pool.size():
			detail_bad = "details/lista incoherentes en " + hid
		if int(h["details"]) < 8:
			detail_bad = "%s con %d detalles" % [hid, int(h["details"])]
		det_min = mini(det_min, int(h["details"]))
		pot_min = mini(pot_min, int(h["pots"]))
		if int(h["pots"]) < 3:
			fields_ok = false
		tri_sum += int(h["tris"])
		win_tot += int(h["windows_total"])
		win_lit += int(h["windows_lit"])
		if int(h["windows_total"]) == 0:
			if int(h["type"]) != 4 or int(h["windows_lit"]) != 0:
				fields_ok = false
		elif int(h["windows_lit"]) < 0 or int(h["windows_lit"]) > int(h["windows_total"]):
			fields_ok = false
	ok(matched == 50, "casas: cada casa corresponde a un lote de campanas", str(matched))
	ok(fields_ok, "casas: huella, centro, puerta, planta, variante, paleta y estado coinciden con el lote")
	ok(row_ok and rows_seen == ROWS_EXPECTED, "casas: reparto por filas 13/13/12/12", str(rows_seen))
	ok(rooms_ok, "casas: cota 7.6 en filas bajas y 9.2 en altas")
	ok(palette_ok, "casas: paletas del barrio validas", str(camp_pals))
	ok(detail_bad == "", "casas: detalles distintos, validos y >= 8", detail_bad)
	ok(tri_sum == int(camp.get("tris", -1)) and tri_sum > 50000, "casas: triangulos suman el total de campanas", "%d vs %s" % [tri_sum, str(camp.get("tris", -1))])
	ok(((camp.get("counts", {}) as Dictionary).get("types", {}) as Dictionary).size() == 5 and int((camp["counts"]["types"] as Dictionary).get("1", 0)) == 10, "casas: 10 casas de cada tipo", str(camp.get("counts", {}).get("types", {})))
	ok(((camp.get("counts", {}) as Dictionary).get("variants", {}) as Dictionary).size() == 10, "casas: las 10 variantes representadas", str(camp.get("counts", {}).get("variants", {})))

	# Solidos de casas, pabellon y arco.
	var solids_by_name := {}
	var solids_dupes := 0
	for s in ter.get("solids", []):
		var sn := str(s.get("name", ""))
		if solids_by_name.has(sn):
			solids_dupes += 1
		solids_by_name[sn] = s
	ok(solids_dupes == 0, "solidos: nombres unicos", str(solids_dupes))
	var solids_ok := true
	var bad_solid := ""
	for h in houses:
		var sn2 := "casa_" + str(h["id"])
		if not solids_by_name.has(sn2):
			solids_ok = false
			bad_solid = sn2 + " ausente"
			continue
		var s2: Dictionary = solids_by_name[sn2]
		var r: Array = h["rect"]
		if str(s2.get("kind", "")) != "casa" or absf(float(s2["x"]) - float(r[0])) > 0.011 or absf(float(s2["z"]) - float(r[1])) > 0.011 or absf(float(s2["X"]) - float(r[2])) > 0.011 or absf(float(s2["Z"]) - float(r[3])) > 0.011:
			solids_ok = false
			bad_solid = sn2 + " huella"
		if absf(float(s2["top"]) - (float(h["floor_y"]) + float(h["top_y"]))) > 0.03 or float(s2["y"]) >= float(s2["top"]):
			solids_ok = false
			bad_solid = sn2 + " cota"
	ok(solids_ok, "solidos: 50 casas con prisma a su huella y altura", bad_solid)
	ok(solids_by_name.has("pabellon_campanas") and str((solids_by_name.get("pabellon_campanas", {}) as Dictionary).get("kind", "")) == "pabellon", "solidos: pabellon de las campanas presente")
	var pav_s: Dictionary = solids_by_name.get("pabellon_campanas", {})
	ok(not pav_s.is_empty() and int(pav_s.size()) > 0 and float(pav_s.get("x", 0.0)) <= -18.0 and float(pav_s.get("X", 0.0)) >= -4.5 and float(pav_s.get("top", 0.0)) > 8.0, "solidos: pabellon cubre plataforma y escalinatas", str(pav_s))
	ok(solids_by_name.has("arco_campanas_o") and solids_by_name.has("arco_campanas_e") and str(solids_by_name["arco_campanas_o"].get("kind", "")) == "arco", "solidos: dos postes del arco ceremonial")

	# ---------------- Criterio 1: tramo vacio <= 6 m ----------------
	var mdl := {
		"floors": ter.get("floors", []), "land_floors": ter.get("land_floors", []),
		"solids": ter.get("solids", []), "retaining_walls": ter.get("retaining_walls", []),
	}
	var paving_rects: Array = []
	for r in (camp.get("paving", {}) as Dictionary).get("inlays", []):
		paving_rects.append(r["rect"])
	for r in (camp.get("paving", {}) as Dictionary).get("beds", []):
		paving_rects.append(r["rect"])
	var camp_ids := {}
	for h0 in camp.get("houses", []):
		camp_ids[str(h0["id"])] = true
	# Fase D: se recorta el modelo y las macetas a lo que existia al cerrar Campanas
	# (las casas y macetas de los demas barrios caen dentro de la franja Z del barrio).
	var solids_camp: Array = []
	for s0 in mdl.get("solids", []):
		if str(s0.get("kind", "")) == "casa" and not camp_ids.has(str(s0.get("name", "")).trim_prefix("casa_")):
			continue
		solids_camp.append(s0)
	mdl["solids"] = solids_camp
	var pots_camp: Array = []
	for p0 in ter.get("pots", []):
		if p0.has("lot") and not camp_ids.has(str(p0["lot"])):
			continue
		pots_camp.append(p0)
	var empty_calc: Dictionary = Check.empty_run(cfgd, mdl, houses, camp.get("props", []), camp.get("trees", []), pots_camp, paving_rects)
	var empty_man: Dictionary = camp.get("empty_run", {})
	var empty_max := float(empty_calc.get("max_m", 999.0))
	ok(empty_max <= 6.0, "criterio 1: tramo maximo vacio <= 6 m (recalculado)", "%.2f m en %s" % [empty_max, str(empty_calc.get("at", []))])
	ok(int(empty_calc.get("over_6m", 999)) == 0, "criterio 1: 0 muestras > 6 m", str(empty_calc.get("over_6m", -1)))
	ok(absf(float(empty_calc.get("max_m", -1.0)) - float(empty_man.get("max_m", -2.0))) <= 0.021, "criterio 1: manifiesto coincide con el recalculado", "%s vs %s" % [str(empty_man.get("max_m", "")), str(empty_calc.get("max_m", ""))])
	ok(absf(float(empty_calc.get("mean_m", 9.0)) - float(empty_man.get("mean_m", -1.0))) <= 0.011 and float(empty_calc.get("mean_m", 9.0)) < 2.0, "criterio 1: media de hueco baja", str(empty_calc.get("mean_m", "")))
	ok(int(empty_calc.get("samples", 0)) > 5000 and int(empty_calc.get("samples", 0)) == int(empty_man.get("samples", -1)), "criterio 1: muestreo de 1 m sobre el barrio", str(empty_calc.get("samples", "")))
	var at: Array = empty_man.get("at", [])
	ok(at.size() == 2 and float(at[0]) >= -145.0 and float(at[0]) <= 145.0 and float(at[1]) >= Z0 and float(at[1]) <= Z1, "criterio 1: punto critico dentro del barrio", str(at))
	ok(float(empty_man.get("max_m", 999.0)) <= 6.0 and int(empty_man.get("over_6m", 1)) == 0, "criterio 1: manifiesto declara <= 6 m")

	# ---------------- Criterio 2: alturas visibles desde la plaza ----------------
	var vis_calc: Dictionary = Check.visible_levels(cfgd, mdl)
	var vis_levels: Array = vis_calc.get("levels", [])
	var vis_count := int(vis_calc.get("count", 0))
	var vis_man: Array = camp.get("visible_levels", [])
	var vis_ys := {}
	var vis_ok := true
	var vis_ids := {}
	for lv in vis_levels:
		if bool(lv.get("visible", false)):
			vis_ys[snappedf(float(lv["y"]), 0.01)] = true
		if not VIS_IDS.has(str(lv["id"])):
			vis_ok = false
	for lv2 in vis_man:
		vis_ids[str(lv2["id"])] = bool(lv2.get("visible", false))
		if not VIS_IDS.has(str(lv2["id"])):
			vis_ok = false
	ok(vis_levels.size() == VIS_IDS.size() and VIS_IDS.size() == 8, "criterio 2: 8 objetivos de terraza comprobados", str(vis_levels.size()))
	ok(vis_count >= 3 and vis_ys.size() == vis_count, "criterio 2: >= 3 alturas distintas visibles desde la plaza (rayos)", "%d alturas %s" % [vis_count, str(vis_ys.keys())])
	ok(vis_count == int(camp.get("visible_levels_count", -1)) and int(camp.get("visible_levels_count", -1)) == int(vis_man.filter(func(x): return bool(x.get("visible", false))).size()), "criterio 2: manifiesto coincide con los rayos", "%d vs %s" % [vis_count, str(camp.get("visible_levels_count", ""))])
	ok(vis_ok and vis_ids.size() == 8 and vis_ids.has("ribera") and vis_ids.has("colina_3") and bool(vis_ids.get("campanas_plaza", false)) and bool(vis_ids.get("campanas_alta", false)), "criterio 2: ribera, plaza, campanas alta y colina evaluadas", str(vis_ids))
	var vis_false := 0
	for k in vis_ids:
		if not bool(vis_ids[k]):
			vis_false += 1
	ok(vis_false == 0, "criterio 2: todas las terrazas esperadas tienen linea de vision", str(vis_false) + " ocultas")
	var axis_block := 0
	for h in houses:
		var rr: Array = h["rect"]
		if float(rr[0]) < -0.1 and float(rr[2]) > 0.1 and float(rr[1]) < -133.0 and float(rr[3]) > -165.0:
			axis_block += 1
	ok(axis_block == 0, "criterio 2: ninguna casa tapa el eje de la Calle Mayor", str(axis_block))

	# ---------------- Criterio 3: casas contiguas sin repetir aspecto ----------------
	var conflicts := 0
	for i in range(houses.size()):
		var ra: Array = houses[i]["rect"]
		var ca := _combo(houses[i])
		for j in range(i + 1, houses.size()):
			var rb: Array = houses[j]["rect"]
			var dx: float = maxf(maxf(float(ra[0]) - float(rb[2]), float(rb[0]) - float(ra[2])), 0.0)
			var dz: float = maxf(maxf(float(ra[1]) - float(rb[3]), float(rb[1]) - float(ra[3])), 0.0)
			if dx <= 3.6 and dz <= 3.6 and sqrt(dx * dx + dz * dz) <= 3.8 and ca == _combo(houses[j]):
				conflicts += 1
	ok(conflicts == 0, "criterio 3: 0 pares contiguos con el mismo aspecto", str(conflicts))
	ok(int(camp.get("contiguous_conflicts", -1)) == 0 and conflicts == int(camp.get("contiguous_conflicts", -1)), "criterio 3: manifiesto coincide", str(camp.get("contiguous_conflicts", "")))
	var adj_pairs := 0
	for i in range(houses.size()):
		for j in range(i + 1, houses.size()):
			var ra2: Array = houses[i]["rect"]
			var rb2: Array = houses[j]["rect"]
			var dx2: float = maxf(maxf(float(ra2[0]) - float(rb2[2]), float(rb2[0]) - float(ra2[2])), 0.0)
			var dz2: float = maxf(maxf(float(ra2[1]) - float(rb2[3]), float(rb2[1]) - float(ra2[3])), 0.0)
			if dx2 <= 2.6 and dz2 <= 2.6 and sqrt(dx2 * dx2 + dz2 * dz2) <= 2.8:
				adj_pairs += 1
	ok(adj_pairs >= 20, "criterio 3: hay vecinos contiguos reales comprobados", str(adj_pairs))

	# ---------------- Criterio 4: arboles cada 15-25 m y >= 3 flores por casa ----------------
	var st_trees: Array = camp.get("street_trees", [])
	var trees_ok := true
	var tree_detail := ""
	var max_gap_all := 0.0
	var min_inner_all := 999.0
	var seen_streets := {}
	for sd in st_trees:
		var sid := str(sd.get("id", ""))
		seen_streets[sid] = true
		var ts: Array = sd.get("trees_t", [])
		var length := float(sd.get("length", 0.0))
		var count := int(sd.get("count", 0))
		if not STREET_IDS.has(sid) or count < 1 or ts.size() != count:
			trees_ok = false
			tree_detail = sid + " sin arboles"
			continue
		var sorted_t: Array = ts.duplicate()
		sorted_t.sort()
		var max_gap := 0.0
		var prev := 0.0
		for k in range(sorted_t.size()):
			var tv := float(sorted_t[k])
			if tv < 0.0 or tv > length + 0.001:
				trees_ok = false
				tree_detail = sid + " t fuera de calle"
			if k > 0:
				var ig: float = tv - float(sorted_t[k - 1])
				min_inner_all = minf(min_inner_all, ig)
				if ig < 15.0 or ig > 25.0:
					trees_ok = false
					tree_detail = "%s hueco interior %.2f m" % [sid, ig]
			max_gap = maxf(max_gap, tv - prev)
			prev = tv
		max_gap = maxf(max_gap, length - prev)
		max_gap_all = maxf(max_gap_all, max_gap)
		if max_gap > 25.0:
			trees_ok = false
			tree_detail = "%s hueco %.2f m" % [sid, max_gap]
		if absf(float(sd.get("max_gap_m", -1.0)) - snappedf(max_gap, 0.01)) > 0.021:
			trees_ok = false
			tree_detail = sid + " max_gap en manifiesto"
	ok(seen_streets.size() == STREET_IDS.size() and st_trees.size() == STREET_IDS.size(), "criterio 4: las 15 calles y paseos tienen arboles", str(seen_streets.size()))
	ok(trees_ok, "criterio 4: 1 arbol cada 15-25 m en cada calle (sin huecos > 25 m)", tree_detail)
	var tg: Dictionary = camp.get("tree_gaps", {})
	ok(float(tg.get("max_m", 999.0)) <= 25.0 and absf(float(tg.get("max_m", -1.0)) - snappedf(max_gap_all, 0.01)) <= 0.021, "criterio 4: hueco maximo de arboles <= 25 m", str(tg.get("max_m", "")))
	ok(float(tg.get("min_inner_m", 0.0)) >= 15.0 and min_inner_all >= 15.0 and min_inner_all < 900.0, "criterio 4: separacion minima entre arboles >= 15 m", "%.2f m" % min_inner_all)
	var camp_trees: Array = camp.get("trees", [])
	var district_trees := 0
	for tr in ter.get("trees", []):
		if float(tr.get("z", 0.0)) >= Z0 - 0.001 and float(tr.get("z", 0.0)) <= Z1 + 0.001 and ["cerezo", "osmanthus"].has(str(tr.get("kind", ""))):
			district_trees += 1
	ok(camp_trees.size() == int(camp.get("trees_total", -1)) and camp_trees.size() == district_trees and camp_trees.size() >= 60, "criterio 4: arboles del barrio en el terreno (MultiMesh)", "%d vs %d" % [camp_trees.size(), district_trees])
	var trees_bounds := true
	var kinds_t := {}
	for tr2 in camp_trees:
		var tx := float(tr2["x"])
		var tz := float(tr2["z"])
		if tx < -144.7 or tx > 144.7 or tz < -191.7 or tz > -118.4:
			trees_bounds = false
		if not ["cerezo", "osmanthus"].has(str(tr2.get("kind", ""))):
			trees_bounds = false
		kinds_t[str(tr2.get("kind", ""))] = int(kinds_t.get(str(tr2.get("kind", "")), 0)) + 1
		if float(tr2.get("h", 0.0)) < 3.6 or float(tr2.get("h", 0.0)) > 5.0:
			trees_bounds = false
	ok(trees_bounds and kinds_t.size() == 2, "criterio 4: arboles dentro del barrio, cerezos y osmantos", str(kinds_t))
	var trees_plaza := 0
	for tr3 in camp_trees:
		if _in_rect([-22.0, -144.0, 22.0, -122.0], float(tr3["x"]), float(tr3["z"])):
			trees_plaza += 1
	ok(trees_plaza >= 4, "criterio 4: arboles en la Plaza de las Campanas", str(trees_plaza))
	# Macetas por casa: 3 MultiMesh etiquetadas + jardinera (+ detalle maceta).
	var pot_by_lot := {}
	var tagged_pots := 0
	var district_pots := 0
	for p in ter.get("pots", []):
		if float(p.get("z", 0.0)) >= Z0 - 0.001 and float(p.get("z", 0.0)) <= Z1 + 0.001:
			if p.has("lot") and not camp_ids.has(str(p["lot"])):
				continue
			district_pots += 1
			if p.has("lot"):
				var lid := str(p["lot"])
				pot_by_lot[lid] = int(pot_by_lot.get(lid, 0)) + 1
				tagged_pots += 1
	var pots_tag_ok := true
	for h in houses:
		if int(pot_by_lot.get(str(h["id"]), 0)) != 3:
			pots_tag_ok = false
	ok(tagged_pots == 150 and pots_tag_ok, "criterio 4: 3 macetas MultiMesh por casa", "%d etiquetadas" % tagged_pots)
	ok(district_pots == int(camp.get("pots_total", -1)) and tagged_pots + int(camp.get("stairs_dressing_pots", -1)) == district_pots, "criterio 4: macetas totales = casas + pies de escalera", "%d + %s vs %d" % [tagged_pots, str(camp.get("stairs_dressing_pots", "")), district_pots])
	ok(pot_min >= 3 and int((camp.get("pots", {}) as Dictionary).get("min", 0)) == pot_min, "criterio 4: >= 3 macetas/jardineras/flores por casa", "min %d" % pot_min)
	var pots_data: Dictionary = camp.get("pots", {})
	ok(str(pots_data.get("breakdown", "")) != "" and int(pots_data.get("min_required", 0)) == 3, "criterio 4: desglose de flores por casa declarado")

	# ---------------- Criterio 5: >= 8 detalles por casa y 1 prop cada 3-4 m ----------------
	ok(det_min >= 8 and int((camp.get("details", {}) as Dictionary).get("min", 0)) == det_min and int((camp.get("details", {}) as Dictionary).get("min_required", 0)) == 8, "criterio 5: >= 8 detalles distintos por casa", "min %d" % det_min)
	var props: Array = camp.get("props", [])
	var props_ok := true
	var prop_bad := ""
	var groups := {"street": 0, "plaza": 0}
	var kinds := {}
	var per_street_props := {}
	for pr in props:
		var kind := str(pr.get("kind", ""))
		if not PROP_KINDS.has(kind):
			props_ok = false
			prop_bad = "kind " + kind
		kinds[kind] = int(kinds.get(kind, 0)) + 1
		var grp := str(pr.get("group", ""))
		if not groups.has(grp):
			props_ok = false
			prop_bad = "grupo " + grp
		else:
			groups[grp] = int(groups[grp]) + 1
		if grp == "street":
			var sid2 := str(pr.get("street", ""))
			if not STREET_IDS.has(sid2):
				props_ok = false
				prop_bad = "street " + sid2
			per_street_props[sid2] = int(per_street_props.get(sid2, 0)) + 1
		var px := float(pr.get("x", 0.0))
		var pz := float(pr.get("z", 0.0))
		if px < -144.5 or px > 144.5 or pz < -191.6 or pz > -118.3:
			props_ok = false
			prop_bad = "fuera de limites"
		if float(pr.get("y", 0.0)) < 7.5 or float(pr.get("y", 0.0)) > 9.3 or float(pr.get("radius", 0.0)) <= 0.0:
			props_ok = false
			prop_bad = "cota/radio"
		for h in houses:
			if _in_rect(h["rect"], px, pz):
				props_ok = false
				prop_bad = "prop dentro de casa " + str(h["id"])
		if _in_rect([-18.5, -138.45, -4.3, -127.55], px, pz):
			props_ok = false
			prop_bad = "prop dentro del pabellon"
	ok(props_ok, "criterio 5: props validos, fuera de casas y del pabellon", prop_bad)
	ok(int(camp.get("street_props_total", -1)) == int(groups["street"]) and int(camp.get("plaza_props_total", -1)) == int(groups["plaza"]) and int(camp.get("props_total", -1)) == props.size() and props.size() == int(groups["street"]) + int(groups["plaza"]), "criterio 5: recuento de props street/plaza coherente", "%d + %d = %d" % [int(groups["street"]), int(groups["plaza"]), props.size()])
	var pk: Dictionary = camp.get("props_by_kind", {})
	var kinds_match := pk.size() == kinds.size()
	for kk in kinds:
		if int(pk.get(kk, -1)) != int(kinds[kk]):
			kinds_match = false
	ok(kinds_match and kinds.size() >= 12, "criterio 5: variedad de props >= 12 tipos", str(kinds.size()))
	var street_info: Dictionary = camp.get("street", {})
	var report: Array = street_info.get("streets", [])
	var rep_ok := report.size() == STREET_IDS.size()
	var sum_len := 0.0
	var sum_props := 0
	var seen_rep := {}
	for sr in report:
		var sid3 := str(sr.get("id", ""))
		seen_rep[sid3] = true
		var sl := float(sr.get("length", 0.0))
		sum_len += sl
		sum_props += int(sr.get("props", 0))
		if int(sr.get("props", 0)) < 1 or int(sr.get("props", -1)) != int(per_street_props.get(sid3, 0)):
			rep_ok = false
		if sl <= 10.0 or not STREET_IDS.has(sid3):
			rep_ok = false
	ok(rep_ok and seen_rep.size() == STREET_IDS.size(), "criterio 5: informe por calle coherente con los props", str(seen_rep.size()))
	ok(absf(sum_len - float(street_info.get("length_m", -1.0))) <= 0.05 and sum_props == int(street_info.get("props", -1)) and sum_props == int(groups["street"]), "criterio 5: longitud y props de calle suman", "%.1f m / %d" % [sum_len, sum_props])
	var mpp := sum_len / maxf(1.0, float(sum_props))
	ok(mpp >= 3.0 and mpp <= 4.0, "criterio 5: un prop de calle cada 3-4 m", "%.3f m/prop" % mpp)
	ok(absf(mpp - float(street_info.get("m_per_prop", -1.0))) <= 0.0015 and float(street_info.get("range_m", [0, 0])[0]) == 3.0 and float(street_info.get("range_m", [0, 0])[1]) == 4.0, "criterio 5: m/prop del manifiesto coincide", str(street_info.get("m_per_prop", "")))

	# ---------------- Plaza, solados y parterres ----------------
	var plaza: Dictionary = camp.get("plaza", {})
	ok(plaza.get("rect", []) == [-22.0, -144.0, 22.0, -122.0], "plaza: rect de la Plaza de las Campanas", str(plaza.get("rect", [])))
	ok(plaza.get("center", []) == [0.0, -133.0] and plaza.get("pavilion", {}).get("center", []) == [-11.5, -133.0], "plaza: centro y pabellon al oeste", str(plaza.get("pavilion", {})))
	ok(absf(float(plaza.get("arco", {}).get("z", 0.0)) + 142.8) < 0.01 and absf(float(plaza.get("arco", {}).get("x", 9.0))) < 0.01 and float(plaza.get("arco", {}).get("light_m", 0.0)) > 6.0, "plaza: arco ceremonial en el borde norte", str(plaza.get("arco", {})))
	var paving: Dictionary = camp.get("paving", {})
	var inlays: Array = paving.get("inlays", [])
	var beds: Array = paving.get("beds", [])
	ok(inlays.size() >= 15 and int(plaza.get("inlays", -1)) == inlays.size(), "plaza: suelos e inlays >= 15", str(inlays.size()))
	ok(beds.size() >= 30 and int(plaza.get("beds", -1)) == beds.size(), "plaza: parterres y camas >= 30", str(beds.size()))
	ok(int(plaza.get("props", -1)) == int(groups["plaza"]) and groups["plaza"] >= 20, "plaza: props de plaza >= 20", str(groups["plaza"]))
	var paving_ok := true
	var paving_bad := ""
	for rec in inlays + beds:
		var rr2: Array = rec.get("rect", [])
		if rr2.size() != 4:
			paving_ok = false
			continue
		if float(rr2[2]) - float(rr2[0]) < 0.4 or float(rr2[3]) - float(rr2[1]) < 0.4:
			paving_ok = false
			paving_bad = "rect degenerado"
		if float(rr2[0]) < -145.0 or float(rr2[2]) > 145.0 or float(rr2[1]) < -191.7 or float(rr2[3]) > -118.5:
			paving_ok = false
			paving_bad = "rect fuera del barrio"
		for h in houses:
			if _overlap_area(rr2, h["rect"]) > 0.01:
				paving_ok = false
				paving_bad = "solado sobre casa " + str(h["id"])
		if str(rec.get("kind", "")) == "parterre" and not (absf(float(rec.get("y", 0.0)) - 7.6) < 0.01 or absf(float(rec.get("y", 0.0)) - 9.2) < 0.01):
			paving_ok = false
			paving_bad = "parterre a cota incorrecta"
	ok(paving_ok, "plaza: solados y parterres dentro del barrio y fuera de casas", paving_bad)
	var bed_overlap := 0
	for i in range(beds.size()):
		for j in range(i + 1, beds.size()):
			if _overlap_area(beds[i]["rect"], beds[j]["rect"]) > 0.01:
				bed_overlap += 1
	ok(bed_overlap == 0, "plaza: parterres sin solapes entre si", str(bed_overlap))

	# ---------------- Criterio 6 (parte de datos): ventanas, luces y escena ----------------
	var ratio_calc := float(win_lit) / maxf(1.0, float(win_tot))
	var win_info: Dictionary = camp.get("windows", {})
	ok(win_tot > 0 and win_lit > 0 and win_lit == int(win_info.get("lit", -1)) and win_tot == int(win_info.get("total", -1)), "ventanas: total y encendidas coinciden con las casas", "%d/%d" % [win_lit, win_tot])
	ok(ratio_calc >= 0.25 and ratio_calc <= 0.40, "ventanas: proporcion encendida 25-40 %", "%.4f" % ratio_calc)
	ok(absf(ratio_calc - float(win_info.get("lit_ratio", -1.0))) <= 0.0002, "ventanas: lit_ratio del manifiesto coincide", "%s vs %.4f" % [str(win_info.get("lit_ratio", "")), ratio_calc])
	var win_per_house_ok := true
	var win_houses := 0
	for h in houses:
		var wt := int(h["windows_total"])
		var wl := int(h["windows_lit"])
		if wt > 0:
			win_houses += 1
		if wl < 0 or wl > wt or (wt == 0 and (wl != 0 or int(h["type"]) != 4)):
			win_per_house_ok = false
	ok(win_per_house_ok and win_houses >= 40, "ventanas: casas con ventanas coherentes (pabellones tipo 4 abiertos sin acristalar)", "%d casas con ventanas" % win_houses)
	var lights: Array = ter.get("lights", [])
	var lights_camp := 0
	for l in lights:
		if float(l.get("z", 0.0)) >= Z0 and float(l.get("z", 0.0)) <= Z1:
			lights_camp += 1
	ok(lights.size() == 14 and lights_camp == 9, "luces: 14 reales, 9 en Campanas", "%d / %d" % [lights_camp, lights.size()])
	# Escena.
	var packed = ResourceLoader.load("res://city/city.tscn")
	ok(packed != null and packed is PackedScene, "escena: city.tscn carga headless")
	if packed != null and packed is PackedScene:
		var root := (packed as PackedScene).instantiate()
		var st := {"nodes": 0, "mesh": 0, "ext": 0, "empty": 0, "mm": 0, "mm_ok": 0, "mm_buf": 0, "occ": 0, "omni": 0, "sb": 0, "cs": 0, "scripts": 0, "sun": 0, "we": 0, "tris": 0, "omni_names": []}
		_walk(root, st)
		var scn: Dictionary = mand.get("scene", {})
		ok(str(root.name) == "ValdoriaRehecha", "escena: raiz ValdoriaRehecha", str(root.name))
		ok(int(st["nodes"]) == int(scn.get("nodes", -1)) and int(st["nodes"]) <= 14000, "escena: nodos coinciden y <= 14000", "%d" % int(st["nodes"]))
		ok(int(st["mesh"]) == 100 and int(st["ext"]) == 100 and int(st["empty"]) == 0, "escena: 100 mallas de bloque, externas y con triangulos", "%d/%d" % [int(st["mesh"]), int(st["ext"])])
		ok(int(st["mm"]) == int(scn.get("multimeshes", -1)) and int(st["mm_ok"]) == int(st["mm"]) and int(st["mm_buf"]) == int(st["mm"]), "escena: MultiMesh de arboles y macetas con buffer guardado", "%d" % int(st["mm"]))
		ok(int(st["occ"]) == 100, "escena: 100 ocluidores", str(int(st["occ"])))
		ok(int(st["omni"]) == 14 and int(st["omni"]) <= 14, "escena: 14 OmniLight3D", str(int(st["omni"])))
		var omni_names: Array = st["omni_names"]
		var camp_lights_scene := 0
		for nm in omni_names:
			if str(nm).find("campanas") >= 0 or str(nm).find("callejon") >= 0:
				camp_lights_scene += 1
		ok(camp_lights_scene == 9, "escena: 9 luces reales en el Barrio de las Campanas", "%d %s" % [camp_lights_scene, str(omni_names)])
		ok(int(st["sb"]) == 100 and int(st["cs"]) > 0, "escena: 100 StaticBody3D con colisiones", "%d bodies / %d shapes" % [int(st["sb"]), int(st["cs"])])
		ok(int(st["scripts"]) == 0, "escena: sin scripts adjuntos", str(int(st["scripts"])))
		ok(int(st["sun"]) == 1 and int(st["we"]) == 1, "escena: 1 sol direccional + entorno", "%d/%d" % [int(st["sun"]), int(st["we"])])
		ok(int(st["tris"]) == int(scn.get("triangles", -1)) and int(st["tris"]) <= 750000, "criterio 6: triangulos de escena dentro de presupuesto (<= 750k)", "%d" % int(st["tris"]))
		root.free()
	ok(int(camp.get("tris", 0)) <= 150000 and float(camp.get("counts", {}).get("tris_avg", 99999.0)) <= 2500.0, "criterio 6: triangulos de casas de Campanas contenidos", "%s tris, media %s" % [str(camp.get("tris", 0)), str(camp.get("counts", {}).get("tris_avg", 0))])
	ok((mand.get("counts", {}) as Dictionary).get("trees", 0) == (ter.get("trees", []) as Array).size() and (mand.get("counts", {}) as Dictionary).get("pots", 0) == (ter.get("pots", []) as Array).size(), "terreno: counts.trees/pots coinciden con las listas", "%s/%s" % [str((mand.get("counts", {}) as Dictionary).get("trees", "")), str((mand.get("counts", {}) as Dictionary).get("pots", ""))])
