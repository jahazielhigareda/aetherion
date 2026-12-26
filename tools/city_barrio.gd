extends RefCounted
# Fase C: Barrio de las Campanas (50 casas) con detalle final: calles, callejones,
# Plaza de las Campanas con pabellon, patios, jardines, suelos, props, faroles y luces.
# La geometria se fusiona en las mallas de bloque existentes (sin nodos nuevos).

const Plan = preload("res://_city_plan.gd")
const GeoLib = preload("res://_city_geo.gd")
const Kit = preload("res://_city_house_kit.gd")
const Props = preload("res://_city_barrio_props.gd")
const Streets = preload("res://_city_barrio_streets.gd")
const Plaza = preload("res://_city_barrio_plaza.gd")
const Check = preload("res://_city_barrio_check.gd")

const DISTRICT := "campanas"
const HOUSE_SALT := 2000
const Z0 := -192.0
const Z1 := -118.0

# Calles y paseos del barrio con sus tramos utilizables (sin escaleras ni rampas).
const STREETS := [
	{"id": "calle_campanas_sur", "x0": -132.0, "z0": -148.0, "x1": 132.0, "z1": -144.0, "axis": "x", "y": 7.6, "w": 4.0, "tree": true},
	{"id": "calle_campanas_norte", "x0": -132.0, "z0": -177.0, "x1": 132.0, "z1": -173.0, "axis": "x", "y": 9.2, "w": 4.0, "tree": true},
	{"id": "callejon_campanas_sur_oeste", "x0": -132.0, "z0": -134.6, "x1": -28.0, "z1": -132.2, "axis": "x", "y": 7.6, "w": 2.4, "tree": true},
	{"id": "callejon_campanas_sur_este", "x0": 28.0, "z0": -134.6, "x1": 132.0, "z1": -132.2, "axis": "x", "y": 7.6, "w": 2.4, "tree": true},
	{"id": "calle_mayor_alta", "x0": -3.0, "z0": -192.0, "x1": 3.0, "z1": -158.0, "axis": "z", "y": 9.2, "w": 6.0, "tree": true},
	{"id": "calle_sec56_alta_oeste", "x0": -57.6, "z0": -192.0, "x1": -54.4, "z1": -154.0, "axis": "z", "y": 9.2, "w": 3.2, "tree": true},
	{"id": "calle_sec56_alta_este", "x0": 54.4, "z0": -192.0, "x1": 57.6, "z1": -154.0, "axis": "z", "y": 9.2, "w": 3.2, "tree": true},
	{"id": "calle_sec96_alta_oeste", "x0": -97.6, "z0": -192.0, "x1": -94.4, "z1": -154.0, "axis": "z", "y": 9.2, "w": 3.2, "tree": true},
	{"id": "calle_sec96_alta_este", "x0": 94.4, "z0": -192.0, "x1": 97.6, "z1": -154.0, "axis": "z", "y": 9.2, "w": 3.2, "tree": true},
	{"id": "paseo_campanas_sur_oeste", "x0": -132.0, "z0": -123.0, "x1": -28.0, "z1": -118.6, "axis": "x", "y": 7.6, "w": 4.4, "tree": true},
	{"id": "paseo_campanas_sur_este", "x0": 28.0, "z0": -123.0, "x1": 132.0, "z1": -118.6, "axis": "x", "y": 7.6, "w": 4.4, "tree": true},
	{"id": "paseo_campanas_oeste_baja", "x0": -141.2, "z0": -153.0, "x1": -136.8, "z1": -118.6, "axis": "z", "y": 7.6, "w": 4.4, "tree": true},
	{"id": "paseo_campanas_este_baja", "x0": 136.8, "z0": -153.0, "x1": 141.2, "z1": -118.6, "axis": "z", "y": 7.6, "w": 4.4, "tree": true},
	{"id": "paseo_campanas_oeste_alta", "x0": -141.2, "z0": -191.4, "x1": -136.8, "z1": -154.6, "axis": "z", "y": 9.2, "w": 4.4, "tree": true},
	{"id": "paseo_campanas_este_alta", "x0": 136.8, "z0": -191.4, "x1": 141.2, "z1": -154.6, "axis": "z", "y": 9.2, "w": 4.4, "tree": true},
]


