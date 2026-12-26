extends RefCounted
# Fase D, item 1: eje principal y Plaza de Alba.
# - Base visual 2 cm por debajo del casco preservado de world.json: solados de la plaza,
#   terraza del campanario, peldaños de la escalera norte y muro frontal de la terraza.
# - 8 casas chinas nuevas de sustitucion en los solares viejos de la plaza (oeste, este y
#   terraza). No son lotes de las 250 casas y no tocan world.json.
# - Decoracion de la Plaza de Alba: solados, parterres, faroles, bancos y 2 ciruelos
#   (sin duplicar fuente, campanario, pinos ni Puerta Sur, que vienen de world.json).
# - Eje hasta el canal: calle Mayor Ribera (z -60..-37), muelle central y acceso al Puente Mayor.

const Plan = preload("res://_city_plan.gd")
const GeoLib = preload("res://_city_geo.gd")
const Kit = preload("res://_city_house_kit.gd")
const Props = preload("res://_city_barrio_props.gd")
const Monuments = preload("res://_city_barrio_monuments.gd")
const Terrain = preload("res://_city_terrain.gd")
const Distrito = preload("res://_city_distrito.gd")

const HOUSES := [
	{"id": "alba_o1", "x": -11.5, "z": -5.8, "y": 0.0, "facing": 2, "w": 6.8, "d": 5.0, "type": 2, "variant": 1, "palette": "blanco_teja_gris", "state": "nuevo"},
	{"id": "alba_o2", "x": -11.5, "z": 1.8, "y": 0.0, "facing": 2, "w": 6.8, "d": 5.0, "type": 3, "variant": 2, "palette": "gris_calido", "state": "restaurado"},
	{"id": "alba_o3", "x": -11.5, "z": 9.4, "y": 0.0, "facing": 2, "w": 6.8, "d": 5.0, "type": 5, "variant": 1, "palette": "blanco_rojo", "state": "nuevo"},
	{"id": "alba_e1", "x": 11.5, "z": -5.8, "y": 0.0, "facing": 6, "w": 6.8, "d": 5.0, "type": 2, "variant": 3, "palette": "blanco_teja_gris", "state": "restaurado"},
	{"id": "alba_e2", "x": 11.5, "z": 1.8, "y": 0.0, "facing": 6, "w": 6.8, "d": 5.0, "type": 3, "variant": 4, "palette": "gris_calido", "state": "nuevo"},
	{"id": "alba_e3", "x": 11.5, "z": 9.4, "y": 0.0, "facing": 6, "w": 6.8, "d": 5.0, "type": 5, "variant": 2, "palette": "blanco_rojo", "state": "restaurado"},
	{"id": "alba_t_o", "x": -10.3, "z": -21.9, "y": 1.8, "facing": 0, "w": 6.2, "d": 5.0, "type": 2, "variant": 5, "palette": "crema_teja_azul", "state": "restaurado"},
	{"id": "alba_t_e", "x": 10.3, "z": -21.9, "y": 1.8, "facing": 0, "w": 6.2, "d": 5.0, "type": 3, "variant": 6, "palette": "blanco_teja_gris", "state": "nuevo"}
]
const ALBA_FLOWERS := ["c7382c", "e0b84a", "d94a3a"]


static func build(cfg: Dictionary, model: Dictionary, blocks: Array) -> Dictionary:
	var pb = Props.PB.new()
	pb.setup(cfg, blocks)
	var out := {"name": "Plaza de Alba y eje", "base": {}, "houses": [], "tris": 0, "trees": 0, "pots": 0,
		"details_min": 99, "details_max": 0, "sum_windows": 0, "sum_lit": 0, "tris_houses": 0}
	_build_base(pb, cfg, blocks, out)
	_build_houses(cfg, model, blocks, pb, out)
	_build_alba(pb, out)
	_build_alba_trees_and_axis(pb, model, blocks, out)
	return out


# ---------------------------------------------------------------- base bajo el casco preservado

