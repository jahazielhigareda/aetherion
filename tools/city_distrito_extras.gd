extends RefCounted
# Fase D: decoracion propia de cada barrio (plazas, jardines, arboles fijos, bancos,
# puestos, atracaderos, huertos...). Puerta Sur, Oficios, Mercado y Ribera.
# Colina, Barrio Viejo y Murallas estan en _city_distrito_extras2.gd.

const Monuments = preload("res://_city_barrio_monuments.gd")
const Extras2 = preload("res://_city_distrito_extras2.gd")


static func build(st: Dictionary, id: String) -> Dictionary:
	match id:
		"puerta_sur":
			return _puerta_sur(st)
		"oficios":
			return _oficios(st)
		"mercado":
			return _mercado(st)
		"ribera":
			return _ribera(st)
		"colina", "viejo", "murallas":
			return Extras2.build(st, id)
	return {}


static func _bed(st: Dictionary, sx: float, ax0: float, z0: float, ax1: float, z1: float, y: float) -> void:
	var x0: float = minf(sx * ax0, sx * ax1)
	var x1: float = maxf(sx * ax0, sx * ax1)
	(st["op_bed"] as Callable).call(x0, minf(z0, z1), x1, maxf(z0, z1), y)


static func _inlay(st: Dictionary, sx: float, ax0: float, z0: float, ax1: float, z1: float, y: float, col_hex: String, h := 0.03) -> void:
	var x0: float = minf(sx * ax0, sx * ax1)
	var x1: float = maxf(sx * ax0, sx * ax1)
	(st["op_inlay"] as Callable).call(x0, minf(z0, z1), x1, maxf(z0, z1), y, col_hex, h)


static func _avoid(st: Dictionary, sx: float, ax0: float, z0: float, ax1: float, z1: float) -> void:
	var x0: float = minf(sx * ax0, sx * ax1)
	var x1: float = maxf(sx * ax0, sx * ax1)
	(st["op_avoid"] as Callable).call(x0, minf(z0, z1), x1, maxf(z0, z1))


static func _tree(st: Dictionary, sx: float, ax: float, z: float, y: float, kind: String, h: float) -> bool:
	return bool((st["op_tree"] as Callable).call(sx * ax, z, y, kind, h))


static func _prop(st: Dictionary, kind: String, sx: float, ax: float, z: float, y: float, yaw := 0.0, fi := 0) -> bool:
	return bool((st["op_prop"] as Callable).call(kind, sx * ax, z, y, yaw, fi))


# ====================================================================== PUERTA SUR

