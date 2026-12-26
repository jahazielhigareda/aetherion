extends RefCounted
# Muestreo de la puerta de calidad de la Fase C (Barrio de las Campanas):
# - tramo maximo de superficie plana vacia (criterio 1)
# - alturas de terraza visibles desde la plaza con rayos de visibilidad (criterio 2)

const Terrain = preload("res://_city_terrain.gd")

const Z0 := -192.0
const Z1 := -118.0
const EYE_H := 1.7
const VIS_TARGETS := [
	{"id": "ribera", "x": 0.0, "z": -52.0, "y": 0.0},
	{"id": "mercado", "x": 0.0, "z": -77.0, "y": 3.6},
	{"id": "oficios", "x": 0.0, "z": -104.0, "y": 4.6},
	{"id": "campanas_plaza", "x": 0.0, "z": -133.0, "y": 7.6},
	{"id": "campanas_alta", "x": 0.0, "z": -165.0, "y": 9.2},
	{"id": "colina_1", "x": 0.0, "z": -210.0, "y": 12.5},
	{"id": "colina_2", "x": 0.0, "z": -243.0, "y": 15.0},
	{"id": "colina_3", "x": 0.0, "z": -274.0, "y": 18.0},
]


static func _rect_edge_dist(r: Array, x: float, z: float) -> float:
	var x0: float = float(r[0])
	var z0: float = float(r[1])
	var x1: float = float(r[2])
	var z1: float = float(r[3])
	if x >= x0 and x <= x1 and z >= z0 and z <= z1:
		return minf(minf(x - x0, x1 - x), minf(z - z0, z1 - z))
	var qx: float = clampf(x, x0, x1)
	var qz: float = clampf(z, z0, z1)
	return Vector2(x - qx, z - qz).length()


static func _segment_hits_box(a: Vector3, b: Vector3, mn: Vector3, mx: Vector3) -> bool:
	# Interseccion segmento A->B con caja AABB usando slabs.
	var d: Vector3 = b - a
	var tmin := 0.01
	var tmax := 0.99
	for axis in 3:
		var o: float = a[axis]
		var dd: float = d[axis]
		var lo: float = mn[axis]
		var hi: float = mx[axis]
		if absf(dd) < 0.000001:
			if o < lo or o > hi:
				return false
			continue
		var t1: float = (lo - o) / dd
		var t2: float = (hi - o) / dd
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return false
	return true


static func visible_levels(cfg: Dictionary, model: Dictionary) -> Dictionary:
	var solids: Array = model.get("solids", [])
	var eyes: Array = [[0.0, -133.0], [2.5, -133.0], [8.0, -133.0], [14.0, -133.0], [0.0, -140.0], [0.0, -126.0], [16.0, -126.5], [16.0, -139.5]]
	var out: Array = []
	var ys_seen := {}
	for t in VIS_TARGETS:
		var tx: float = float(t["x"])
		var tz: float = float(t["z"])
		var ty: float = Terrain.mode_floor(model["floors"], tx, tz)
		if is_nan(ty):
			ty = float(t["y"])
		var target := Vector3(tx, ty + 0.28, tz)
		var from_eye := -1
		for ei in range(eyes.size()):
			var ex: float = float(eyes[ei][0])
			var ez: float = float(eyes[ei][1])
			var eye := Vector3(ex, 7.6 + EYE_H, ez)
			var blocked := false
			for s in solids:
				var mn := Vector3(float(s["x"]) + 0.02, float(s["y"]) + 0.02, float(s["z"]) + 0.02)
				var mx := Vector3(float(s["X"]) - 0.02, float(s["top"]) - 0.02, float(s["Z"]) - 0.02)
				if mx.x <= mn.x or mx.y <= mn.y or mx.z <= mn.z:
					continue
				if _segment_hits_box(eye, target, mn, mx):
					blocked = true
					break
			if not blocked:
				from_eye = ei
				break
		var vis: bool = from_eye >= 0
		if vis:
			ys_seen[snappedf(ty, 0.01)] = true
		out.append({"id": str(t["id"]), "y": snappedf(ty, 0.01), "visible": vis, "eye_index": from_eye})
	return {"levels": out, "count": ys_seen.size(), "targets": VIS_TARGETS.size()}


