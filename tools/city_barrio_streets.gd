extends RefCounted
# Calles del Barrio de las Campanas (Fase C): arboles cada 15-25 m, props cada 3-4 m,
# validacion de huecos y macetas en pies de escaleras y rampas.

const Terrain = preload("res://_city_terrain.gd")
const Monuments = preload("res://_city_barrio_monuments.gd")

const Z0 := -192.0
const Z1 := -118.0
const TREE_STEP := 20.0
const TREE_GAP_FILL := 24.5
const PROP_STEP := 3.4
const PROP_RATIO_MAX := 3.94
const PROP_RADIUS := {
	"bolardo": 0.22, "farol_piedra": 0.42, "farolillo": 0.28, "jardinera": 0.9, "banco": 0.95,
	"barril": 0.8, "rejilla": 0.5, "macetero": 0.45, "cesta": 0.78, "columna_avisos": 0.68,
	"carreta": 1.15, "poste_caballos": 1.0, "puesto": 1.5, "leon": 1.0, "incensario": 0.5,
	"estatua": 0.8, "pozo": 0.9,
}
const PROP_POOL := [
	"bolardo", "jardinera", "farol_piedra", "barril", "banco", "rejilla", "macetero", "cesta",
	"farolillo", "bolardo", "jardinera", "farol_piedra", "columna_avisos", "carreta", "poste_caballos",
	"puesto", "barril", "rejilla", "macetero", "banco", "bolardo", "jardinera", "farol_piedra",
	"bolardo", "cesta", "macetero",
]
const PROP_POOL_SMALL := ["bolardo", "macetero", "rejilla", "farolillo", "farol_piedra", "bolardo", "macetero"]
const FLOWERS := [Color("b89ad8"), Color("e0a5b8"), Color("e0b84a"), Color("e8d8a0"), Color("d94a3a")]
const CLOTHS := [Color("b45a3c"), Color("6b7fa8"), Color("c9a15a"), Color("7a9a6a")]


static func r2(v: float) -> float:
	return snappedf(v, 0.01)


static func street_len(sd: Dictionary) -> float:
	if str(sd["axis"]) == "x":
		return float(sd["x1"]) - float(sd["x0"])
	return float(sd["z1"]) - float(sd["z0"])


static func in_rect(r: Array, x: float, z: float, m := 0.0) -> bool:
	return x >= float(r[0]) - m and x <= float(r[2]) + m and z >= float(r[1]) - m and z <= float(r[3]) + m


static func prop_radius(kind: String) -> float:
	return float(PROP_RADIUS.get(kind, 0.5))


static func flat_floor(st: Dictionary, x: float, z: float, ey: float) -> bool:
	var floors: Array = st["model"]["floors"]
	var y = Terrain.mode_floor(floors, x, z)
	if is_nan(y) or absf(float(y) - ey) > 0.06:
		return false
	for off in [Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(0.4, -0.4), Vector2(-0.4, -0.4)]:
		var yy = Terrain.mode_floor(floors, x + off.x, z + off.y)
		if is_nan(yy) or absf(float(yy) - ey) > 0.08:
			return false
	return true


static func not_in_solid(st: Dictionary, x: float, z: float, y: float, pad: float) -> bool:
	for s in st["model"]["solids"]:
		if x >= float(s["x"]) - pad and x <= float(s["X"]) + pad and z >= float(s["z"]) - pad and z <= float(s["Z"]) + pad and float(s["top"]) > y + 0.22:
			return false
	return true


static func other_street_hit(st: Dictionary, x: float, z: float, own_id: String, margin: float) -> bool:
	var alias: Array = (st.get("street_alias", {}) as Dictionary).get(own_id, [])
	for st2 in st["cfg"].get("streets", []):
		var sid: String = str(st2["id"])
		if sid == own_id or alias.has(sid):
			continue
		if in_rect([float(st2["x0"]), float(st2["z0"]), float(st2["x1"]), float(st2["z1"])], x, z, margin):
			return true
	return false