static func _build_base(pb, cfg: Dictionary, blocks: Array, out: Dictionary) -> void:
	var geos := GeoLib.new_geo_set()
	var g = geos["piedra"]
	# Plaza de Alba (bajo la plaza preservada, techo -0.02).
	g.add_box_minmax(Vector3(-14.0, -0.24, -13.0), Vector3(14.0, -0.02, 14.0), Color("8f8c84"))
	# Terraza del campanario (techo 1.78, 2 cm bajo el casco preservado a 1.8).
	g.add_box_minmax(Vector3(-14.0, 1.50, -25.0), Vector3(14.0, 1.78, -13.0), Color("8f8c84"))
	# Muro frontal de la terraza a ambos lados de la escalera.
	for sx in [-1.0, 1.0]:
		var xa: float = minf(sx * 4.0, sx * 14.0)
		var xb: float = maxf(sx * 4.0, sx * 14.0)
		g.add_box_minmax(Vector3(xa, -0.06, -13.26), Vector3(xb, 1.72, -13.0), Color("7c7a74"))
		g.add_box_minmax(Vector3(xa, 1.72, -13.32), Vector3(xb, 1.80, -12.94), Color("9b968b"))
		# Guardacantos de la escalera.
		for k in 3:
			var cz0: float = -13.0 + float(k) * 1.0
			var ctop: float = 1.78 - float(k) * 0.6
			var cxa: float = minf(sx * 4.0, sx * 4.28)
			var cxb: float = maxf(sx * 4.0, sx * 4.28)
			g.add_box_minmax(Vector3(cxa, -0.22, cz0), Vector3(cxb, ctop, cz0 + 1.02), Color("7c7a74"))
	# Escalera norte: 9 peldaños de 0,333 m de huella y 0,2 m de contrahuella, 2 cm bajo el casco.
	var steps := 9
	var depth: float = 3.0 / float(steps)
	for i in range(steps):
		var z0: float = -13.0 + float(i) * depth
		var z1: float = z0 + depth + 0.015
		var top: float = 1.78 - float(i) * 0.2
		var col: Color = Color("9d978b") if i % 2 == 0 else Color("8a867d")
		g.add_box_minmax(Vector3(-4.0, -0.22, z0), Vector3(4.0, top, z1), col)
		if i == steps - 1:
			g.add_box_minmax(Vector3(-4.0, -0.22, z1), Vector3(4.0, 0.0, -10.0), Color("8f8c84"))
	var tris := 0
	var c := GeoLib.geo_tris(geos)
	for k in c:
		tris += int(c[k])
	Distrito.scatter_geos(geos, blocks, cfg.get("city", {}))
	out["tris"] = int(out["tris"]) + tris
	out["base"] = {"plaza_slab_top": -0.02, "terraza_slab_top": 1.78, "escalera_peldanos": steps, "escalera_huella": snappedf(depth, 0.001), "tris": tris}


# ---------------------------------------------------------------- 8 casas de sustitucion

