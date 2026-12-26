extends SceneTree
# Prueba de la Fase D (Valdoria rehecha): 200 casas nuevas en 7 distritos + eje,
# identidad de cada barrio, puertas de calidad, escena, presupuesto de triangulos
# y preservacion de world.json / data.json. Headless.

const Plan = preload("res://_city_plan.gd")
const WORLD_SHA := "7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392"
const DATA_SHA := "9e11063234f717daf539f291483083057ed62388226a0f36a1478134162da94b"
const PD_ORDER := ["eje", "puerta_sur", "oficios", "mercado", "ribera", "colina", "viejo", "murallas"]
const TREE_KINDS := ["sofora", "sauce", "ginkgo", "cerezo", "osmanthus", "ciruelo", "bambu", "pino", "arbol_frutal"]
const EXPECT := {
	"puerta_sur": {
		"houses": 30, "trees": {"sofora": 30},
		"palettes": ["blanco_teja_gris", "gris_calido", "ocre_mercado"],
		"extras": {"arches": 4, "esplanadas": 2, "south_wall_beds": 14}
	},
	"oficios": {
		"houses": 40, "trees": {"bambu": 10, "ciruelo": 13},
		"palettes": ["azul_oficios", "blanco_teja_gris", "gris_calido"],
		"extras": {"beds": 8, "plaza_talleres": true, "secaderos": 2, "yunques": 4}
	},
	"mercado": {
		"houses": 40, "trees": {"ginkgo": 25},
		"palettes": ["blanco_rojo", "crema_teja_azul", "ocre_mercado"],
		"extras": {"miradores": 2, "puestos": 8}
	},
	"ribera": {
		"houses": 30, "trees": {"sauce": 45},
		"palettes": ["azul_oficios", "blanco_teja_gris", "ribera_blanco"],
		"extras": {"barcas": 3, "canas": 48, "embarcaderos": 2, "glicinas": 24, "nenufares": 28}
	},
	"colina": {
		"houses": 20, "trees": {"bambu": 18, "cerezo": 11, "ciruelo": 12, "pino": 9},
		"palettes": ["blanco_rojo", "crema_teja_azul", "jade_colina"],
		"extras": {"arboles_jardin": 34, "carpas": 10, "estanques": 3, "nenufares": 20, "pabellones_ting": 2, "puentes_zigzag": 1}
	},
	"viejo": {
		"houses": 20, "trees": {"ciruelo": 18},
		"palettes": ["blanco_rojo", "crema_teja_azul", "gris_calido"],
		"extras": {"beds_muro": 6, "pozos": 2, "rincones": 2}
	},
	"murallas": {
		"houses": 20, "trees": {"arbol_frutal": 18},
		"palettes": ["azul_oficios", "gris_calido", "muralla_piedra"],
		"extras": {"bandas": 4, "frutales_extra": 6, "huertos": 32}
	}
}

var passed := 0
var failed := 0


