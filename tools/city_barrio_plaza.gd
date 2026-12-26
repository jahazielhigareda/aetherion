extends RefCounted
# Plaza de las Campanas (Fase C): pabellon, arco ceremonial, solados, parterres,
# camas de muro, paseos laterales y props de plaza.

const Monuments = preload("res://_city_barrio_monuments.gd")
const Streets = preload("res://_city_barrio_streets.gd")

const PAX := -11.5
const PAZ := -133.0
const PY := 7.6
const PLAZA_RECT := [-22.0, -144.0, 22.0, -122.0]


static func _add_inlay(st: Dictionary, info: Dictionary, x0: float, z0: float, x1: float, z1: float, col_hex: String, h := 0.02) -> void:
	var pb = st["pb"]
	var col := Color(col_hex)
	pb.bb("piedra", (x0 + x1) * 0.5, PY, (z0 + z1) * 0.5, x1 - x0, h, z1 - z0, col)
	var rec := {"kind": "inlay", "rect": [x0, z0, x1, z1], "color": col_hex}
	st["paving_inlays"].append(rec)
	st["feature_rects"].append([x0, z0, x1, z1])
	info["inlays"] = int(info.get("inlays", 0)) + 1


static func _add_bed(st: Dictionary, info: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float, kind: int) -> void:
	var pb = st["pb"]
	Monuments.parterre(pb, x0, z0, x1, z1, y, kind)
	var rec := {"kind": "parterre", "rect": [x0, z0, x1, z1], "y": y, "bed": kind}
	st["paving_beds"].append(rec)
	st["feature_rects"].append([x0, z0, x1, z1])
	info["beds"] = int(info.get("beds", 0)) + 1