static func _build_houses(cfg: Dictionary, model: Dictionary, blocks: Array, pb, out: Dictionary) -> void:
	var details_pool: Array = cfg.get("details", [])
	for hi in range(HOUSES.size()):
		var hd: Dictionary = HOUSES[hi]
		var type_id := int(hd["type"])
		var variant_id := int(hd["variant"])
		var facing := int(hd["facing"])
		var yaw := 0.0
		if facing == 2:
			yaw = PI * 0.5
		elif facing == 4:
			yaw = PI
		elif facing == 6:
			yaw = -PI * 0.5
		var v := Plan.variant_of(cfg, type_id, variant_id)
		var w: float = float(hd["w"])
		var d: float = float(hd["d"])
		var cx: float = float(hd["x"])
		var cz: float = float(hd["z"])
		var fy: float = float(hd["y"])
		var hspec := {
			"type": type_id, "variant": variant_id, "palette": str(hd["palette"]), "state": str(hd["state"]),
			"roof": str(v.get("roof", "dos_aguas")), "storeys": int(v.get("storeys", 1)), "bays": int(v.get("bays", 3)),
			"traits": v.get("traits", []), "details": details_pool.slice(0, 8), "w": w, "d": d,
		}
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, fy, cz))
		var geos := GeoLib.new_geo_set()
		var res: Dictionary = Kit.build_into(geos, hspec, xf, cfg, 1100 + hi * 17)
		var tris := Distrito.scatter_geos(geos, blocks, cfg.get("city", {}))
		out["tris_houses"] = int(out["tris_houses"]) + tris
		out["tris"] = int(out["tris"]) + tris
		var hw: float = w * 0.5
		var dh: float = d * 0.5
		var half_x: float = dh if facing in [2, 6] else hw
		var half_z: float = hw if facing in [2, 6] else dh
		var rect := [Distrito.r2(cx - half_x), Distrito.r2(cz - half_z), Distrito.r2(cx + half_x), Distrito.r2(cz + half_z)]
		var top_y: float = float(res.get("top_y", 5.0))
		model["solids"].append({
			"name": "plaza_casa_%s" % str(hd["id"]), "kind": "casa",
			"x": rect[0], "z": rect[1], "X": rect[2], "Z": rect[3], "y": Distrito.r2(fy - 0.2), "top": Distrito.r2(fy + top_y),
		})
		var face_z: float = float(res.get("face_z", d * 0.5 - 0.2))
		var front_x: float = float(res.get("front_x", 0.0))
		var dw: float = clampf(w * 0.19, 1.4, 1.8)
		var off_d: float = dw * 0.5 + 0.42
		if (hspec["traits"] as Array).has("l_shape"):
			off_d = 1.2
		var pot_locals: Array = [
			Vector3(front_x - off_d, 0.0, face_z + 0.38),
			Vector3(front_x + off_d, 0.0, face_z + 0.38),
			Vector3(hw + 0.27, 0.0, dh - 0.95),
		]
		for pi in 3:
			var wp: Vector3 = xf * (pot_locals[pi] as Vector3)
			_add_pot(model, blocks, pb, wp.x, wp.z, fy, str(ALBA_FLOWERS[(hi + pi * 2) % ALBA_FLOWERS.size()]))
		out["pots"] = int(out["pots"]) + 3
		var jcol := Color(str(ALBA_FLOWERS[hi % ALBA_FLOWERS.size()]))
		if w >= 8.5:
			var jside: float = -1.0 if front_x >= 0.0 else 1.0
			var jp: Vector3 = xf * Vector3(jside * (hw - 1.45), 0.0, face_z + 0.56)
			pb.jardinera(jp.x, fy + 0.01, jp.z, yaw, jcol)
		else:
			var jp2: Vector3 = xf * Vector3(hw + 0.40, 0.0, -dh + 2.2)
			pb.jardinera(jp2.x, fy + 0.01, jp2.z, yaw + PI * 0.5, jcol)
		var w_tot := int(res.get("windows_total", 0))
		var w_lit := int(res.get("windows_lit", 0))
		out["sum_windows"] = int(out["sum_windows"]) + w_tot
		out["sum_lit"] = int(out["sum_lit"]) + w_lit
		var ndet: int = int(res.get("details", 0))
		out["details_min"] = mini(int(out["details_min"]), ndet)
		out["details_max"] = maxi(int(out["details_max"]), ndet)
		(out["houses"] as Array).append({
			"id": str(hd["id"]), "type": type_id, "type_name": Plan.type_name(cfg, type_id),
			"variant": variant_id, "variant_name": str(v.get("name", "")), "palette": str(hd["palette"]), "state": str(hd["state"]),
			"facing": facing, "floor_y": Distrito.r2(fy), "center": [Distrito.r2(cx), Distrito.r2(cz)], "rect": rect,
			"size": [w, d], "door_local": res.get("door_local", [0.0, 0.0]), "top_y": Distrito.r2(top_y),
			"tris": tris, "details": ndet, "pots": 4, "windows_total": w_tot, "windows_lit": w_lit,
			"replaces": _replaces(str(hd["id"])),
		})


