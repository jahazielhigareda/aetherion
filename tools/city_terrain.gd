extends RefCounted
# Modelo del terreno de Valdoria rehecha (Fase B): terrazas, huecos, muros de contencion,
# escaleras, rampas, puentes, murallas, puertas, suelos, solidos, arboles, macetas y luces.

const Plan = preload("res://_city_plan.gd")

const TERRACE_COLORS := {
	"muelle_sur": "#8b8880", "viejo": "#a69e90", "ribera": "#8f8d86", "mercado": "#b8946a",
	"oficios": "#858f98", "campanas_baja": "#cfc3ae", "campanas_alta": "#c9bca6",
	"colina_1": "#9aa391", "colina_2": "#8f9c88", "colina_3": "#a3a88f",
}

const TREE_COLORS := {
	"sofora": Color("6f9550"), "ciruelo": Color("7a9450"), "sauce": Color("7fa86a"), "ginkgo": Color("c2b24a"),
	"bambu": Color("8aa84c"), "cerezo": Color("e0a5b8"), "osmanthus": Color("6e8f4a"), "pino": Color("4e7a55"),
	"arbol_frutal": Color("6d9450"),
}


static func r2(v: float) -> float:
	return snappedf(v, 0.01)


static func inside(rect: Array, x: float, z: float) -> bool:
	return x >= float(rect[0]) - 0.0001 and x <= float(rect[2]) + 0.0001 and z >= float(rect[1]) - 0.0001 and z <= float(rect[3]) + 0.0001


static func block_rects(cfg: Dictionary) -> Array:
	var c: Dictionary = cfg.get("city", {})
	var x0 := float(c.get("x0", -150))
	var z0 := float(c.get("z0", -286))
	var x1 := float(c.get("x1", 150))
	var z1 := float(c.get("z1", 14))
	var bs := float(c.get("block_size", 32))
	var cols := int(c.get("block_cols", 10))
	var rows := int(c.get("block_rows", 10))
	var out: Array = []
	for row in rows:
		for col in cols:
			var bx0: float = x0 + float(col) * bs
			var bz0: float = z0 + float(row) * bs
			var bx1: float = minf(bx0 + bs, x1)
			var bz1: float = minf(bz0 + bs, z1)
			var idx: int = row * cols + col
			out.append({"index": idx, "col": col, "row": row, "id": "b%02d" % idx, "x0": r2(bx0), "z0": r2(bz0), "x1": r2(bx1), "z1": r2(bz1)})
	return out


static func terrace_at(cfg: Dictionary, x: float, z: float) -> Dictionary:
	for t in cfg.get("terraces", []):
		if x >= float(t["x0"]) - 0.0001 and x <= float(t["x1"]) + 0.0001 and z >= float(t["z0"]) - 0.0001 and z <= float(t["z1"]) + 0.0001:
			for ex in t.get("exclude", []):
				if inside(ex, x, z):
					return {}
			return t
	return {}


static func _slope_cut_ok(cfg: Dictionary, s: Dictionary) -> bool:
	var cx: float = (float(s["x0"]) + float(s["x1"])) * 0.5
	var cz: float = (float(s["z0"]) + float(s["z1"])) * 0.5
	return not terrace_at(cfg, cx, cz).is_empty()


static func _preview_land(rec: Dictionary) -> Dictionary:
	return {
		"name": rec["name"], "x": rec["x0"], "z": rec["z0"], "X": rec["x1"], "Z": rec["z1"],
		"y": rec["y"], "type": "land", "terrace": rec["terrace"],
	}


static func _preview_slope(s: Dictionary, kind: String, name_tail := "") -> Dictionary:
	var d := {
		"name": str(s["id"]) + name_tail, "x": s["x0"], "z": s["z0"], "X": s["x1"], "Z": s["z1"],
		"y": s["y0"], "end": s["y1"], "axis": s["axis"], "type": "stairs" if kind == "stairs" else "ramp",
		"kind": kind,
	}
	return d


