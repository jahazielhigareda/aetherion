extends RefCounted
# Fase D: motor generico de los barrios restantes de Valdoria (identidad propia por barrio).
# Fusiona las casas en las mallas de bloque (sin nodos nuevos), coloca arboles y macetas
# MultiMesh, props de calle cada 3-4 m, arboles cada 15-25 m, camas de flores, solados y
# decoracion propia de cada barrio. No toca world.json ni data.json.

const Plan = preload("res://_city_plan.gd")
const GeoLib = preload("res://_city_geo.gd")
const Kit = preload("res://_city_house_kit.gd")
const Props = preload("res://_city_barrio_props.gd")
const Monuments = preload("res://_city_barrio_monuments.gd")
const Terrain = preload("res://_city_terrain.gd")
const Specs = preload("res://_city_distrito_specs.gd")
const Extras = preload("res://_city_distrito_extras.gd")

const TREE_STEP := 20.0
const TREE_GAP_FILL := 24.5
const PROP_STEP := 3.4
const PROP_RATIO_MAX := 3.94
const PROP_RADIUS := {
	"bolardo": 0.22, "farol_piedra": 0.42, "farolillo": 0.28, "jardinera": 0.9, "banco": 0.95,
	"barril": 0.8, "rejilla": 0.5, "macetero": 0.45, "cesta": 0.78, "columna_avisos": 0.68,
	"carreta": 1.15, "poste_caballos": 1.0, "puesto": 1.5, "leon": 1.0, "incensario": 0.5,
	"estatua": 0.8, "pozo": 0.9, "yunque": 0.55, "barca": 1.3, "secadero": 0.95,
}
const CLOTHS := [Color("b45a3c"), Color("6b7fa8"), Color("c9a15a"), Color("7a9a6a")]


static func r2(v: float) -> float:
	return snappedf(v, 0.01)


static func prop_radius(kind: String) -> float:
	return float(PROP_RADIUS.get(kind, 0.5))


static func in_rect(r: Array, x: float, z: float, m := 0.0) -> bool:
	return x >= float(r[0]) - m and x <= float(r[2]) + m and z >= float(r[1]) - m and z <= float(r[3]) + m


static func street_len(sd: Dictionary) -> float:
	if str(sd["axis"]) == "x":
		return float(sd["x1"]) - float(sd["x0"])
	return float(sd["z1"]) - float(sd["z0"])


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


static func bad_rect_hit(rects: Array, x: float, z: float, m: float) -> bool:
	for r in rects:
		if x >= float(r[0]) - m and x <= float(r[2]) + m and z >= float(r[1]) - m and z <= float(r[3]) + m:
			return true
	return false


# ------------------------------------------------------------------ build