static func gaps_of(ts: Array, length: float) -> Array:
	var out: Array = []
	if ts.is_empty():
		out.append([length, 0.0, length])
		return out
	var sorted_t: Array = ts.duplicate()
	sorted_t.sort()
	out.append([float(sorted_t[0]), 0.0, float(sorted_t[0])])
	for i in range(1, sorted_t.size()):
		out.append([float(sorted_t[i]) - float(sorted_t[i - 1]), float(sorted_t[i - 1]), float(sorted_t[i])])
	out.append([length - float(sorted_t[sorted_t.size() - 1]), float(sorted_t[sorted_t.size() - 1]), length])
	return out


# ---------------- arboles ----------------

static func tree_ok(st: Dictionary, x: float, z: float, ey: float, own_id: String) -> bool:
	if x < -144.6 or x > 144.6 or z < -191.6 or z > -118.45:
		return false
	if not flat_floor(st, x, z, ey):
		return false
	for r in st["slope_rects"]:
		if in_rect(r, x, z, 0.5):
			return false
	if other_street_hit(st, x, z, own_id, 0.5):
		return false
	if not not_in_solid(st, x, z, ey, 0.35):
		return false
	var p := Vector2(x, z)
	for h in st["houses"]:
		if in_rect(h["rect"], x, z, 0.1):
			return false
	for d in st["doors"]:
		if p.distance_to(d) < 2.2:
			return false
	for trec in st["model"]["trees"]:
		if p.distance_to(Vector2(float(trec["x"]), float(trec["z"]))) < 2.6:
			return false
	for trec2 in st["tree_list"]:
		if p.distance_to(Vector2(float(trec2["x"]), float(trec2["z"]))) < 2.6:
			return false
	return true


static func add_tree(st: Dictionary, x: float, z: float, y: float, kind: String, h: float) -> void:
	var col: Color = Terrain.TREE_COLORS.get(kind, Color("6f9550"))
	var trec := {"x": r2(x), "z": r2(z), "y": r2(y), "h": r2(h), "kind": kind, "color": col.to_html(false)}
	st["tree_list"].append(trec)
	var pb = st["pb"]
	st["blocks"][pb.bidx(x, z)]["trees"].append(trec)


static func find_tree_spot(st: Dictionary, sd: Dictionary, t_nom: float, side_bias: float) -> Dictionary:
	var length := street_len(sd)
	var off: float = float(sd["w"]) * 0.5 - 0.55
	var axis_x: bool = str(sd["axis"]) == "x"
	for off_t in [0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0, 8.0, -8.0]:
		var t: float = clampf(t_nom + float(off_t), 1.2, length - 1.2)
		for si in 2:
			var side: float = side_bias if si == 0 else -side_bias
			var x: float
			var z: float
			if axis_x:
				x = float(sd["x0"]) + t
				z = (float(sd["z0"]) + float(sd["z1"])) * 0.5 + side * off
			else:
				z = float(sd["z0"]) + t
				x = (float(sd["x0"]) + float(sd["x1"])) * 0.5 + side * off
			if tree_ok(st, x, z, float(sd["y"]), str(sd["id"])):
				return {"ok": true, "t": t, "x": x, "z": z}
	return {"ok": false}


static func _add_tree_rand(st: Dictionary, got: Dictionary, sd: Dictionary, rng: RandomNumberGenerator) -> void:
	var kind: String = "cerezo" if rng.randf() < 0.55 else "osmanthus"
	var h: float = 3.8 + rng.randf() * 1.0
	add_tree(st, float(got["x"]), float(got["z"]), float(sd["y"]), kind, h)