static func r2(v: float) -> float:
	return snappedf(v, 0.01)


static func build(cfg: Dictionary, layout: Dictionary, model: Dictionary, blocks: Array) -> Dictionary:
	var seed_value := int(cfg.get("seed", 0))
	var st := {
		"cfg": cfg, "model": model, "blocks": blocks,
		"lots": [], "doors": [], "houses": [],
		"tree_list": [], "pot_list": [], "prop_list": [], "feature_rects": [],
		"slope_rects": [], "street_props_total": 0, "street_length": 0.0,
		"street_report": [], "street_trees": [], "tree_gaps_max": 0.0,
		"rng_props": Plan.make_rng(seed_value, 313),
		"rng_tree": Plan.make_rng(seed_value, 421),
		"streets": STREETS,
		"street_alias": {
			"calle_mayor_alta": ["calle_mayor"],
			"calle_sec56_alta_oeste": ["calle_sec56_oeste"],
			"calle_sec56_alta_este": ["calle_sec56_este"],
			"calle_sec96_alta_oeste": ["calle_sec96_oeste"],
			"calle_sec96_alta_este": ["calle_sec96_este"],
		},
		"paving_inlays": [], "paving_beds": [], "plaza_base": {},
		"details_min": 99, "details_max": 0, "sum_windows": 0, "sum_lit": 0, "tris_houses": 0,
	}
	for s in cfg.get("stairs", []):
		st["slope_rects"].append([float(s["x0"]), float(s["z0"]), float(s["x1"]), float(s["z1"])])
	for rr in cfg.get("ramps", []):
		st["slope_rects"].append([float(rr["x0"]), float(rr["z0"]), float(rr["x1"]), float(rr["z1"])])
	for lot in layout["lots"]:
		if str(lot.get("district", "")) != DISTRICT:
			continue
		st["lots"].append(lot)
		var dd: Array = lot["door"]
		st["doors"].append(Vector2(float(dd[0]), float(dd[1])))
	var pb = Props.PB.new()
	pb.setup(cfg, blocks)
	st["pb"] = pb
	_build_houses(st)
	Plaza.build_plaza_base(st)
	Plaza.build_strip_beds(st)
	Plaza.build_forecourt(st)
	Streets.build_trees(st)
	Streets.build_street_props(st)
	Plaza.build_plaza_props(st)
	var slope_pots: int = Streets.dress_slopes(st)
	model["trees"].append_array(st["tree_list"])
	model["pots"].append_array(st["pot_list"])
	return _report(st, slope_pots, cfg)