static func build(cfg: Dictionary, layout: Dictionary, model: Dictionary, blocks: Array, district_id: String) -> Dictionary:
	var spec: Dictionary = Specs.get_spec(district_id)
	if spec.is_empty():
		return {"district": district_id, "error": "sin spec"}
	var seed_value := int(cfg.get("seed", 0))
	var salt := int(spec.get("house_salt", 3000))
	var st := {
		"cfg": cfg, "model": model, "blocks": blocks, "district": district_id, "spec": spec,
		"lots": [], "doors": [], "houses": [],
		"tree_list": [], "pot_list": [], "prop_list": [],
		"feature_rects": [], "bed_rects": [], "avoid_rects": [],
		"paving_inlays": [], "paving_beds": [], "street_props_total": 0, "extras_props_total": 0,
		"street_length": 0.0, "street_report": [], "street_trees": [], "tree_gaps_max": 0.0,
		"rng_props": Plan.make_rng(seed_value, salt + 313),
		"rng_tree": Plan.make_rng(seed_value, salt + 421),
		"streets": spec.get("streets", []),
		"street_alias": spec.get("street_alias", {}),
		"slope_rects": [],
		"details_min": 99, "details_max": 0, "sum_windows": 0, "sum_lit": 0, "tris_houses": 0,
		"extras_info": {},
	}
	for s in cfg.get("stairs", []):
		st["slope_rects"].append([float(s["x0"]), float(s["z0"]), float(s["x1"]), float(s["z1"])])
	for rr in cfg.get("ramps", []):
		st["slope_rects"].append([float(rr["x0"]), float(rr["z0"]), float(rr["x1"]), float(rr["z1"])])
	for ar in spec.get("avoid", []):
		st["avoid_rects"].append([float(ar[0]), float(ar[1]), float(ar[2]), float(ar[3])])
	for lot in layout["lots"]:
		if str(lot.get("district", "")) != district_id:
			continue
		st["lots"].append(lot)
		var dd: Array = lot["door"]
		st["doors"].append(Vector2(float(dd[0]), float(dd[1])))
	var pb = Props.PB.new()
	pb.setup(cfg, blocks)
	st["pb"] = pb
	_build_houses(st)
	# Operaciones para el modulo de extras del barrio.
	st["op_bed"] = func(x0: float, z0: float, x1: float, z1: float, y: float) -> void:
		add_bed(st, x0, z0, x1, z1, y)
	st["op_inlay"] = func(x0: float, z0: float, x1: float, z1: float, y: float, col_hex: String, h := 0.03) -> void:
		add_inlay(st, x0, z0, x1, z1, y, col_hex, h)
	st["op_avoid"] = func(x0: float, z0: float, x1: float, z1: float) -> void:
		st["avoid_rects"].append([x0, z0, x1, z1])
	st["op_tree"] = func(x: float, z: float, y: float, kind: String, h: float) -> bool:
		return add_tree_checked(st, x, z, y, kind, h)
	st["op_pot"] = func(x: float, z: float, y: float, flower: String) -> void:
		add_pot(st, x, z, y, flower)
	st["op_prop"] = func(kind: String, x: float, z: float, y: float, yaw: float, flower_idx := 0) -> bool:
		return place_extra_prop(st, kind, x, z, y, yaw, flower_idx)
	st["extras_info"] = Extras.build(st, district_id)
	build_trees(st)
	build_street_props(st)
	model["trees"].append_array(st["tree_list"])
	model["pots"].append_array(st["pot_list"])
	return _report(st, cfg)


# ------------------------------------------------------------------ casas