static func build_trees(st: Dictionary) -> void:
	var rng: RandomNumberGenerator = st["rng_tree"]
	var street_trees: Array = []
	var gap_max := 0.0
	for sd in st["streets"]:
		if not bool(sd.get("tree", true)):
			continue
		var length := street_len(sd)
		var n: int = maxi(1, int(round(length / TREE_STEP)))
		var ts: Array = []
		for k in range(n):
			var t_nom: float = (float(k) + 0.5) * length / float(n)
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var got := find_tree_spot(st, sd, t_nom, side)
			if bool(got["ok"]):
				ts.append(float(got["t"]))
				_add_tree_rand(st, got, sd, rng)
		ts.sort()
		var guard := 0
		while guard < 24:
			guard += 1
			var gs := gaps_of(ts, length)
			var worst := TREE_GAP_FILL
			var mid := -1.0
			for g in gs:
				if float(g[0]) > worst:
					worst = float(g[0])
					mid = (float(g[1]) + float(g[2])) * 0.5
			if mid < 0.0:
				break
			var need_side: float = -1.0 if (ts.size() % 2 == 0) else 1.0
			var got2 := find_tree_spot(st, sd, mid, need_side)
			if not bool(got2["ok"]):
				got2 = find_tree_spot(st, sd, mid + 2.6, need_side)
			if not bool(got2["ok"]):
				break
			ts.append(float(got2["t"]))
			ts.sort()
			_add_tree_rand(st, got2, sd, rng)
		var gsf := gaps_of(ts, length)
		var gmax := 0.0
		for g in gsf:
			gmax = maxf(gmax, float(g[0]))
		gap_max = maxf(gap_max, gmax)
		var tt: Array = []
		for tv in ts:
			tt.append(r2(float(tv)))
		street_trees.append({"id": str(sd["id"]), "length": r2(length), "count": ts.size(), "max_gap_m": r2(gmax), "trees_t": tt})
	# Plaza de las Campanas: cerezos y osmantos.
	for pt in [[18.8, -141.6, "cerezo", 4.4], [18.8, -124.4, "osmanthus", 4.0], [7.2, -126.2, "cerezo", 3.9],
			[7.2, -139.8, "osmanthus", 3.9], [-20.3, -124.2, "osmanthus", 3.8], [-20.3, -141.8, "cerezo", 4.0]]:
		if tree_ok(st, float(pt[0]), float(pt[1]), 7.6, ""):
			add_tree(st, float(pt[0]), float(pt[1]), 7.6, str(pt[2]), float(pt[3]))
	# Franja norte de la Calle de las Campanas Sur (junto al muro de contencion).
	var bi := 0
	for xb in range(-126, 127, 21):
		bi += 1
		var x := float(xb)
		if absf(x) < 9.0:
			continue
		var kind: String = "osmanthus" if bi % 2 == 0 else "cerezo"
		if tree_ok(st, x, -151.4, 7.6, ""):
			add_tree(st, x, -151.4, 7.6, kind, 3.9 + 0.2 * float(bi % 3))
		else:
			for dx in [-3.0, 3.0]:
				if tree_ok(st, x + dx, -151.4, 7.6, ""):
					add_tree(st, x + dx, -151.4, 7.6, kind, 4.0)
					break
	# Banda trasera de la terraza alta (detras de las casas sur).
	var ai := 0
	for xb2 in range(-123, 124, 21):
		ai += 1
		var x2 := float(xb2)
		if absf(x2) < 9.5:
			continue
		var kind2: String = "cerezo" if ai % 2 == 0 else "osmanthus"
		if tree_ok(st, x2, -159.2, 9.2, ""):
			add_tree(st, x2, -159.2, 9.2, kind2, 4.0 + 0.2 * float(ai % 3))
		else:
			for dx2 in [-3.0, 3.0]:
				if tree_ok(st, x2 + dx2, -159.2, 9.2, ""):
					add_tree(st, x2 + dx2, -159.2, 9.2, kind2, 4.1)
					break
	# Franja trasera norte (detras de las casas altas, junto al muro de colina_1).
	var ni := 0
	for xb3 in range(-123, 124, 21):
		ni += 1
		var x3 := float(xb3)
		if absf(x3) < 9.5 or (absf(x3) >= 21.0 and absf(x3) <= 28.0):
			continue
		var kind3: String = "osmanthus" if ni % 2 == 0 else "cerezo"
		if tree_ok(st, x3, -189.3, 9.2, ""):
			add_tree(st, x3, -189.3, 9.2, kind3, 4.0 + 0.2 * float(ni % 3))
		else:
			for dx3 in [-3.0, 3.0]:
				if tree_ok(st, x3 + dx3, -189.3, 9.2, ""):
					add_tree(st, x3 + dx3, -189.3, 9.2, kind3, 4.1)
					break
	# Explanada de la Calle Mayor alta: dos filas de arboles junto a las casas.
	for sx in [-1.0, 1.0]:
		var sxf: float = float(sx)
		for zz in [-190.0, -180.5, -169.5, -160.0]:
			if tree_ok(st, sxf * 13.6, float(zz), 9.2, ""):
				var kf: String = "cerezo" if (int(absf(float(zz)) * 10.0) % 2) == 0 else "osmanthus"
				add_tree(st, sxf * 13.6, float(zz), 9.2, kf, 4.1)
	st["street_trees"] = street_trees
	st["tree_gaps_max"] = gap_max