static func _replaces(id: String) -> String:
	match id:
		"alba_o1":
			return "Herreria (x -14..-9, z -8..-3,5)"
		"alba_o2":
			return "Tienda (x -14..-9, z 1..5,5)"
		"alba_o3":
			return "Taberna (x -14..-9, z 7,5..12,5)"
		"alba_e1":
			return "Posada (x 9..14, z -8..-2,5)"
		"alba_e2":
			return "Mercado (x 9..14, z 1..5,5)"
		"alba_e3":
			return "Casa del panadero (x 9..14, z 7,5..12,5)"
		"alba_t_o":
			return "Casa de la anciana (x -13..-8, z -24..-19, y 1,8)"
		"alba_t_e":
			return "Casa del alcalde (x 8..13, z -24..-19, y 1,8)"
	return ""


static func _add_tree(model: Dictionary, blocks: Array, pb, x: float, z: float, y: float, kind: String, h: float) -> void:
	var col: Color = Terrain.TREE_COLORS.get(kind, Color("6f9550"))
	var rec := {"x": Distrito.r2(x), "z": Distrito.r2(z), "y": Distrito.r2(y), "h": Distrito.r2(h), "kind": kind, "color": col.to_html(false)}
	(model["trees"] as Array).append(rec)
	blocks[pb.bidx(x, z)]["trees"].append(rec)


static func _add_pot(model: Dictionary, blocks: Array, pb, x: float, z: float, y: float, flower: String) -> void:
	var rec := {"x": Distrito.r2(x), "z": Distrito.r2(z), "y": Distrito.r2(y), "flower": flower}
	(model["pots"] as Array).append(rec)
	blocks[pb.bidx(x, z)]["pots"].append(rec)


static func _inlay(pb, x0: float, z0: float, x1: float, z1: float, y: float, col_hex: String, h := 0.03) -> void:
	pb.bb("piedra", (x0 + x1) * 0.5, y, (z0 + z1) * 0.5, x1 - x0, h, z1 - z0, Color(col_hex))


# ---------------------------------------------------------------- Plaza de Alba y terraza

static func _build_alba(pb, out: Dictionary) -> void:
	out["trees"] = int(out["trees"]) + 0
	var info := {"inlays": 0, "beds": 0, "faroles": 0, "bancos": 0, "ciruelos": 2}
	# Marco de solado interior de la plaza (base y=0, sobre el suelo preservado).
	_inlay(pb, -8.0, -9.2, -7.65, 12.4, 0.0, "c9b38a")
	_inlay(pb, 7.65, -9.2, 8.0, 12.4, 0.0, "c9b38a")
	_inlay(pb, -7.65, -9.2, 7.65, -8.85, 0.0, "c9b38a")
	_inlay(pb, -7.65, 12.05, 7.65, 12.4, 0.0, "c9b38a")
	# Eje peatonal norte-sur hacia la fuente y el campanario.
	_inlay(pb, -0.8, -8.6, 0.8, -1.5, 0.0, "d8c9a8", 0.025)
	_inlay(pb, -0.8, 3.4, 0.8, 12.0, 0.0, "d8c9a8", 0.025)
	info["inlays"] = 6
	# Parterres rojos y dorados (identidad de Alba) flanqueando la fuente.
	var beds := [
		[-3.4, -6.6, -1.6, -5.4], [1.6, -6.6, 3.4, -5.4],
		[-3.4, 6.2, -1.6, 7.4], [1.6, 6.2, 3.4, 7.4]
	]
	for b in beds:
		Monuments.parterre(pb, float(b[0]), float(b[1]), float(b[2]), float(b[3]), 0.0, 2)
	info["beds"] = beds.size()
	# Faroles de piedra y bancos.
	for sx in [-1.0, 1.0]:
		pb.farol_piedra(sx * 4.6, 0.0, -5.8)
		pb.farol_piedra(sx * 4.6, 0.0, 5.4)
		info["faroles"] = int(info["faroles"]) + 2
	pb.banco(-4.9, 0.0, 0.6, PI * 0.5)
	pb.banco(4.9, 0.0, 0.6, -PI * 0.5)
	info["bancos"] = 2
	out["alba"] = info


