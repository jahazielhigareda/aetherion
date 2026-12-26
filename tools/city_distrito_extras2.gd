extends RefCounted
# Fase D: decoracion propia de Colina alta, Barrio Viejo y Murallas Este/Oeste.

const Monuments = preload("res://_city_barrio_monuments.gd")


static func build(st: Dictionary, id: String) -> Dictionary:
	match id:
		"colina":
			return _colina(st)
		"viejo":
			return _viejo(st)
		"murallas":
			return _murallas(st)
	return {}


static func _bed(st: Dictionary, sx: float, ax0: float, z0: float, ax1: float, z1: float, y: float) -> void:
	var x0: float = minf(sx * ax0, sx * ax1)
	var x1: float = maxf(sx * ax0, sx * ax1)
	(st["op_bed"] as Callable).call(x0, minf(z0, z1), x1, maxf(z0, z1), y)


static func _beds_x(st: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	(st["op_bed"] as Callable).call(minf(x0, x1), minf(z0, z1), maxf(x0, x1), maxf(z0, z1), y)


static func _inlay(st: Dictionary, x0: float, z0: float, x1: float, z1: float, y: float, col_hex: String, h := 0.03) -> void:
	(st["op_inlay"] as Callable).call(minf(x0, x1), minf(z0, z1), maxf(x0, x1), maxf(z0, z1), y, col_hex, h)


static func _avoid(st: Dictionary, sx: float, ax0: float, z0: float, ax1: float, z1: float) -> void:
	var x0: float = minf(sx * ax0, sx * ax1)
	var x1: float = maxf(sx * ax0, sx * ax1)
	(st["op_avoid"] as Callable).call(x0, minf(z0, z1), x1, maxf(z0, z1))


static func _avoid_x(st: Dictionary, x0: float, z0: float, x1: float, z1: float) -> void:
	(st["op_avoid"] as Callable).call(minf(x0, x1), minf(z0, z1), maxf(x0, x1), maxf(z0, z1))


static func _tree(st: Dictionary, sx: float, ax: float, z: float, y: float, kind: String, h: float) -> bool:
	return bool((st["op_tree"] as Callable).call(sx * ax, z, y, kind, h))


static func _prop(st: Dictionary, kind: String, sx: float, ax: float, z: float, y: float, yaw := 0.0, fi := 0) -> bool:
	return bool((st["op_prop"] as Callable).call(kind, sx * ax, z, y, yaw, fi))


# ====================================================================== COLINA ALTA

static func _pond_garden(st: Dictionary, sx: float, fl: Array) -> void:
	var pb = st["pb"]
	var y := 12.5
	var x0: float = minf(sx * 41.0, sx * 47.0)
	var x1: float = maxf(sx * 41.0, sx * 47.0)
	Monuments.estanque(pb, x0, -201.9, x1, -196.9, y)
	_avoid(st, sx, 39.8, -203.0, 48.2, -195.7)
	var cx: float = (x0 + x1) * 0.5
	var cz := -199.4
	Monuments.roca(pb, cx - 2.9, y, -201.7, 0.8, 1)
	Monuments.roca(pb, cx + 2.8, y, -197.1, 0.95, 2)
	Monuments.roca(pb, cx - 2.7, y, -197.3, 0.7, 3)
	Monuments.roca(pb, cx + 2.9, y, -201.6, 0.65, 4)
	Monuments.cana(pb, cx - 3.1, y, -197.6, 1.75, 5)
	Monuments.cana(pb, cx + 3.1, y, -201.5, 1.9, 6)
	var wtop: float = y + 0.24 + 0.06
	var offs := [[-1.6, -1.2, 0.5], [1.3, -1.0, 0.44], [-0.4, 0.5, 0.55], [1.8, 1.2, 0.42], [-1.9, 0.9, 0.46]]
	for i in range(offs.size()):
		var o: Array = offs[i]
		Monuments.nenufar(pb, cx + float(o[0]), wtop, cz + float(o[1]), float(o[2]), fl[i % fl.size()], i % 2 == 0, i)


static func _colina(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var fl: Array = st["spec"].get("flowers", [Color("e07a9a")])
	var y1 := 12.5
	var y2 := 15.0
	var y3 := 18.0
	# ---- Jardines delanteros de la fila 1 (z -203..-192) ----
	for sx in [-1.0, 1.0]:
		_pond_garden(st, sx, fl)
		for iv in [[18.0, 26.0], [32.0, 40.0], [50.0, 58.0], [64.0, 72.0]]:
			_bed(st, sx, float(iv[0]), -195.2, float(iv[1]), -193.6, y1)
		Monuments.roca(pb, sx * 29.5, y1, -198.2, 0.7, 7)
		Monuments.roca(pb, sx * 61.5, y1, -199.0, 0.8, 8)
		Monuments.roca(pb, sx * 74.6, y1, -196.2, 0.6, 9)
	# ---- Patio ajardinado entre filas (z -234,5..-225,5) ----
	for sx in [-1.0, 1.0]:
		for iv in [[10.0, 18.0], [29.0, 38.0], [46.0, 56.0], [62.0, 72.0]]:
			_bed(st, sx, float(iv[0]), -227.85, float(iv[1]), -226.85, y1)
			_bed(st, sx, float(iv[0]), -233.2, float(iv[1]), -231.4, y2)
	# ---- Plaza de la cima (x -18..18, z -284..-266) ----
	Monuments.estanque(pb, -9.0, -279.0, 9.0, -269.0, y3)
	_avoid(st, 1.0, -10.1, -280.1, 10.1, -267.9)
	Monuments.puente_zigzag(pb, [[-9.7, -274.2], [-3.2, -274.2], [0.0, -277.2], [3.2, -271.0], [9.7, -271.0]], y3 + 0.24 + 0.06, 1.55)
	Monuments.ting(pb, -13.4, -273.9, y3, 0.85)
	_avoid(st, -1.0, 10.7, -276.6, 16.1, -271.2)
	Monuments.ting(pb, 13.6, -279.7, y3, 0.62)
	_avoid(st, 1.0, 11.5, -281.8, 15.7, -277.7)
	Monuments.roca(pb, -9.7, y3, -279.5, 1.05, 11)
	Monuments.roca(pb, 9.8, y3, -268.6, 0.95, 12)
	Monuments.roca(pb, -9.9, y3, -268.7, 0.85, 13)
	Monuments.roca(pb, 9.6, y3, -280.2, 0.8, 14)
	Monuments.roca(pb, -16.9, y3, -281.6, 0.8, 15)
	Monuments.roca(pb, 16.8, y3, -268.4, 0.75, 16)
	Monuments.cana(pb, -9.9, y3, -279.6, 1.8, 17)
	Monuments.cana(pb, 9.9, y3, -268.5, 1.65, 18)
	Monuments.cana(pb, -9.8, y3, -268.6, 1.55, 19)
	Monuments.cana(pb, 9.8, y3, -279.5, 1.7, 20)
	# Marco de solado de la plaza.
	_inlay(st, -17.4, -283.85, 17.4, -283.45, y3, "8d7a55", 0.03)
	_inlay(st, -17.4, -266.55, 17.4, -266.15, y3, "8d7a55", 0.03)
	_inlay(st, -17.4, -283.45, -17.0, -266.55, y3, "8d7a55", 0.03)
	_inlay(st, 17.0, -283.45, 17.4, -266.55, y3, "8d7a55", 0.03)
	# Parterres de peonias en los bordes norte y sur.
	for iv in [[-16.3, -11.3], [-7.5, -3.5], [3.5, 7.5], [11.8, 16.3]]:
		_beds_x(st, float(iv[0]), -283.35, float(iv[1]), -282.15, y3)
		_beds_x(st, float(iv[0]), -268.35, float(iv[1]), -267.15, y3)
	# Bancos de piedra junto al estanque (geometria directa con hueco reservado).
	pb.banco(0.0, y3, -267.05, PI)
	_avoid(st, 1.0, -1.15, -268.0, 1.15, -266.1)
	pb.banco(-10.9, y3, -273.6, PI * 0.5)
	_avoid(st, -1.0, 10.0, -274.7, 11.8, -272.5)
	# Nenufares y flores de loto.
	var pads := [
		[-6.8, -270.4, 0.5], [-6.4, -277.6, 0.44], [-2.2, -270.0, 0.55], [2.6, -278.4, 0.46],
		[5.6, -277.0, 0.5], [7.8, -274.6, 0.42], [7.4, -272.6, 0.5], [-4.4, -276.6, 0.44],
		[-7.4, -272.2, 0.48], [-1.0, -272.0, 0.4]
	]
	var wtop: float = y3 + 0.24 + 0.06
	for i in range(pads.size()):
		var pd: Array = pads[i]
		Monuments.nenufar(pb, float(pd[0]), wtop, float(pd[1]), float(pd[2]), fl[i % fl.size()], i % 2 == 0, i)
	# ---- Arboles extra de los jardines (comprobados por el motor) ----
	var trees_ok := 0
	for sx in [-1.0, 1.0]:
		var list1 := [[22.0, -199.2, "cerezo", 4.7], [31.0, -197.4, "pino", 5.0], [36.0, -200.4, "bambu", 4.8],
			[52.0, -199.8, "ciruelo", 4.5], [59.0, -196.8, "cerezo", 4.8], [70.0, -198.6, "pino", 5.0], [75.0, -194.8, "bambu", 4.5]]
		for t in list1:
			if _tree(st, sx, float(t[0]), float(t[1]), y1, str(t[2]), float(t[3])):
				trees_ok += 1
		var list2 := [[20.5, -229.8, y2, "pino", 4.9], [42.0, -229.6, y2, "bambu", 4.6], [60.5, -230.0, y2, "cerezo", 4.7],
			[74.5, -229.4, y2, "ciruelo", 4.5], [21.0, -226.5, y1, "bambu", 4.5], [43.5, -226.6, y1, "ciruelo", 4.3]]
		for t in list2:
			if _tree(st, sx, float(t[0]), float(t[1]), float(t[2]), str(t[3]), float(t[4])):
				trees_ok += 1
		var list3 := [[12.0, -285.0, y3, "bambu", 4.8], [17.0, -265.6, y3, "ciruelo", 4.7], [16.5, -274.5, y3, "cerezo", 4.6],
			[10.8, -282.5, y3, "bambu", 4.6]]
		for t in list3:
			if _tree(st, sx, float(t[0]), float(t[1]), float(t[2]), str(t[3]), float(t[4])):
				trees_ok += 1
	# ---- Faroles e incensario de la plaza ----
	var props_ok := 0
	for sx in [-1.0, 1.0]:
		if _prop(st, "farol_piedra", sx, 17.1, -272.8, y3, 0.0):
			props_ok += 1
		if _prop(st, "farol_piedra", sx, 13.2, -267.0, y3, 0.0):
			props_ok += 1
	if _prop(st, "incensario", -1.0, 11.0, -270.3, y3, 0.0):
		props_ok += 1
	return {"name": "Colina alta", "estanques": 3, "pabellones_ting": 2, "puentes_zigzag": 1, "carpas": 10, "nenufares": 20,
		"arboles_jardin": trees_ok, "props_plaza": props_ok}


# ====================================================================== BARRIO VIEJO

static func _viejo(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var y := 1.0
	for sx in [-1.0, 1.0]:
		# Rincón del pozo junto al muro sur (x 14..18,4; z 3,4..13).
		Monuments.pozo(pb, sx * 16.0, y, 9.0)
		_avoid(st, sx, 14.4, 7.5, 17.6, 10.5)
		_bed(st, sx, 14.6, 11.5, 18.2, 12.5, y)
		pb.banco(sx * 14.9, y, 10.85, PI * 0.5)
		# Parterres rojos junto a la muralla sur.
		for iv in [[22.0, 29.0], [32.0, 39.0], [42.0, 49.0]]:
			_bed(st, sx, float(iv[0]), 12.35, float(iv[1]), 13.0, y)
		# Enredaderas ya en las casas; aquí van arboles y props del barrio.
		_tree(st, sx, 16.4, 5.4, y, "ciruelo", 4.3)
		_tree(st, sx, 21.0, 10.2, y, "ciruelo", 4.4)
		_tree(st, sx, 44.0, 10.4, y, "ciruelo", 4.2)
		_prop(st, "columna_avisos", sx, 17.6, 4.2, y, 0.0)
		_prop(st, "carreta", sx, 23.0, 5.2, y, 0.0)
		_prop(st, "banco", sx, 27.5, 5.4, y, PI)
		_prop(st, "barril", sx, 25.4, 4.5, y, 0.0)
	return {"name": "Barrio Viejo", "pozos": 2, "rincones": 2, "beds_muro": 6}


# ====================================================================== MURALLAS ESTE Y OESTE

static func _murallas(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var wood := Color("5a3a28")
	var wood_l := Color("7c4a30")
	var soil := Color("4a3828")
	var leafs: Array = [Color("5f9a52"), Color("4f8a4a"), Color("7fae5a"), Color("6b9a4c")]
	# [id, y, z0, z1] de la franja de huertos entre las casas (x +-142,6) y la calle de ronda.
	var bands := [
		["mercado", 3.6, -88.0, -62.0],
		["oficios", 4.6, -116.0, -92.0],
		["cb", 7.6, -151.8, -120.2],
		["ca", 9.2, -190.0, -156.0]
	]
	var parcels := 0
	var gap_list: Array = []
	for bi in range(bands.size()):
		var band: Array = bands[bi]
		var y: float = float(band[1])
		var z0: float = float(band[2])
		var z1: float = float(band[3])
		var n := 4
		var gap := 0.7
		var plen: float = (z1 - z0 - gap * float(n - 1)) / float(n)
		for sx in [-1.0, 1.0]:
			var cx: float = sx * 144.25
			for pi in range(n):
				var pz0: float = z0 + float(pi) * (plen + gap)
				var pz1: float = pz0 + plen
				var pcz: float = (pz0 + pz1) * 0.5
				# Marco de madera: postes y largueros.
				for ez in [pz0 + 0.12, pz1 - 0.12]:
					for ex in [cx - 0.95, cx + 0.95]:
						pb.bb("madera", ex, y, ez, 0.1, 0.58, 0.1, wood)
					pb.bx("madera", cx, y + 0.46, ez, 2.04, 0.07, 0.07, wood_l)
				for ex in [cx - 0.95, cx + 0.95]:
					pb.bx("madera", ex, y + 0.46, pcz, 0.07, 0.07, plen - 0.16, wood_l)
				# Tierra y caballones.
				pb.bb("muro", cx, y + 0.02, pcz, 1.78, 0.16, plen - 0.24, soil)
				for ri in range(2):
					var rx: float = cx + (float(ri) - 0.5) * 0.64
					pb.bb("muro", rx, y + 0.16, pcz, 0.4, 0.08, plen - 0.5, Color("3f3022"))
					for ki in range(3):
						var kz: float = pz0 + 0.5 + (float(ki) + 0.5) * (plen - 1.0) / 3.0
						var mk: int = (bi + pi + ri + ki + (0 if sx > 0.0 else 1)) % 5
						match mk:
							0:
								pb.bb("hoja", rx, y + 0.24, kz, 0.34, 0.24, 0.34, leafs[(ri + ki) % leafs.size()])
								pb.bb("hoja", rx + 0.03, y + 0.48, kz - 0.02, 0.2, 0.14, 0.2, leafs[(ri + ki + 1) % leafs.size()].lightened(0.1))
							1:
								pb.bb("hoja", rx, y + 0.24, kz, 0.32, 0.22, 0.32, Color("8a5a8a"))
								pb.bb("muro", rx, y + 0.46, kz, 0.16, 0.12, 0.16, Color("b07ab0"))
							2:
								pb.bb("hoja", rx, y + 0.24, kz, 0.3, 0.1, 0.3, leafs[ki % leafs.size()])
								pb.bb("hoja", rx, y + 0.34, kz, 0.12, 0.24, 0.12, leafs[(ri + 2) % leafs.size()])
							3:
								pb.bb("madera", rx, y + 0.24, kz, 0.05, 0.85, 0.05, wood)
								pb.bb("hoja", rx, y + 0.38, kz, 0.26, 0.34, 0.26, leafs[ri % leafs.size()])
								pb.bb("hoja", rx, y + 0.72, kz, 0.22, 0.26, 0.22, leafs[(ki + 1) % leafs.size()])
								pb.bb("muro", rx + 0.09, y + 0.6, kz + 0.07, 0.1, 0.1, 0.1, Color("d94a3a"))
								pb.bb("muro", rx - 0.08, y + 0.8, kz - 0.06, 0.09, 0.09, 0.09, Color("e0b84a"))
							_:
								pb.bb("hoja", rx, y + 0.24, kz, 0.14, 0.42, 0.14, Color("7fae5a"))
								pb.bb("hoja", rx + 0.08, y + 0.24, kz + 0.06, 0.1, 0.32, 0.1, Color("9ac06a"))
				parcels += 1
		# Arboles frutales extra en los huecos entre parcelas (bandas de mercado y Campanas-baja).
		if bi == 0 or bi == 2:
			var glist: Array = [1, 2] if bi == 2 else [1]
			for sx in [-1.0, 1.0]:
				for gi in glist:
					var gz: float = z0 + float(gi) * (plen + gap) - gap * 0.5
					gap_list.append([sx * 144.3, gz, y])
	var trees_ok := 0
	for g in gap_list:
		if bool((st["op_tree"] as Callable).call(float(g[0]), float(g[1]), float(g[2]), "arbol_frutal", 4.25 + 0.1 * float(trees_ok % 3))):
			trees_ok += 1
	return {"name": "Murallas Este y Oeste", "huertos": parcels, "frutales_extra": trees_ok, "bandas": bands.size()}