# Divide un rectangulo [x0,z0,x1,z1] en celdas por cortes y overlays y fusiona por color.
static func build_land_floors(cfg: Dictionary, terraces: Array, cuts_all: Array, overlays: Array) -> Array:
	var out: Array = []
	for t in terraces:
		var x0 := float(t["x0"])
		var z0 := float(t["z0"])
		var x1 := float(t["x1"])
		var z1 := float(t["z1"])
		var y := float(t["y"])
		var tcolor := str(TERRACE_COLORS.get(str(t["id"]), "#9a978e"))
		var holes: Array = []
		var xs: Array = [x0, x1]
		var zs: Array = [z0, z1]
		var add_cut := func(r: Array) -> void:
			var c0: float = maxf(x0, float(r[0]))
			var c1: float = minf(x1, float(r[2]))
			var d0: float = maxf(z0, float(r[1]))
			var d1: float = minf(z1, float(r[3]))
			if c1 > c0 + 0.001 and d1 > d0 + 0.001:
				holes.append([c0, d0, c1, d1])
				xs.append(r2(c0)); xs.append(r2(c1)); zs.append(r2(d0)); zs.append(r2(d1))
		for ex in t.get("exclude", []):
			add_cut.call(ex)
		for c in cuts_all:
			add_cut.call([c["x0"], c["z0"], c["x1"], c["z1"]])
		var ovs: Array = []
		for ov in overlays:
			var ix0: float = maxf(x0, float(ov["x0"]))
			var ix1: float = minf(x1, float(ov["x1"]))
			var iz0: float = maxf(z0, float(ov["z0"]))
			var iz1: float = minf(z1, float(ov["z1"]))
			if ix1 > ix0 + 0.001 and iz1 > iz0 + 0.001:
				ovs.append([ix0, iz0, ix1, iz1, str(ov["color"])])
				xs.append(r2(ix0)); xs.append(r2(ix1)); zs.append(r2(iz0)); zs.append(r2(iz1))
		xs = _unique_sorted(xs)
		zs = _unique_sorted(zs)
		var nx: int = xs.size() - 1
		var nz: int = zs.size() - 1
		if nx <= 0 or nz <= 0:
			continue
		var grid: Array = []
		for j in range(nz):
			var row: Array = []
			for i in range(nx):
				var cx: float = (float(xs[i]) + float(xs[i + 1])) * 0.5
				var cz: float = (float(zs[j]) + float(zs[j + 1])) * 0.5
				var hole := false
				for h in holes:
					if cx > float(h[0]) - 0.0001 and cx < float(h[2]) + 0.0001 and cz > float(h[1]) - 0.0001 and cz < float(h[3]) + 0.0001:
						hole = true
						break
				if hole:
					row.append("")
					continue
				var col := tcolor
				for ov in ovs:
					if cx > float(ov[0]) - 0.0001 and cx < float(ov[2]) + 0.0001 and cz > float(ov[1]) - 0.0001 and cz < float(ov[3]) + 0.0001:
						col = str(ov[4])
				row.append(col)
			grid.append(row)
		# Fusion horizontal por fila y vertical solo con la fila inmediatamente anterior.
		var all_rects: Array = []
		var serial := 0
		var prev_map := {}
		for j in range(nz):
			var row_rects: Array = []
			var i := 0
			while i < nx:
				var col: String = str(grid[j][i])
				if col == "":
					i += 1
					continue
				var i2 := i + 1
				while i2 < nx and str(grid[j][i2]) == col:
					i2 += 1
				row_rects.append({"x0": xs[i], "x1": xs[i2], "z0": zs[j], "z1": zs[j + 1], "color": col})
				i = i2
			var cur_map := {}
			for rr in row_rects:
				var key: String = "%s|%s|%s" % [str(rr["color"]), str(rr["x0"]), str(rr["x1"])]
				if prev_map.has(key):
					var pr: Dictionary = prev_map[key]
					pr["z1"] = rr["z1"]
					cur_map[key] = pr
				else:
					all_rects.append(rr)
					cur_map[key] = rr
			prev_map = cur_map
		for pr in all_rects:
			serial += 1
			out.append({
				"name": "%s_%03d" % [str(t["id"]), serial], "terrace": str(t["id"]),
				"x0": r2(float(pr["x0"])), "z0": r2(float(pr["z0"])), "x1": r2(float(pr["x1"])), "z1": r2(float(pr["z1"])),
				"y": r2(y), "color": str(pr["color"]),
			})
	return out