static func _build_houses(st: Dictionary) -> void:
	var cfg: Dictionary = st["cfg"]
	var model: Dictionary = st["model"]
	var blocks: Array = st["blocks"]
	var pb = st["pb"]
	var spec: Dictionary = st["spec"]
	var lots: Array = st["lots"]
	var district: String = st["district"]
	var details_min := 99
	var details_max := 0
	var flowers: Array = spec.get("flowers", [Color("d94a3a")])
	var fl: Array = []
	for fc in flowers:
		fl.append(fc.to_html(false))
	for ci in range(lots.size()):
		var lot: Dictionary = lots[ci]
		var type_id := int(lot["type"])
		var variant_id := int(lot["variant"])
		var facing := int(lot["facing"])
		var yaw := 0.0
		if facing == 2:
			yaw = PI * 0.5
		elif facing == 4:
			yaw = PI
		elif facing == 6:
			yaw = -PI * 0.5
		var cx: float = float(lot["center"][0])
		var cz: float = float(lot["center"][1])
		var fy: float = float(lot["floor_y"])
		var w: float = float(lot["size"][0])
		var d: float = float(lot["size"][1])
		var hspec := {
			"type": type_id, "variant": variant_id, "palette": str(lot["palette"]),
			"state": str(lot["state"]), "roof": str(lot["roof"]), "storeys": int(lot["storeys"]),
			"bays": int(lot["bays"]), "traits": lot.get("traits", []), "details": lot.get("details", []),
			"w": w, "d": d,
		}
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, fy, cz))
		var geos := GeoLib.new_geo_set()
		var salt: int = int(spec.get("house_salt", 3000)) + ci * 3
		var res: Dictionary = Kit.build_into(geos, hspec, xf, cfg, salt)
		var tris_house := scatter_geos(geos, blocks, cfg.get("city", {}))
		_house_extra_vine(st, lot, ci, xf, yaw, w, d, fl)
		st["tris_houses"] = int(st["tris_houses"]) + tris_house
		var w_tot := int(res.get("windows_total", 0))
		var w_lit := int(res.get("windows_lit", 0))
		st["sum_windows"] = int(st["sum_windows"]) + w_tot
		st["sum_lit"] = int(st["sum_lit"]) + w_lit
		var ndet: int = int(res.get("details", 0))
		details_min = mini(details_min, ndet)
		details_max = maxi(details_max, ndet)
		var rect: Array = lot["rect"]
		var top_y: float = float(res.get("top_y", 5.0))
		model["solids"].append({
			"name": "casa_%s" % str(lot["id"]), "kind": "casa",
			"x": float(rect[0]), "z": float(rect[1]), "X": float(rect[2]), "Z": float(rect[3]),
			"y": r2(fy - 0.2), "top": r2(fy + top_y),
		})
		var face_z: float = float(res.get("face_z", d * 0.5 - 0.2))
		var front_x: float = float(res.get("front_x", 0.0))
		var hw: float = w * 0.5
		var hd: float = d * 0.5
		var dw: float = clampf(w * 0.19, 1.4, 1.8)
		var off_d: float = dw * 0.5 + 0.42
		if (hspec["traits"] as Array).has("l_shape"):
			off_d = 1.2
		var pot_locals: Array = [
			Vector3(front_x - off_d, 0.0, face_z + 0.38),
			Vector3(front_x + off_d, 0.0, face_z + 0.38),
			Vector3(hw + 0.27, 0.0, hd - 0.95),
		]
		for pi in 3:
			var wp: Vector3 = xf * (pot_locals[pi] as Vector3)
			add_pot(st, wp.x, wp.z, fy, str(fl[(ci + pi * 2) % fl.size()]), str(lot["id"]))
		var jcol: Color = flowers[ci % flowers.size()]
		if w >= 8.5:
			var jside: float = -1.0 if front_x >= 0.0 else 1.0
			var jp: Vector3 = xf * Vector3(jside * (hw - 1.45), 0.0, face_z + 0.56)
			pb.jardinera(jp.x, fy + 0.01, jp.z, yaw, jcol)
		else:
			var jp2: Vector3 = xf * Vector3(hw + 0.40, 0.0, -hd + 2.2)
			pb.jardinera(jp2.x, fy + 0.01, jp2.z, yaw + PI * 0.5, jcol)
		var det: Array = lot.get("details", [])
		var has_maceta: bool = det.has("maceta")
		st["houses"].append({
			"id": str(lot["id"]), "district": district, "row": str(lot["row"]),
			"type": type_id, "type_name": str(lot.get("type_name", "")),
			"variant": variant_id, "variant_name": str(lot.get("variant_name", "")),
			"palette": str(lot["palette"]), "state": str(lot["state"]),
			"roof": str(lot["roof"]), "storeys": int(lot["storeys"]), "bays": int(lot["bays"]),
			"facing": facing, "floor_y": r2(fy),
			"center": lot["center"], "rect": lot["rect"], "size": lot["size"], "door": lot["door"],
			"door_local": res.get("door_local", [0.0, 0.0]),
			"face_z": r2(face_z), "front_x": r2(front_x),
			"top_y": r2(top_y), "tris": tris_house, "details": ndet, "details_list": det,
			"pots": 4 + (1 if has_maceta else 0),
			"windows_total": w_tot, "windows_lit": w_lit,
		})
	st["details_min"] = details_min
	st["details_max"] = details_max