# ---------------- macetas ----------------

static func add_pot(st: Dictionary, x: float, z: float, y: float, flower := "b89ad8", lot_id := "") -> void:
	var rec := {"x": r2(x), "y": r2(y), "z": r2(z), "flower": flower}
	if lot_id != "":
		rec["lot"] = lot_id
	st["pot_list"].append(rec)
	var pb = st["pb"]
	st["blocks"][pb.bidx(x, z)]["pots"].append(rec)


# ---------------- props ----------------

static func prop_ok(st: Dictionary, x: float, z: float, y: float, radius: float, own_id: String) -> bool:
	if x < -144.4 or x > 144.4 or z < -191.5 or z > -118.35:
		return false
	if not flat_floor(st, x, z, y):
		return false
	for r in st["slope_rects"]:
		if in_rect(r, x, z, 0.3 + radius * 0.25):
			return false
	if other_street_hit(st, x, z, own_id, 0.3):
		return false
	if not not_in_solid(st, x, z, y, 0.22):
		return false
	var p := Vector2(x, z)
	for d in st["doors"]:
		if p.distance_to(d) < 1.15 + radius * 0.2:
			return false
	for trec in st["tree_list"]:
		if p.distance_to(Vector2(float(trec["x"]), float(trec["z"]))) < radius + 0.95:
			return false
	for po in st["pot_list"]:
		if p.distance_to(Vector2(float(po["x"]), float(po["z"]))) < radius + 0.3:
			return false
	for pr in st["prop_list"]:
		if p.distance_to(Vector2(float(pr["x"]), float(pr["z"]))) < radius + float(pr["radius"]) + 0.22:
			return false
	return true


static func find_prop_spot(st: Dictionary, sd: Dictionary, t_nom: float, side_bias: float, radius: float) -> Dictionary:
	var length := street_len(sd)
	var off: float = float(sd["w"]) * 0.5 - 0.38
	var axis_x: bool = str(sd["axis"]) == "x"
	for off_t in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4]:
		var t: float = clampf(t_nom + float(off_t), 0.8, length - 0.8)
		for si in 2:
			var side: float = side_bias if si == 0 else -side_bias
			var x: float
			var z: float
			if axis_x:
				x = float(sd["x0"]) + t
				z = (float(sd["z0"]) + float(sd["z1"])) * 0.5 + side * off
			else:
				z = float(sd["z0"]) + t
				x = (float(sd["x0"]) + float(sd["x1"])) * 0.5 + side * off
			if prop_ok(st, x, z, float(sd["y"]), radius, str(sd["id"])):
				return {"ok": true, "t": t, "x": x, "z": z}
	return {"ok": false}


static func draw_prop(st: Dictionary, kind: String, x: float, y: float, z: float, yaw: float, flower_idx := 0, cloth_idx := 0) -> void:
	var pb = st["pb"]
	var fi: int = (flower_idx + int(absf(x * 0.37 + z * 0.11) * 10.0)) % FLOWERS.size()
	var flower: Color = FLOWERS[fi]
	var cloth: Color = CLOTHS[abs(cloth_idx) % CLOTHS.size()]
	match kind:
		"bolardo":
			pb.bolardo(x, y, z)
		"farol_piedra":
			pb.farol_piedra(x, y, z)
		"farolillo":
			pb.farolillo_pie(x, y, z)
		"jardinera":
			pb.jardinera(x, y, z, yaw, flower)
		"banco":
			pb.banco(x, y, z, yaw)
		"barril":
			pb.barril(x, y, z, yaw)
		"rejilla":
			pb.rejilla(x, y, z, yaw)
		"macetero":
			pb.macetero(x, y, z)
		"cesta":
			pb.cesta(x, y, z, yaw)
		"columna_avisos":
			pb.columna_avisos(x, y, z, yaw)
		"carreta":
			pb.carreta(x, y, z, yaw)
		"poste_caballos":
			pb.poste_caballos(x, y, z, yaw)
		"puesto":
			pb.puesto(x, y, z, yaw, cloth)
		"leon":
			pb.leon(x, y, z, yaw)
		"incensario":
			pb.incensario(x, y, z)
		"estatua":
			pb.estatua(x, y, z, yaw)
		"pozo":
			Monuments.pozo(pb, x, y, z)