static func _unique_sorted(arr: Array) -> Array:
	var vals: Array = []
	for v in arr:
		vals.append(r2(float(v)))
	vals.sort()
	var out: Array = []
	for v in vals:
		if out.is_empty() or absf(float(out[out.size() - 1]) - float(v)) > 0.004:
			out.append(v)
	return out


static func build_retaining_walls(cfg: Dictionary, slopes_all: Array) -> Array:
	var terraces: Array = cfg.get("terraces", [])
	var out: Array = []
	var core: Array = cfg.get("preserved", {}).get("rect", [-14, -25, 14, 14])
	for north in terraces:
		for south in terraces:
			if absf(float(north["z1"]) - float(south["z0"])) > 0.01:
				continue
			if north == south:
				continue
			var yn := float(north["y"])
			var ys := float(south["y"])
			if absf(yn - ys) < 0.01:
				continue
			var bnd := float(north["z1"])
			var low: float = minf(yn, ys)
			var high: float = maxf(yn, ys)
			var xa: float = maxf(float(north["x0"]), float(south["x0"]))
			var xb: float = minf(float(north["x1"]), float(south["x1"]))
			var gaps: Array = []
			for s in slopes_all:
				if float(s["z0"]) <= bnd + 0.01 and float(s["z1"]) >= bnd - 0.01:
					gaps.append([float(s["x0"]), float(s["x1"])])
			var breaks: Array = [xa, xb]
			for g in gaps:
				breaks.append(clampf(float(g[0]), xa, xb))
				breaks.append(clampf(float(g[1]), xa, xb))
			if absf(bnd + 25.0) < 0.01:
				breaks.append(float(core[0]))
				breaks.append(float(core[2]))
			breaks = _unique_sorted(breaks)
			var serial := 0
			for i in range(breaks.size() - 1):
				var a := float(breaks[i])
				var b := float(breaks[i + 1])
				if b - a < 0.05:
					continue
				var mid: float = (a + b) * 0.5
				var gap := false
				for g in gaps:
					if mid > float(g[0]) - 0.001 and mid < float(g[1]) + 0.001:
						gap = true
						break
				if gap:
					continue
				var hi: float = high
				if absf(bnd + 25.0) < 0.01 and mid > float(core[0]) - 0.001 and mid < float(core[2]) + 0.001:
					hi = 1.8  # muro bajo la terraza preservada del campanario
				serial += 1
				out.append({
					"id": "muro_%s_%02d" % [str(north["id"]), serial],
					"boundary": r2(bnd), "x0": r2(a), "x1": r2(b),
					"z0": r2(bnd - 0.22), "z1": r2(bnd + 0.22),
					"y_low": r2(low), "y_high": r2(hi), "layer_from": str(south["id"]), "layer_to": str(north["id"]),
				})
	return out


static func build_perimeter(cfg: Dictionary) -> Array:
	var out: Array = []
	# Muros norte y sur (paralelos al eje x).
	out.append({"id": "muralla_sur_oeste", "side": "south", "x0": -150.0, "z0": 13.4, "x1": -14.0, "z1": 14.6, "y_low": 1.0, "y_high": 7.0})
	out.append({"id": "muralla_sur_este", "side": "south", "x0": 14.0, "z0": 13.4, "x1": 150.0, "z1": 14.6, "y_low": 1.0, "y_high": 7.0})
	out.append({"id": "muralla_norte_oeste", "side": "north", "x0": -150.0, "z0": -286.6, "x1": -4.0, "z1": -285.4, "y_low": 18.0, "y_high": 24.0})
	out.append({"id": "muralla_norte_este", "side": "north", "x0": 4.0, "z0": -286.6, "x1": 150.0, "z1": -285.4, "y_low": 18.0, "y_high": 24.0})
	# Muros este y oeste por bandas de terraza.
	var bands := [
		[-286.0, -258.0, 18.0], [-258.0, -228.0, 15.0], [-228.0, -192.0, 12.5], [-192.0, -154.0, 9.2],
		[-154.0, -118.0, 7.6], [-118.0, -90.0, 4.6], [-90.0, -82.0, 3.6], [-74.0, -60.0, 3.6],
		[-60.0, -37.0, 0.0], [-29.0, -25.0, 0.0], [-25.0, 14.0, 1.0],
	]
	for side in [-1.0, 1.0]:
		var sname: String = "oeste" if side < 0.0 else "este"
		var xa: float = side * 150.0 - 0.6
		var xb: float = side * 150.0 + 0.6
		var serial := 0
		for b in bands:
			serial += 1
			out.append({
				"id": "muralla_%s_%02d" % [sname, serial], "side": sname,
				"x0": r2(xa), "z0": float(b[0]), "x1": r2(xb), "z1": float(b[1]),
				"y_low": float(b[2]), "y_high": float(b[2]) + 6.0,
			})
	return out