static func _build_houses(st: Dictionary) -> void:
	var cfg: Dictionary = st["cfg"]
	var model: Dictionary = st["model"]
	var blocks: Array = st["blocks"]
	var pb = st["pb"]
	var lots: Array = st["lots"]
	var details_min := 99
	var details_max := 0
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
		var spec := {
			"type": type_id, "variant": variant_id, "palette": str(lot["palette"]),
			"state": str(lot["state"]), "roof": str(lot["roof"]), "storeys": int(lot["storeys"]),
			"bays": int(lot["bays"]), "traits": lot.get("traits", []), "details": lot.get("details", []),
			"w": w, "d": d,
		}
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, fy, cz))
		var geos := GeoLib.new_geo_set()
		var salt: int = HOUSE_SALT + ci * 3
		var res: Dictionary = Kit.build_into(geos, spec, xf, cfg, salt)
		var tris_house := _scatter_geos(geos, blocks, cfg.get("city", {}))
		if str(lot["row"]) == "cp_baja_sur" or str(lot["row"]) == "cp_baja_norte":
			_alley_dressing(st, lot, ci, fy)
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
		# Macetas MultiMesh: dos flanqueando la puerta y una en el costado libre.
		var face_z: float = float(res.get("face_z", d * 0.5 - 0.2))
		var front_x: float = float(res.get("front_x", 0.0))
		var hw: float = w * 0.5
		var hd: float = d * 0.5
		var dw: float = clampf(w * 0.19, 1.4, 1.8)
		var off_d: float = dw * 0.5 + 0.42
		if (spec["traits"] as Array).has("l_shape"):
			off_d = 1.2
		var fl := ["b89ad8", "e0a5b8", "e0b84a", "e8d8a0", "d94a3a"]
		var pot_locals: Array = [
			Vector3(front_x - off_d, 0.0, face_z + 0.38),
			Vector3(front_x + off_d, 0.0, face_z + 0.38),
			Vector3(hw + 0.27, 0.0, hd - 0.95),
		]
		for pi in 3:
			var wp: Vector3 = xf * (pot_locals[pi] as Vector3)
			Streets.add_pot(st, wp.x, wp.z, fy, str(fl[(ci + pi * 2) % fl.size()]), str(lot["id"]))
		# Jardinera floral: en la fachada si la casa es ancha; si no, en el costado.
		var jcol: Color = Streets.FLOWERS[ci % Streets.FLOWERS.size()]
		if w >= 8.5:
			var jside: float = -1.0 if front_x >= 0.0 else 1.0
			var jp: Vector3 = xf * Vector3(jside * (hw - 1.45), 0.0, face_z + 0.56)
			pb.jardinera(jp.x, fy, jp.z, yaw, jcol)
		else:
			var jp2: Vector3 = xf * Vector3(hw + 0.40, 0.0, -hd + 2.2)
			pb.jardinera(jp2.x, fy, jp2.z, yaw + PI * 0.5, jcol)
		var det: Array = lot.get("details", [])
		var has_maceta: bool = det.has("maceta")
		st["houses"].append({
			"id": str(lot["id"]), "row": str(lot["row"]),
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


static func _scatter_geos(geos: Dictionary, blocks: Array, city: Dictionary) -> int:
	# Reparte los triangulos de la casa temporal entre los bloques de la ciudad,
	# eligiendo el bloque por el centroide de cada triangulo.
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


# Decoracion de los muros ciegos que dan a los callejones de las Campanas (z -134,6..-132,2):
# enredaderas con celosia de madera, jardineras colgantes, farolillos de pared, tablillas y
# barriles/macetas al pie del muro. Solo geos fusionados; no crea nodos ni colisiones.
static func _alley_dressing(st: Dictionary, lot: Dictionary, ci: int, fy: float) -> void:
	if int(lot["type"]) == 4:
		return
	var pb = st["pb"]
	var row := str(lot["row"])
	var rect: Array = lot["rect"]
	var x0: float = float(rect[0])
	var z0: float = float(rect[1])
	var x1: float = float(rect[2])
	var z1: float = float(rect[3])
	var wall_z: float = z0 if row == "cp_baja_sur" else z1
	var sgn: float = -1.0 if row == "cp_baja_sur" else 1.0
	var leafs: Array = [Color("4f7a48"), Color("6b9552"), Color("5d8a4e"), Color("7fa86a")]
	var flowers: Array = [Color("b89ad8"), Color("e0a5b8"), Color("e0b84a"), Color("e8d8a0"), Color("d94a3a")]
	var wood := Color("7c4a30")
	var wood_d := Color("55301f")
	var gold := Color("d9b56a")
	var L: float = x1 - x0
	_vine(pb, x0 + 1.35, wall_z, sgn, fy, 0.95 + 0.12 * float(ci % 3), 2.15 + 0.22 * float(ci % 4), leafs, ci)
	if ci % 2 == 0:
		_vine(pb, x1 - 1.35, wall_z, sgn, fy, 0.85 + 0.10 * float((ci + 1) % 3), 1.90 + 0.25 * float((ci + 2) % 3), leafs, ci + 1)
	else:
		_wall_planter(pb, x1 - 1.50, wall_z, sgn, fy + 2.0, flowers[ci % flowers.size()], wood, wood_d, leafs)
	_wall_planter(pb, x0 + L * 0.58, wall_z, sgn, fy + 2.1, flowers[(ci + 2) % flowers.size()], wood, wood_d, leafs)
	if ci % 3 != 1:
		var lx: float = x0 + L * 0.30
		pb.bx("madera", lx, fy + 2.86, wall_z + sgn * 0.16, 0.07, 0.07, 0.34, wood_d)
		pb.bx("madera", lx, fy + 2.62, wall_z + sgn * 0.30, 0.05, 0.44, 0.05, wood_d)
		pb.bx("farol", lx, fy + 2.52, wall_z + sgn * 0.30, 0.19, 0.27, 0.19, Color("ffd9a0"))
		pb.bx("teja", lx, fy + 2.68, wall_z + sgn * 0.30, 0.25, 0.06, 0.25, Color("2f3740"))
		pb.bx("madera", lx, fy + 2.39, wall_z + sgn * 0.30, 0.09, 0.05, 0.09, gold)
	if ci % 4 == 0 or ci % 4 == 2:
		var px: float = x0 + L * 0.74
		var py: float = fy + 2.95
		pb.bx("madera", px, py, wall_z + sgn * 0.05, 0.86, 0.40, 0.08, wood_d)
		pb.bx("madera", px, py, wall_z + sgn * 0.10, 0.72, 0.28, 0.04, Color("3b2a22"))
		for k in 3:
			pb.bx("madera", px - 0.20 + 0.20 * float(k), py + 0.02, wall_z + sgn * 0.13, 0.07, 0.18 - 0.04 * float((ci + k) % 2), 0.02, gold)
	if ci % 2 == 0:
		pb.cyl("madera", x0 + 0.65, fy + 0.29, wall_z + sgn * 0.34, 0.24, 0.58, wood, 10)
		pb.cyl("madera", x0 + 0.65, fy + 0.46, wall_z + sgn * 0.34, 0.255, 0.05, Color("3b2a22"), 10)
		pb.cyl("madera", x0 + 0.65, fy + 0.12, wall_z + sgn * 0.34, 0.255, 0.05, Color("3b2a22"), 10)
		pb.cyl("piedra", x0 + 0.65, fy + 0.77, wall_z + sgn * 0.34, 0.22, 0.36, Color("b0684a"), 8)
		pb.bx("hoja", x0 + 0.65, fy + 1.08, wall_z + sgn * 0.34, 0.44, 0.32, 0.42, leafs[ci % leafs.size()])
		pb.bx("hoja", x0 + 0.63, fy + 1.28, wall_z + sgn * 0.34, 0.30, 0.20, 0.28, leafs[(ci + 1) % leafs.size()])
	elif ci % 3 == 0:
		pb.bb("madera", x1 - 0.72, fy, wall_z + sgn * 0.36, 0.52, 0.40, 0.44, wood, Vector3(0, 0.15, 0))
		pb.bb("madera", x1 - 0.72, fy + 0.40, wall_z + sgn * 0.36, 0.42, 0.32, 0.38, wood_d, Vector3(0, -0.1, 0))
		pb.cyl("madera", x1 - 1.35, fy + 0.18, wall_z + sgn * 0.32, 0.21, 0.36, Color("a98b55"), 8)


static func _vine(pb, vx: float, wall_z: float, sgn: float, fy: float, w: float, h: float, leafs: Array, sd: int) -> void:
	var wood := Color("5a3a28")
	pb.bx("madera", vx - w * 0.42, fy + h * 0.5, wall_z + sgn * 0.05, 0.05, h, 0.05, wood)
	pb.bx("madera", vx + w * 0.42, fy + h * 0.5, wall_z + sgn * 0.05, 0.05, h, 0.05, wood)
	for j in 3:
		pb.bx("madera", vx, fy + h * (0.28 + 0.24 * float(j)), wall_z + sgn * 0.05, w, 0.045, 0.045, wood)
	var n: int = 4 + (sd % 2)
	for j in n:
		var t: float = float(j) / float(maxi(1, n - 1))
		var bw: float = w * (0.9 - 0.35 * t) + w * 0.12 * float((sd + j) % 2)
		var bh: float = h * 0.30
		var cx: float = vx + (0.12 * float((sd + j) % 3) - 0.12) * w
		var cy: float = fy + 0.28 + t * (h - 0.60) + 0.05 * float(j % 2)
		pb.bx("hoja", cx, cy, wall_z + sgn * 0.12, bw, bh, 0.13, leafs[(sd + j) % leafs.size()])
	for j in 2:
		var fx: float = vx + (0.28 * float((sd + j * 2) % 3) - 0.28) * w
		var fy2: float = fy + 0.55 + 0.30 * float((sd + j) % 3) + (h - 1.6) * 0.5
		pb.bx("hoja", fx, fy2, wall_z + sgn * 0.20, 0.16, 0.14, 0.10, Color("e0a5b8") if ((sd + j) % 2 == 0) else Color("e8d8a0"))


static func _wall_planter(pb, px: float, wall_z: float, sgn: float, py: float, flower_col: Color, wood: Color, wood_d: Color, leafs: Array) -> void:
	pb.bx("madera", px, py, wall_z + sgn * 0.16, 1.05, 0.28, 0.30, wood)
	pb.bx("madera", px, py + 0.13, wall_z + sgn * 0.16, 1.10, 0.06, 0.34, wood_d)
	for sx in [-0.36, 0.36]:
		pb.bx("madera", px + sx, py - 0.20, wall_z + sgn * 0.09, 0.06, 0.20, 0.18, wood_d)
	pb.bx("hoja", px, py + 0.24, wall_z + sgn * 0.18, 0.94, 0.22, 0.26, leafs[0])
	pb.bx("hoja", px - 0.22, py + 0.34, wall_z + sgn * 0.20, 0.38, 0.20, 0.22, leafs[1])
	pb.bx("hoja", px + 0.24, py + 0.33, wall_z + sgn * 0.20, 0.34, 0.18, 0.22, leafs[2])
	for k in 3:
		pb.bx("hoja", px - 0.32 + 0.32 * float(k), py + 0.40 + 0.04 * float(k % 2), wall_z + sgn * 0.27, 0.16, 0.14, 0.12, flower_col)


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


static func _report(st: Dictionary, slope_pots: int, cfg: Dictionary) -> Dictionary:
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
	var conflicts := _contiguous_conflicts(houses)
	var empty: Dictionary = Check.empty_run(cfg, st["model"], st["lots"], props, trees, pots, st["feature_rects"])
	var vis: Dictionary = Check.visible_levels(cfg, st["model"])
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
	var plaza_now := 0
	for p in props:
		var k := str(p["kind"])
		prop_kinds[k] = int(prop_kinds.get(k, 0)) + 1
		if str(p["group"]) == "street":
			street_now += 1
		elif str(p["group"]) == "plaza":
			plaza_now += 1
	var inlays: Array = st["paving_inlays"]
	var beds: Array = st["paving_beds"]
	var plaza_info := {
		"rect": Plaza.PLAZA_RECT, "center": [0.0, -133.0],
		"pavilion": {"center": [Plaza.PAX, Plaza.PAZ], "platform": [-17.5, -138.0, -5.5, -128.0], "top_y": 8.12, "height_m": 10.3},
		"arco": {"x": 0.0, "z": -142.8, "light_m": 6.76},
		"inlays": inlays.size(), "beds": beds.size(), "props": plaza_now,
	}
	return {
		"district": DISTRICT,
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
		"plaza_props_total": plaza_now,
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
		"lit_phase": "aleatorio por casa con semilla fija (rng.randi_range(0, 2))",
		"contiguous_conflicts": conflicts,
		"empty_run": empty,
		"visible_levels": vis["levels"],
		"visible_levels_count": int(vis["count"]),
		"visible_levels_expected": 8,
		"paving": {"inlays": inlays, "beds": beds},
		"plaza": plaza_info,
		"stairs_dressing_pots": slope_pots,
		"determinism": "semilla 20261225; sin randomize(); barrido por listas fijas",
	}