static func empty_run(cfg: Dictionary, model: Dictionary, houses: Array, props: Array, trees: Array, pots: Array, paving_rects: Array) -> Dictionary:
	# Grid de 1 m sobre el barrio; se salta el interior de casas y solidos.
	var land: Array = []
	for lf in model.get("land_floors", []):
		if float(lf["z1"]) >= Z0 and float(lf["z0"]) <= Z1:
			land.append(lf)
	# Puntos con feature (props, arboles, macetas) en rejilla espacial de 6 m.
	var cell := 6.0
	var grid := {}
	var pts: Array = []
	for arr in [props, trees, pots]:
		for it in arr:
			var px: float = float(it["x"])
			var pz: float = float(it["z"])
			if pz < Z0 or pz > Z1:
				continue
			pts.append(Vector2(px, pz))
			var k := Vector2i(int(floor(px / cell)), int(floor(pz / cell)))
			if not grid.has(k):
				grid[k] = []
			grid[k].append(Vector2(px, pz))
	# Rectangulos cuyos bordes cuentan como cambio de suelo, desnivel o hueco.
	var rects: Array = []
	for st in cfg.get("streets", []):
		if float(st["z1"]) >= Z0 and float(st["z0"]) <= Z1:
			rects.append([float(st["x0"]), float(st["z0"]), float(st["x1"]), float(st["z1"])])
	for pz in cfg.get("plazas", []):
		if float(pz["z1"]) >= Z0 and float(pz["z0"]) <= Z1:
			rects.append([float(pz["x0"]), float(pz["z0"]), float(pz["x1"]), float(pz["z1"])])
	for h in houses:
		var hr: Array = h["rect"]
		rects.append([float(hr[0]), float(hr[1]), float(hr[2]), float(hr[3])])
	for w in model.get("retaining_walls", []):
		if float(w["z1"]) >= Z0 and float(w["z0"]) <= Z1:
			rects.append([float(w["x0"]), float(w["z0"]), float(w["x1"]), float(w["z1"])])
	for s in cfg.get("stairs", []):
		if float(s["z1"]) >= Z0 and float(s["z0"]) <= Z1:
			rects.append([float(s["x0"]), float(s["z0"]), float(s["x1"]), float(s["z1"])])
	for r in cfg.get("ramps", []):
		if float(r["z1"]) >= Z0 and float(r["z0"]) <= Z1:
			rects.append([float(r["x0"]), float(r["z0"]), float(r["x1"]), float(r["z1"])])
	# Muros perimetrales este y oeste (borde interior).
	rects.append([-150.0, Z0, -145.8, Z1])
	rects.append([145.8, Z0, 150.0, Z1])
	for pr in paving_rects:
		rects.append([float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3])])
	# Solidos y casas donde no se muestrea.
	var blocks: Array = []
	for h in houses:
		var hr2: Array = h["rect"]
		blocks.append([float(hr2[0]) - 0.05, float(hr2[1]) - 0.05, float(hr2[2]) + 0.05, float(hr2[3]) + 0.05, 999.0])
	for s in model.get("solids", []):
		blocks.append([float(s["x"]), float(s["z"]), float(s["X"]), float(s["Z"]), float(s["top"])])
	var max_d := 0.0
	var max_at := [0.0, 0.0]
	var sum_d := 0.0
	var count := 0
	var over6 := 0
	var x := -145.0
	while x <= 145.001:
		var z := -191.0
		while z <= -119.001:
			z += 1.0
			# Suelo de tierra en la terraza.
			var fy := NAN
			for lf in land:
				if x >= float(lf["x0"]) and x <= float(lf["x1"]) and z >= float(lf["z0"]) and z <= float(lf["z1"]):
					fy = float(lf["y"])
					break
			if is_nan(fy):
				continue
			var skip := false
			for b in blocks:
				if x >= float(b[0]) and x <= float(b[2]) and z >= float(b[1]) and z <= float(b[3]) and float(b[4]) > fy + 0.25:
					skip = true
					break
			if skip:
				continue
			# Distancia a puntos de feature en celdas vecinas.
			var best2 := 1.0e12
			var gx: int = int(floor(x / cell))
			var gz: int = int(floor(z / cell))
			for ox in range(-1, 2):
				for oz in range(-1, 2):
					var kk := Vector2i(gx + ox, gz + oz)
					if grid.has(kk):
						for p in grid[kk]:
							var dx: float = float(p.x) - x
							var dz: float = float(p.y) - z
							var d2: float = dx * dx + dz * dz
							if d2 < best2:
								best2 = d2
			var best: float = sqrt(best2) if best2 < 1.0e11 else 7.0
			if best <= 1.0:
				sum_d += best
				count += 1
				continue
			# Distancia a bordes de rectangulos.
			for r in rects:
				var rd: float = _rect_edge_dist(r, x, z)
				if rd < best:
					best = rd
					if best <= 0.5:
						break
			sum_d += best
			count += 1
			if best > 6.0:
				over6 += 1
			if best > max_d:
				max_d = best
				max_at = [x, z]
		x += 1.0
	return {
		"max_m": snappedf(max_d, 0.01),
		"at": [snappedf(float(max_at[0]), 0.01), snappedf(float(max_at[1]), 0.01)],
		"samples": count,
		"mean_m": snappedf(sum_d / maxf(1.0, float(count)), 0.01),
		"over_6m": over6,
	}