static func _puerta_sur(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var y := 1.0
	# Arcos de bienvenida: calles principales (x = +-120) y esplanadas (x = +-93).
	for sx in [-1.0, 1.0]:
		Monuments.arco_pequeno(pb, sx * 120.0, y, -9.0, 3.6, false)
		_avoid(st, sx, 118.9, -11.0, 121.1, -7.0)
		Monuments.arco_pequeno(pb, sx * 93.0, y, 8.7, 6.0, false)
		_avoid(st, sx, 91.9, 4.9, 94.1, 12.5)
		# Bandas de solado: eje de la calle y eje de la esplanada.
		_inlay(st, sx, 56.0, -9.16, 136.0, -8.84, y, "8f6a48", 0.025)
		_inlay(st, sx, 62.0, 8.56, 124.0, 8.84, y, "a8865a", 0.025)
	# Parterres rojos junto a la muralla sur y en el flanco del casco.
	for sx in [-1.0, 1.0]:
		for iv in [[20.0, 27.0], [30.0, 37.0], [40.0, 47.0], [66.0, 73.0], [76.0, 83.0], [98.0, 105.0], [108.0, 115.0]]:
			_bed(st, sx, float(iv[0]), 12.35, float(iv[1]), 13.0, y)
	# Puestos y faroles de las esplanadas.
	for sx in [-1.0, 1.0]:
		for pp in [[68.0, 6.4, 0.0], [80.0, 11.0, PI], [104.0, 6.4, 0.0], [116.0, 11.0, PI]]:
			_prop(st, "puesto", sx, float(pp[0]), float(pp[1]), y, float(pp[2]), 0)
		_prop(st, "farol_piedra", sx, 62.9, 8.7, y, 0.0)
		_prop(st, "farol_piedra", sx, 123.1, 8.7, y, 0.0)
		_prop(st, "banco", sx, 64.2, 10.9, y, PI * 0.5)
		_prop(st, "carreta", sx, 74.5, 8.7, y, 0.0)
		_prop(st, "barril", sx, 86.5, 11.2, y, 0.0)
		_prop(st, "cesta", sx, 89.6, 6.2, y, 0.0)
	# Soforas extra en los flancos del casco y extremos.
	for sx in [-1.0, 1.0]:
		_tree(st, sx, 58.5, 10.5, y, "sofora", 4.9)
		_tree(st, sx, 31.0, 8.0, y, "sofora", 4.6)
		_tree(st, sx, 45.0, 6.8, y, "sofora", 4.9)
		_tree(st, sx, 130.0, 8.6, y, "sofora", 4.9)
	return {"name": "Puerta Sur", "arches": 4, "esplanadas": 2, "south_wall_beds": 14}


# ====================================================================== OFICIOS

static func _oficios(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var y := 4.6
	# Pequena plaza de los talleres en el hueco central, junto a la calle Mayor.
	for sx in [-1.0, 1.0]:
		_bed(st, sx, 8.9, -108.7, 12.2, -106.9, y)
		_bed(st, sx, 8.9, -102.1, 12.2, -100.5, y)
		_bed(st, sx, 8.9, -98.6, 12.2, -96.8, y)
		_bed(st, sx, 8.9, -95.2, 12.2, -93.4, y)
		_inlay(st, sx, 9.0, -104.68, 9.35, -102.42, y, "6f7a84", 0.025)
		_inlay(st, sx, 9.35, -91.6, 11.6, -90.2, y, "7b838c", 0.02)
		_prop(st, "yunque", sx, 10.5, -91.2, y, 0.0)
		_prop(st, "yunque", sx, 10.5, -111.6, y, 0.0)
		_prop(st, "secadero", sx, 10.5, -99.55, y, 0.0)
		_prop(st, "barril", sx, 11.9, -106.2, y, 0.0)
		_prop(st, "farol_piedra", sx, 12.6, -112.0, y, 0.0)
		_prop(st, "farol_piedra", sx, 12.6, -92.2, y, 0.0)
		_tree(st, sx, 10.9, -112.4, y, "bambu", 4.8)
		_tree(st, sx, 10.9, -92.5, y, "ciruelo", 4.2)
	# Banda central de la calle de los Oficios.
	(st["op_inlay"] as Callable).call(-132.0, -104.72, 132.0, -104.28, y, "6f7a84", 0.025)
	return {"name": "Calle de los Oficios", "plaza_talleres": true, "yunques": 4, "secaderos": 2, "beds": 8}


# ====================================================================== MERCADO

static func _mercado(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var y := 3.6
	# Plaza del Mercado (x -10..10, z -84..-70): marco de solado, pozo, puestos, parterres y ginkgos.
	for sx in [-1.0, 1.0]:
		_inlay(st, sx, 9.35, -83.4, 9.8, -70.6, y, "8a6a44", 0.03)
	(st["op_inlay"] as Callable).call(-9.8, -83.4, 9.8, -82.95, y, "8a6a44", 0.03)
	(st["op_inlay"] as Callable).call(-9.8, -71.05, 9.8, -70.6, y, "8a6a44", 0.03)
	(st["op_inlay"] as Callable).call(-132.0, -76.72, 132.0, -76.28, y, "9a7850", 0.025)
	# Parterres de calendula en los bordes norte y sur de la plaza.
	for sx in [-1.0, 1.0]:
		_bed(st, sx, 2.3, -83.9, 4.9, -82.7, y)
		_bed(st, sx, 2.3, -71.3, 4.9, -70.1, y)
	# Pozo y carreta en el eje (geometria directa; el eje no admite props de extra).
	Monuments.pozo(pb, 0.0, y, -81.5)
	_avoid(st, 1.0, -1.25, -82.75, 1.25, -80.25)
	pb.carreta(0.0, y, -72.2, 0.0)
	_avoid(st, 1.0, -1.4, -73.35, 1.4, -71.05)
	# Puestos de mercado: cuatro en la plaza y cuatro en los accesos.
	for sx in [-1.0, 1.0]:
		_prop(st, "puesto", sx, 6.9, -81.4, y, 0.0, 0)
		_prop(st, "puesto", sx, 6.9, -72.4, y, PI, 1)
		_prop(st, "barril", sx, 8.6, -80.0, y, 0.0)
		_prop(st, "barril", sx, 8.6, -73.8, y, 0.0)
		_prop(st, "cesta", sx, 6.9, -83.1, y, 0.0)
		_prop(st, "cesta", sx, 6.9, -70.7, y, 0.0)
		_prop(st, "puesto", sx, 11.5, -80.6, y, 0.0, 2)
		_prop(st, "puesto", sx, 11.5, -72.4, y, PI, 3)
	# Miradores de la Ribera al final de las calles secundarias (x = +-96, z -61.6).
	for sx in [-1.0, 1.0]:
		var mx: float = sx * 96.0
		_inlay(st, sx, 94.55, -61.95, 97.45, -60.15, y, "b08c5c", 0.03)
		pb.banco(mx, y, -61.35, PI)
		pb.macetero(sx * 94.75, y, -60.7)
		pb.macetero(sx * 97.25, y, -60.7)
		for i in 6:
			var rx: float = mx + (float(i) - 2.5) * 0.62
			pb.bb("madera", rx, y, -60.12, 0.1, 0.95, 0.1, Color("5a3a28"))
		pb.bx("madera", mx, y + 0.88, -60.12, 3.55, 0.1, 0.12, Color("7c4a30"))
		pb.bx("madera", mx, y + 0.5, -60.12, 3.5, 0.07, 0.08, Color("5a3a28"))
		_avoid(st, sx, 94.1, -62.1, 97.9, -60.3)
	# Ginkgos extra en las esquinas de la plaza y en los accesos.
	for sx in [-1.0, 1.0]:
		_tree(st, sx, 8.3, -83.1, y, "ginkgo", 4.8)
		_tree(st, sx, 8.3, -70.9, y, "ginkgo", 4.9)
		_tree(st, sx, 11.8, -80.9, y, "ginkgo", 4.6)
		_tree(st, sx, 11.8, -72.9, y, "ginkgo", 4.7)
	return {"name": "Mercado", "plaza": "plaza_mercado", "puestos": 8, "pozo": [0.0, -81.5], "miradores": 2}


# ====================================================================== RIBERA

static func _ribera(st: Dictionary) -> Dictionary:
	var pb = st["pb"]
	var y := 0.0
	var water_top: float = -1.1
	# Embarcaderos de madera en la orilla norte (x = -52 y x = 58) con barca amarrada.
	for sx in [-1.0, 1.0]:
		var dx: float = sx * (52.0 if sx < 0.0 else 58.0)
		# Muelle: tablones, postes y barandilla lateral.
		pb.bb("madera", dx, y - 0.02, -35.75, 2.7, 0.14, 2.9, Color("7c4a30"))
		for i in 5:
			pb.bx("madera", dx + (float(i) - 2.0) * 0.62, y + 0.125, -35.75, 0.55, 0.04, 2.82, Color("9a744e") if i % 2 == 0 else Color("8a6844"))
		for sz in [-1.0, 1.0]:
			for sxx in [-1.0, 1.0]:
				pb.cyb("madera", dx + sxx * 1.2, -1.55, -35.75 + sz * 1.3, 0.11, 1.95, Color("55301f"), 8)
			pb.bx("madera", dx + sz * 1.2, y + 0.72, -35.75, 0.1, 0.1, 2.6, Color("7c4a30"))
			for k in 2:
				pb.bx("madera", dx + sz * 1.2, y + 0.4, -35.75 + (float(k) - 0.5) * 1.7, 0.08, 0.64, 0.08, Color("5a3a28"))
		pb.bb("piedra", dx - 1.05, y, -37.35, 0.6, 0.45, 0.52, Color("74716a"))
		pb.bb("piedra", dx + 1.05, y, -37.35, 0.6, 0.45, 0.52, Color("74716a"))
		# Barca amarrada junto al embarcadero.
		pb.barca(dx + sx * 2.55, water_top - 0.1, -34.9, 0.0)
		# Farolillo de atraque.
		pb.farolillo_pie(dx + sx * 1.35, y, -37.7)
	# Canas en las orillas del canal (fuera de puentes y embarcaderos).
	var reed_x := [-144.0, -124.0, -98.0, -68.0, -42.0, -16.0, 12.0, 42.0, 68.0, 92.0, 116.0, 144.0]
	for i in range(reed_x.size()):
		var rx: float = float(reed_x[i])
		var sd: int = i * 3
		Monuments.cana(pb, rx, -1.58, -36.5, 1.95, sd)
		Monuments.cana(pb, rx + 0.55, -1.58, -36.25, 1.65, sd + 1)
		Monuments.cana(pb, rx - 0.5, -1.58, -29.5, 1.9, sd + 2)
		Monuments.cana(pb, rx + 0.45, -1.58, -29.75, 1.6, sd + 3)
	# Nenufares con flor en parches de agua.
	var pads := [
		[-132.0, -33.6, 0.5], [-118.0, -32.2, 0.42], [-102.0, -34.3, 0.55], [-90.0, -31.4, 0.46],
		[-70.0, -33.2, 0.52], [-60.0, -31.0, 0.44], [-38.0, -34.0, 0.5], [-12.0, -31.6, 0.48],
		[12.0, -33.8, 0.52], [40.0, -31.2, 0.46], [70.0, -33.6, 0.5], [92.0, -31.8, 0.48],
		[112.0, -34.2, 0.52], [136.0, -32.4, 0.46]
	]
	var flowers: Array = st["spec"].get("flowers", [Color("9a86d0")])
	for i in range(pads.size()):
		var pd: Array = pads[i]
		var px: float = float(pd[0])
		var pz: float = float(pd[1])
		var pr: float = float(pd[2])
		Monuments.nenufar(pb, px, water_top + 0.02, pz, pr, flowers[i % flowers.size()], i % 2 == 0, i)
		Monuments.nenufar(pb, px + 0.62, water_top + 0.02, pz + 0.34, pr * 0.78, flowers[(i + 1) % flowers.size()], i % 3 == 0, i + 1)
	# Glicinas en los muros traseros de la fila sur, visibles desde la calle de la Ribera.
	var gx := [12.0, 20.0, 38.0, 46.0, 54.0, 62.0, 86.0, 94.0, 102.0, 110.0, 118.0, 126.0, 134.0, 142.0]
	for i in range(gx.size()):
		for sx in [-1.0, 1.0]:
			if (i + (0 if sx > 0.0 else 1)) % 4 == 3:
				continue
			Monuments.glicina(pb, sx * float(gx[i]), y, -47.86, -1.0, 2.1 + 0.15 * float(i % 3), 2.45 + 0.22 * float((i + 1) % 3), i)
	# Segunda barca suelta en el canal.
	pb.barca(-22.0, water_top - 0.1, -33.2, 0.15)
	return {"name": "Ribera", "embarcaderos": 2, "barcas": 3, "canas": reed_x.size() * 4, "nenufares": pads.size() * 2, "glicinas": 24}