static func scatter_geos(geos: Dictionary, blocks: Array, city: Dictionary) -> int:
	var cols := int(city.get("block_cols", 10))
	var rows := int(city.get("block_rows", 10))
	var gx0 := float(city.get("x0", -150.0))
	var gz0 := float(city.get("z0", -286.0))
	var bs := float(city.get("block_size", 32.0))
	var tris := 0
	for cat in GeoLib.CATS:
		var g = geos.get(cat)
		if g == null:
			continue
		var vs: PackedVector3Array = g.v
		var ns: PackedVector3Array = g.n
		var cs: PackedColorArray = g.c
		var n: int = vs.size()
		var i := 0
		while i + 2 < n:
			var cx: float = (vs[i].x + vs[i + 1].x + vs[i + 2].x) / 3.0
			var cz: float = (vs[i].z + vs[i + 1].z + vs[i + 2].z) / 3.0
			var col: int = clampi(int(floor((cx - gx0) / bs)), 0, cols - 1)
			var row: int = clampi(int(floor((cz - gz0) / bs)), 0, rows - 1)
			var dst = blocks[row * cols + col]["geos"][cat]
			dst.v.append(vs[i]); dst.v.append(vs[i + 1]); dst.v.append(vs[i + 2])
			dst.n.append(ns[i]); dst.n.append(ns[i + 1]); dst.n.append(ns[i + 2])
			dst.c.append(cs[i]); dst.c.append(cs[i + 1]); dst.c.append(cs[i + 2])
			tris += 1
			i += 3
	return tris


static func _lbox(pb, xf: Transform3D, yaw: float, cat: String, lx: float, ly: float, lz: float, sx: float, sy: float, sz: float, col: Color, tilt := Vector3.ZERO) -> void:
	var wp: Vector3 = xf * Vector3(lx, ly, lz)
	pb.bx(cat, wp.x, wp.y, wp.z, sx, sy, sz, col, Vector3(tilt.x, yaw + tilt.y, tilt.z))


static func _house_extra_vine(st: Dictionary, lot: Dictionary, ci: int, xf: Transform3D, yaw: float, w: float, d: float, fl: Array) -> void:
	var spec: Dictionary = st["spec"]
	var prob: int = int(spec.get("house_vine", 0))
	if prob <= 0 or int(lot["type"]) == 4:
		return
	if (ci * 37 + 13) % 100 >= prob:
		return
	var pb = st["pb"]
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	var leafs: Array = [Color("4f7a48"), Color("6b9552"), Color("5d8a4e"), Color("7fa86a")]
	var wood := Color("5a3a28")
	var wood_d := Color("4a2c1d")
	var fc := Color(str(fl[ci % fl.size()]))
	# Enredadera con celosia en la esquina trasera izquierda (pared ciega).
	var bx0: float = -hw + 0.45
	var bw: float = 1.35
	var z0: float = -hd - 0.06
	var h: float = 2.35 + 0.25 * float(ci % 3)
	_lbox(pb, xf, yaw, "madera", bx0 + 0.12, 0.2 + h * 0.5, z0, 0.05, h, 0.05, wood)
	_lbox(pb, xf, yaw, "madera", bx0 + bw - 0.12, 0.2 + h * 0.5, z0, 0.05, h, 0.05, wood)
	for j in 3:
		_lbox(pb, xf, yaw, "madera", bx0 + bw * 0.5, 0.2 + h * (0.26 + 0.25 * float(j)), z0, bw, 0.045, 0.045, wood)
	for j in 4:
		var t: float = float(j) / 3.0
		var lw: float = bw * (0.92 - 0.28 * t) + 0.08 * float((ci + j) % 2)
		var lc: Color = leafs[(ci + j) % leafs.size()]
		_lbox(pb, xf, yaw, "hoja", bx0 + bw * 0.5 + 0.06 * float((ci + j) % 2 - 1), 0.42 + t * (h - 0.55), z0 - 0.07, lw, h * 0.26, 0.12, lc)
	if (ci + int(lot["type"])) % 3 != 0:
		for k in 2:
			_lbox(pb, xf, yaw, "hoja", bx0 + bw * (0.28 + 0.42 * float(k + ci % 2)), 0.9 + 0.45 * float(k), z0 - 0.14, 0.2, 0.18, 0.12, fc)
	if (ci % 2) == 0:
		_lbox(pb, xf, yaw, "madera", bx0 + bw * 0.5, 0.28, z0 - 0.28, 0.26, 0.36, 0.22, wood_d)


# ------------------------------------------------------------------ camas y solados