# ---------------------------------------------------------------- eje hasta el canal, muelle y puente

static func _build_alba_trees_and_axis(pb, model: Dictionary, blocks: Array, out: Dictionary) -> void:
	out["axis"] = {"calle_mayor_ribera_m": 23.0, "muelle_x": [-24.0, 24.0], "leones": 2, "sauces": 2, "puente_landing": true}
	# 2 ciruelos de la Plaza de Alba (x +-6,3; z -4,6 y 5,8) con macetas.
	_add_tree(model, blocks, pb, -6.3, -4.6, 0.0, "ciruelo", 4.6)
	_add_tree(model, blocks, pb, 6.3, 5.8, 0.0, "ciruelo", 4.7)
	out["trees"] = int(out["trees"]) + 2
	# Terraza del campanario: solado, 2 parterres, 2 faroles y 2 bancos.
	_inlay(pb, -1.6, -19.2, 1.6, -13.2, 1.8, "d8c9a8", 0.025)
	_inlay(pb, -7.0, -16.5, 7.0, -15.1, 1.8, "cfc2a6", 0.02)
	for sx in [-1.0, 1.0]:
		Monuments.parterre(pb, minf(sx * 4.4, sx * 8.4), -15.0, maxf(sx * 4.4, sx * 8.4), -13.8, 1.8, 2)
		pb.farol_piedra(sx * 4.2, 1.8, -18.8)
		pb.banco(sx * 6.0, 1.8, -18.6, 0.0)
	# Calle Mayor Ribera (x -3..3, z -60..-37): eje embaldosado, parterres, ciruelos y faroles.
	_inlay(pb, -0.9, -59.4, 0.9, -37.8, 0.0, "c9b38a", 0.025)
	var bed_z := [[-58.2, -56.0], [-52.6, -50.4], [-47.0, -44.8], [-41.4, -39.2]]
	for sx in [-1.0, 1.0]:
		for bz in bed_z:
			var xa: float = minf(sx * 1.95, sx * 2.7)
			var xb: float = maxf(sx * 1.95, sx * 2.7)
			Monuments.parterre(pb, xa, float(bz[0]), xb, float(bz[1]), 0.0, 2)
		pb.farol_piedra(sx * 2.2, 0.0, -59.1)
		pb.farol_piedra(sx * 2.2, 0.0, -38.2)
	# Tres soforas alternos en los huecos entre parterres (copa contenida, calle despejada).
	for tr in [[-1.0, -54.3, 4.0], [1.0, -48.7, 4.2], [-1.0, -43.1, 3.9]]:
		_add_tree(model, blocks, pb, float(tr[0]) * 2.55, float(tr[1]), 0.0, "sofora", float(tr[2]))
	out["trees"] = int(out["trees"]) + 3
	# Acceso del Puente Mayor (landing norte, dentro del hueco reservado |x|<=6,5).
	for sx in [-1.0, 1.0]:
		pb.farol_piedra(sx * 4.9, 0.0, -38.4)
		pb.jardinera(sx * 5.6, 0.0, -37.9, 0.0, Color("c7382c"))
		pb.bolardo(sx * 4.8, 0.0, -37.55)
	# Muelle central (x -24..24, z -29..-25): leones, parterres contra el muro, sauces y bancos.
	for sx in [-1.0, 1.0]:
		pb.leon(sx * 4.4, 0.0, -26.2, PI)
		Monuments.parterre(pb, minf(sx * 10.2, sx * 16.8), -25.85, maxf(sx * 10.2, sx * 16.8), -25.15, 0.0, 2)
		pb.banco(sx * 7.8, 0.0, -27.4, PI)
		pb.farol_piedra(sx * 11.2, 0.0, -27.9)
		_add_tree(model, blocks, pb, sx * 22.2, -27.5, 0.0, "sauce", 5.2)
	out["trees"] = int(out["trees"]) + 2
