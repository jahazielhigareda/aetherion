extends RefCounted
# Props pequenos y utilidades de geometria del Barrio de las Campanas (Fase C).
# Escriben directamente en los geos fusionados por bloque de city.tscn (sin nodos nuevos).

class PB:
	extends RefCounted
	const C_STONE := Color("9b968b")
	const C_STONE_L := Color("b7b2a5")
	const C_STONE_D := Color("74716a")
	const C_WOOD := Color("7c4a30")
	const C_WOOD_D := Color("55301f")
	const C_RED := Color("a62a1f")
	const C_GOLD := Color("d9b56a")
	const C_TILE := Color("4e5a66")
	const C_TILE_D := Color("2f3740")
	const C_GLOW := Color("f2a34e")
	const C_LAMP := Color("e04832")
	const C_LEAF := Color("4f7a48")
	const C_LEAF2 := Color("6b9552")
	const C_BRONZE := Color("a8823a")
	const C_PAPER := Color("b4a178")
	const C_DARK := Color("17110e")

	var blocks: Array
	var cols := 10
	var rows := 10
	var gx0 := -150.0
	var gz0 := -286.0
	var bs := 32.0

	func setup(cfg: Dictionary, p_blocks: Array) -> void:
		blocks = p_blocks
		var c: Dictionary = cfg.get("city", {})
		cols = int(c.get("block_cols", 10))
		rows = int(c.get("block_rows", 10))
		gx0 = float(c.get("x0", -150.0))
		gz0 = float(c.get("z0", -286.0))
		bs = float(c.get("block_size", 32.0))

	func bidx(x: float, z: float) -> int:
		var col: int = clampi(int(floor((x - gx0) / bs)), 0, cols - 1)
		var row: int = clampi(int(floor((z - gz0) / bs)), 0, rows - 1)
		return row * cols + col

	func bx(cat: String, cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color, rot := Vector3.ZERO) -> void:
		blocks[bidx(cx, cz)]["geos"][cat].add_box(Vector3(cx, cy, cz), Vector3(sx, sy, sz), col, rot)

	func bb(cat: String, x: float, y: float, z: float, sx: float, sy: float, sz: float, col: Color, rot := Vector3.ZERO) -> void:
		# y = base; el centro sube sy/2.
		bx(cat, x, y + sy * 0.5, z, sx, sy, sz, col, rot)

	func cyl(cat: String, cx: float, cy: float, cz: float, r: float, h: float, col: Color, seg := 8) -> void:
		blocks[bidx(cx, cz)]["geos"][cat].add_cyl(Vector3(cx, cy, cz), r, h, seg, col)

	func cyb(cat: String, x: float, y: float, z: float, r: float, h: float, col: Color, seg := 8) -> void:
		cyl(cat, x, y + h * 0.5, z, r, h, col, seg)

	func lbox(cat: String, ox: float, oy: float, oz: float, yaw: float, lx: float, ly: float, lz: float, sx: float, sy: float, sz: float, col: Color, tilt := Vector3.ZERO) -> void:
		var base := Basis(Vector3.UP, yaw)
		var p: Vector3 = base * Vector3(lx, ly, lz)
		bx(cat, ox + p.x, oy + p.y, oz + p.z, sx, sy, sz, col, Vector3(tilt.x, yaw + tilt.y, tilt.z))

	func quad(cat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, ref: Vector3) -> void:
		var center: Vector3 = (a + b + c + d) * 0.25
		blocks[bidx(center.x, center.z)]["geos"][cat].add_quad_out(a, b, c, d, col, ref)

	# ---------- tejados pequenos ----------

	func roof_gable(cx: float, y: float, cz: float, rw: float, rd: float, rise: float, col: Color, ridge_col: Color, along_x := true) -> void:
		var half: float = rd * 0.5
		var ang: float = atan2(rise, half)
		var slope_len: float = sqrt(half * half + rise * rise)
		if along_x:
			for sz in [-1.0, 1.0]:
				bx("teja", cx, y + rise * 0.5, cz + sz * half * 0.5, rw, 0.09, slope_len + 0.08, col, Vector3(sz * ang, 0, 0))
			bx("teja", cx, y + rise + 0.04, cz, rw + 0.14, 0.12, 0.16, ridge_col)
			for sx in [-1.0, 1.0]:
				bx("teja", cx + sx * (rw * 0.5 + 0.04), y + rise + 0.16, cz, 0.18, 0.24, 0.18, ridge_col, Vector3(0, 0, -sx * 0.55))
		else:
			for sx in [-1.0, 1.0]:
				bx("teja", cx + sx * half * 0.5, y + rise * 0.5, cz, slope_len + 0.08, 0.09, rw, col, Vector3(0, 0, -sx * ang))
			bx("teja", cx, y + rise + 0.04, cz, 0.16, 0.12, rw + 0.14, ridge_col)
			for sz in [-1.0, 1.0]:
				bx("teja", cx, y + rise + 0.16, cz + sz * (rw * 0.5 + 0.04), 0.18, 0.24, 0.18, ridge_col, Vector3(sz * 0.55, 0, 0))

	func roof_hip(cx: float, y: float, cz: float, rw: float, rd: float, rise: float, uplift: float, col: Color, ridge_col: Color) -> void:
		var long_x: bool = rw >= rd
		var big: float = rw if long_x else rd
		var small: float = rd if long_x else rw
		var rh: float = maxf(0.0, (big - small) * 0.5)
		var nu := 4
		var nv := 2
		var origin := Vector3(cx, y, cz)
		var ref := Vector3(cx, y - 4.0, cz)
		for sz in [1.0, -1.0]:
			var rows: Array = []
			for iv in range(nv + 1):
				var v: float = float(iv) / float(nv)
				var yv: float = rise * (1.0 - pow(1.0 - v, 1.4))
				var row: Array = []
				for iu in range(nu + 1):
					var u: float = -1.0 + 2.0 * float(iu) / float(nu)
					var half: float = lerpf(big * 0.5, rh, v)
					var corner: float = pow(absf(u), 3.0) * pow(1.0 - v, 2.2)
					var p := Vector3(u * half, yv + uplift * corner, sz * (small * 0.5) * (1.0 - v))
					if not long_x:
						p = Vector3(-p.z, p.y, p.x)
					row.append(p)
				rows.append(row)
			for iv in nv:
				for iu in nu:
					var a: Vector3 = origin + rows[iv][iu]
					var b: Vector3 = origin + rows[iv][iu + 1]
					var e: Vector3 = origin + rows[iv + 1][iu]
					var f: Vector3 = origin + rows[iv + 1][iu + 1]
					quad("teja", a, b, f, e, col, ref)
		for sx in [1.0, -1.0]:
			var rows2: Array = []
			for iv in range(nv + 1):
				var v2: float = float(iv) / float(nv)
				var yv2: float = rise * (1.0 - pow(1.0 - v2, 1.4))
				var row2: Array = []
				for iu in range(3):
					var u2: float = -1.0 + float(iu)
					var px: float = sx * lerpf(big * 0.5, rh, v2)
					var p2 := Vector3(px, yv2 + uplift * pow(1.0 - v2, 2.4) * absf(u2), u2 * (small * 0.5) * (1.0 - v2))
					if not long_x:
						p2 = Vector3(-p2.z, p2.y, p2.x)
					row2.append(p2)
				rows2.append(row2)
			for iv in nv:
				for iu in 2:
					var a2: Vector3 = origin + rows2[iv][iu]
					var b2: Vector3 = origin + rows2[iv][iu + 1]
					var e2: Vector3 = origin + rows2[iv + 1][iu]
					var f2: Vector3 = origin + rows2[iv + 1][iu + 1]
					quad("teja", a2, b2, f2, e2, col, ref)
		if long_x:
			if rh > 0.05:
				bx("teja", cx, y + rise + 0.08, cz, rh * 2.0 + 0.36, 0.2, 0.28, ridge_col)
		else:
			if rh > 0.05:
				bx("teja", cx, y + rise + 0.08, cz, 0.28, 0.2, rh * 2.0 + 0.36, ridge_col)
		bx("teja", cx, y + rise + 0.34, cz, 0.26, 0.34, 0.26, ridge_col, Vector3(0.6, 0.6, 0))
		for sx in [1.0, -1.0]:
			for sz in [1.0, -1.0]:
				var ex: float = sx * big * 0.47
				var ez: float = sz * small * 0.47
				if not long_x:
					var tmp := ex
					ex = ez
					ez = tmp
				bx("teja", cx + ex, y + uplift + 0.12, cz + ez, 0.3, 0.22, 0.3, ridge_col, Vector3(sz * 0.35, 0, -sx * 0.35))

	# ---------- props de calle ----------

	func bolardo(x: float, y: float, z: float) -> void:
		cyb("piedra", x, y, z, 0.16, 0.5, C_STONE, 6)
		cyb("piedra", x, y + 0.5, z, 0.2, 0.12, C_STONE_L, 6)

	func farol_piedra(x: float, y: float, z: float, s := 1.0) -> void:
		bb("piedra", x, y, z, 0.58 * s, 0.26 * s, 0.58 * s, C_STONE)
		cyb("piedra", x, y + 0.26 * s, z, 0.15 * s, 1.12 * s, C_STONE_L, 6)
		bb("piedra", x, y + 1.36 * s, z, 0.56 * s, 0.12 * s, 0.56 * s, C_STONE_D)
		bb("farol", x, y + 1.48 * s, z, 0.4 * s, 0.36 * s, 0.4 * s, C_GLOW)
		bb("piedra", x, y + 1.84 * s, z, 0.72 * s, 0.12 * s, 0.72 * s, C_STONE)
		bb("piedra", x, y + 1.96 * s, z, 0.46 * s, 0.26 * s, 0.46 * s, C_STONE, Vector3(0, PI * 0.25, 0))

	func farolillo_pie(x: float, y: float, z: float) -> void:
		bb("piedra", x, y, z, 0.42, 0.2, 0.42, C_STONE_D)
		bb("madera", x, y + 0.2, z, 0.14, 1.95, 0.14, C_WOOD_D)
		bb("madera", x, y + 2.12, z, 0.7, 0.08, 0.08, C_WOOD_D)
		bb("madera", x + 0.28, y + 2.0, z, 0.04, 0.2, 0.04, C_WOOD_D)
		bb("farol", x + 0.28, y + 1.66, z, 0.28, 0.34, 0.28, C_LAMP)
		bb("madera", x + 0.28, y + 1.86, z, 0.17, 0.06, 0.17, C_GOLD)
		bb("madera", x + 0.28, y + 1.46, z, 0.15, 0.06, 0.15, C_GOLD)

	func jardinera(x: float, y: float, z: float, yaw: float, flower: Color) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.21, 0, 1.7, 0.42, 0.56, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 0.44, 0, 1.8, 0.07, 0.66, C_STONE_D)
		lbox("hoja", x, y, z, yaw, 0, 0.5, 0, 1.5, 0.12, 0.42, C_LEAF)
		for i in 3:
			var lx: float = -0.5 + float(i) * 0.5
			lbox("hoja", x, y, z, yaw, lx, 0.64, 0.0, 0.3, 0.2, 0.3, C_LEAF2)
			lbox("muro", x, y, z, yaw, lx + 0.05, 0.8, 0.02, 0.24, 0.16, 0.24, flower if i % 2 == 0 else flower.lightened(0.22))

	func banco(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.42, 0, 1.7, 0.14, 0.5, C_STONE_L)
		lbox("piedra", x, y, z, yaw, -0.62, 0.2, 0, 0.24, 0.4, 0.44, C_STONE)
		lbox("piedra", x, y, z, yaw, 0.62, 0.2, 0, 0.24, 0.4, 0.44, C_STONE)
		lbox("madera", x, y, z, yaw, 0, 0.8, -0.24, 1.62, 0.12, 0.09, C_WOOD)

	func barril(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.22, 0, 1.1, 0.44, 0.62, C_STONE)
		lbox("madera", x, y, z, yaw, -0.26, 0.94, 0, 0.46, 1.0, 0.46, C_WOOD)
		lbox("madera", x, y, z, yaw, 0.26, 0.88, 0.05, 0.44, 0.88, 0.44, C_WOOD_D)
		for b in [[-0.26, 0.0], [0.26, 0.05]]:
			lbox("muro", x, y, z, yaw, float(b[0]), 1.22, float(b[1]), 0.49, 0.07, 0.49, C_DARK)

	func rejilla(x: float, y: float, z: float, yaw: float) -> void:
		lbox("muro", x, y, z, yaw, 0, 0.02, 0, 0.76, 0.04, 0.52, C_DARK)
		for i in 4:
			lbox("piedra", x, y, z, yaw, -0.27 + float(i) * 0.18, 0.05, 0, 0.06, 0.035, 0.46, C_STONE_D)

	func macetero(x: float, y: float, z: float) -> void:
		cyb("piedra", x, y, z, 0.3, 0.5, C_STONE, 6)
		cyb("piedra", x, y + 0.5, z, 0.38, 0.1, C_STONE_L, 6)
		bb("hoja", x, y + 0.58, z, 0.58, 0.5, 0.58, C_LEAF)
		bb("hoja", x - 0.08, y + 1.05, z + 0.04, 0.38, 0.28, 0.38, C_LEAF2)
		bb("muro", x + 0.16, y + 0.92, z + 0.16, 0.16, 0.14, 0.16, Color("e0b84a"))
		bb("muro", x - 0.18, y + 1.1, z - 0.1, 0.15, 0.13, 0.15, Color("d94a3a"))

	func cesta(x: float, y: float, z: float, yaw: float) -> void:
		lbox("madera", x, y, z, yaw, 0, 0.2, 0, 1.15, 0.4, 0.62, C_WOOD_D)
		for b in [[-0.28, 0.0], [0.24, 0.04]]:
			lbox("madera", x, y, z, yaw, float(b[0]), 0.68, float(b[1]), 0.42, 0.56, 0.42, C_WOOD)
			lbox("piedra", x, y, z, yaw, float(b[0]), 0.92, float(b[1]), 0.46, 0.08, 0.46, Color("b18a52"))
			lbox("muro", x, y, z, yaw, float(b[0]) - 0.08, 0.99, float(b[1]), 0.16, 0.12, 0.16, Color("d94a3a"))
			lbox("muro", x, y, z, yaw, float(b[0]) + 0.09, 0.99, float(b[1]) - 0.03, 0.15, 0.12, 0.15, Color("e0b84a"))

	func columna_avisos(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.15, 0, 0.72, 0.3, 0.72, C_STONE)
		lbox("madera", x, y, z, yaw, 0, 1.15, 0, 0.22, 2.0, 0.22, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0, 1.95, 0, 1.15, 0.9, 0.14, C_WOOD)
		lbox("muro", x, y, z, yaw, 0, 1.95, 0.09, 0.92, 0.68, 0.03, Color("e6d8b8"))
		lbox("muro", x, y, z, yaw, -0.2, 2.12, 0.11, 0.42, 0.06, 0.02, C_DARK)
		lbox("muro", x, y, z, yaw, -0.05, 1.78, 0.11, 0.5, 0.05, 0.02, Color("8a2f22"))
		roof_gable(x, y + 2.42, z, 1.5, 1.0, 0.36, C_TILE, C_TILE_D, true)

	func carreta(x: float, y: float, z: float, yaw: float) -> void:
		for sx in [-0.72, 0.72]:
			lbox("madera", x, y, z, yaw, sx, 0.46, 0.05, 0.12, 0.72, 0.72, C_WOOD_D)
			lbox("madera", x, y, z, yaw, sx * 0.985, 0.46, 0.05, 0.14, 0.52, 0.52, C_WOOD, Vector3(0.78, 0, 0))
			lbox("piedra", x, y, z, yaw, sx * 1.03, 0.46, 0.05, 0.06, 0.2, 0.2, C_STONE_D)
		lbox("madera", x, y, z, yaw, 0, 0.68, 0, 1.9, 0.12, 1.0, C_WOOD)
		lbox("madera", x, y, z, yaw, -0.92, 0.88, 0, 0.09, 0.3, 1.0, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0.92, 0.88, 0, 0.09, 0.3, 1.0, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0.9, 0.78, 0.62, 0.09, 0.09, 1.3, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0.9, 0.9, -0.55, 0.09, 0.09, 0.9, C_WOOD_D)
		lbox("muro", x, y, z, yaw, -0.3, 0.9, 0.05, 0.55, 0.4, 0.6, Color("c7a85a"))
		lbox("muro", x, y, z, yaw, 0.3, 0.86, -0.1, 0.5, 0.32, 0.5, Color("9c7a4c"))

	func poste_caballos(x: float, y: float, z: float, yaw: float) -> void:
		for sx in [-0.8, 0.8]:
			lbox("madera", x, y, z, yaw, sx, 0.65, 0, 0.14, 1.3, 0.14, C_WOOD_D)
			lbox("piedra", x, y, z, yaw, sx, 0.08, 0, 0.32, 0.16, 0.32, C_STONE_D)
		lbox("madera", x, y, z, yaw, 0, 1.2, 0, 1.85, 0.11, 0.11, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0.3, 1.02, 0, 0.05, 0.3, 0.05, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0.3, 0.9, 0, 0.16, 0.16, 0.04, C_GOLD)

	func puesto(x: float, y: float, z: float, yaw: float, cloth: Color) -> void:
		for sx in [-1.15, 1.15]:
			for sz in [-0.78, 0.78]:
				lbox("madera", x, y, z, yaw, sx, 1.2, sz, 0.12, 2.4, 0.12, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0, 0.88, 0.38, 2.35, 0.12, 0.72, C_WOOD)
		lbox("madera", x, y, z, yaw, 0, 0.52, 0.38, 2.1, 0.72, 0.6, C_WOOD_D)
		lbox("muro", x, y, z, yaw, 0, 2.42, 0.1, 2.85, 0.08, 2.05, cloth, Vector3(0.16, 0, 0))
		lbox("muro", x, y, z, yaw, 0, 2.28, 0.92, 2.85, 0.28, 0.06, cloth.darkened(0.2))
		for i in 3:
			var lx: float = -0.62 + float(i) * 0.62
			lbox("muro", x, y, z, yaw, lx, 1.02, 0.38, 0.4, 0.18, 0.4, Color("d94a3a") if i % 2 == 0 else Color("e0b84a"))
			lbox("hoja", x, y, z, yaw, lx, 1.13, 0.38, 0.3, 0.1, 0.3, C_LEAF2)
		lbox("farol", x, y, z, yaw, 0, 2.02, 0.78, 0.2, 0.26, 0.2, C_LAMP)

	func leon(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.28, 0, 1.1, 0.56, 0.86, C_STONE)
		lbox("piedra", x, y, z, yaw, 0, 0.62, 0, 1.24, 0.12, 1.0, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 0.94, -0.08, 0.52, 0.52, 0.86, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 0.98, -0.46, 0.62, 0.48, 0.36, C_STONE)
		for sx in [-0.19, 0.19]:
			lbox("piedra", x, y, z, yaw, sx, 0.72, 0.32, 0.16, 0.38, 0.2, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 1.46, 0.28, 0.5, 0.48, 0.44, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 1.48, 0.1, 0.62, 0.56, 0.22, C_STONE)
		lbox("piedra", x, y, z, yaw, 0, 1.36, 0.52, 0.26, 0.2, 0.18, C_STONE)
		for sx in [-0.16, 0.16]:
			lbox("piedra", x, y, z, yaw, sx, 1.72, 0.22, 0.14, 0.14, 0.12, C_STONE)
			lbox("muro", x, y, z, yaw, sx, 1.5, 0.485, 0.07, 0.07, 0.04, C_DARK)
		lbox("piedra", x, y, z, yaw, 0, 1.26, -0.56, 0.3, 0.2, 0.2, C_STONE, Vector3(0.5, 0, 0))

	func incensario(x: float, y: float, z: float) -> void:
		for i in 3:
			var a: float = TAU * float(i) / 3.0
			bx("piedra", x + cos(a) * 0.28, y + 0.19, z + sin(a) * 0.28, 0.11, 0.38, 0.11, C_STONE_D)
		cyb("madera", x, y + 0.36, z, 0.36, 0.3, C_BRONZE, 10)
		cyb("madera", x, y + 0.66, z, 0.41, 0.08, C_GOLD, 10)
		bb("farol", x, y + 0.72, z, 0.28, 0.08, 0.28, C_GLOW)
		bb("muro", x, y + 0.78, z, 0.2, 0.12, 0.2, Color("6e6a62"))
		for sx in [-1.0, 1.0]:
			bx("madera", x + sx * 0.42, y + 0.56, z, 0.12, 0.24, 0.08, C_GOLD)

	func yunque(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.16, 0, 0.8, 0.32, 0.58, C_STONE_D)
		lbox("madera", x, y, z, yaw, 0, 0.32, 0, 0.5, 0.4, 0.44, C_WOOD_D)
		lbox("madera", x, y, z, yaw, -0.32, 0.42, 0, 0.12, 0.2, 0.3, C_WOOD)
		lbox("muro", x, y, z, yaw, 0, 0.62, 0, 0.64, 0.18, 0.24, C_DARK)
		lbox("muro", x, y, z, yaw, 0.36, 0.66, 0, 0.28, 0.12, 0.18, C_DARK)
		lbox("muro", x, y, z, yaw, -0.34, 0.58, 0, 0.18, 0.1, 0.2, C_DARK)

	func secadero(x: float, y: float, z: float, yaw: float) -> void:
		# Secadero de taller: bastidor de madera con bandejas y piezas al sol.
		var cloths := [Color("b45a3c"), Color("6b7fa8"), Color("c9a15a"), Color("e8d8a0")]
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				lbox("madera", x, y, z, yaw, sx * 0.82, 0.62, sz * 0.36, 0.09, 1.24, 0.09, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 0, 1.2, 0, 1.86, 0.08, 0.1, C_WOOD_D)
		for sz in [-1.0, 1.0]:
			lbox("madera", x, y, z, yaw, 0, 0.72, sz * 0.36, 1.7, 0.07, 0.08, C_WOOD)
			lbox("madera", x, y, z, yaw, 0, 0.42, sz * 0.36, 1.7, 0.07, 0.08, C_WOOD)
		for i in 3:
			lbox("madera", x, y, z, yaw, -0.56 + 0.56 * float(i), 0.78, 0.0, 0.42, 0.06, 0.64, Color("9a744e"))
			lbox("muro", x, y, z, yaw, -0.56 + 0.56 * float(i), 0.86, 0.0, 0.3, 0.1, 0.5, cloths[i % cloths.size()])
			lbox("madera", x, y, z, yaw, -0.56 + 0.56 * float(i), 0.5, 0.0, 0.36, 0.05, 0.56, C_WOOD_D)
		lbox("piedra", x, y, z, yaw, 1.06, 0.3, -0.2, 0.34, 0.6, 0.42, C_STONE_D)
		lbox("madera", x, y, z, yaw, 1.06, 0.68, -0.2, 0.5, 0.16, 0.5, C_WOOD)

	func barca(x: float, y: float, z: float, yaw: float) -> void:
		# Barca de madera: y = fondo del casco (agua - 0.1).
		lbox("madera", x, y, z, yaw, 0, 0.1, 0, 2.5, 0.16, 0.86, C_WOOD_D)
		for sx in [-1.0, 1.0]:
			lbox("madera", x, y, z, yaw, sx * 1.14, 0.34, 0, 0.16, 0.52, 0.94, C_WOOD)
			lbox("madera", x, y, z, yaw, sx * 1.14, 0.62, 0, 0.2, 0.08, 1.0, C_WOOD_D)
		lbox("madera", x, y, z, yaw, 1.42, 0.42, 0, 0.5, 0.42, 0.6, C_WOOD, Vector3(0, 0, 0.5))
		lbox("madera", x, y, z, yaw, -1.42, 0.42, 0, 0.5, 0.42, 0.7, C_WOOD, Vector3(0, 0, -0.5))
		lbox("madera", x, y, z, yaw, 0.25, 0.42, 0, 0.22, 0.08, 0.8, C_WOOD)
		lbox("madera", x, y, z, yaw, -0.55, 0.42, 0, 0.22, 0.08, 0.8, C_WOOD)
		lbox("madera", x, y, z, yaw, 0.1, 0.8, 0.32, 0.05, 0.05, 1.9, C_WOOD_D, Vector3(0.28, 0.22, 0))
		lbox("muro", x, y, z, yaw, 0.0, 0.2, 0, 0.6, 0.06, 0.5, Color("6b5a44"))

	func estatua(x: float, y: float, z: float, yaw: float) -> void:
		lbox("piedra", x, y, z, yaw, 0, 0.22, 0, 1.25, 0.44, 1.25, C_STONE)
		lbox("piedra", x, y, z, yaw, 0, 0.5, 0, 1.0, 0.2, 1.0, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 1.2, 0, 0.56, 1.2, 0.46, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 1.92, 0, 0.68, 0.5, 0.48, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 2.32, 0, 0.36, 0.38, 0.34, C_STONE_L)
		lbox("piedra", x, y, z, yaw, 0, 2.56, 0, 0.52, 0.12, 0.48, C_STONE_D)
		lbox("piedra", x, y, z, yaw, 0, 2.7, 0, 0.22, 0.18, 0.22, C_STONE_D)
		for sx in [-0.42, 0.42]:
			lbox("piedra", x, y, z, yaw, sx, 1.62, 0.12, 0.18, 0.62, 0.3, C_STONE_L, Vector3(0.3, 0, 0))
		lbox("madera", x, y, z, yaw, 0, 1.5, 0.27, 0.3, 0.24, 0.06, C_GOLD)
		lbox("piedra", x, y, z, yaw, 0, 0.88, 0.3, 0.5, 0.14, 0.16, C_STONE_D)