static func build_slopes(cfg: Dictionary) -> Array:
	var out: Array = []
	for s in cfg.get("stairs", []):
		if not _slope_cut_ok(cfg, s):
			push_warning("escalera sin terraza: " + str(s.get("id", "")))
		out.append({"id": s["id"], "kind": "stairs", "x0": float(s["x0"]), "z0": float(s["z0"]), "x1": float(s["x1"]), "z1": float(s["z1"]), "axis": str(s["axis"]), "y0": float(s["y0"]), "y1": float(s["y1"]), "steps": int(s.get("steps", 0))})
	for r in cfg.get("ramps", []):
		if not _slope_cut_ok(cfg, r):
			push_warning("rampa sin terraza: " + str(r.get("id", "")))
		out.append({"id": r["id"], "kind": "ramp", "x0": float(r["x0"]), "z0": float(r["z0"]), "x1": float(r["x1"]), "z1": float(r["z1"]), "axis": str(r["axis"]), "y0": float(r["y0"]), "y1": float(r["y1"]), "steps": 0})
	return out


static func mode_floor(floors: Array, x: float, z: float) -> float:
	# Altura de suelo pisable en (x,z); devuelve NAN si no hay.
	var best := INF
	var y := NAN
	for f in floors:
		if x < float(f["x"]) - 0.0001 or x > float(f["X"]) + 0.0001 or z < float(f["z"]) - 0.0001 or z > float(f["Z"]) + 0.0001:
			continue
		var val: float = float(f["y"])
		if f.has("axis"):
			if str(f["axis"]) == "z":
				val = lerpf(float(f["y"]), float(f["end"]), (z - float(f["z"])) / (float(f["Z"]) - float(f["z"])))
			elif str(f["axis"]) == "x":
				val = lerpf(float(f["y"]), float(f["end"]), (x - float(f["x"])) / (float(f["X"]) - float(f["x"])))
		if not f.has("axis"):
			return val
		if val < best:
			best = val
			y = val
	return y