static func record_prop(st: Dictionary, kind: String, x: float, y: float, z: float, group: String, street_id: String, t_along: float, yaw: float) -> void:
	var rec := {
		"kind": kind, "x": r2(x), "y": r2(y), "z": r2(z), "group": group, "street": street_id,
		"t": r2(t_along), "yaw": r2(yaw), "radius": prop_radius(kind),
	}
	st["prop_list"].append(rec)
	if group == "street":
		st["street_props_total"] = int(st["street_props_total"]) + 1


static func place_street_prop(st: Dictionary, sd: Dictionary, k: int, t_nom: float, side: float, rng: RandomNumberGenerator) -> bool:
	var w: float = float(sd["w"])
	var pool: Array = PROP_POOL_SMALL if w < 3.0 else PROP_POOL
	var kind: String = str(pool[rng.randi_range(0, pool.size() - 1)])
	if kind == "puesto" and w < 5.0:
		kind = "cesta"
	var got := find_prop_spot(st, sd, t_nom, side, prop_radius(kind))
	if not bool(got["ok"]) and prop_radius(kind) > 0.5:
		kind = "bolardo" if k % 2 == 0 else "macetero"
		got = find_prop_spot(st, sd, t_nom, side, prop_radius(kind))
	if not bool(got["ok"]):
		kind = "rejilla"
		got = find_prop_spot(st, sd, t_nom, side, prop_radius(kind))
	if not bool(got["ok"]):
		return false
	var axis_x: bool = str(sd["axis"]) == "x"
	var yaw := 0.0
	if kind == "banco":
		if axis_x:
			yaw = 0.0 if side < 0.0 else PI
		else:
			yaw = PI * 0.5 if side < 0.0 else -PI * 0.5
	elif kind in ["jardinera", "carreta", "puesto", "columna_avisos", "poste_caballos", "rejilla", "barril", "cesta"]:
		yaw = 0.0 if axis_x else PI * 0.5
	draw_prop(st, kind, float(got["x"]), float(sd["y"]), float(got["z"]), yaw, k, int(rng.randi_range(0, CLOTHS.size() - 1)))
	record_prop(st, kind, float(got["x"]), float(sd["y"]), float(got["z"]), "street", str(sd["id"]), float(got["t"]), yaw)
	return true


