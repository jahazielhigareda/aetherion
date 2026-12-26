extends SceneTree
# Prueba de la Fase B de Valdoria rehecha: config, manifiesto, reparto, terreno y escenas.

const Plan = preload("res://_city_plan.gd")
const Terrain = preload("res://_city_terrain.gd")

var n_pass := 0
var n_fail := 0
var fails: Array = []


func ok(cond: bool, name: String, detail := "") -> void:
	if cond:
		n_pass += 1
	else:
		n_fail += 1
		fails.append(name + ((" :: " + detail) if detail != "" else ""))
		printerr("FAIL " + name + ((" :: " + detail) if detail != "" else ""))


func _init() -> void:
	run()
	print("test_city_gen: PASS %d / FAIL %d" % [n_pass, n_fail])
	if n_fail > 0:
		for f in fails:
			print("  FALLO: " + str(f))
	quit(0 if n_fail == 0 else 1)


func rects_overlap(a: Array, b: Array) -> float:
	var x0: float = maxf(float(a[0]), float(b[0]))
	var z0: float = maxf(float(a[1]), float(b[1]))
	var x1: float = minf(float(a[2]), float(b[2]))
	var z1: float = minf(float(a[3]), float(b[3]))
	if x1 <= x0 or z1 <= z0:
		return 0.0
	return (x1 - x0) * (z1 - z0)


func in_rect(r: Array, x: float, z: float) -> bool:
	return x >= float(r[0]) - 0.0001 and x <= float(r[2]) + 0.0001 and z >= float(r[1]) - 0.0001 and z <= float(r[3]) + 0.0001