static func build_model(cfg: Dictionary) -> Dictionary:
	var slopes := build_slopes(cfg)
	var cuts: Array = []
	for s in slopes:
		cuts.append({"x0": s["x0"], "z0": s["z0"], "x1": s["x1"], "z1": s["z1"]})
	var overlays: Array = []
	for st in cfg.get("streets", []):
		overlays.append({"x0": float(st["x0"]), "z0": float(st["z0"]), "x1": float(st["x1"]), "z1": float(st["z1"]), "color": str(st["color"]), "id": str(st["id"])})
	for pz in cfg.get("plazas", []):
		overlays.append({"x0": float(pz["x0"]), "z0": float(pz["z0"]), "x1": float(pz["x1"]), "z1": float(pz["z1"]), "color": str(pz["color"]), "id": str(pz["id"])})
	var land := build_land_floors(cfg, cfg.get("terraces", []), cuts, overlays)
	var floors: Array = []
	for lf in land:
		var pf := _preview_land(lf)
		floors.append(pf)
	var bridge_slopes: Array = []
	for b in cfg.get("bridges", []):
		var bx := float(b["x"])
		var bw := float(b["width"])
		var z0 := float(b["z0"])
		var z1 := float(b["z1"])
		var mid: float = (z0 + z1) * 0.5
		var rise := float(b.get("rise", 0.3))
		var sur := {"id": str(b["id"]), "kind": "bridge", "x0": bx - bw * 0.5, "z0": z0, "x1": bx + bw * 0.5, "z1": mid, "axis": "z", "y0": 0.0, "y1": rise, "steps": 0, "bridge": b}
		var nor := {"id": str(b["id"]), "kind": "bridge", "x0": bx - bw * 0.5, "z0": mid, "x1": bx + bw * 0.5, "z1": z1, "axis": "z", "y0": rise, "y1": 0.0, "steps": 0, "bridge": b}
		bridge_slopes.append(sur)
		bridge_slopes.append(nor)
		floors.append(_preview_slope(sur, "bridge", "_sur"))
		floors.append(_preview_slope(nor, "bridge", "_norte"))
	for s in slopes:
		floors.append(_preview_slope(s, str(s["kind"])))
	# Muros de contencion y perimetro.
	var retaining := build_retaining_walls(cfg, slopes)
	var perimeter := build_perimeter(cfg)
	# Solidos.
	var solids: Array = []
	for w in retaining:
		solids.append({"name": str(w["id"]), "x": w["x0"], "z": w["z0"], "X": w["x1"], "Z": w["z1"], "y": w["y_low"], "top": w["y_high"], "kind": "muro"})
	for w in perimeter:
		solids.append({"name": str(w["id"]), "x": w["x0"], "z": w["z0"], "X": w["x1"], "Z": w["z1"], "y": w["y_low"], "top": w["y_high"], "kind": "muralla"})
	for s in slopes:
		var low: float = minf(float(s["y0"]), float(s["y1"]))
		var hi: float = maxf(float(s["y0"]), float(s["y1"]))
		for side in [-1.0, 1.0]:
			var r: Array = []
			if str(s["axis"]) == "z":
				if side < 0.0:
					r = [float(s["x0"]) - 0.26, float(s["z0"]), float(s["x0"]), float(s["z1"])]
				else:
					r = [float(s["x1"]), float(s["z0"]), float(s["x1"]) + 0.26, float(s["z1"])]
			else:
				if side < 0.0:
					r = [float(s["x0"]), float(s["z0"]) - 0.26, float(s["x1"]), float(s["z0"])]
				else:
					r = [float(s["x0"]), float(s["z1"]), float(s["x1"]), float(s["z1"]) + 0.26]
			solids.append({"name": "%s_pretil_%s" % [str(s["id"]), "o" if side < 0.0 else "e"], "x": r2(r[0]), "z": r2(r[1]), "X": r2(r[2]), "Z": r2(r[3]), "y": low, "top": hi + 0.22, "kind": "pretil"})
	for b in cfg.get("bridges", []):
		var bx := float(b["x"])
		var bw := float(b["width"])
		var z0 := float(b["z0"])
		var z1 := float(b["z1"])
		var rise := float(b.get("rise", 0.3))
		solids.append({"name": str(b["id"]) + "_baranda_o", "x": r2(bx - bw * 0.5), "z": z0, "X": r2(bx - bw * 0.5 + 0.3), "Z": z1, "y": -0.2, "top": r2(rise + 1.12), "kind": "barandilla"})
		solids.append({"name": str(b["id"]) + "_baranda_e", "x": r2(bx + bw * 0.5 - 0.3), "z": z0, "X": r2(bx + bw * 0.5), "Z": z1, "y": -0.2, "top": r2(rise + 1.12), "kind": "barandilla"})
	# Pilares de puertas.
	for g in cfg.get("gates", []):
		var floor_y := float(g.get("floor", 0.0))
		if str(g.get("side", "")) == "north":
			solids.append({"name": "puerta_norte_o", "x": -6.6, "z": -287.6, "X": -4.0, "Z": -284.4, "y": floor_y, "top": 25.0, "kind": "puerta"})
			solids.append({"name": "puerta_norte_e", "x": 4.0, "z": -287.6, "X": 6.6, "Z": -284.4, "y": floor_y, "top": 25.0, "kind": "puerta"})
		elif str(g.get("side", "")) in ["east", "west"]:
			var gx := float(g["x"])
			if bool(g.get("water", false)):
				solids.append({"name": str(g["id"]) + "_p1", "x": gx - 1.4, "z": -39.4, "X": gx + 1.4, "Z": -37.0, "y": -1.6, "top": 3.4, "kind": "puerta_agua"})
				solids.append({"name": str(g["id"]) + "_p2", "x": gx - 1.4, "z": -29.0, "X": gx + 1.4, "Z": -26.6, "y": -1.6, "top": 3.4, "kind": "puerta_agua"})
			else:
				var gz := float(g["z"])
				var hw2 := float(g["width"]) * 0.5
				solids.append({"name": str(g["id"]) + "_p1", "x": gx - 1.5, "z": gz - hw2 - 2.6, "X": gx + 1.5, "Z": gz - hw2, "y": floor_y, "top": 11.2, "kind": "puerta"})
				solids.append({"name": str(g["id"]) + "_p2", "x": gx - 1.5, "z": gz + hw2, "X": gx + 1.5, "Z": gz + hw2 + 2.6, "y": floor_y, "top": 11.2, "kind": "puerta"})
	# Bloques y cota de referencia.
	var blocks := block_rects(cfg)
	for b in blocks:
		var mx: float = (float(b["x0"]) + float(b["x1"])) * 0.5
		var mz: float = (float(b["z0"]) + float(b["z1"])) * 0.5
		var t := terrace_at(cfg, mx, mz)
		b["floor_y"] = r2(float(t.get("y", 0.0)))
	var model := {
		"seed": int(cfg.get("seed", 0)),
		"floors": floors,
		"land_floors": land,
		"slopes": slopes,
		"bridge_slopes": bridge_slopes,
		"retaining_walls": retaining,
		"perimeter_walls": perimeter,
		"solids": solids,
		"blocks": blocks,
		"gates": cfg.get("gates", []),
		"streets": cfg.get("streets", []),
		"plazas": cfg.get("plazas", []),
		"canal": cfg.get("canal", {}),
		"bridges": cfg.get("bridges", []),
	}
	model["trees"] = build_trees(cfg, floors)
	model["pots"] = build_pots(cfg, slopes, blocks, floors)
	model["lights"] = build_lights(cfg, terraces_map(cfg))
	return model