func ok(cond: bool, name: String, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL %s%s" % [name, "" if detail == "" else " :: " + detail])


func _walk(n: Node, st: Dictionary) -> void:
	st["nodes"] += 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			st["mesh"] += 1
			if mi.mesh.resource_path != "":
				st["ext"] += 1
	if n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		st["mm"] += 1
		if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.buffer.size() > 0:
			st["mm_ok"] += 1
	if n is OccluderInstance3D:
		st["occ"] += 1
	if n is OmniLight3D:
		st["omni"] += 1
	if n is StaticBody3D:
		st["sb"] += 1
	if n is CollisionShape3D:
		st["cs"] += 1
	if n is DirectionalLight3D:
		st["sun"] += 1
		st["shadow_dist"] = (n as DirectionalLight3D).directional_shadow_max_distance
	if n is WorldEnvironment:
		st["we"] += 1
	if n.get_script() != null:
		st["scripts"] += 1
	for c in n.get_children():
		_walk(c, st)


func _near(a: float, b: float, tol := 0.05) -> bool:
	return absf(a - b) <= tol


func _initialize() -> void:
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	var cfg = JSON.parse_string(cfg_text)
	var man_text := FileAccess.get_file_as_string("res://city_meta.json")
	var man = JSON.parse_string(man_text)
	ok(typeof(cfg) == TYPE_DICTIONARY and typeof(man) == TYPE_DICTIONARY, "config y manifiesto cargan")
	if typeof(cfg) != TYPE_DICTIONARY or typeof(man) != TYPE_DICTIONARY:
		print("test_fase_d: PASS %d / FAIL %d" % [passed, failed])
		quit(1)
		return
	var cfgd: Dictionary = cfg
	var mand: Dictionary = man
	var fd: Dictionary = mand.get("fase_d", {})
	var ter: Dictionary = mand.get("terrain", {})
	var camp: Dictionary = mand.get("campanas", {})
	var scn: Dictionary = mand.get("scene", {})
	var summary: Dictionary = fd.get("summary", {})

	# ---- Manifiesto y fases ----
	ok(str(mand.get("phase", "")) == "D" and str(mand.get("version", "")) == "faseD-1", "manifiesto: fase D / version faseD-1", "%s %s" % [str(mand.get("version", "")), str(mand.get("phase", ""))])
	ok(str(mand.get("source_sha256", "")) == Plan.sha256_text(cfg_text), "manifiesto: source_sha256 = SHA-256 de city_config.json")
	var sin_hash: Dictionary = mand.duplicate(true)
	sin_hash.erase("manifest_sha256")
	ok(str(mand.get("manifest_sha256", "")) == Plan.sha256_text(Plan.canonical(sin_hash)), "manifiesto: manifest_sha256 valido")
	ok(fd.get("order", []) == PD_ORDER and fd.get("built", []) == PD_ORDER, "fase D: 8 items en orden obligatorio", str(fd.get("built", [])))
	ok(str(fd.get("phase", "")) == "D" and int(fd.get("stage_mask", 0)) == 8, "fase D: phase D y 8 etapas construidas (stage_mask 8)", "%s %s" % [str(fd.get("phase", "")), str(fd.get("stage_mask", ""))])
	var dists: Dictionary = fd.get("districts", {})
	ok(dists.size() == 7 and (dists.keys() as Array).size() == 7, "fase D: 7 distritos", str(dists.keys()))
	var ident: Dictionary = fd.get("identity", {})
	var ident_ok := true
	for dk in EXPECT:
		if str(ident.get(dk, "")).strip_edges() == "":
			ident_ok = false
	ok(ident_ok and ident.size() == 7, "fase D: identidad declarada para los 7 barrios")
	var errs_ok := true
	for dk in EXPECT:
		if summary.has(dk) and str((summary[dk] as Dictionary).get("errors", "x")) != "":
			errs_ok = false
	ok(errs_ok and summary.size() == 7, "fase D: resumen sin errores en los 7 barrios")

	# ---- Casas, lotes y solidos ----
	var all_ids := {}
	var dup_ids := 0
	var total_houses := 0
	var lots_total := (mand.get("lots", []) as Array).size()
	ok(lots_total == 250, "lotes: 250 en el plan", str(lots_total))
	var solids_by_name := {}
	for s in ter.get("solids", []):
		solids_by_name[str(s.get("name", ""))] = s
	var camp_ids := {}
	for hc in camp.get("houses", []):
		var cid := str(hc["id"])
		if all_ids.has(cid):
			dup_ids += 1
		all_ids[cid] = true
		camp_ids[cid] = true
		total_houses += 1
	var districts_houses_ok := true
	var district_solids_ok := true
	var bad_detail := ""
	for dk in EXPECT:
		var ex0: Dictionary = EXPECT[dk]
		var d: Dictionary = dists.get(dk, {})
		var hs: Array = d.get("houses", [])
		var exp_hs: int = int(ex0["houses"])
		if hs.size() != exp_hs:
			districts_houses_ok = false
			bad_detail = "%s casas %d != %d" % [dk, hs.size(), exp_hs]
		for h in hs:
			var hid := str(h.get("id", ""))
			if hid == "" or all_ids.has(hid):
				dup_ids += 1
			all_ids[hid] = true
			total_houses += 1
			if str(h.get("district", "")) != dk:
				districts_houses_ok = false
				bad_detail = "%s distrito de %s" % [hid, dk]
			var sname := "casa_" + hid
			if not solids_by_name.has(sname):
				district_solids_ok = false
				bad_detail = sname + " ausente"
				continue
			var s: Dictionary = solids_by_name[sname]
			var r: Array = h.get("rect", [])
			if r.size() != 4 or str(s.get("kind", "")) != "casa":
				district_solids_ok = false
				bad_detail = sname + " rect/kind"
				continue
			if not _near(float(s["x"]), float(r[0]), 0.011) or not _near(float(s["z"]), float(r[1]), 0.011) or not _near(float(s["X"]), float(r[2]), 0.011) or not _near(float(s["Z"]), float(r[3]), 0.011):
				district_solids_ok = false
				bad_detail = sname + " huella"
			if not _near(float(s["top"]), float(h.get("floor_y", 0.0)) + float(h.get("top_y", 0.0)), 0.05) or float(s["y"]) >= float(s["top"]):
				district_solids_ok = false
				bad_detail = sname + " cota"
	ok(districts_houses_ok, "casas: reparto por distrito 30/40/40/30/20/20/20 = 200", bad_detail)
	ok(dup_ids == 0 and all_ids.size() == 250 and total_houses == 200 + 50, "casas: 250 lotes nuevos con ids unicos (+50 Campanas)", "%d ids / %d casas" % [all_ids.size(), total_houses])
	ok(district_solids_ok, "solidos: las 200 casas de los distritos tienen prisma casa_<id>", bad_detail)
	var lot_ids_ok := true
	for L in mand.get("lots", []):
		if not all_ids.has(str(L.get("id", ""))):
			lot_ids_ok = false
	ok(lot_ids_ok, "lotes: los 250 lotes del plan estan construidos")
	ok(int((mand.get("counts", {}) as Dictionary).get("fase_d_houses", -1)) == 200 and int((mand.get("counts", {}) as Dictionary).get("fase_d_districts", -1)) == 7 and int((mand.get("counts", {}) as Dictionary).get("fase_d_items", -1)) == 8, "counts: fase_d_houses 200 / districts 7 / items 8")
	var casa_solids := 0
	for s2 in ter.get("solids", []):
		if str(s2.get("kind", "")) == "casa":
			casa_solids += 1
	ok(casa_solids == 258, "solidos: 258 prismas de casa (200 distritos + 50 Campanas + 8 eje)", str(casa_solids))

	# ---- Eje principal ----
	var eje: Dictionary = fd.get("eje", {})
	var eh: Array = eje.get("houses", [])
	ok(eh.size() == 8, "eje: 8 casas chinas de sustitucion", str(eh.size()))
	var eje_ok := true
	var eje_bad := ""
	var eje_ids := {}
	var eje_wtot := 0
	var eje_wlit := 0
	var eje_tris_sum := 0
	for h2 in eh:
		var eid := str(h2.get("id", ""))
		if eid == "" or all_ids.has(eid) or eje_ids.has(eid):
			eje_ok = false
			eje_bad = eid + " id"
		eje_ids[eid] = true
		if int(h2.get("details", 0)) < 8 or int(h2.get("pots", 0)) < 3 or str(h2.get("palette", "")) == "" or str(h2.get("replaces", "")) == "":
			eje_ok = false
			eje_bad = eid + " detalles/macetas/paleta"
		eje_tris_sum += int(h2.get("tris", 0))
		eje_wtot += int(h2.get("windows_total", 0))
		eje_wlit += int(h2.get("windows_lit", 0))
		if int(h2.get("windows_lit", 0)) > int(h2.get("windows_total", 0)):
			eje_ok = false
			eje_bad = eid + " ventanas"
		var s3name := "plaza_casa_" + eid
		if not solids_by_name.has(s3name):
			eje_ok = false
			eje_bad = s3name + " ausente"
		else:
			var s3: Dictionary = solids_by_name[s3name]
			var r3: Array = h2.get("rect", [])
			if str(s3.get("kind", "")) != "casa" or r3.size() != 4 or not _near(float(s3["x"]), float(r3[0]), 0.011) or not _near(float(s3["X"]), float(r3[2]), 0.011):
				eje_ok = false
				eje_bad = s3name + " huella"
	ok(eje_ok, "eje: 8 casas con >=8 detalles, >=3 macetas, paleta, sustitucion y solido", eje_bad)
	ok(int(eje.get("details_min", 0)) >= 8 and int(eje.get("tris_houses", -1)) == eje_tris_sum and int(eje.get("tris", -1)) > eje_tris_sum, "eje: triangulos y detalles coherentes", "%s tris casas / %s total" % [str(eje.get("tris_houses", "")), str(eje.get("tris", ""))])
	ok(int(eje.get("trees", -1)) == 7 and int(eje.get("pots", -1)) == 24, "eje: 7 arboles y 24 macetas MultiMesh (3 por casa)", "%s / %s" % [str(eje.get("trees", "")), str(eje.get("pots", ""))])
	var eje_ratio := float(eje_wlit) / maxf(1.0, float(eje_wtot))
	var eje_man_ratio := float(eje.get("sum_lit", -1)) / maxf(1.0, float(eje.get("sum_windows", 0)))
	ok(eje_wtot > 0 and _near(eje_ratio, eje_man_ratio, 0.001) and eje_ratio >= 0.25 and eje_ratio <= 0.40, "eje: ventanas encendidas 25-40 %", "%d/%d" % [eje_wlit, eje_wtot])
	var alba: Dictionary = eje.get("alba", {})
	ok(int(alba.get("beds", 0)) == 4 and int(alba.get("ciruelos", 0)) == 2 and int(alba.get("faroles", 0)) == 4 and int(alba.get("bancos", 0)) == 2 and int(alba.get("inlays", 0)) == 6, "eje: Plaza de Alba con 4 parterres, 2 ciruelos, 4 faroles, 2 bancos y 6 solados", str(alba))
	var axis: Dictionary = eje.get("axis", {})
	ok(axis.has("leones") and axis.has("sauces") and axis.has("muelle_x") and axis.has("puente_landing") and axis.has("calle_mayor_ribera_m"), "eje: calle Mayor Ribera, muelle, leones y sauces", str(axis.keys()))

	# ---- Calidad e identidad por distrito ----
	for dk in EXPECT:
		var d2: Dictionary = dists.get(dk, {})
		var ex: Dictionary = EXPECT[dk]
		var hs2: Array = d2.get("houses", [])
		var conf := int(d2.get("contiguous_conflicts", -1))
		ok(conf == 0, "%s: 0 conflictos entre casas contiguas" % dk, str(conf))
		var det: Dictionary = d2.get("details", {})
		var det_ok := int(det.get("min", 0)) >= 8 and int(det.get("max", 99)) <= 11 and int(det.get("min_required", 0)) == 8
		var det_min_h := 99
		for h3 in hs2:
			det_min_h = mini(det_min_h, int(h3.get("details", 0)))
		det_ok = det_ok and det_min_h >= 8
		ok(det_ok, "%s: detalles 8-11 por casa (min 8)" % dk, "min %d max %s" % [det_min_h, str(det.get("max", ""))])
		var win: Dictionary = d2.get("windows", {})
		var wt := 0
		var wl := 0
		var win_ok := true
		for h4 in hs2:
			var hwt := int(h4.get("windows_total", 0))
			var hwl := int(h4.get("windows_lit", 0))
			wt += hwt
			wl += hwl
			if hwl < 0 or hwl > hwt:
				win_ok = false
		var ratio := float(wl) / maxf(1.0, float(wt))
		ok(win_ok and wt > 0 and ratio >= 0.25 and ratio <= 0.40 and _near(ratio, float(win.get("lit_ratio", -1.0)), 0.0002) and int(win.get("total", -1)) == wt and int(win.get("lit", -1)) == wl, "%s: ventanas encendidas 25-40 %%" % dk, "%d/%d = %.4f" % [wl, wt, ratio])
		var pots_d: Dictionary = d2.get("pots", {})
		var ptot := int(d2.get("pots_total", -1))
		var pot_ok := ptot == hs2.size() * 3 and int(pots_d.get("min_required", 0)) == 3 and int(pots_d.get("min", 0)) >= 3 and int(pots_d.get("max", 99)) <= 5
		var hpot_ok := true
		for h5 in hs2:
			if int(h5.get("pots", 0)) < 3:
				hpot_ok = false
		ok(pot_ok and hpot_ok, "%s: >= 3 macetas por casa (%d MultiMesh + jardinera)" % [dk, ptot], "total %d" % ptot)
		var tg: Dictionary = d2.get("tree_gaps", {})
		ok(float(tg.get("max_allowed_m", 0.0)) == 25.0 and float(tg.get("max_m", 999.0)) <= 25.0 and float(tg.get("min_inner_m", 0.0)) >= 10.0, "%s: huecos de arboles <= 25 m" % dk, "max %.2f / min %.2f" % [float(tg.get("max_m", 0.0)), float(tg.get("min_inner_m", 0.0))])
		var tbk: Dictionary = {}
		for k in d2.get("trees_by_kind", {}):
			tbk[str(k)] = int(d2["trees_by_kind"][k])
		var exp_trees: Dictionary = ex["trees"]
		var trees_ok := tbk.size() == exp_trees.size()
		var tree_sum := 0
		for kt in tbk:
			tree_sum += int(tbk[kt])
		for k2 in exp_trees:
			if int(tbk.get(k2, -1)) != int(exp_trees[k2]):
				trees_ok = false
		trees_ok = trees_ok and tree_sum == int(d2.get("trees_total", -1)) and (d2.get("trees", []) as Array).size() == tree_sum
		ok(trees_ok, "%s: identidad de arboles %s" % [dk, str(exp_trees)], str(tbk))
		var st2: Dictionary = d2.get("street", {})
		var rng: Array = st2.get("range_m", [])
		var mpp := float(st2.get("m_per_prop", 0.0))
		ok(st2.get("streets", []).size() > 0 and int(st2.get("props", -1)) == int(d2.get("street_props_total", -2)) and int(d2.get("street_props_total", 0)) > 0 and mpp >= 3.0 and mpp <= 4.0 and rng.size() == 2 and float(rng[0]) >= 3.0 and float(rng[1]) <= 4.0, "%s: props de calle 1 cada 3-4 m" % dk, "%.3f m/prop rango %s" % [mpp, str(rng)])
		var ext: Dictionary = d2.get("extras", {})
		var ext_ok := true
		var ext_bad := ""
		for k3 in ex["extras"]:
			var want = ex["extras"][k3]
			if not ext.has(k3):
				ext_ok = false
				ext_bad = k3 + " ausente"
				continue
			if typeof(want) == TYPE_BOOL:
				if bool(ext[k3]) != bool(want):
					ext_ok = false
					ext_bad = k3
			elif absf(float(ext[k3]) - float(want)) > 0.001:
				ext_ok = false
				ext_bad = "%s=%s (esperado %s)" % [k3, str(ext[k3]), str(want)]
		if dk == "mercado":
			ext_ok = ext_ok and ext.has("pozo") and str(ext.get("plaza", "")) == "plaza_mercado"
		if dk == "colina":
			ext_ok = ext_ok and int(ext.get("props_plaza", 0)) == 3
		ok(ext_ok, "%s: extras y decoracion propios del barrio" % dk, ext_bad)
		var pal_ok := true
		var pal_seen := {}
		for h6 in hs2:
			var p := str(h6.get("palette", ""))
			pal_seen[p] = true
			if not (ex["palettes"] as Array).has(p):
				pal_ok = false
		ok(pal_ok and pal_seen.size() >= 2, "%s: paleta propia del barrio" % dk, str(pal_seen.keys()))
		ok(int(d2.get("tris", 0)) > 0, "%s: triangulos de casas > 0" % dk, str(int(d2.get("tris", 0))))

	# ---- Vegetacion y colecciones globales ----
	var ter_trees: Array = ter.get("trees", [])
	var ter_pots: Array = ter.get("pots", [])
	var kinds_count := {}
	var trees_in_bounds := true
	for tr in ter_trees:
		var tk := str(tr.get("kind", ""))
		kinds_count[tk] = int(kinds_count.get(tk, 0)) + 1
		if not TREE_KINDS.has(tk):
			trees_in_bounds = false
		var tx := float(tr.get("x", 0.0))
		var tz := float(tr.get("z", 0.0))
		if tx < -150.0 or tx > 150.0 or tz < -286.0 or tz > 14.0:
			trees_in_bounds = false
	ok(ter_trees.size() == 327 and int((mand.get("counts", {}) as Dictionary).get("trees", -1)) == 327 and trees_in_bounds and kinds_count.size() == TREE_KINDS.size(), "vegetacion: 327 arboles en 9 especies dentro de la ciudad", str(kinds_count))
	var tagged := 0
	for p2 in ter_pots:
		if p2.has("lot"):
			tagged += 1
			if not all_ids.has(str(p2["lot"])):
				tagged = -9999
	ok(ter_pots.size() == 869 and tagged == 750 and int((mand.get("counts", {}) as Dictionary).get("pots", -1)) == 869, "macetas: 869 totales, 750 MultiMesh etiquetadas por lote", "%d / %d" % [ter_pots.size(), tagged])
	ok((ter.get("lights", []) as Array).size() == 14 and (ter.get("spawns", []) as Array).size() == 10, "terreno: 14 luces reales y 10 apariciones preservadas")
	var mesh_count := 0
	for kind in TREE_KINDS:
		if ResourceLoader.exists("res://city/meshes/arbol_%s.res" % kind):
			mesh_count += 1
	ok(mesh_count == 9 and ResourceLoader.exists("res://city/meshes/maceta.res") and ResourceLoader.exists("res://city/samples.tscn"), "recursos: 9 mallas de arbol, maceta y muestras", str(mesh_count))

	# ---- Escena ----
	var packed = ResourceLoader.load("res://city/city.tscn")
	ok(packed != null and packed is PackedScene, "escena: city.tscn carga headless")
	if packed != null and packed is PackedScene:
		var root := (packed as PackedScene).instantiate()
		var st := {"nodes": 0, "mesh": 0, "ext": 0, "mm": 0, "mm_ok": 0, "occ": 0, "omni": 0, "sb": 0, "cs": 0, "scripts": 0, "sun": 0, "we": 0, "shadow_dist": 0.0}
		_walk(root, st)
		var bud: Dictionary = mand.get("budgets", {})
		ok(str(root.name) == "ValdoriaRehecha", "escena: raiz ValdoriaRehecha", str(root.name))
		ok(int(st["nodes"]) == int(scn.get("nodes", -1)) and int(st["nodes"]) <= 14000, "escena: nodos coinciden y <= 14000", str(int(st["nodes"])))
		ok(int(st["mesh"]) == 100 and int(st["ext"]) == 100, "escena: 100 mallas de bloque externas", "%d/%d" % [int(st["mesh"]), int(st["ext"])])
		ok(int(st["mm"]) == int(scn.get("multimeshes", -1)) and int(st["mm_ok"]) == int(st["mm"]), "escena: MultiMesh con buffer guardado", "%d" % int(st["mm"]))
		ok(int(st["occ"]) == 100 and int(st["omni"]) == 14 and int(st["sb"]) == 100, "escena: 100 ocluidores, 14 luces, 100 cuerpos estaticos", "%d/%d/%d" % [int(st["occ"]), int(st["omni"]), int(st["sb"])])
		ok(int(st["cs"]) == int(scn.get("collision_shapes", -1)) and int(st["cs"]) > 400, "escena: formas de colision coinciden con el manifiesto", str(int(st["cs"])))
		ok(int(st["scripts"]) == 0 and int(st["sun"]) == 1 and int(st["we"]) == 1, "escena: sin scripts, 1 sol y 1 entorno", "%d/%d/%d" % [int(st["scripts"]), int(st["sun"]), int(st["we"])])
		ok(float(st["shadow_dist"]) > 0.0 and float(st["shadow_dist"]) <= 20.0, "escena: distancia de sombra solar <= 20 m", "%.1f" % float(st["shadow_dist"]))
		var tris_fd := int(scn.get("triangles", -1))
		var tri_budget := int(bud.get("triangles_walk", 750000))
		ok(tris_fd == 632824 and tris_fd <= tri_budget, "escena: triangulos de bloques %d <= %d" % [tris_fd, tri_budget], str(tris_fd))
		root.free()
	var budg_ok := int(cfgd.get("budgets", {}).get("triangles_walk", 0)) == 750000 and int(cfgd.get("budgets", {}).get("triangles_peak", 0)) == 1000000 and int(cfgd.get("budgets", {}).get("triangles_aerial", 0)) == 1200000
	ok(budg_ok, "presupuestos: 750k a pie / 1M pico / 1,2M aerea")

	# ---- Preservacion ----
	var world_text := FileAccess.get_file_as_string("res://world.json")
	var data_text := FileAccess.get_file_as_string("res://data.json")
	ok(Plan.sha256_text(world_text) == WORLD_SHA, "world.json sin cambios")
	ok(Plan.sha256_text(data_text) == DATA_SHA, "data.json sin cambios")
	var camp_ok := int(camp.get("trees_total", -1)) == 111 and int(camp.get("pots_total", -1)) == 177 and int(camp.get("street_props_total", -1)) == 376 and (camp.get("houses", []) as Array).size() == 50
	ok(camp_ok, "Campanas: 50 casas, 376 props, 111 arboles y 177 macetas se conservan")

	print("test_fase_d: PASS %d / FAIL %d" % [passed, failed])
	quit(0 if failed == 0 else 1)