static func build_plaza_base(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var info := {"inlays": 0, "beds": 0}
	# Pabellon de las Campanas en el lado oeste de la plaza.
	Monuments.pabellon(pb, PAX, PAZ, PY)
	st["model"]["solids"].append({
		"name": "pabellon_campanas", "kind": "pabellon",
		"x": -18.5, "z": -138.45, "X": -4.3, "Z": -127.55, "y": 7.45, "top": 8.12,
	})
	# Arco ceremonial (paifang) en el borde norte, sobre la Calle Mayor.
	Monuments.arco(pb, 0.0, PY, -142.8)
	for sx in [-1.0, 1.0]:
		var sxf: float = float(sx)
		st["model"]["solids"].append({
			"name": "arco_campanas_%s" % ("o" if sxf < 0.0 else "e"), "kind": "arco",
			"x": sxf * 3.8 - 0.42, "z": -143.24, "X": sxf * 3.8 + 0.42, "Z": -142.36, "y": 7.45, "top": 12.3,
		})
	# Solados de la plaza (capas de 2 cm) sin solaparse con los huecos de escaleras.
	_add_inlay(st, info, -21.8, -143.9, 21.8, -143.2, "#c7b596")
	_add_inlay(st, info, -21.8, -122.8, -3.2, -122.1, "#c7b596")
	_add_inlay(st, info, 3.2, -122.8, 21.8, -122.1, "#c7b596")
	_add_inlay(st, info, -21.8, -143.2, -21.1, -122.8, "#c7b596")
	_add_inlay(st, info, 21.1, -143.2, 21.8, -122.8, "#c7b596")
	_add_inlay(st, info, -3.8, -143.2, -3.1, -122.8, "#b9a9c4")
	_add_inlay(st, info, 3.1, -143.2, 3.8, -122.8, "#b9a9c4")
	_add_inlay(st, info, -20.3, -142.4, -4.4, -123.6, "#d8c9ab")
	_add_inlay(st, info, 4.4, -142.4, 20.3, -123.6, "#d3c4a6")
	_add_inlay(st, info, 8.0, -137.2, 16.8, -128.8, "#e2d4b6", 0.032)
	_add_inlay(st, info, 10.2, -135.4, 14.6, -130.6, "#ccb996", 0.046)
	# Parterres de la plaza (4 camas en los bordes este-norte y este-sur).
	_add_bed(st, info, 5.2, -142.35, 10.4, -141.55, PY, 1)
	_add_bed(st, info, 12.0, -142.35, 17.2, -141.55, PY, 0)
	_add_bed(st, info, 5.2, -124.45, 10.4, -123.65, PY, 1)
	_add_bed(st, info, 12.0, -124.45, 17.2, -123.65, PY, 0)
	# Solados de los paseos del barrio (sin cruzar rampas ni escaleras).
	var paseo_inlays := [
		[-132.0, -122.9, -97.85, -118.7, "#cfc2a6"], [-94.15, -122.9, -57.85, -118.7, "#cfc2a6"], [-54.15, -122.9, -28.0, -118.7, "#cfc2a6"],
		[28.0, -122.9, 54.15, -118.7, "#cfc2a6"], [57.85, -122.9, 94.15, -118.7, "#cfc2a6"], [97.85, -122.9, 132.0, -118.7, "#cfc2a6"],
	]
	for pr in paseo_inlays:
		_add_inlay(st, info, float(pr[0]), float(pr[1]), float(pr[2]), float(pr[3]), str(pr[4]))
	var side_lanes := [
		[-141.2, -153.0, -136.8, -118.7, "#cdc0a4"], [136.8, -153.0, 141.2, -118.7, "#cdc0a4"],
		[-141.2, -191.4, -136.8, -154.6, "#cdc0a4"], [136.8, -191.4, 141.2, -154.6, "#cdc0a4"],
	]
	for sl in side_lanes:
		_add_inlay(st, info, float(sl[0]), float(sl[1]), float(sl[2]), float(sl[3]), str(sl[4]))
	st["plaza_base"] = info
	return info


static func _overlaps_gap(x0: float, x1: float, gaps: Array) -> bool:
	for g in gaps:
		if x0 < float(g[1]) + 0.45 and x1 > float(g[0]) - 0.45:
			return true
	return false


static func build_strip_beds(st: Dictionary) -> int:
	# Camas de flores al pie de los muros de contencion (z -154 y z -192),
	# dejando libres las salidas de las escaleras.
	var info := {"inlays": 0, "beds": 0}
	var gaps := [[-26.0, -23.0], [-3.0, 3.0], [23.0, 26.0]]
	var added := 0
	for band in [{"z0": -153.55, "z1": -152.35, "y": 7.6, "off": 0}, {"z0": -191.55, "z1": -190.35, "y": 9.2, "off": 1}]:
		var b: Dictionary = band
		var xb := -141.0
		var k := 0
		while xb + 4.2 <= 141.01:
			k += 1
			if not _overlaps_gap(xb, xb + 4.2, gaps):
				_add_bed(st, info, xb, float(b["z0"]), xb + 4.2, float(b["z1"]), float(b["y"]), (k + int(b["off"])) % 4)
				added += 1
			xb += 10.5
	return added


static func build_forecourt(st: Dictionary) -> int:
	# Explanada de la Calle Mayor alta: camino de piedra y parterres a ambos lados,
	# entre las hileras altas y sin tapar el eje de la calle.
	var info := {"inlays": 0, "beds": 0}
	for sx in [-1.0, 1.0]:
		var s: float = float(sx)
		if s > 0.0:
			_add_inlay(st, info, 3.5, -191.4, 4.9, -158.0, "#cfc2a6")
		else:
			_add_inlay(st, info, -4.9, -191.4, -3.5, -158.0, "#cfc2a6")
		var zs := [-188.8, -185.8, -182.8, -179.8, -170.8, -167.8, -164.8, -161.8]
		var kinds := [0, 1, 2, 3, 1, 0, 3, 2]
		for i in range(zs.size()):
			var xa: float = 6.0 if s > 0.0 else -10.6
			var xb: float = 10.6 if s > 0.0 else -6.0
			_add_bed(st, info, xa, float(zs[i]) - 0.7, xb, float(zs[i]) + 0.7, 9.2, int(kinds[i]))
	return int(info["beds"])


static func _place(st: Dictionary, kind: String, x: float, z: float, yaw: float, y := PY) -> bool:
	if not Streets.prop_ok(st, x, z, y, Streets.prop_radius(kind), ""):
		return false
	Streets.draw_prop(st, kind, x, y, z, yaw, 2, 1)
	Streets.record_prop(st, kind, x, y, z, "plaza", "plaza_campanas", 0.0, yaw)
	return true


static func build_plaza_props(st: Dictionary) -> int:
	var count := 0
	# Faroles de piedra flanqueando el eje de la Calle Mayor.
	for sx in [-1.0, 1.0]:
		for zz in [-141.4, -137.4, -128.6, -124.8]:
			if _place(st, "farol_piedra", float(sx) * 3.55, float(zz), 0.0):
				count += 1
	# Leones, incensario y estatua junto al pabellon.
	if _place(st, "leon", -3.55, -135.3, PI * 0.5):
		count += 1
	if _place(st, "leon", -3.55, -130.7, PI * 0.5):
		count += 1
	if _place(st, "incensario", -3.5, -133.0, 0.0):
		count += 1
	if _place(st, "estatua", 18.6, -133.0, -PI * 0.5):
		count += 1
	if _place(st, "pozo", 12.8, -126.8, 0.0):
		count += 1
	# Bancos de la plaza.
	if _place(st, "banco", 20.55, -137.2, -PI * 0.5):
		count += 1
	if _place(st, "banco", 20.55, -128.8, -PI * 0.5):
		count += 1
	if _place(st, "banco", 9.2, -140.9, 0.0):
		count += 1
	if _place(st, "banco", 9.0, -124.9, PI):
		count += 1
	# Maceteros en las esquinas.
	if _place(st, "macetero", 21.0, -142.3, 0.0):
		count += 1
	if _place(st, "macetero", 21.0, -123.7, 0.0):
		count += 1
	if _place(st, "macetero", 4.6, -142.3, 0.0):
		count += 1
	# Balcon sur de la plaza (entre las escaleras): faroles, bancos y jardinera.
	for sx in [-1.0, 1.0]:
		var sxf: float = float(sx)
		for xx in [8.0, 14.5]:
			if _place(st, "farol_piedra", sxf * float(xx), -120.5, 0.0):
				count += 1
		if _place(st, "banco", sxf * 11.2, -121.5, PI):
			count += 1
		if _place(st, "jardinera", sxf * 17.5, -120.0, 0.0):
			count += 1
	# Explanada de la Calle Mayor alta: faroles, bancos y maceteros.
	for sx in [-1.0, 1.0]:
		var s2: float = float(sx)
		for zz in [-187.6, -181.0, -168.0, -162.0]:
			if _place(st, "farol_piedra", s2 * 5.4, float(zz), 0.0, 9.2):
				count += 1
		if _place(st, "banco", s2 * 12.0, -185.0, (-PI * 0.5) if s2 > 0.0 else (PI * 0.5), 9.2):
			count += 1
		if _place(st, "banco", s2 * 12.0, -165.0, (-PI * 0.5) if s2 > 0.0 else (PI * 0.5), 9.2):
			count += 1
		if _place(st, "macetero", s2 * 5.4, -191.2, 0.0, 9.2):
			count += 1
	return count