static func terraces_map(cfg: Dictionary) -> Dictionary:
	var out := {}
	for t in cfg.get("terraces", []):
		out[str(t["id"])] = float(t["y"])
	return out


static func _floor_ok(floors: Array, x: float, z: float) -> float:
	var y := mode_floor(floors, x, z)
	if is_nan(y):
		return NAN
	if absf(y - round(y * 10.0) / 10.0) > 0.15:
		return NAN
	return y


static func build_trees(cfg: Dictionary, floors: Array) -> Array:
	var out: Array = []
	var rng := Plan.make_rng(int(cfg.get("seed", 0)), 71)
	var over := []
	for s in cfg.get("stairs", []):
		over.append([float(s["x0"]) - 1.2, float(s["z0"]) - 1.2, float(s["x1"]) + 1.2, float(s["z1"]) + 1.2])
	for r in cfg.get("ramps", []):
		over.append([float(r["x0"]) - 1.2, float(r["z0"]) - 1.2, float(r["x1"]) + 1.2, float(r["z1"]) + 1.2])
	for b in cfg.get("bridges", []):
		over.append([float(b["x"]) - float(b["width"]) * 0.5 - 1.5, float(b["z0"]) - 1.5, float(b["x"]) + float(b["width"]) * 0.5 + 1.5, float(b["z1"]) + 1.5])
	for p in cfg.get("plazas", []):
		over.append([float(p["x0"]) + 0.8, float(p["z0"]) + 0.8, float(p["x1"]) - 0.8, float(p["z1"]) - 0.8])
	for r in cfg.get("rows", []):
		pass
	# No se plantan arboles dentro de las huellas de las casas.
	var row_zones: Array = []
	for row in cfg.get("rows", []):
		for seg in row.get("segments", []):
			if str(row.get("axis", "z")) == "z":
				row_zones.append([float(seg[0]), float(row["center"]) - float(row["depth"]) * 0.5 - 0.6, float(seg[1]), float(row["center"]) + float(row["depth"]) * 0.5 + 0.6])
			else:
				row_zones.append([float(row["center"]) - float(row["depth"]) * 0.5 - 0.6, float(seg[0]), float(row["center"]) + float(row["depth"]) * 0.5 + 0.6, float(seg[1])])
	var try_add := func(x: float, z: float, kind: String, hmin: float, hmax: float) -> void:
		if x < -146.0 or x > 146.0 or z < -282.0 or z > 10.5:
			return
		for o in over:
			if inside(o, x, z):
				return
		for o in row_zones:
			if inside(o, x, z):
				return
		for tr in out:
			if Vector2(float(tr["x"]) - x, float(tr["z"]) - z).length() < 2.6:
				return
		var y := _floor_ok(floors, x, z)
		if is_nan(y):
			return
		var h: float = lerpf(hmin, hmax, rng.randf())
		out.append({"x": r2(x), "z": r2(z), "y": r2(y), "h": r2(h), "kind": kind, "color": str(TREE_COLORS.get(kind, Color("6f9550")).to_html(false))})
	# Ribera: sauces en el paseo del canal.
	var tx := -138.0
	while tx <= 138.0:
		var near_bridge := false
		for bx in [0.0, -28.0, 28.0, -78.0, 78.0]:
			if absf(tx - bx) < 7.5:
				near_bridge = true
		if not near_bridge:
			try_add.call(tx, -38.45, "sauce", 4.6, 5.6)
		tx += 19.0
	# Calles este-oeste: mercado, oficios, campanas y barrios del sur.
	for spec in [[-76.5, 23.0, "ginkgo", -124.0, 124.0], [-104.5, 25.0, "bambu", -124.0, 124.0], [-146.0, 27.0, "cerezo", -124.0, 124.0], [-175.0, 27.0, "osmanthus", -124.0, 124.0], [-9.0, 21.0, "ciruelo", -136.0, 136.0]]:
		var zc: float = float(spec[0])
		var step: float = float(spec[1])
		var kind: String = str(spec[2])
		tx = float(spec[3]) + 6.0
		while tx <= float(spec[4]) - 4.0:
			var skip := absf(tx) < 8.0
			if zc > -190.0 and zc < -60.0:
				for sx in [56.0, 96.0]:
					if absf(absf(tx) - sx) < 5.0:
						skip = true
			if not skip:
				# En las calles del sur solo hay arboles fuera del casco preservado.
				if zc > -12.0 and absf(tx) < 16.0:
					skip = true
				if not skip:
					try_add.call(tx, zc, kind, 3.8, 4.8)
			tx += step
	# Colina alta: jardines junto a las hileras y la plaza de la cima.
	for spec2 in [[-70.0, -214.0, "pino"], [-50.0, -216.0, "cerezo"], [50.0, -214.0, "pino"], [70.0, -215.0, "ciruelo"], [-68.0, -246.0, "pino"], [-44.0, -245.5, "bambu"], [44.0, -245.5, "cerezo"], [68.0, -246.0, "pino"], [-62.0, -273.0, "cerezo"], [-34.0, -272.0, "pino"], [34.0, -272.0, "ciruelo"], [62.0, -273.0, "pino"], [-26.0, -280.0, "bambu"], [26.0, -280.0, "bambu"]]:
		try_add.call(float(spec2[0]), float(spec2[1]), str(spec2[2]), 4.2, 5.8)
	# Ribera interior entre las dos filas (patios).
	for spec3 in [[-96.0, -53.6, "sauce"], [-50.0, -53.6, "sauce"], [50.0, -53.6, "sauce"], [96.0, -53.6, "sauce"], [-96.0, -49.8, "ginkgo"], [96.0, -49.8, "ginkgo"]]:
		try_add.call(float(spec3[0]), float(spec3[1]), str(spec3[2]), 4.0, 5.0)
	return out