func run() -> void:
	# ---------------- Config ----------------
	var cfg_text := FileAccess.get_file_as_string("res://city_config.json")
	ok(not cfg_text.is_empty(), "config: existe game/city_config.json")
	if cfg_text.is_empty():
		return
	var cfg = JSON.parse_string(cfg_text)
	ok(typeof(cfg) == TYPE_DICTIONARY, "config: JSON valido")
	if typeof(cfg) != TYPE_DICTIONARY:
		return
	ok(int(cfg.get("seed", 0)) == 20261225, "config: semilla 20261225", str(cfg.get("seed")))
	var city: Dictionary = cfg.get("city", {})
	ok(float(city.get("x0", 0)) == -150.0 and float(city.get("x1", 0)) == 150.0, "config: ciudad x -150..150")
	ok(float(city.get("z0", 0)) == -286.0 and float(city.get("z1", 0)) == 14.0, "config: ciudad z -286..14")
	ok(int(city.get("block_cols", 0)) == 10 and int(city.get("block_rows", 0)) == 10 and float(city.get("block_size", 0)) == 32.0, "config: bloques 10x10 de 32 m")
	var types: Array = cfg.get("types", [])
	ok(types.size() == 5, "config: 5 tipos", str(types.size()))
	var all_var := true
	for t in types:
		var vs: Array = t.get("variants", [])
		if vs.size() != 10:
			all_var = false
		var seen := {}
		for v in vs:
			if str(v.get("roof", "")) == "":
				all_var = false
			seen[int(v.get("variant", 0))] = true
		if seen.size() != 10:
			all_var = false
	ok(all_var, "config: 5 tipos x 10 variantes con tejado")
	ok((cfg.get("palettes", []) as Array).size() == 10, "config: 10 paletas")
	ok((cfg.get("states", []) as Array).size() == 5, "config: 5 estados")
	ok((cfg.get("details", []) as Array).size() == 16, "config: 16 detalles")
	ok((cfg.get("terraces", []) as Array).size() == 10, "config: 10 terrazas")
	ok((cfg.get("stairs", []) as Array).size() == 25, "config: 25 escaleras", str((cfg.get("stairs", []) as Array).size()))
	ok((cfg.get("ramps", []) as Array).size() == 14, "config: 14 rampas", str((cfg.get("ramps", []) as Array).size()))
	ok((cfg.get("bridges", []) as Array).size() == 5, "config: 5 puentes")
	ok((cfg.get("gates", []) as Array).size() == 5, "config: 5 puertas")
	ok((cfg.get("preserved_spawns", []) as Array).size() == 10, "config: 10 apariciones preservadas")
	var core: Array = cfg.get("preserved", {}).get("rect", [-14, -25, 14, 14])
	ok(float(core[0]) == -14.0 and float(core[1]) == -25.0 and float(core[2]) == 14.0 and float(core[3]) == 14.0, "config: casco preservado x[-14,14] z[-25,14]")
	var expected_terraces := {"muelle_sur": 0.0, "viejo": 1.0, "ribera": 0.0, "mercado": 3.6, "oficios": 4.6, "campanas_baja": 7.6, "campanas_alta": 9.2, "colina_1": 12.5, "colina_2": 15.0, "colina_3": 18.0}
	var tmap := {}
	for t in cfg.get("terraces", []):
		tmap[str(t["id"])] = float(t["y"])
	var tok := tmap.size() == expected_terraces.size()
	for k in expected_terraces:
		if not tmap.has(k) or absf(float(tmap[k]) - float(expected_terraces[k])) > 0.001:
			tok = false
	ok(tok, "terrazas: 10 cotas correctas", str(tmap))
	var canal: Dictionary = cfg.get("canal", {})
	ok(absf(float(canal.get("water_y", 0)) + 1.1) < 0.001 and absf(float(canal.get("bed_y", 0)) + 1.6) < 0.001, "canal: agua -1.1 cama -1.6")

	# ---------------- Manifiesto y hashes ----------------
	var man_text := FileAccess.get_file_as_string("res://city_meta.json")
	ok(not man_text.is_empty(), "manifiesto: existe game/city_meta.json")
	if man_text.is_empty():
		return
	var man = JSON.parse_string(man_text)
	ok(typeof(man) == TYPE_DICTIONARY, "manifiesto: JSON valido")
	if typeof(man) != TYPE_DICTIONARY:
		return
	var man_hash := str(man.get("manifest_sha256", ""))
	var sin_hash: Dictionary = (man as Dictionary).duplicate(true)
	sin_hash.erase("manifest_sha256")
	var calc_hash := Plan.sha256_text(Plan.canonical(sin_hash))
	ok(man_hash.length() == 64 and man_hash == calc_hash, "manifiesto: manifest_sha256 valido", "%s vs %s" % [man_hash, calc_hash])
	ok(str(man.get("source_sha256", "")) == Plan.sha256_text(cfg_text), "manifiesto: source_sha256 = SHA-256 de city_config.json")
	ok(int(man.get("seed", 0)) == 20261225, "manifiesto: semilla 20261225")
	var counts: Dictionary = man.get("counts", {})
	ok(int(counts.get("lots", 0)) == 250, "manifiesto: 250 lotes", str(counts.get("lots")))
	ok(int(counts.get("variants_used", 0)) == 50 and int(counts.get("variants_defined", 0)) == 50, "manifiesto: 50 variantes usadas y definidas")
	ok(int(counts.get("conflicts", -1)) == 0, "manifiesto: 0 conflictos anti-repeticion")

	# ---------------- Lotes ----------------
	var lots: Array = man.get("lots", [])
	ok(lots.size() == 250, "lotes: 250 entradas")
	var expected_districts := {"puerta_sur": 30, "viejo": 20, "ribera": 30, "mercado": 40, "oficios": 40, "campanas": 50, "colina": 20, "murallas": 20}
	var by_district := {}
	var by_type := {}
	var by_combo_tv := {}
	var palette_ids := {}
	for p in cfg.get("palettes", []):
		palette_ids[str(p["id"])] = true
	var state_ids := {}
	for s in cfg.get("states", []):
		state_ids[str(s)] = true
	var detail_ids := {}
	for d in cfg.get("details", []):
		detail_ids[str(d)] = true
	var rows_by_id := {}
	for r in cfg.get("rows", []):
		rows_by_id[str(r["id"])] = r
	var dmin := int(cfg.get("rules", {}).get("details_min", 8))
	var dmax := int(cfg.get("rules", {}).get("details_max", 11))
	var k_nb := int(cfg.get("rules", {}).get("anti_repetition_neighbors", 8))
	var ids_seen := {}
	var lots_ok_fields := true
	var lots_in_bounds := true
	var lots_core := true
	var lots_streets := true
	var lots_slopes := true
	var lots_canal := true
	var lots_details := true
	var lots_palette := true
	var lots_door := true
	var lots_types := true
	var bad_detail := ""
	var streets: Array = cfg.get("streets", [])
	var slopes_cfg: Array = []
	for r in cfg.get("ramps", []):
		slopes_cfg.append([float(r["x0"]), float(r["z0"]), float(r["x1"]), float(r["z1"])])
	for s in cfg.get("stairs", []):
		slopes_cfg.append([float(s["x0"]), float(s["z0"]), float(s["x1"]), float(s["z1"])])
	var plaza_rects: Array = []
	for p in cfg.get("plazas", []):
		plaza_rects.append([float(p["x0"]), float(p["z0"]), float(p["x1"]), float(p["z1"])])
	for lot in lots:
		var l: Dictionary = lot
		var id := str(l.get("id", ""))
		ids_seen[id] = true
		var d := str(l.get("district", ""))
		by_district[d] = int(by_district.get(d, 0)) + 1
		var ty := int(l.get("type", 0))
		by_type[ty] = int(by_type.get(ty, 0)) + 1
		var key := "%d_%d" % [ty, int(l.get("variant", 0))]
		by_combo_tv[key] = int(by_combo_tv.get(key, 0)) + 1
		for f in ["id", "district", "row", "center", "size", "facing", "floor_y", "rect", "door", "type", "variant", "type_name", "variant_name", "storeys", "bays", "roof", "palette", "state", "details", "traits"]:
			if not l.has(f):
				lots_ok_fields = false
		var rect: Array = l["rect"]
		var fr := float(l.get("facing", 0))
		if not (ty >= 1 and ty <= 5 and int(l["variant"]) >= 1 and int(l["variant"]) <= 10 and (fr == 0.0 or fr == 2.0 or fr == 4.0 or fr == 6.0)):
			lots_types = false
		# Dentro de la ciudad.
		if float(rect[0]) < -150.0 or float(rect[1]) < -286.0 or float(rect[2]) > 150.0 or float(rect[3]) > 14.0:
			lots_in_bounds = false
		# Fuera del casco preservado.
		if rects_overlap(rect, core) > 0.001:
			lots_core = false
		# Sin solapar calles, plazas, escaleras ni rampas.
		for st in streets:
			if rects_overlap(rect, [float(st["x0"]), float(st["z0"]), float(st["x1"]), float(st["z1"])]) > 0.02:
				lots_streets = false
		for pz in plaza_rects:
			if rects_overlap(rect, pz) > 0.02:
				lots_streets = false
		for sl in slopes_cfg:
			if rects_overlap(rect, sl) > 0.02:
				lots_slopes = false
		# Sin solapar el canal.
		if rects_overlap(rect, [float(canal.get("x0", -150)), float(canal.get("z0", -37)), float(canal.get("x1", 150)), float(canal.get("z1", -29))]) > 0.001:
			lots_canal = false
		# Detalles distintos y validos.
		var det: Array = l.get("details", [])
		var dset := {}
		for dn in det:
			dset[str(dn)] = true
			if not detail_ids.has(str(dn)):
				bad_detail = str(dn)
		if det.size() < dmin or det.size() > dmax or dset.size() != det.size():
			lots_details = false
		# Paleta y estado validos y paleta del barrio.
		var did := str(l["district"])
		var dcfg := Plan.district_of(cfg, did)
		if not palette_ids.has(str(l["palette"])) or not (dcfg.get("palettes", []) as Array).has(str(l["palette"])) or not state_ids.has(str(l["state"])):
			lots_palette = false
		# Puerta en el borde de la huella (hacia el frente) y dentro de la ciudad.
		var door: Array = l["door"]
		var dx := float(door[0])
		var dz := float(door[1])
		var infl := [float(rect[0]) - 0.6, float(rect[1]) - 0.6, float(rect[2]) + 0.6, float(rect[3]) + 0.6]
		var on_edge := absf(dx - float(rect[0])) <= 0.6 or absf(dx - float(rect[2])) <= 0.6 or absf(dz - float(rect[1])) <= 0.6 or absf(dz - float(rect[3])) <= 0.6
		if not in_rect(infl, dx, dz) or not on_edge or dx < -150.0 or dx > 150.0 or dz < -286.0 or dz > 14.0:
			lots_door = false
		# Cota del lote = cota de la terraza donde esta su centro.
		var t := Terrain.terrace_at(cfg, float(l["center"][0]), float(l["center"][1]))
		if t.is_empty() or absf(float(t["y"]) - float(l["floor_y"])) > 0.01:
			lots_door = false
		# La fila debe existir en config y coincidir con el barrio.
		var row = rows_by_id.get(str(l.get("row", "")), null)
		if row == null or str(row.get("district", "")) != did:
			lots_ok_fields = false
	ok(ids_seen.size() == 250, "lotes: ids unicos")
	ok(lots_ok_fields, "lotes: campos e hileras validos")
	ok(lots_types, "lotes: tipos 1..5, variantes 1..10 y facing valido")
	ok(lots_in_bounds, "lotes: huellas dentro de la ciudad")
	ok(lots_core, "lotes: ninguna huella sobre el casco preservado")
	ok(lots_streets, "lotes: ninguna huella sobre calles ni plazas")
	ok(lots_slopes, "lotes: ninguna huella sobre escaleras ni rampas")
	ok(lots_canal, "lotes: ninguna huella sobre el canal")
	ok(lots_details, "lotes: 8..11 detalles distintos y validos", bad_detail)
	ok(lots_palette, "lotes: paleta del barrio y estado validos")
	ok(lots_door, "lotes: puerta en el borde y cota de terraza correcta")
	var dist_ok := by_district.size() == expected_districts.size()
	for k in expected_districts:
		if int(by_district.get(k, -1)) != int(expected_districts[k]):
			dist_ok = false
	ok(dist_ok, "lotes: reparto exacto por barrio", str(by_district))
	var type_ok := by_type.size() == 5
	for t in range(1, 6):
		if int(by_type.get(t, 0)) != 50:
			type_ok = false
	ok(type_ok, "lotes: 50 casas por tipo", str(by_type))
	ok(by_combo_tv.size() == 50, "lotes: las 50 combinaciones tipo x variante tienen casa", str(by_combo_tv.size()))
	# Consistencia con counts del manifiesto.
	var pd_man: Dictionary = counts.get("per_district", {})
	var pd_ok := true
	for k in expected_districts:
		if int(pd_man.get(k, -1)) != int(expected_districts[k]):
			pd_ok = false
	ok(pd_ok, "manifiesto: per_district coincide", str(pd_man))
	# Anti-repeticion contra 8 vecinas mas cercanas.
	var combos: Array = []
	for lot in lots:
		combos.append(Plan.combo_of(lot))
	var conflicts := 0
	var conflict_detail := ""
	for i in range(lots.size()):
		var nbs := Plan.nearest_indices(lots, i, k_nb)
		for j in nbs:
			if combos[i] == combos[int(j)]:
				conflicts += 1
				if conflict_detail == "":
					conflict_detail = "%s ~ %s" % [str(lots[i]["id"]), str(lots[int(j)]["id"])]
				break
	ok(conflicts == 0, "lotes: sin combinacion repetida entre las 8 vecinas mas cercanas", "%d conflictos %s" % [conflicts, conflict_detail])
	# Variantes del manifiesto.
	var variants: Array = man.get("variants", [])
	ok(variants.size() == 50, "variantes: 50 entradas en manifiesto")
	var vok := true
	var seen_tv := {}
	for v in variants:
		var vd: Dictionary = v
		var k := "%d_%d" % [int(vd["type"]), int(vd["variant"])]
		seen_tv[k] = true
		if int(vd.get("tris", 0)) <= 0 or int(vd.get("details", 0)) < dmin:
			vok = false
	ok(vok and seen_tv.size() == 50, "variantes: todas con triangulos y >= %d detalles" % dmin)

	# ---------------- Terreno en el manifiesto ----------------
	var ter: Dictionary = man.get("terrain", {})
	var floors: Array = ter.get("floors", [])
	var land: Array = ter.get("land_floors", [])
	var slopes: Array = ter.get("slopes", [])
	ok(land.size() > 0, "terreno: suelos de terraza presentes", str(land.size()))
	# Suelos: cada uno en su terraza y sin invadir casco ni canal.
	var land_ok := true
	for lf in land:
		var r := [float(lf["x0"]), float(lf["z0"]), float(lf["x1"]), float(lf["z1"])]
		var ty := float(tmap.get(str(lf["terrace"]), -999.0))
		if absf(float(lf["y"]) - ty) > 0.001 or rects_overlap(r, core) > 0.001 or rects_overlap(r, [float(canal["x0"]), float(canal["z0"]), float(canal["x1"]), float(canal["z1"])]) > 0.001:
			land_ok = false
	ok(land_ok, "terreno: suelos con cota de terraza, fuera de casco y canal")
	# Escaleras y rampas: todas presentes y con hueco en el suelo.
	var slope_ids := {}
	for s in slopes:
		slope_ids[str(s["id"])] = s
	var slopes_ok := slopes.size() == 39
	var holes_ok := true
	for s in slopes:
		var cx: float = (float(s["x0"]) + float(s["x1"])) * 0.5
		var cz: float = (float(s["z0"]) + float(s["z1"])) * 0.5
		for lf in land:
			if cx >= float(lf["x0"]) and cx <= float(lf["x1"]) and cz >= float(lf["z0"]) and cz <= float(lf["z1"]):
				holes_ok = false
	ok(slopes_ok, "terreno: 25 escaleras + 14 rampas en slopes", str(slopes.size()))
	ok(holes_ok, "terreno: cada escalera/rampa tiene hueco en el suelo")
	# Cada escalera/rampa del config coincide y une las cotas de sus terrazas.
	var cfg_match := true
	var cfg_detail := ""
	for group in [["stairs", "stairs"], ["ramps", "ramp"]]:
		for c in cfg.get(group[0], []):
			var sid := str(c["id"])
			if not slope_ids.has(sid):
				cfg_match = false
				cfg_detail = "falta " + sid
				continue
			var s: Dictionary = slope_ids[sid]
			if str(s.get("kind", "")) != str(group[1]) or absf(float(s["y0"]) - float(c["y0"])) > 0.001 or absf(float(s["y1"]) - float(c["y1"])) > 0.001:
				cfg_match = false
				cfg_detail = "cota " + sid
			var axis := str(c["axis"])
			var lx: float = (float(c["x0"]) + float(c["x1"])) * 0.5
			var lz: float = (float(c["z0"]) + float(c["z1"])) * 0.5
			var lo_pt := Vector2(lx, lz)
			var hi_pt := Vector2(lx, lz)
			if axis == "z":
				lo_pt.y = float(c["z0"]) - 0.6
				hi_pt.y = float(c["z1"]) + 0.6
			else:
				lo_pt.x = float(c["x0"]) - 0.6
				hi_pt.x = float(c["x1"]) + 0.6
			var t_lo := Terrain.terrace_at(cfg, lo_pt.x, lo_pt.y)
			var t_hi := Terrain.terrace_at(cfg, hi_pt.x, hi_pt.y)
			if not t_lo.is_empty() and absf(float(t_lo["y"]) - float(c["y0"])) > 0.01:
				cfg_match = false
				cfg_detail = "terraza inferior " + sid
			if not t_hi.is_empty() and absf(float(t_hi["y"]) - float(c["y1"])) > 0.01:
				cfg_match = false
				cfg_detail = "terraza superior " + sid
			if str(group[0]) == "stairs" and int(c.get("steps", 0)) <= 0:
				cfg_match = false
	ok(cfg_match, "terreno: escaleras y rampas coinciden con config y unen terrazas", cfg_detail)
	# Puentes: 5, con 2 tramos inclinados sobre el canal.
	var bridges: Array = ter.get("bridges", [])
	ok(bridges.size() == 5, "puentes: 5 en manifiesto")
	var bridge_ok := true
	var wood := 0
	var stone := 0
	for b in bridges:
		var bx := float(b["x"])
		var bw := float(b["width"])
		var z0 := float(b["z0"])
		var z1 := float(b["z1"])
		var rise := float(b.get("rise", 0.0))
		if z0 > float(canal["z0"]) + 0.01 or z1 < float(canal["z1"]) - 0.01 or bx - bw * 0.5 < float(canal["x0"]) or bx + bw * 0.5 > float(canal["x1"]):
			bridge_ok = false
		if str(b["kind"]) == "madera":
			wood += 1
		else:
			stone += 1
		var halves := 0
		for f in floors:
			if str(f.get("kind", "")) == "bridge" and (str(f["name"]) == str(b["id"]) + "_sur" or str(f["name"]) == str(b["id"]) + "_norte"):
				halves += 1
				var hi_end: float = maxf(float(f["y"]), float(f["end"]))
				if absf(hi_end - rise) > 0.001 or minf(float(f["y"]), float(f["end"])) != 0.0:
					bridge_ok = false
				if absf(float(f["x"]) - (bx - bw * 0.5)) > 0.001 or absf(float(f["X"]) - (bx + bw * 0.5)) > 0.001:
					bridge_ok = false
		if halves != 2:
			bridge_ok = false
	ok(bridge_ok and wood == 2 and stone == 3, "puentes: 3 de piedra + 2 de madera con 2 tramos y comba", "wood %d stone %d" % [wood, stone])
	# Ningun suelo sobre el canal.
	var canal_clear := true
	for f in floors:
		if str(f.get("type", "")) != "land":
			continue
		if rects_overlap([float(f["x"]), float(f["z"]), float(f["X"]), float(f["Z"])], [float(canal["x0"]), float(canal["z0"]), float(canal["x1"]), float(canal["z1"])]) > 0.001:
			canal_clear = false
	ok(canal_clear, "canal: ningun suelo de tierra sobre el agua")
	# Floors compatibles con preview.gd (claves minimas).
	var prev_ok := true
	for f in floors:
		for key in ["name", "x", "z", "X", "Z", "y", "type"]:
			if not (f as Dictionary).has(key):
				prev_ok = false
		if (f as Dictionary).has("axis") and not (f as Dictionary).has("end"):
			prev_ok = false
		if (float(f["X"]) < float(f["x"])) or (float(f["Z"]) < float(f["z"])):
			prev_ok = false
	ok(prev_ok, "floors: claves y orientacion compatibles con preview.gd", str(floors.size()))
	# Muros de contencion: presentes en cada salto y con huecos en escaleras/rampas.
	var rw: Array = ter.get("retaining_walls", [])
	ok(rw.size() >= 30, "muros: muros de contencion presentes", str(rw.size()))
	var rw_ok := true
	var boundaries := {}
	for w in rw:
		var wl: Dictionary = w
		boundaries[int(round(float(wl["boundary"]) * 10.0))] = true
		if float(wl["y_high"]) <= float(wl["y_low"]) + 0.01:
			rw_ok = false
		var rrect := [float(wl["x0"]), float(wl["z0"]), float(wl["x1"]), float(wl["z1"])]
		for sl in slopes_cfg:
			if rects_overlap(rrect, sl) > 0.01:
				rw_ok = false
	for bnd in [-258.0, -228.0, -192.0, -154.0, -118.0, -90.0, -60.0, -25.0]:
		if not boundaries.has(int(round(bnd * 10.0))):
			rw_ok = false
	ok(rw_ok, "muros: cada salto tiene muro y ninguno tapa escaleras/rampas")
	# Muralla perimetral y puertas.
	var pw: Array = ter.get("perimeter_walls", [])
	ok(pw.size() == 26, "muralla: 26 tramos perimetrales", str(pw.size()))
	var pw_ok := true
	var south_gap := true
	var north_gap := true
	var west_gap := true
	var east_gap := true
	var water_ok := true
	for w in pw:
		var side := str(w["side"])
		var r := [float(w["x0"]), float(w["z0"]), float(w["x1"]), float(w["z1"])]
		if side == "south" and rects_overlap(r, [-14.0, 13.0, 14.0, 15.0]) > 0.01:
			south_gap = false
		if side == "north" and rects_overlap(r, [-4.0, -287.0, 4.0, -285.0]) > 0.01:
			north_gap = false
		if side == "west" and rects_overlap(r, [-151.0, -82.0, -149.0, -74.0]) > 0.01:
			west_gap = false
		if side == "east" and rects_overlap(r, [149.0, -82.0, 151.0, -74.0]) > 0.01:
			east_gap = false
		if side in ["west", "east"] and rects_overlap(r, [-151.0, -37.0, 151.0, -29.0]) > 0.01:
			water_ok = false
		if float(w["y_high"]) - float(w["y_low"]) < 5.9:
			pw_ok = false
	ok(pw_ok and south_gap and north_gap and west_gap and east_gap, "muralla: 6 m de alto y huecos en Puerta Sur, Norte, Este y Oeste")
	ok(water_ok, "muralla: paso de agua libre en el canal")
	var gates: Array = ter.get("gates", [])
	ok(gates.size() == 5, "puertas: 5 puertas en manifiesto")
	# Solidos.
	var solids: Array = ter.get("solids", [])
	ok(solids.size() >= 150, "solidos: presentes", str(solids.size()))
	var sol_ok := true
	var sol_names := {}
	for s in solids:
		var sl: Dictionary = s
		var nm := str(sl["name"])
		if sol_names.has(nm):
			sol_ok = false
		sol_names[nm] = true
		if float(sl["top"]) <= float(sl["y"]) + 0.01:
			sol_ok = false
		if float(sl["x"]) < -152.0 or float(sl["X"]) > 152.0 or float(sl["z"]) < -289.0 or float(sl["Z"]) > 16.0:
			sol_ok = false
		if float(sl["X"]) < float(sl["x"]) or float(sl["Z"]) < float(sl["z"]):
			sol_ok = false
	ok(sol_ok, "solidos: nombres unicos, cotas y limites validos")
	# Apariciones preservadas: las 10, y fuera de solidos las que caen dentro de la ciudad.
	var spawns: Array = ter.get("spawns", [])
	ok(spawns.size() == 10, "apariciones: 10 preservadas")
	var sp_ok := true
	for sp in spawns:
		var sx := float(sp["x"])
		var sz := float(sp["z"])
		var sy := float(sp.get("y", 0.0))
		for s in solids:
			var sl2: Dictionary = s
			if sx >= float(sl2["x"]) - 0.05 and sx <= float(sl2["X"]) + 0.05 and sz >= float(sl2["z"]) - 0.05 and sz <= float(sl2["Z"]) + 0.05 and sy < float(sl2["top"]) - 0.05 and sy + 1.7 > float(sl2["y"]):
				sp_ok = false
	ok(sp_ok, "apariciones: ninguna dentro de un solido")
	# Luces, arboles, macetas, bloques.
	var lights: Array = ter.get("lights", [])
	ok(lights.size() <= 14 and lights.size() == 14, "luces: 14 OmniLight3D (presupuesto <= 14)", str(lights.size()))
	ok((ter.get("trees", []) as Array).size() > 30, "vegetacion: arboles presentes", str((ter.get("trees", []) as Array).size()))
	ok((ter.get("pots", []) as Array).size() > 30, "vegetacion: macetas presentes", str((ter.get("pots", []) as Array).size()))
	var bm: Array = ter.get("blocks", [])
	var bm_ok := bm.size() == 100
	for b in bm:
		if float(b["rect"][2]) <= float(b["rect"][0]) or float(b["rect"][3]) <= float(b["rect"][1]):
			bm_ok = false
		var pth := str(b["mesh"])
		if pth == "" or not FileAccess.file_exists(pth):
			bm_ok = false
		if int(b["tris"]) <= 0:
			bm_ok = false
	ok(bm_ok, "bloques: 100 bloques con malla externa y triangulos")
	# Ningun solido base del mundo antiguo ha sido tocado (world.json intacto se comprueba por hash esperado).
	var world_text := FileAccess.get_file_as_string("res://world.json")
	ok(Plan.sha256_text(world_text) == "7cd4dc67f63ca393b3e63ec8da1b0525cc5ecaa29820d7524f8bd7802edba392", "world.json sin cambios")

	# ---------------- Escena city.tscn ----------------
	ok(FileAccess.file_exists("res://city/city.tscn"), "escena: existe city.tscn")
	var packed = ResourceLoader.load("res://city/city.tscn", "PackedScene")
	ok(packed != null and packed is PackedScene, "escena: city.tscn carga como PackedScene")
	if packed is PackedScene:
		var root: Node = (packed as PackedScene).instantiate()
		var st := {"total": 0, "mesh": 0, "mm": 0, "occ": 0, "omni": 0, "sb": 0, "cs": 0, "scripts": 0, "sun": 0, "we": 0, "ext_mesh_ok": 0, "mm_ok": 0, "mesh_empty": 0}
		_walk(root, st)
		ok(st["total"] <= 14000, "escena: nodos totales <= 14000", str(st["total"]))
		ok(st["total"] == int((man.get("scene", {}) as Dictionary).get("nodes", -1)), "escena: nodos coinciden con manifiesto", "%d vs %s" % [st["total"], str((man.get("scene", {}) as Dictionary).get("nodes", -1))])
		ok(st["mesh"] == 100, "escena: 100 mallas de bloque", str(st["mesh"]))
		ok(st["ext_mesh_ok"] == 100, "escena: mallas externas en res://city/meshes/", str(st["ext_mesh_ok"]))
		ok(st["mesh_empty"] == 0, "escena: ninguna malla vacia")
		ok(st["mm"] > 0 and st["mm"] == int((man.get("scene", {}) as Dictionary).get("multimeshes", -1)) and st["mm_ok"] == st["mm"], "escena: MultiMesh de arboles y macetas con instancias", "%d/%d" % [st["mm_ok"], st["mm"]])
		ok(st["occ"] == 100, "escena: 100 ocluidores", str(st["occ"]))
		ok(st["omni"] == 14 and st["omni"] <= 14, "escena: 14 OmniLight3D", str(st["omni"]))
		ok(st["sb"] == 100 and st["cs"] > 0, "escena: 100 StaticBody3D con formas de colision", "%d bodies %d shapes" % [st["sb"], st["cs"]])
		ok(st["scripts"] == 0, "escena: sin scripts adjuntos", str(st["scripts"]))
		ok(st["sun"] == 1 and st["we"] == 1, "escena: 1 direccional + entorno")
		ok(str(root.name) == "ValdoriaRehecha", "escena: raiz ValdoriaRehecha")
		root.free()
	var city_txt := FileAccess.get_file_as_string("res://city/city.tscn")
	var mm_count := city_txt.count("type=\"MultiMesh\"")
	var buf_count := city_txt.count("buffer = PackedFloat32Array(")
	ok(mm_count > 0 and mm_count == buf_count, "escena: todos los MultiMesh guardan su buffer de instancias", "%d mm / %d buffers" % [mm_count, buf_count])
	var total_tris := int((man.get("scene", {}) as Dictionary).get("triangles", 0))
	ok(total_tris > 0 and total_tris <= 750000, "presupuesto: triangulos de relieve <= 750000", str(total_tris))

	# ---------------- Escena samples.tscn ----------------
	ok(FileAccess.file_exists("res://city/samples.tscn"), "muestras: existe samples.tscn")
	var spacked = ResourceLoader.load("res://city/samples.tscn", "PackedScene")
	ok(spacked != null and spacked is PackedScene, "muestras: samples.tscn carga como PackedScene")
	if spacked is PackedScene:
		var sroot: Node = (spacked as PackedScene).instantiate()
		var sm := {"total": 0, "mesh": 0, "label": 0, "cam": 0, "sun": 0, "tris": 0, "house_ok": 0}
		_walk_samples(sroot, sm)
		ok(sm["label"] == 5, "muestras: 5 etiquetas de tipo", str(sm["label"]))
		ok(sm["cam"] == 1 and sm["sun"] == 1, "muestras: camara y sol")
		ok(sm["house_ok"] == 5, "muestras: 5 casas (una por tipo) con triangulos", str(sm["house_ok"]))
		sroot.free()
	var samples: Array = man.get("samples", [])
	var sm_ok := samples.size() == 5
	var seen_t := {}
	for s in samples:
		var sd: Dictionary = s
		seen_t[int(sd["type"])] = true
		if int(sd.get("tris", 0)) <= 0 or int(sd.get("details", 0)) < dmin:
			sm_ok = false
		if not FileAccess.file_exists(str(sd.get("mesh", ""))):
			sm_ok = false
	ok(sm_ok and seen_t.size() == 5, "muestras: manifiesto con un ejemplo de cada tipo 1..5")