static func build_street_props(st: Dictionary) -> void:
	var rng: RandomNumberGenerator = st["rng_props"]
	var total_len := 0.0
	var report: Array = []
	for sd in st["streets"]:
		var length := street_len(sd)
		total_len += length
		var n: int = maxi(1, int(round(length / PROP_STEP)))
		var step: float = length / float(n)
		var placed := 0
		for k in range(n):
			var t_nom: float = (float(k) + 0.5) * step
			var side: float = -1.0 if k % 2 == 0 else 1.0
			if place_street_prop(st, sd, k, t_nom, side, rng):
				placed += 1
		report.append({"id": str(sd["id"]), "length": r2(length), "props": placed, "step": r2(step)})
	st["street_length"] = total_len
	var guard := 0
	while guard < 90:
		guard += 1
		var props_now: int = int(st["street_props_total"])
		if total_len / maxf(1.0, float(props_now)) <= PROP_RATIO_MAX:
			break
		var added := false
		for sd in st["streets"]:
			var ts: Array = []
			for rec in st["prop_list"]:
				if str(rec["group"]) == "street" and str(rec["street"]) == str(sd["id"]):
					ts.append(float(rec["t"]))
			ts.sort()
			var gs := gaps_of(ts, street_len(sd))
			var bg := 0.0
			var bmid := -1.0
			for g in gs:
				if float(g[0]) > bg:
					bg = float(g[0])
					bmid = (float(g[1]) + float(g[2])) * 0.5
			if bg > 4.2 and bmid > 0.0:
				var kind := "bolardo" if guard % 2 == 0 else "rejilla"
				var side: float = 1.0 if guard % 2 == 0 else -1.0
				var got := find_prop_spot(st, sd, bmid, side, prop_radius(kind))
				if bool(got["ok"]):
					var axis_x: bool = str(sd["axis"]) == "x"
					var yaw2: float = 0.0 if axis_x else PI * 0.5
					draw_prop(st, kind, float(got["x"]), float(sd["y"]), float(got["z"]), yaw2, guard, guard)
					record_prop(st, kind, float(got["x"]), float(sd["y"]), float(got["z"]), "street", str(sd["id"]), float(got["t"]), yaw2)
					added = true
					break
		if not added:
			break
	for r in report:
		var pc := 0
		for rec in st["prop_list"]:
			if str(rec["group"]) == "street" and str(rec["street"]) == str(r["id"]):
				pc += 1
		r["props"] = pc
	st["street_report"] = report


# ---------------- pies de escaleras y rampas ----------------

static func _small_spot_ok(st: Dictionary, x: float, z: float, y: float, radius: float) -> bool:
	if not flat_floor(st, x, z, y):
		return false
	for r in st["slope_rects"]:
		if in_rect(r, x, z, 0.25):
			return false
	if not not_in_solid(st, x, z, y, 0.12):
		return false
	var p := Vector2(x, z)
	for h in st["houses"]:
		if in_rect(h["rect"], x, z, 0.15):
			return false
	for d in st["doors"]:
		if p.distance_to(d) < 1.1:
			return false
	for trec in st["tree_list"]:
		if p.distance_to(Vector2(float(trec["x"]), float(trec["z"]))) < 0.9:
			return false
	for po in st["pot_list"]:
		if p.distance_to(Vector2(float(po["x"]), float(po["z"]))) < 0.72:
			return false
	for pr in st["prop_list"]:
		if p.distance_to(Vector2(float(pr["x"]), float(pr["z"]))) < float(pr["radius"]) + radius + 0.15:
			return false
	return true


static func dress_slopes(st: Dictionary) -> int:
	var cfg: Dictionary = st["cfg"]
	var all_slopes: Array = []
	for s in cfg.get("stairs", []):
		all_slopes.append(s)
	for r in cfg.get("ramps", []):
		all_slopes.append(r)
	var count := 0
	for s in all_slopes:
		if float(s["z1"]) < Z0 - 0.01 or float(s["z0"]) > Z1 + 0.01:
			continue
		var axis_x: bool = str(s["axis"]) == "x"
		var ends: Array = []
		if axis_x:
			ends.append({"coord": float(s["x0"]), "y": float(s["y0"]), "out": -1.0})
			ends.append({"coord": float(s["x1"]), "y": float(s["y1"]), "out": 1.0})
		else:
			ends.append({"coord": float(s["z0"]), "y": float(s["y0"]), "out": -1.0})
			ends.append({"coord": float(s["z1"]), "y": float(s["y1"]), "out": 1.0})
		for e in ends:
			for corner in [0, 1]:
				var x: float
				var z: float
				if axis_x:
					x = float(e["coord"]) + float(e["out"]) * 0.8
					z = (float(s["z0"]) - 0.62) if corner == 0 else (float(s["z1"]) + 0.62)
				else:
					z = float(e["coord"]) + float(e["out"]) * 0.8
					x = (float(s["x0"]) - 0.62) if corner == 0 else (float(s["x1"]) + 0.62)
				if x < -144.2 or x > 144.2 or z < -190.8 or z > -119.2:
					continue
				if _small_spot_ok(st, x, z, float(e["y"]), 0.3):
					add_pot(st, x, z, float(e["y"]), FLOWERS[count % FLOWERS.size()].to_html(false))
					count += 1
	return count