static func build_pots(cfg: Dictionary, slopes: Array, blocks: Array, floors: Array) -> Array:
	var out: Array = []
	var add := func(x: float, z: float, ci: int) -> void:
		if x < -148.0 or x > 148.0 or z < -284.0 or z > 12.5:
			return
		var y := _floor_ok(floors, x, z)
		if is_nan(y):
			return
		for p in out:
			if Vector2(float(p["x"]) - x, float(p["z"]) - z).length() < 1.4:
				return
		var cols := ["d94a3a", "e0b84a", "e5d8b8", "b878c0"]
		out.append({"x": r2(x), "z": r2(z), "y": r2(y), "flower": cols[ci % cols.size()]})
	var ci := 0
	for s in slopes:
		# Macetas a los lados del pie de cada escalera o rampa.
		var bottom_lo := float(s["y0"]) < float(s["y1"])
		if str(s["axis"]) == "z":
			var bz: float = float(s["z0"]) - 0.55 if bottom_lo else float(s["z1"]) + 0.55
			add.call(float(s["x0"]) - 0.55, bz, ci); ci += 1
			add.call(float(s["x1"]) + 0.55, bz, ci); ci += 1
		else:
			var bx: float = float(s["x0"]) - 0.55 if bottom_lo else float(s["x1"]) + 0.55
			add.call(bx, float(s["z0"]) - 0.55, ci); ci += 1
			add.call(bx, float(s["z1"]) + 0.55, ci); ci += 1
	for b in cfg.get("bridges", []):
		var bx := float(b["x"])
		var bw := float(b["width"])
		add.call(bx - bw * 0.5 - 0.6, float(b["z0"]) - 0.7, ci); ci += 1
		add.call(bx + bw * 0.5 + 0.6, float(b["z0"]) - 0.7, ci); ci += 1
		add.call(bx - bw * 0.5 - 0.6, float(b["z1"]) + 0.7, ci); ci += 1
		add.call(bx + bw * 0.5 + 0.6, float(b["z1"]) + 0.7, ci); ci += 1
	for pz in cfg.get("plazas", []):
		var x0 := float(pz["x0"]) + 1.1
		var x1 := float(pz["x1"]) - 1.1
		var z0 := float(pz["z0"]) + 1.1
		var z1 := float(pz["z1"]) - 1.1
		add.call(x0, z0, ci); ci += 1
		add.call(x1, z0, ci); ci += 1
		add.call(x0, z1, ci); ci += 1
		add.call(x1, z1, ci); ci += 1
	return out