func _walk_samples(n: Node, st: Dictionary) -> void:
	st["total"] += 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if str(mi.name).begins_with("CasaTipo"):
			st["mesh"] += 1
			if mi.mesh != null and mi.mesh.get_surface_count() > 0:
				var tris := 0
				for s in mi.mesh.get_surface_count():
					tris += mi.mesh.surface_get_array_len(s) / 3
				st["tris"] += tris
				if tris > 0:
					st["house_ok"] += 1
	if n is Label3D:
		st["label"] += 1
	if n is Camera3D:
		st["cam"] += 1
	if n is DirectionalLight3D:
		st["sun"] += 1
	for c in n.get_children():
		_walk_samples(c, st)


func _walk(n: Node, st: Dictionary) -> void:
	st["total"] += 1
	if n.get_script() != null:
		st["scripts"] += 1
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		st["mesh"] += 1
		if mi.mesh != null:
			if str(mi.mesh.resource_path).begins_with("res://city/meshes/") and FileAccess.file_exists(str(mi.mesh.resource_path)):
				st["ext_mesh_ok"] += 1
			if mi.mesh.get_surface_count() == 0:
				st["mesh_empty"] += 1
	if n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		st["mm"] += 1
		if mmi.multimesh != null and mmi.multimesh.instance_count > 0 and mmi.multimesh.mesh != null:
			st["mm_ok"] += 1
	if n is OccluderInstance3D:
		var oc := n as OccluderInstance3D
		if oc.occluder != null:
			st["occ"] += 1
	if n is OmniLight3D:
		st["omni"] += 1
	if n is StaticBody3D:
		st["sb"] += 1
	if n is CollisionShape3D:
		st["cs"] += 1
	if n is DirectionalLight3D:
		st["sun"] += 1
	if n is WorldEnvironment:
		st["we"] += 1
	for c in n.get_children():
		_walk(c, st)
