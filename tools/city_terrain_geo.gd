extends RefCounted
# Geometria del relieve de Valdoria rehecha (Fase B): suelos, muros, escaleras, rampas,
# puentes, canal y puertas, repartida en bloques de 32 x 32 m fusionada por categoria.

const GeoLib = preload("res://_city_geo.gd")
const Terrain = preload("res://_city_terrain.gd")

const C_WALL := "#8e887c"
const C_WALL_CAP := "#b0a998"
const C_WALL_D = "#77736a"
const C_STEP_A := "#aaa498"
const C_STEP_B := "#9e988c"
const C_PERIM := "#85817a"
const C_TEJA := "#3f4954"
const C_TEJA_D := "#2c343c"
const C_ROOF_TILE := "#4a5560"
const C_WOOD := "#7d5a3c"
const C_WOOD_D := "#5b412c"
const C_STONE_L := "#aaa598"
const C_STONE_D := "#6f6c65"


class TB:
	var cfg: Dictionary
	var model: Dictionary
	var blocks: Array = []
	var cols := 10
	var rows := 10
	var gx0 := -150.0
	var gz0 := -286.0
	var bs := 32.0

	func setup(config: Dictionary, m: Dictionary) -> void:
		cfg = config
		model = m
		var c: Dictionary = cfg["city"]
		cols = int(c["block_cols"])
		rows = int(c["block_rows"])
		gx0 = float(c["x0"])
		gz0 = float(c["z0"])
		bs = float(c["block_size"])
		for b in model["blocks"]:
			blocks.append({"meta": b, "geos": GeoLib.new_geo_set(), "trees": [], "pots": []})

	func bcol(x: float) -> int:
		return clampi(int(floor((x - gx0) / bs)), 0, cols - 1)

	func brow(z: float) -> int:
		return clampi(int(floor((z - gz0) / bs)), 0, rows - 1)

	func blk(c: int, r: int) -> Dictionary:
		return blocks[r * cols + c]

	func split_box(mn: Vector3, mx: Vector3, col: Color, cat: String) -> void:
		if mx.x - mn.x < 0.0005 or mx.y - mn.y < 0.0005 or mx.z - mn.z < 0.0005:
			return
		var c0 := bcol(mn.x)
		var c1 := bcol(mx.x - 0.0005)
		var r0 := brow(mn.z)
		var r1 := brow(mx.z - 0.0005)
		for r in range(r0, r1 + 1):
			for c in range(c0, c1 + 1):
				var b := blk(c, r)
				var m: Dictionary = b["meta"]
				var x0: float = maxf(mn.x, float(m["x0"]))
				var x1: float = minf(mx.x, float(m["x1"]))
				var z0: float = maxf(mn.z, float(m["z0"]))
				var z1: float = minf(mx.z, float(m["z1"]))
				if x1 - x0 > 0.0005 and z1 - z0 > 0.0005:
					b["geos"][cat].add_box_minmax(Vector3(x0, mn.y, z0), Vector3(x1, mx.y, z1), col)

	func mid_box(center: Vector3, size: Vector3, col: Color, rot: Vector3, cat: String) -> void:
		var b := blk(bcol(center.x), brow(center.z))
		b["geos"][cat].add_box(center, size, col, rot)

	func mid_cyl(center: Vector3, radius: float, height: float, seg: int, col: Color, cat: String) -> void:
		var b := blk(bcol(center.x), brow(center.z))
		b["geos"][cat].add_cyl(center, radius, height, seg, col)

	func emit_paving() -> void:
		for lf in model["land_floors"]:
			var col := Color(str(lf["color"]))
			split_box(Vector3(float(lf["x0"]), float(lf["y"]) - 0.34, float(lf["z0"])), Vector3(float(lf["x1"]), float(lf["y"]), float(lf["z1"])), col, "piedra")

	func emit_retaining() -> void:
		var c_body := Color(C_WALL)
		var c_cap := Color(C_WALL_CAP)
		for w in model["retaining_walls"]:
			var x0: float = float(w["x0"])
			var x1: float = float(w["x1"])
			var z0: float = float(w["z0"])
			var z1: float = float(w["z1"])
			var yl: float = float(w["y_low"])
			var yh: float = float(w["y_high"])
			var tone: float = 0.94 + 0.08 * fposmod(x0 * 0.013 + z0 * 0.007, 1.0)
			split_box(Vector3(x0, yl - 0.35, z0), Vector3(x1, yh + 0.1, z1), Color(c_body.r * tone, c_body.g * tone, c_body.b * tone), "piedra")
			split_box(Vector3(x0, yh + 0.1, z0 - 0.07), Vector3(x1, yh + 0.24, z1 + 0.07), c_cap, "piedra")
			# Contrafuertes en el lado de la terraza baja (sur).
			var length: float = x1 - x0
			if length >= 6.0 and yh - yl >= 0.8:
				var n: int = int(length / 11.0)
				for i in range(n):
					var bx: float = x0 + (float(i) + 0.5) * length / float(n)
					split_box(Vector3(bx - 0.55, yl - 0.25, z1), Vector3(bx + 0.55, yh - 0.25, z1 + 0.5), Color(C_WALL_D), "piedra")

	func emit_perimeter() -> void:
		var c_body := Color(C_PERIM)
		var c_cap := Color(C_TEJA)
		for w in model["perimeter_walls"]:
			var x0: float = float(w["x0"])
			var x1: float = float(w["x1"])
			var z0: float = float(w["z0"])
			var z1: float = float(w["z1"])
			var yl: float = float(w["y_low"])
			var yh: float = float(w["y_high"])
			split_box(Vector3(x0, yl - 0.5, z0), Vector3(x1, yh, z1), c_body, "piedra")
			var along_x: bool = (x1 - x0) > (z1 - z0)
			if along_x:
				split_box(Vector3(x0 - 0.08, yh, z0 - 0.1), Vector3(x1 + 0.08, yh + 0.22, z1 + 0.1), c_cap, "teja")
				var outer_z: float = z0 + 0.3 if str(w["side"]) == "north" else z1 - 0.3
				var mx0: float = x0 + 1.0
				while mx0 + 1.6 <= x1 - 0.6:
					var mmn := Vector3(mx0, yh + 0.22, outer_z - 0.28)
					var mmx := Vector3(mx0 + 1.8, yh + 0.95, outer_z + 0.28)
					split_box(mmn, mmx, c_body, "piedra")
					mx0 += 4.0
			else:
				split_box(Vector3(x0 - 0.1, yh, z0 - 0.08), Vector3(x1 + 0.1, yh + 0.22, z1 + 0.08), c_cap, "teja")
				var outer_x: float = x0 + 0.3 if str(w["side"]) == "oeste" else x1 - 0.3
				var mz0: float = z0 + 1.0
				while mz0 + 1.6 <= z1 - 0.6:
					var mmn2 := Vector3(outer_x - 0.28, yh + 0.22, mz0)
					var mmx2 := Vector3(outer_x + 0.28, yh + 0.95, mz0 + 1.8)
					split_box(mmn2, mmx2, c_body, "piedra")
					mz0 += 4.0

	func _slope_face_y(z: float, z0: float, z1: float, y0: float, y1: float) -> float:
		return lerpf(y0, y1, (z - z0) / (z1 - z0))

	func emit_stair(s: Dictionary) -> void:
		var x0: float = float(s["x0"])
		var x1: float = float(s["x1"])
		var z0: float = float(s["z0"])
		var z1: float = float(s["z1"])
		var y0: float = float(s["y0"])
		var y1: float = float(s["y1"])
		var low: float = minf(y0, y1)
		var hi: float = maxf(y0, y1)
		var axis := str(s["axis"])
		var span: float = (z1 - z0) if axis == "z" else (x1 - x0)
		var n: int = int(s.get("steps", 0))
		if n <= 0:
			n = maxi(1, int(round(absf(y1 - y0) / 0.15)))
		var run: float = span / float(n)
		for i in range(n):
			var top: float = y0 + (y1 - y0) * float(i + 1) / float(n)
			var ca := Color(C_STEP_A) if i % 2 == 0 else Color(C_STEP_B)
			if axis == "z":
				var za: float = z0 + run * float(i)
				split_box(Vector3(x0, low - 0.35, za), Vector3(x1, top, za + run + 0.015), ca, "piedra")
			else:
				var xa: float = x0 + run * float(i)
				split_box(Vector3(xa, low - 0.35, z0), Vector3(xa + run + 0.015, top, z1), ca, "piedra")
		_emit_cheeks(s, low, hi, axis)

	func _emit_cheeks(s: Dictionary, low: float, hi: float, axis: String) -> void:
		var x0: float = float(s["x0"])
		var x1: float = float(s["x1"])
		var z0: float = float(s["z0"])
		var z1: float = float(s["z1"])
		var c_body := Color(C_WALL)
		var c_cap := Color(C_WALL_CAP)
		if axis == "z":
			for r in [[x0 - 0.26, x0], [x1, x1 + 0.26]]:
				split_box(Vector3(float(r[0]), low - 0.3, z0), Vector3(float(r[1]), hi + 0.16, z1), c_body, "piedra")
				split_box(Vector3(float(r[0]) - 0.03, hi + 0.16, z0), Vector3(float(r[1]) + 0.03, hi + 0.26, z1), c_cap, "piedra")
		else:
			for r in [[z0 - 0.26, z0], [z1, z1 + 0.26]]:
				split_box(Vector3(x0, low - 0.3, float(r[0])), Vector3(x1, hi + 0.16, float(r[1])), c_body, "piedra")
				split_box(Vector3(x0, hi + 0.16, float(r[0]) - 0.03), Vector3(x1, hi + 0.26, float(r[1]) + 0.03), c_cap, "piedra")

	func emit_ramp(s: Dictionary) -> void:
		var x0: float = float(s["x0"])
		var x1: float = float(s["x1"])
		var z0: float = float(s["z0"])
		var z1: float = float(s["z1"])
		var y0: float = float(s["y0"])
		var y1: float = float(s["y1"])
		var low: float = minf(y0, y1)
		var hi: float = maxf(y0, y1)
		var axis := str(s["axis"])
		var col := Color("#a5a093")
		if axis == "z":
			var r0 := brow(z0)
			var r1 := brow(z1 - 0.001)
			for r in range(r0, r1 + 1):
				var b: Dictionary = blk(bcol((x0 + x1) * 0.5), r)
				var m: Dictionary = b["meta"]
				var za: float = maxf(z0, float(m["z0"]))
				var zb: float = minf(z1, float(m["z1"]))
				if zb - za < 0.01:
					continue
				var ya: float = _slope_face_y(za, z0, z1, y0, y1)
				var yb: float = _slope_face_y(zb, z0, z1, y0, y1)
				var dz: float = zb - za
				var dy: float = yb - ya
				var l: float = sqrt(dz * dz + dy * dy)
				var ang: float = -atan2(dy, dz)
				b["geos"]["piedra"].add_box(Vector3((x0 + x1) * 0.5, (ya + yb) * 0.5 - 0.11, (za + zb) * 0.5), Vector3(x1 - x0, 0.22, l + 0.02), col, Vector3(ang, 0, 0))
		else:
			var c0 := bcol(x0)
			var c1 := bcol(x1 - 0.001)
			for c in range(c0, c1 + 1):
				var b2: Dictionary = blk(c, brow((z0 + z1) * 0.5))
				var m2: Dictionary = b2["meta"]
				var xa: float = maxf(x0, float(m2["x0"]))
				var xb: float = minf(x1, float(m2["x1"]))
				if xb - xa < 0.01:
					continue
				var ya2: float = lerpf(y0, y1, (xa - x0) / (x1 - x0))
				var yb2: float = lerpf(y0, y1, (xb - x0) / (x1 - x0))
				var dx: float = xb - xa
				var dy2: float = yb2 - ya2
				var l2: float = sqrt(dx * dx + dy2 * dy2)
				var ang2: float = atan2(dy2, dx)
				b2["geos"]["piedra"].add_box(Vector3((xa + xb) * 0.5, (ya2 + yb2) * 0.5 - 0.11, (z0 + z1) * 0.5), Vector3(l2 + 0.02, 0.22, z1 - z0), col, Vector3(0, 0, ang2))
		_emit_cheeks(s, low, hi, axis)

	func emit_bridges() -> void:
		for s in model["bridge_slopes"]:
			var binfo: Dictionary = s["bridge"]
			var kind := str(binfo["kind"])
			var col := Color(C_STONE_L) if kind == "piedra" else Color(C_WOOD)
			var x0: float = float(s["x0"])
			var x1: float = float(s["x1"])
			var z0: float = float(s["z0"])
			var z1: float = float(s["z1"])
			var y0: float = float(s["y0"])
			var y1: float = float(s["y1"])
			var dz: float = z1 - z0
			var dy: float = y1 - y0
			var l: float = sqrt(dz * dz + dy * dy)
			var ang: float = -atan2(dy, dz)
			mid_box(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5 - 0.15, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.3, l + 0.03), col, Vector3(ang, 0, 0), "piedra" if kind == "piedra" else "madera")
		for b in model["bridges"]:
			_emit_bridge_rails(b)

	func _bridge_y(b: Dictionary, z: float) -> float:
		var z0: float = float(b["z0"])
		var z1: float = float(b["z1"])
		var mid: float = (z0 + z1) * 0.5
		var rise: float = float(b.get("rise", 0.3))
		if z <= mid:
			return rise * (z - z0) / (mid - z0)
		return rise * (z1 - z) / (z1 - mid)

	func _emit_bridge_rails(b: Dictionary) -> void:
		var bx: float = float(b["x"])
		var bw: float = float(b["width"])
		var z0: float = float(b["z0"])
		var z1: float = float(b["z1"])
		var mid: float = (z0 + z1) * 0.5
		var rise: float = float(b.get("rise", 0.3))
		var kind := str(b["kind"])
		var c_rail := Color(C_STONE_L) if kind == "piedra" else Color(C_WOOD)
		var c_post := Color("#99958a") if kind == "piedra" else Color(C_WOOD_D)
		var n_posts: int = 7 if bw >= 7.0 else 5
		for sx in [-1.0, 1.0]:
			var px: float = bx + sx * (bw * 0.5 - 0.18)
			for i in range(n_posts):
				var pz: float = lerpf(z0 + 0.28, z1 - 0.28, float(i) / float(n_posts - 1))
				var py: float = _bridge_y(b, pz)
				mid_box(Vector3(px, py + 0.5, pz), Vector3(0.24, 1.0, 0.24), c_post, Vector3.ZERO, "piedra" if kind == "piedra" else "madera")
				mid_box(Vector3(px, py + 1.03, pz), Vector3(0.32, 0.1, 0.32), c_rail, Vector3.ZERO, "piedra" if kind == "piedra" else "madera")
				if kind == "piedra" and bw >= 7.0 and (i == 1 or i == n_posts - 2) and absf(pz - mid) > 1.5:
					# Farolillo de piedra en los postes del Puente Mayor.
					mid_box(Vector3(px, py + 1.38, pz), Vector3(0.38, 0.36, 0.38), Color("f2a34e"), Vector3.ZERO, "farol")
					mid_box(Vector3(px, py + 1.62, pz), Vector3(0.56, 0.1, 0.56), c_post, Vector3.ZERO, "piedra")
					mid_box(Vector3(px, py + 1.76, pz), Vector3(0.44, 0.22, 0.44), c_post, Vector3(0.785, 0.785, 0), "piedra")
			# Barandilla superior en dos tramos inclinados.
			for half in [[z0 + 0.1, mid, 0.0, rise], [mid, z1 - 0.1, rise, 0.0]]:
				var za: float = float(half[0])
				var zb: float = float(half[1])
				var ya: float = float(half[2]) + 0.88
				var yb: float = float(half[3]) + 0.88
				var dz2: float = zb - za
				var dy2: float = yb - ya
				var l2: float = sqrt(dz2 * dz2 + dy2 * dy2)
				var ang2: float = -atan2(dy2, dz2)
				mid_box(Vector3(bx + sx * (bw * 0.5 - 0.18), (ya + yb) * 0.5, (za + zb) * 0.5), Vector3(0.14, 0.11, l2), c_rail, Vector3(ang2, 0, 0), "piedra" if kind == "piedra" else "madera")
				if kind == "madera":
					mid_box(Vector3(bx + sx * (bw * 0.5 - 0.18), (ya + yb) * 0.5 - 0.32, (za + zb) * 0.5), Vector3(0.09, 0.08, l2), c_rail, Vector3(ang2, 0, 0), "madera")
		# Arco de piedra decorativo visto desde el canal.
		if kind == "piedra":
			for sx in [-1.0, 1.0]:
				var ax: float = bx + sx * (bw * 0.5 - 0.3)
				for i in range(7):
					var a: float = PI * (float(i) + 0.5) / 7.0
					var az: float = mid - cos(a) * 3.1
					var ay: float = -1.55 + sin(a) * 1.42
					var ddz: float = 3.1 * sin(a)
					var ddy: float = 1.42 * cos(a)
					var th: float = atan2(-ddy, ddz)
					mid_box(Vector3(ax, ay, az), Vector3(0.46, 0.42, 1.62), Color(C_STONE_L), Vector3(th, 0, 0), "piedra")

	func emit_canal() -> void:
		var c: Dictionary = model["canal"]
		var x0: float = float(c.get("x0", -150))
		var x1: float = float(c.get("x1", 150))
		var z0: float = float(c.get("z0", -37))
		var z1: float = float(c.get("z1", -29))
		var wy: float = float(c.get("water_y", -1.1))
		var bed: float = float(c.get("bed_y", -1.6))
		split_box(Vector3(x0, bed - 0.3, z0), Vector3(x1, bed, z1), Color("#3f4a4e"), "piedra")
		split_box(Vector3(x0, wy - 0.04, z0), Vector3(x1, wy, z1), Color("#3f7f96"), "agua")
		# Muros de orilla del canal.
		split_box(Vector3(x0, bed, z0), Vector3(x1, 0.0, z0 + 0.5), Color(C_WALL), "piedra")
		split_box(Vector3(x0, bed, z1 - 0.5), Vector3(x1, 0.0, z1), Color(C_WALL), "piedra")

	func _gate_roof(cx: float, y: float, cz: float, rw: float, rd: float, along_x: bool) -> void:
		var tile := Color(C_ROOF_TILE)
		var ridge := Color(C_TEJA_D)
		if along_x:
			for sz in [-1.0, 1.0]:
				mid_box(Vector3(cx, y + 0.45, cz + sz * rd * 0.25), Vector3(rw + 0.5, 0.16, rd * 0.62), tile, Vector3(sz * 0.38, 0, 0), "teja")
			mid_box(Vector3(cx, y + 1.12, cz), Vector3(rw + 0.7, 0.22, 0.28), ridge, Vector3.ZERO, "teja")
			for sx in [-1.0, 1.0]:
				mid_box(Vector3(cx + sx * (rw * 0.5 + 0.22), y + 1.38, cz), Vector3(0.26, 0.5, 0.3), ridge, Vector3(0, 0, -sx * 0.6), "teja")
		else:
			for sx in [-1.0, 1.0]:
				mid_box(Vector3(cx + sx * rw * 0.25, y + 0.45, cz), Vector3(rw * 0.62, 0.16, rd + 0.5), tile, Vector3(0, 0, -sx * 0.38), "teja")
			mid_box(Vector3(cx, y + 1.12, cz), Vector3(0.28, 0.22, rd + 0.7), ridge, Vector3.ZERO, "teja")
			for sz in [-1.0, 1.0]:
				mid_box(Vector3(cx, y + 1.38, cz + sz * (rd * 0.5 + 0.22)), Vector3(0.3, 0.5, 0.26), ridge, Vector3(sz * 0.6, 0, 0), "teja")

	func emit_gates() -> void:
		var body := Color(C_PERIM)
		var cap := Color(C_TEJA)
		for g in model["gates"]:
			var side := str(g.get("side", ""))
			var fy: float = float(g.get("floor", 0.0))
			if side == "north":
				var gz: float = -286.0
				for sx in [-1.0, 1.0]:
					var xa: float = -6.6 if sx < 0.0 else 4.0
					var xb: float = -4.0 if sx < 0.0 else 6.6
					split_box(Vector3(xa, fy - 0.4, -287.6), Vector3(xb, 25.0, -284.4), body, "piedra")
					split_box(Vector3(xa - 0.08, 25.0, -287.7), Vector3(xb + 0.08, 25.2, -284.3), cap, "teja")
				split_box(Vector3(-6.8, 22.7, -287.7), Vector3(6.8, 24.6, -284.3), Color("#7b776f"), "piedra")
				split_box(Vector3(-6.9, 24.6, -287.8), Vector3(6.9, 24.82, -284.2), cap, "teja")
				_gate_roof(0.0, 24.82, gz, 14.6, 4.0, true)
				for sx in [-1.0, 1.0]:
					mid_box(Vector3(sx * 2.2, 22.2, -283.9), Vector3(0.34, 0.42, 0.34), Color("e04832"), Vector3.ZERO, "farol")
					mid_box(Vector3(sx * 2.2, 22.5, -283.9), Vector3(0.04, 0.3, 0.04), Color(C_WOOD_D), Vector3.ZERO, "madera")
			elif side in ["east", "west"]:
				var gx: float = float(g["x"])
				var gz2: float = float(g["z"])
				var hw2: float = float(g["width"]) * 0.5
				var water: bool = bool(g.get("water", false))
				if water:
					var zlo: float = -39.4
					var zhi: float = -26.6
					for zz in [[-39.4, -37.0], [-29.0, -26.6]]:
						split_box(Vector3(gx - 1.4, -1.6, float(zz[0])), Vector3(gx + 1.4, 3.4, float(zz[1])), body, "piedra")
						split_box(Vector3(gx - 1.5, 3.4, float(zz[0]) - 0.05), Vector3(gx + 1.5, 3.62, float(zz[1]) + 0.05), cap, "teja")
					split_box(Vector3(gx - 1.5, 3.0, zlo), Vector3(gx + 1.5, 4.4, zhi), Color("#7b776f"), "piedra")
					split_box(Vector3(gx - 1.6, 4.4, zlo - 0.05), Vector3(gx + 1.6, 4.62, zhi + 0.05), cap, "teja")
					_gate_roof(gx, 4.62, (zlo + zhi) * 0.5, 3.2, 12.8, false)
				else:
					for zz in [[gz2 - hw2 - 2.6, gz2 - hw2], [gz2 + hw2, gz2 + hw2 + 2.6]]:
						split_box(Vector3(gx - 1.5, fy - 0.4, float(zz[0])), Vector3(gx + 1.5, 11.2, float(zz[1])), body, "piedra")
						split_box(Vector3(gx - 1.6, 11.2, float(zz[0]) - 0.08), Vector3(gx + 1.6, 11.42, float(zz[1]) + 0.08), cap, "teja")
					split_box(Vector3(gx - 1.7, 8.8, gz2 - hw2 - 2.8), Vector3(gx + 1.7, 10.8, gz2 + hw2 + 2.8), Color("#7b776f"), "piedra")
					split_box(Vector3(gx - 1.8, 10.8, gz2 - hw2 - 2.9), Vector3(gx + 1.8, 11.02, gz2 + hw2 + 2.9), cap, "teja")
					_gate_roof(gx, 11.02, gz2, 3.6, 2.0 * hw2 + 5.6, false)
					for sz in [-1.0, 1.0]:
						mid_box(Vector3(gx - 1.9 if side == "west" else gx + 1.9, 8.3, gz2 + sz * 2.2), Vector3(0.34, 0.42, 0.34), Color("e04832"), Vector3.ZERO, "farol")

	func emit_trees_and_pots() -> void:
		for tr in model["trees"]:
			var b := blk(bcol(float(tr["x"])), brow(float(tr["z"])))
			b["trees"].append(tr)
		for p in model["pots"]:
			var b2 := blk(bcol(float(p["x"])), brow(float(p["z"])))
			b2["pots"].append(p)

	func emit_all() -> void:
		emit_paving()
		emit_retaining()
		emit_perimeter()
		for s in model["slopes"]:
			if str(s["kind"]) == "stairs":
				emit_stair(s)
			else:
				emit_ramp(s)
		emit_bridges()
		emit_canal()
		emit_gates()
		emit_trees_and_pots()


static func build_blocks(cfg: Dictionary, model: Dictionary) -> Array:
	var tb := TB.new()
	tb.setup(cfg, model)
	tb.emit_all()
	return tb.blocks