static func build_lights(cfg: Dictionary, _tmap: Dictionary) -> Array:
	# Fase C: 9 luces reales en el Barrio de las Campanas + 5 en el resto (total 14, presupuesto <= 14).
	return [
		{"id": "luz_plaza_campanas", "x": 0.0, "y": 10.9, "z": -133.0, "range": 22.0, "energy": 1.15},
		{"id": "luz_pabellon_campanas", "x": -11.5, "y": 10.8, "z": -133.0, "range": 15.0, "energy": 1.1},
		{"id": "luz_campanas_sur_oeste", "x": -72.0, "y": 9.7, "z": -146.0, "range": 16.0, "energy": 1.0},
		{"id": "luz_campanas_sur_este", "x": 72.0, "y": 9.7, "z": -146.0, "range": 16.0, "energy": 1.0},
		{"id": "luz_campanas_alta", "x": 0.0, "y": 12.7, "z": -175.0, "range": 18.0, "energy": 1.05},
		{"id": "luz_campanas_alta_oeste", "x": -76.0, "y": 12.0, "z": -175.0, "range": 16.0, "energy": 1.0},
		{"id": "luz_campanas_alta_este", "x": 76.0, "y": 12.0, "z": -175.0, "range": 16.0, "energy": 1.0},
		{"id": "luz_callejon_oeste", "x": -70.0, "y": 9.5, "z": -133.4, "range": 12.0, "energy": 0.95},
		{"id": "luz_callejon_este", "x": 70.0, "y": 9.5, "z": -133.4, "range": 12.0, "energy": 0.95},
		{"id": "luz_puente_mayor", "x": 0.0, "y": 2.6, "z": -33.0, "range": 16.0, "energy": 1.0},
		{"id": "luz_plaza_mercado", "x": 0.0, "y": 6.6, "z": -77.0, "range": 20.0, "energy": 1.1},
		{"id": "luz_oficios", "x": 0.0, "y": 7.8, "z": -104.5, "range": 18.0, "energy": 1.05},
		{"id": "luz_plaza_colina", "x": 0.0, "y": 21.7, "z": -274.0, "range": 22.0, "energy": 1.15},
		{"id": "luz_ribera", "x": 0.0, "y": 3.4, "z": -43.0, "range": 16.0, "energy": 1.0},
	]