static func add_inlay(st: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float, col_hex: String, h := 0.03) -> void:
	var pb = st["pb"]
	var col := Color(col_hex)
	pb.bb("piedra", (x0 + x1) * 0.5, y, (z0 + z1) * 0.5, x1 - x0, h, z1 - z0, col)
	st["paving_inlays"].append({"kind": "inlay", "rect": [r2(x0), r2(z0), r2(x1), r2(z1)], "y": r2(y), "color": col_hex})
	st["feature_rects"].append([x0, z0, x1, z1])


static func add_bed(st: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	# Parterre con las flores del barrio.
	var pb = st["pb"]
	var spec: Dictionary = st["spec"]
	var flowers: Array = spec.get("flowers", [Color("d94a3a")])
	var st_col := Color("9b968b")
	var st_d := Color("74716a")
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (z0 + z1) * 0.5
	var w: float = x1 - x0
	var d: float = z1 - z0
	pb.bb("piedra", cx, y, cz, w, 0.18, d, st_d)
	pb.bb("piedra", cx, y + 0.18, cz, w + 0.04, 0.05, d + 0.04, st_col)
	pb.bb("muro", cx, y + 0.2, cz, w - 0.24, 0.08, d - 0.24, Color("4f3f2e"))
	var along_x: bool = w >= d
	var length: float = w if along_x else d
	var n: int = maxi(2, int(length / 1.5))
	var leafs: Array = [Color("4f7a48"), Color("6b9552")]
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		var px: float = lerpf(x0 + 0.32, x1 - 0.32, t) if along_x else cx
		var pz: float = cz if along_x else lerpf(z0 + 0.32, z1 - 0.32, t)
		var lc: Color = leafs[i % 2]
		var f1: Color = flowers[i % flowers.size()]
		var f2: Color = flowers[(i + 1) % flowers.size()]
		pb.bb("hoja", px, y + 0.28, pz, 0.38, 0.34, 0.38, lc)
		pb.bb("muro", px + 0.03, y + 0.54, pz + 0.02, 0.21, 0.18, 0.21, f1)
		if i % 2 == 0:
			pb.bb("muro", px - 0.1, y + 0.62, pz - 0.05, 0.14, 0.14, 0.14, f2)
	st["paving_beds"].append({"kind": "parterre", "rect": [r2(x0), r2(z0), r2(x1), r2(z1)], "y": r2(y)})
	st["feature_rects"].append([x0, z0, x1, z1])
	st["bed_rects"].append([x0, z0, x1, z1])


# ------------------------------------------------------------------ arboles

static func tree_ok(st: Dictionary, x: float, z: float, ey: float, own_id: String) -> bool:
	var b: Array = st["spec"].get("bounds", [-150.0, -285.5, 150.0, 13.5])
	if x < float(b[0]) or x > float(b[2]) or z < float(b[1]) or z > float(b[3]):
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
	if bad_rect_hit(st["bed_rects"], x, z, 0.15) or bad_rect_hit(st["avoid_rects"], x, z, 0.1):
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
	for pr in st["prop_list"]:
		if p.distance_to(Vector2(float(pr["x"]), float(pr["z"]))) < float(pr["radius"]) + 0.55:
			return false
	return true


static func add_tree(st: Dictionary, x: float, z: float, y: float, kind: String, h: float) -> void:
	var col: Color = Terrain.TREE_COLORS.get(kind, Color("6f9550"))
	var trec := {"x": r2(x), "z": r2(z), "y": r2(y), "h": r2(h), "kind": kind, "color": col.to_html(false)}
	st["tree_list"].append(trec)
	var pb = st["pb"]
	st["blocks"][pb.bidx(x, z)]["trees"].append(trec)


static func add_tree_checked(st: Dictionary, x: float, z: float, y: float, kind: String, h: float) -> bool:
	if not tree_ok(st, x, z, y, ""):
		return false
	add_tree(st, x, z, y, kind, h)
	return true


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


static func _tree_kind_h(st: Dictionary, k: int, si: int) -> Array:
	var spec: Dictionary = st["spec"]
	var kinds: Array = spec.get("tree_kinds", ["sofora"])
	var rng: RandomNumberGenerator = st["rng_tree"]
	var kind: String = str(kinds[(k + si) % kinds.size()])
	if kinds.size() > 1 and rng.randf() < 0.35:
		kind = str(kinds[rng.randi_range(0, kinds.size() - 1)])
	var hrs: Array = spec.get("tree_h", [3.8, 4.9])
	var h: float = rng.randf_range(float(hrs[0]), float(hrs[1]))
	return [kind, h]


static func build_trees(st: Dictionary) -> void:
	var street_trees: Array = []
	var gap_max := 0.0
	var si := 0
	for sd in st["streets"]:
		si += 1
		if not bool(sd.get("tree", true)):
			continue
		var length := street_len(sd)
		var n: int = maxi(1, int(round(length / TREE_STEP)))
		var ts: Array = []
		var k := 0
		while k < n:
			var t_nom: float = (float(k) + 0.5) * length / float(n)
			var side: float = -1.0 if k % 2 == 0 else 1.0
			var got := find_tree_spot(st, sd, t_nom, side)
			if bool(got["ok"]):
				var kh := _tree_kind_h(st, k, si)
				ts.append(float(got["t"]))
				add_tree(st, float(got["x"]), float(got["z"]), float(sd["y"]), str(kh[0]), float(kh[1]))
			k += 1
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
				got2 = find_tree_spot(st, sd, mid - 2.6, need_side)
			if not bool(got2["ok"]):
				break
			var kh2 := _tree_kind_h(st, ts.size(), si)
			ts.append(float(got2["t"]))
			ts.sort()
			add_tree(st, float(got2["x"]), float(got2["z"]), float(sd["y"]), str(kh2[0]), float(kh2[1]))
		var gsf := gaps_of(ts, length)
		var gmax := 0.0
		for g in gsf:
			gmax = maxf(gmax, float(g[0]))
		gap_max = maxf(gap_max, gmax)
		var tt: Array = []
		for tv in ts:
			tt.append(r2(float(tv)))
		street_trees.append({"id": str(sd["id"]), "length": r2(length), "count": ts.size(), "max_gap_m": r2(gmax), "trees_t": tt})
	st["street_trees"] = street_trees
	st["tree_gaps_max"] = gap_max


# ------------------------------------------------------------------ macetas

static func add_pot(st: Dictionary, x: float, z: float, y: float, flower := "d94a3a", lot_id := "") -> void:
	var rec := {"x": r2(x), "y": r2(y), "z": r2(z), "flower": flower}
	if lot_id != "":
		rec["lot"] = lot_id
	st["pot_list"].append(rec)
	var pb = st["pb"]
	st["blocks"][pb.bidx(x, z)]["pots"].append(rec)


# ------------------------------------------------------------------ props

static func prop_ok(st: Dictionary, x: float, z: float, y: float, radius: float, own_id: String) -> bool:
	var b: Array = st["spec"].get("bounds", [-150.0, -285.5, 150.0, 13.5])
	if x < float(b[0]) + 0.4 or x > float(b[2]) - 0.4 or z < float(b[1]) + 0.4 or z > float(b[3]) - 0.4:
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
	if bad_rect_hit(st["bed_rects"], x, z, radius * 0.75 + 0.05):
		return false
	if bad_rect_hit(st["avoid_rects"], x, z, radius * 0.55):
		return false
	var p := Vector2(x, z)
	for d in st["doors"]:
		if p.distance_to(d) < 1.15 + radius * 0.2:
			return false
	for trec in st["tree_list"]:
		if p.distance_to(Vector2(float(trec["x"]), float(trec["z"]))) < radius + 0.95:
			return false
	for trec0 in st["model"]["trees"]:
		if p.distance_to(Vector2(float(trec0["x"]), float(trec0["z"]))) < radius + 0.95:
			return false
	for po in st["pot_list"]:
		if p.distance_to(Vector2(float(po["x"]), float(po["z"]))) < radius + 0.3:
			return false
	for po0 in st["model"]["pots"]:
		if p.distance_to(Vector2(float(po0["x"]), float(po0["z"]))) < radius + 0.3:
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
	var flowers: Array = st["spec"].get("flowers", [Color("d94a3a")])
	var fi: int = (flower_idx + int(absf(x * 0.37 + z * 0.11) * 10.0)) % flowers.size()
	var flower: Color = flowers[fi]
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
		"yunque":
			pb.yunque(x, y, z, yaw)
		"secadero":
			pb.secadero(x, y, z, yaw)
		"barca":
			pb.barca(x, y, z, yaw)
		_:
			pb.bolardo(x, y, z)


static func record_prop(st: Dictionary, kind: String, x: float, y: float, z: float, group: String, street_id: String, t_along: float, yaw: float) -> void:
	var rec := {
		"kind": kind, "x": r2(x), "y": r2(y), "z": r2(z), "group": group, "street": street_id,
		"t": r2(t_along), "yaw": r2(yaw), "radius": prop_radius(kind),
	}
	st["prop_list"].append(rec)
	if group == "street":
		st["street_props_total"] = int(st["street_props_total"]) + 1
	elif group == "extras":
		st["extras_props_total"] = int(st["extras_props_total"]) + 1


static func place_extra_prop(st: Dictionary, kind: String, x: float, z: float, y: float, yaw: float, flower_idx := 0) -> bool:
	if not prop_ok(st, x, z, y, prop_radius(kind), ""):
		return false
	draw_prop(st, kind, x, y, z, yaw, flower_idx, 1)
	record_prop(st, kind, x, y, z, "extras", "extra_" + str(st["district"]), 0.0, yaw)
	return true


static func place_street_prop(st: Dictionary, sd: Dictionary, k: int, t_nom: float, side: float, rng: RandomNumberGenerator) -> bool:
	var w: float = float(sd["w"])
	var spec: Dictionary = st["spec"]
	var pool: Array = spec.get("prop_pool", ["bolardo", "macetero"])
	var kind: String = str(pool[rng.randi_range(0, pool.size() - 1)])
	if kind == "puesto" and w < 5.0:
		kind = "cesta"
	var got := find_prop_spot(st, sd, t_nom, side, prop_radius(kind))
	if not bool(got["ok"]) and prop_radius(kind) > 0.55:
		var fills: Array = spec.get("fill_props", ["bolardo", "macetero"])
		kind = str(fills[k % fills.size()])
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
	elif kind in ["jardinera", "carreta", "puesto", "columna_avisos", "poste_caballos", "rejilla", "barril", "cesta", "yunque", "secadero"]:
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
	while guard < 120:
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
				var fills: Array = st["spec"].get("fill_props", ["bolardo", "macetero", "rejilla"])
				var kind: String = str(fills[guard % fills.size()])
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


# ------------------------------------------------------------------ informe

static func _count_by(arr: Array, key: String) -> Dictionary:
	var out := {}
	for it in arr:
		var k := str(it.get(key, ""))
		out[k] = int(out.get(k, 0)) + 1
	return out


static func _contiguous_conflicts(houses: Array) -> int:
	var n := 0
	for i in range(houses.size()):
		var a: Dictionary = houses[i]
		var ra: Array = a["rect"]
		var ca := [int(a["type"]), int(a["variant"]), str(a["palette"]), str(a["roof"]), str(a["state"])]
		for j in range(i + 1, houses.size()):
			var b: Dictionary = houses[j]
			var rb: Array = b["rect"]
			var dx: float = maxf(maxf(float(ra[0]) - float(rb[2]), float(rb[0]) - float(ra[2])), 0.0)
			var dz: float = maxf(maxf(float(ra[1]) - float(rb[3]), float(rb[1]) - float(ra[3])), 0.0)
			if dx <= 3.6 and dz <= 3.6 and sqrt(dx * dx + dz * dz) <= 3.8:
				var cb := [int(b["type"]), int(b["variant"]), str(b["palette"]), str(b["roof"]), str(b["state"])]
				if ca == cb:
					n += 1
	return n


static func _report(st: Dictionary, cfg: Dictionary) -> Dictionary:
	var spec: Dictionary = st["spec"]
	var district: String = st["district"]
	var houses: Array = st["houses"]
	var props: Array = st["prop_list"]
	var trees: Array = st["tree_list"]
	var pots: Array = st["pot_list"]
	var total_len := float(st["street_length"])
	var w_tot := int(st["sum_windows"])
	var w_lit := int(st["sum_lit"])
	var pots_min := 999
	var pots_max := 0
	for h in houses:
		pots_min = mini(pots_min, int(h["pots"]))
		pots_max = maxi(pots_max, int(h["pots"]))
	if pots_min > 900:
		pots_min = 0
	var conflicts := _contiguous_conflicts(houses)
	var gap_max := float(st["tree_gaps_max"])
	var gap_min := 999.0
	for sd in st["street_trees"]:
		var tt: Array = sd["trees_t"]
		for i in range(1, tt.size()):
			gap_min = minf(gap_min, float(tt[i]) - float(tt[i - 1]))
	if gap_min > 900.0:
		gap_min = 0.0
	var prop_kinds := {}
	var street_now := 0
	var extras_now := 0
	for p in props:
		var k := str(p["kind"])
		prop_kinds[k] = int(prop_kinds.get(k, 0)) + 1
		if str(p["group"]) == "street":
			street_now += 1
		elif str(p["group"]) == "extras":
			extras_now += 1
	var inlays: Array = st["paving_inlays"]
	var beds: Array = st["paving_beds"]
	var kinds_t := {}
	for tr in trees:
		kinds_t[str(tr["kind"])] = int(kinds_t.get(str(tr["kind"]), 0)) + 1
	var dcfg := Plan.district_of(cfg, district)
	return {
		"district": district,
		"name": str(spec.get("name", district)),
		"identity": {
			"paving": str(dcfg.get("paving", spec.get("paving", ""))),
			"palettes": dcfg.get("palettes", []),
			"trees": spec.get("tree_kinds", []),
			"flowers": dcfg.get("flowers", []),
			"paving_type": str(spec.get("paving_type", "")),
		},
		"houses": houses,
		"counts": {
			"houses": houses.size(),
			"types": _count_by(houses, "type"),
			"variants": _count_by(houses, "variant"),
			"palettes": _count_by(houses, "palette"),
			"states": _count_by(houses, "state"),
			"roofs": _count_by(houses, "roof"),
			"tris_avg": int(round(float(st["tris_houses"]) / maxf(1.0, float(houses.size())))),
		},
		"tris": int(st["tris_houses"]),
		"street_props_total": street_now,
		"extras_props_total": extras_now,
		"props_total": props.size(),
		"props_by_kind": prop_kinds,
		"props": props,
		"street": {
			"length_m": r2(total_len),
			"props": street_now,
			"m_per_prop": snappedf(total_len / maxf(1.0, float(street_now)), 0.001),
			"range_m": [3.0, 4.0],
			"streets": st["street_report"],
		},
		"trees_total": trees.size(),
		"trees": trees,
		"trees_by_kind": kinds_t,
		"street_trees": st["street_trees"],
		"tree_gaps": {"max_m": r2(gap_max), "min_inner_m": r2(gap_min), "max_allowed_m": 25.0},
		"pots_total": pots.size(),
		"pots": {
			"min": pots_min, "max": pots_max, "min_required": 3,
			"breakdown": "3 macetas MultiMesh + 1 jardinera geometrica (+ detalle maceta si el lote lo tiene)",
		},
		"details": {"min": int(st["details_min"]), "max": int(st["details_max"]), "min_required": 8},
		"windows": {
			"total": w_tot, "lit": w_lit,
			"lit_ratio": snappedf(float(w_lit) / maxf(1.0, float(w_tot)), 0.0001),
			"range": [0.25, 0.40],
			"rule": "next_window(): encendida si (win_i + lit_phase) % 3 == 0",
		},
		"contiguous_conflicts": conflicts,
		"paving": {"inlays": inlays, "beds": beds},
		"extras": st["extras_info"],
		"determinism": "semilla 20261225; sin randomize(); barrido por listas fijas",
	}
