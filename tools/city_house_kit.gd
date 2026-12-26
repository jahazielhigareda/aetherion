extends RefCounted
# Kit del constructor de casas chinas (Fase B): primitivas, tejados, puertas, ventanas y detalles.
# La geometria se acumula en geos (categoria -> Geo) con transformacion X (casa -> mundo).

const Plan = preload("res://_city_plan.gd")
const GeoLib = preload("res://_city_geo.gd")
const TypesA = preload("res://_city_house_types_a.gd")
const TypesB = preload("res://_city_house_types_b.gd")

const T := {
	"farolillo": true, "maceta": true, "banco": true, "tinaja": true, "lena": true, "ropa": true, "rotulo": true,
	"escalon": true, "musgo": true, "enredadera": true, "jaula": true, "cesta": true, "escoba": true,
	"canalon": true, "grieta": true, "aldaba": true,
}

static func build_into(geos: Dictionary, house_spec: Dictionary, xf: Transform3D, config: Dictionary, salt: int) -> Dictionary:
	var b := Builder.new()
	return b.run(geos, house_spec, xf, config, salt)

class Builder:
	extends RefCounted

	var G: Dictionary
	var X: Transform3D
	var spec: Dictionary
	var cfg: Dictionary
	var pal: Dictionary
	var w := 10.0
	var d := 9.0
	var hw := 5.0
	var hd := 4.5
	var traits: Array = []
	var details: Array = []
	var rng: RandomNumberGenerator
	var front_x := 0.0
	var face_z := 0.0
	var door_yaw := 0.0
	var top_y := 4.6
	var door_diag := false
	var win_i := 0
	var windows_total := 0
	var windows_lit := 0
	var lit_phase := 0
	var c_paper: Color

	var c_wall: Color
	var c_wall2: Color
	var c_stone: Color
	var c_stone_d: Color
	var c_stone_l: Color
	var c_wood: Color
	var c_wood_d: Color
	var c_col: Color
	var c_roof: Color
	var c_ridge: Color
	var c_accent: Color
	var c_gold: Color
	var c_glow: Color
	var c_lamp: Color
	var c_leaf: Color
	var c_leaf2: Color
	var c_earth: Color
	var c_dark: Color

	func run(geos: Dictionary, house_spec: Dictionary, xf: Transform3D, config: Dictionary, salt: int) -> Dictionary:
		G = geos
		X = xf
		spec = house_spec
		cfg = config
		pal = Plan.palette_of(cfg, str(spec.get("palette", "")))
		if pal.is_empty():
			pal = cfg.get("palettes", [{}])[0]
		w = float(spec.get("w", 10.0))
		d = float(spec.get("d", 9.0))
		hw = w * 0.5
		hd = d * 0.5
		traits = spec.get("traits", [])
		details = spec.get("details", [])
		rng = RandomNumberGenerator.new()
		rng.seed = int(config.get("seed", 0)) + salt * 131 + 7
		front_x = 0.0
		face_z = hd
		door_yaw = 0.0
		door_diag = false
		win_i = 0
		windows_total = 0
		windows_lit = 0
		lit_phase = rng.randi_range(0, 2)
		_setup_colors()
		var before := _total_tris()
		match int(spec.get("type", 1)):
			1:
				TypesA.build_type1(self)
			2:
				TypesA.build_type2(self)
			3:
				TypesA.build_type3(self)
			4:
				TypesB.build_type4(self)
			_:
				TypesB.build_type5(self)
		_add_details()
		var after := _total_tris()
		var door_local := Vector3(front_x, 0.0, hd + 0.35)
		if door_diag:
			door_local = Vector3(hw - 0.85, 0.0, hd - 0.85)
		return {
			"tris": after - before,
			"details": details.size(),
			"top_y": snappedf(top_y, 0.01),
			"door_local": [snappedf(door_local.x, 0.01), snappedf(door_local.z, 0.01)],
			"front_x": snappedf(front_x, 0.01),
			"face_z": snappedf(face_z, 0.01),
			"windows_total": windows_total,
			"windows_lit": windows_lit,
		}

	func _total_tris() -> int:
		var n := 0
		for cat in G:
			n += G[cat].tri_count()
		return n

	func has(t: String) -> bool:
		return traits.has(t)

	func _setup_colors() -> void:
		c_wall = Color(str(pal.get("wall", "#f1ebdd")))
		c_stone = Color("9b968b")
		c_stone_d = Color("74716a")
		c_stone_l = Color("b7b2a5")
		c_wood = Color(str(pal.get("wood", "#7c2f24")))
		c_roof = Color(str(pal.get("roof", "#4e5a66")))
		c_accent = Color(str(pal.get("accent", "#d9b56a")))
		c_gold = Color("d9b56a")
		c_glow = Color("f7d99b")
		c_lamp = Color("e04832")
		c_leaf = Color("4f7a48")
		c_leaf2 = Color("6b9552")
		c_earth = Color("b09a6c")
		c_dark = Color("17110e")
		c_paper = c_glow.darkened(0.34).lerp(Color("d9c8a6"), 0.35)
		var st := str(spec.get("state", "nuevo"))
		if st in ["envejecido", "musgo", "tejado_roto"]:
			c_wall = c_wall.darkened(0.07)
			c_roof = c_roof.darkened(0.06)
		if st == "musgo":
			c_wall = c_wall.lerp(Color("a9a581"), 0.18)
		if st == "restaurado":
			c_wall = c_wall.lightened(0.05)
		if has("aged"):
			c_wall = c_wall.darkened(0.12).lerp(Color("a89c84"), 0.25)
			c_roof = c_roof.darkened(0.12)
		if has("earth"):
			c_wall = Color("c8b28c")
			c_roof = Color("b39b62")
		if has("restored"):
			c_wood = c_wood.lightened(0.18)
		c_wall2 = c_wall.darkened(0.09)
		c_wood_d = c_wood.darkened(0.34)
		c_ridge = c_roof.darkened(0.4)
		if has("red_columns"):
			c_col = Color("a62a1f")
		elif str(pal.get("id", "")) == "blanco_rojo":
			c_col = c_wood
		else:
			c_col = c_wood

	# ---------- primitivas ----------

	func bx(cat: String, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
		G[cat].add_box(c, s, col, rot, X)

	func pbx(cat: String, lx: Transform3D, c: Vector3, s: Vector3, col: Color, rot := Vector3.ZERO) -> void:
		G[cat].add_box(c, s, col, rot, X * lx)

	func cy(cat: String, c: Vector3, r: float, h: float, col: Color, seg := 6) -> void:
		G[cat].add_cyl(c, r, h, seg, col, X)

	func body(x0: float, z0: float, x1: float, z1: float, y0: float, h: float, col: Color) -> void:
		bx("muro", Vector3((x0 + x1) * 0.5, y0 + h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0), col)

	func column(x: float, z: float, y0: float, h: float, r: float = 0.16, col: Color = Color(0, 0, 0, 0)) -> void:
		var cc: Color = c_col if col.r == 0.0 and col.a == 0.0 else col
		cy("madera", Vector3(x, y0 + h * 0.5, z), r, h, cc, 6)
		bx("piedra", Vector3(x, y0 + 0.1, z), Vector3(r * 3.0, 0.2, r * 3.0), c_stone_d)

	func plinth(x0: float, z0: float, x1: float, z1: float, h: float = 0.36) -> void:
		bx("piedra", Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0), c_stone)

	func step_run(x: float, z_front: float, width: float, n: int, rise: float, run: float, col: Color = Color(0, 0, 0, 0)) -> void:
		var cc: Color = c_stone_l if col.a == 0.0 else col
		for i in range(n):
			var hh: float = rise * float(i + 1)
			bx("piedra", Vector3(x, hh * 0.5, z_front + run * (float(i) + 0.5)), Vector3(width, hh, run), cc)

	# ---------- puertas, ventanas, rótulos ----------

	func window_panel(pos: Vector3, yaw: float, ww: float, wh: float, opts := {}) -> void:
		var lx := Transform3D(Basis(Vector3.UP, yaw), pos)
		var frame: Color = opts.get("frame", c_wood_d)
		pbx("madera", lx, Vector3(0, 0, 0.02), Vector3(ww + 0.28, wh + 0.28, 0.10), frame)
		var wg: Array = next_window()
		pbx(str(wg[0]), lx, Vector3(0, 0, 0.08), Vector3(ww, wh, 0.04), wg[1])
		pbx("madera", lx, Vector3(0, 0, 0.11), Vector3(0.055, wh, 0.035), frame)
		pbx("madera", lx, Vector3(0, 0, 0.11), Vector3(ww, 0.055, 0.035), frame)
		pbx("piedra", lx, Vector3(0, -wh * 0.5 - 0.16, 0.10), Vector3(ww + 0.42, 0.09, 0.24), c_stone_l)
		if bool(opts.get("shutters", false)):
			var sw: float = ww * 0.46
			pbx("madera", lx, Vector3(-ww * 0.5 - sw * 0.5 - 0.04, 0, 0.09), Vector3(sw, wh, 0.08), c_wood_d)
			pbx("madera", lx, Vector3(ww * 0.5 + sw * 0.5 + 0.04, 0, 0.09), Vector3(sw, wh, 0.08), c_wood)
		if bool(opts.get("counter", false)):
			pbx("madera", lx, Vector3(0, -wh * 0.5 - 0.36, 0.42), Vector3(ww + 0.5, 0.12, 0.62), c_wood_d)
			pbx("madera", lx, Vector3(-ww * 0.5 + 0.08, -wh * 0.5 - 0.52, 0.28), Vector3(0.1, 0.36, 0.3), c_wood_d)
			pbx("madera", lx, Vector3(ww * 0.5 - 0.08, -wh * 0.5 - 0.52, 0.28), Vector3(0.1, 0.36, 0.3), c_wood_d)

	func next_window() -> Array:
		# Fase C: 1 de cada 3 ventanas queda encendida (33 %, dentro del 25-40 %).
		win_i += 1
		windows_total += 1
		if (win_i + lit_phase) % 3 == 0:
			windows_lit += 1
			return ["emisiva", c_glow]
		return ["celosia", c_paper]

	func door_panel(pos: Vector3, yaw: float, dw: float, dh: float, opts := {}) -> void:
		# pos: centro en el suelo (y = cota del piso local + umbral). La hoja ocupa y local 0..dh.
		var lx := Transform3D(Basis(Vector3.UP, yaw), pos)
		var dc: Color = opts.get("color", c_wood)
		pbx("madera", lx, Vector3(0, dh * 0.5 + 0.08, 0.03), Vector3(dw + 0.36, dh + 0.22, 0.14), c_wood_d)
		pbx("muro", lx, Vector3(0, dh * 0.5, 0.105), Vector3(dw, dh, 0.04), c_dark)
		var lw: float = dw * 0.5 - 0.025
		for sx in [-1.0, 1.0]:
			pbx("madera", lx, Vector3(sx * (lw * 0.5 + 0.03), dh * 0.5, 0.15), Vector3(lw, dh - 0.06, 0.07), dc)
		for ky in [0.32, 0.68]:
			pbx("madera", lx, Vector3(0, dh * ky, 0.19), Vector3(dw - 0.1, 0.07, 0.04), c_wood_d)
		pbx("piedra", lx, Vector3(0, 0.07, 0.34), Vector3(dw + 0.55, 0.14, 0.72), c_stone_l)
		if bool(opts.get("knockers", true)):
			pass

	func plaque(pos: Vector3, yaw: float, pw: float, ph: float) -> void:
		var lx := Transform3D(Basis(Vector3.UP, yaw), pos)
		pbx("madera", lx, Vector3(0, 0, 0.03), Vector3(pw, ph, 0.08), Color("3c1d16"))
		pbx("madera", lx, Vector3(0, ph * 0.5 + 0.03, 0.05), Vector3(pw + 0.14, 0.06, 0.09), c_gold)
		pbx("madera", lx, Vector3(0, -ph * 0.5 - 0.03, 0.05), Vector3(pw + 0.14, 0.06, 0.09), c_gold)
		pbx("madera", lx, Vector3(-pw * 0.5 - 0.04, 0, 0.05), Vector3(0.06, ph + 0.06, 0.09), c_gold)
		pbx("madera", lx, Vector3(pw * 0.5 + 0.04, 0, 0.05), Vector3(0.06, ph + 0.06, 0.09), c_gold)
		pbx("madera", lx, Vector3(0, 0, 0.08), Vector3(pw * 0.55, ph * 0.4, 0.03), c_accent)

	func lantern(pos: Vector3, scale := 1.0, bracket_yaw := 0.0, wall_side := true) -> void:
		var lx := Transform3D(Basis(Vector3.UP, bracket_yaw), pos)
		if wall_side:
			# Brazo desde la pared (panel +z = hacia fuera) y farolillo colgando.
			pbx("madera", lx, Vector3(0, 0.44 * scale, -0.22 * scale), Vector3(0.07, 0.07, 0.5 * scale), c_wood_d)
			pbx("madera", lx, Vector3(0, 0.1 * scale, 0.0), Vector3(0.035, 0.62 * scale, 0.035), c_wood_d)
		pbx("farol", lx, Vector3(0, 0, 0), Vector3(0.27 * scale, 0.34 * scale, 0.27 * scale), c_lamp)
		pbx("madera", lx, Vector3(0, 0.2 * scale, 0), Vector3(0.17 * scale, 0.06 * scale, 0.17 * scale), c_gold)
		pbx("madera", lx, Vector3(0, -0.2 * scale, 0), Vector3(0.15 * scale, 0.06 * scale, 0.15 * scale), c_gold)
		pbx("madera", lx, Vector3(0, -0.36 * scale, 0), Vector3(0.04 * scale, 0.26 * scale, 0.04 * scale), c_lamp)

	# ---------- tejados ----------

	func roof_two(cx: float, y: float, cz: float, rw: float, rd: float, rise: float, uplift: float, col: Color, ridge_col: Color, yaw := 0.0, broken := false) -> void:
		var lx := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, y, cz))
		var nu := 4
		var nv := 2
		for sz in [1.0, -1.0]:
			var rows: Array = []
			for iv in range(nv + 1):
				var v: float = float(iv) / float(nv)
				var z: float = sz * v * rd * 0.5
				var base_y: float = rise * pow(1.0 - v, 1.4)
				var row: Array = []
				for iu in range(nu + 1):
					var u: float = -1.0 + 2.0 * float(iu) / float(nu)
					var corner: float = pow(absf(u), 3.0) * pow(v, 2.4)
					var yy: float = base_y + uplift * corner
					if broken and iv == 0 and iu == 2 and sz > 0.0:
						yy -= 0.09
					row.append(Vector3(u * rw * 0.5, yy, z))
				rows.append(row)
			for iv in nv:
				for iu in nu:
					var a: Vector3 = rows[iv][iu]
					var b: Vector3 = rows[iv][iu + 1]
					var e: Vector3 = rows[iv + 1][iu]
					var f: Vector3 = rows[iv + 1][iu + 1]
					G["teja"].add_quad_out(a, b, f, e, col, Vector3(0, -1.2, 0), X * lx)
		# Cumbrera y remates.
		pbx("teja", lx, Vector3(0, rise + 0.07, 0), Vector3(rw + 0.24, 0.16, 0.24), ridge_col)
		for sx in [-1.0, 1.0]:
			pbx("teja", lx, Vector3(sx * (rw * 0.5 + 0.02), rise + 0.28, 0), Vector3(0.2, 0.46, 0.24), ridge_col, Vector3(0, 0, -sx * 0.55))

	func roof_hip(cx: float, y: float, cz: float, rw: float, rd: float, rise: float, uplift: float, col: Color, ridge_col: Color, yaw := 0.0, broken := false) -> void:
		var lx := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, y, cz))
		var long_x := rw >= rd
		var big: float = rw if long_x else rd
		var small: float = rd if long_x else rw
		var rh: float = maxf(0.0, (big - small) * 0.5)
		var nu := 4
		var nv := 2
		# Taludes largos (frente y dorso).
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
						p = Vector3(-p.z, p.y, p.x)  # intercambia ejes si la cumbrera va en z
					row.append(p)
				rows.append(row)
			for iv in nv:
				for iu in nu:
					var a: Vector3 = rows[iv][iu]
					var b: Vector3 = rows[iv][iu + 1]
					var e: Vector3 = rows[iv + 1][iu]
					var f: Vector3 = rows[iv + 1][iu + 1]
					G["teja"].add_quad_out(a, b, f, e, col, Vector3(0, -1.2, 0), X * lx)
		# Taludes cortos (extremos).
		for sx in [1.0, -1.0]:
			var rows: Array = []
			for iv in range(nv + 1):
				var v: float = float(iv) / float(nv)
				var yv: float = rise * (1.0 - pow(1.0 - v, 1.4))
				var row: Array = []
				for iu in range(3):
					var u: float = -1.0 + float(iu)
					var px: float = sx * lerpf(big * 0.5, rh, v)
					var p := Vector3(px, yv + uplift * pow(1.0 - v, 2.4) * absf(u), u * (small * 0.5) * (1.0 - v))
					if not long_x:
						p = Vector3(-p.z, p.y, p.x)
					row.append(p)
				rows.append(row)
			for iv in nv:
				for iu in 2:
					var a: Vector3 = rows[iv][iu]
					var b: Vector3 = rows[iv][iu + 1]
					var e: Vector3 = rows[iv + 1][iu]
					var f: Vector3 = rows[iv + 1][iu + 1]
					G["teja"].add_quad_out(a, b, f, e, col, Vector3(0, -1.2, 0), X * lx)
		# Cumbrera.
		if long_x:
			if rh > 0.05:
				pbx("teja", lx, Vector3(0, rise + 0.06, 0), Vector3(rh * 2.0 + 0.24, 0.15, 0.22), ridge_col)
		else:
			if rh > 0.05:
				pbx("teja", lx, Vector3(0, rise + 0.06, 0), Vector3(0.22, 0.15, rh * 2.0 + 0.24), ridge_col)


	func roof_cresta(cx: float, y: float, cz: float, rw: float, rd: float, rise: float, uplift: float, col: Color, ridge_col: Color, yaw := 0.0) -> void:
		roof_two(cx, y, cz, rw, rd, rise, uplift, col, ridge_col, yaw)
		var lx := Transform3D(Basis(Vector3.UP, yaw), Vector3(cx, y, cz))
		# Cresta redondeada de paja/tierra: dos medias cañas en angulo.
		pbx("teja", lx, Vector3(0, rise + 0.16, 0.12), Vector3(rw + 0.3, 0.24, 0.24), ridge_col, Vector3(0.78, 0, 0))
		pbx("teja", lx, Vector3(0, rise + 0.16, -0.12), Vector3(rw + 0.3, 0.24, 0.24), ridge_col, Vector3(-0.78, 0, 0))
		pbx("teja", lx, Vector3(0, rise + 0.34, 0), Vector3(rw + 0.36, 0.14, 0.5), ridge_col)

	func skirt(cx: float, y_hi: float, cz: float, rw: float, rd: float, inner_w: float, inner_d: float, drop: float, col: Color) -> void:
		var dz: float = maxf(0.05, (rd - inner_d) * 0.5)
		var dx: float = maxf(0.05, (rw - inner_w) * 0.5)
		var len_z: float = sqrt(dz * dz + drop * drop)
		var ang_z: float = atan2(drop, dz)
		for sz in [1.0, -1.0]:
			bx("teja", Vector3(cx, y_hi - drop * 0.5, cz + sz * (rd + inner_d) * 0.25), Vector3(rw, 0.11, len_z), col, Vector3(sz * ang_z, 0, 0))
			bx("madera", Vector3(cx, y_hi - drop - 0.02, cz + sz * (rd * 0.5 - 0.02)), Vector3(rw + 0.05, 0.09, 0.12), c_wood_d)
		var len_x: float = sqrt(dx * dx + drop * drop)
		var ang_x: float = atan2(drop, dx)
		for sx in [1.0, -1.0]:
			bx("teja", Vector3(cx + sx * (rw + inner_w) * 0.25, y_hi - drop * 0.5, cz), Vector3(len_x, 0.11, rd), col, Vector3(0, 0, -sx * ang_x))
			bx("madera", Vector3(cx + sx * (rw * 0.5 - 0.02), y_hi - drop - 0.02, cz), Vector3(0.12, 0.09, rd + 0.05), c_wood_d)

	func gable_steps(sx: float, z0: float, z1: float, y_base: float, roof_rise: float, col: Color, thick: float = 0.42) -> void:
		# Hastial escalonado de caballo en el muro lateral sx (x fijo).
		var zc: float = (z0 + z1) * 0.5
		var depth: float = z1 - z0
		var spans := [[zc, depth, 0.32], [zc - depth * 0.22, depth * 0.56, 0.62], [zc - depth * 0.36, depth * 0.28, 0.88]]
		# El escalon mas alto va hacia el centro de la crujia (z menor = fondo).
		for sp in spans:
			var zw: float = float(sp[0])
			var dw: float = float(sp[1])
			var hh: float = roof_rise * float(sp[2]) + 0.2
			bx("muro", Vector3(sx, y_base + hh * 0.5, zw), Vector3(thick, hh, dw), col)
			bx("teja", Vector3(sx, y_base + hh + 0.05, zw), Vector3(thick + 0.2, 0.11, dw + 0.18), c_ridge)
			# Remate elevado en el borde.
			bx("muro", Vector3(sx, y_base + hh + 0.2, zw - dw * 0.5 + 0.12), Vector3(thick * 0.8, 0.32, 0.16), col, Vector3(0, 0, 0))

	# ---------- detalles pequenos ----------

	func pot(pos: Vector3, flower: Color, size := 1.0) -> void:
		cy("piedra", Vector3(pos.x, pos.y + 0.16 * size, pos.z), 0.17 * size, 0.32 * size, Color("a5583a"), 6)
		bx("hoja", Vector3(pos.x, pos.y + 0.38 * size, pos.z), Vector3(0.34 * size, 0.16 * size, 0.34 * size), c_leaf2)
		bx("muro", Vector3(pos.x, pos.y + 0.5 * size, pos.z), Vector3(0.24 * size, 0.12 * size, 0.24 * size), flower)

	func tree(pos: Vector3, height: float, fruit := false, leaf := Color(0, 0, 0, 0)) -> void:
		var lc: Color = c_leaf if leaf.a == 0.0 else leaf
		cy("madera", Vector3(pos.x, pos.y + height * 0.32, pos.z), 0.16, height * 0.64, Color("5a4030"), 7)
		bx("hoja", Vector3(pos.x, pos.y + height * 0.78, pos.z), Vector3(height * 0.55, height * 0.34, height * 0.55), lc, Vector3(0.1, 0.5, 0.05))
		bx("hoja", Vector3(pos.x - height * 0.14, pos.y + height * 0.92, pos.z + 0.1), Vector3(height * 0.34, height * 0.26, height * 0.34), c_leaf2, Vector3(-0.08, 0.2, 0.1))
		bx("hoja", Vector3(pos.x + height * 0.16, pos.y + height * 0.7, pos.z - 0.12), Vector3(height * 0.3, height * 0.24, height * 0.3), lc, Vector3(0.12, 0.8, -0.08))
		if fruit:
			bx("muro", Vector3(pos.x + 0.25, pos.y + height * 0.72, pos.z + 0.3), Vector3(0.14, 0.14, 0.14), Color("d9583a"))
			bx("muro", Vector3(pos.x - 0.3, pos.y + height * 0.86, pos.z - 0.22), Vector3(0.14, 0.14, 0.14), Color("d9583a"))

	func bench(pos: Vector3, yaw := 0.0) -> void:
		var lx := Transform3D(Basis(Vector3.UP, yaw), pos)
		pbx("piedra", lx, Vector3(0, 0.42, 0), Vector3(1.7, 0.14, 0.5), c_stone_l)
		pbx("piedra", lx, Vector3(-0.62, 0.2, 0), Vector3(0.24, 0.4, 0.44), c_stone)
		pbx("piedra", lx, Vector3(0.62, 0.2, 0), Vector3(0.24, 0.4, 0.44), c_stone)

	func stone_lantern(pos: Vector3, height := 2.0) -> void:
		bx("piedra", Vector3(pos.x, 0.16, pos.z), Vector3(0.56, 0.32, 0.56), c_stone)
		cy("piedra", Vector3(pos.x, 0.32 + (height - 1.1) * 0.5, pos.z), 0.13, height - 1.1, c_stone_l, 6)
		bx("farol", Vector3(pos.x, height - 0.72, pos.z), Vector3(0.4, 0.36, 0.4), Color("f2a34e"))
		bx("piedra", Vector3(pos.x, height - 0.46, pos.z), Vector3(0.66, 0.12, 0.66), c_stone_d)
		bx("piedra", Vector3(pos.x, height - 0.22, pos.z), Vector3(0.5, 0.36, 0.5), c_stone, Vector3(0.785, 0.785, 0))

	func _add_details() -> void:
		var front_z := face_z
		var left_x := maxf(-hw + 0.75, minf(-1.4, front_x - 1.5))
		var right_x := minf(hw - 0.75, maxf(1.4, front_x + 1.5))
		var upper_y: float = minf(2.55, top_y - 1.9)
		for dn in details:
			match str(dn):
				"farolillo":
					lantern(Vector3(clampf(front_x + 1.25, -hw + 0.5, hw - 0.5), minf(2.35, upper_y + 0.3), front_z + 0.28), 0.9)
				"maceta":
					pot(Vector3(left_x, 0.0, front_z + 0.36), Color("d94a3a"))
				"banco_piedra":
					bench(Vector3(left_x - 0.3 if left_x < -1.9 else left_x, 0.0, front_z + 0.62))
				"tinaja":
					cy("piedra", Vector3(hw - 0.55, 0.42, -hd + 1.0), 0.3, 0.8, Color("8a6a4e"), 8)
					cy("piedra", Vector3(hw - 0.55, 0.84, -hd + 1.0), 0.2, 0.06, Color("5e4936"), 8)
				"lena":
					for i in 3:
						cy("madera", Vector3(-hw + 0.45, 0.2 + float(i % 2) * 0.24, -hd + 1.3 + float(i) * 0.24), 0.11, 0.9, Color("7a5838"), 6)
				"ropa_tendida":
					var yaw: float = PI * 0.5
					var lx := Transform3D(Basis(Vector3.UP, yaw), Vector3(hw + 0.06, 0.0, 0.4))
					pbx("madera", lx, Vector3(-1.1, 1.0, 0), Vector3(0.07, 2.0, 0.07), c_wood_d)
					pbx("madera", lx, Vector3(1.1, 1.0, 0), Vector3(0.07, 2.0, 0.07), c_wood_d)
					pbx("madera", lx, Vector3(0, 1.95, 0), Vector3(2.3, 0.035, 0.035), c_wood_d)
					var cloths := [Color("c74a3c"), Color("e8d8b4"), Color("4d6f9a")]
					for i in 3:
						pbx("muro", lx, Vector3(-0.62 + float(i) * 0.62, 1.52, 0), Vector3(0.46, 0.78, 0.035), cloths[i])
				"rotulo":
					plaque(Vector3(front_x, minf(3.05, top_y - 1.35), front_z + 0.1), door_yaw, 1.45, 0.48)
				"escalon_gastado":
					bx("piedra", Vector3(front_x, 0.06, front_z + 0.78), Vector3(2.1, 0.12, 0.36), c_stone_d)
				"musgo":
					bx("hoja", Vector3(-hw + 0.7, 0.2, front_z + 0.17), Vector3(0.9, 0.34, 0.06), Color("6f7a4a"))
					bx("hoja", Vector3(hw - 1.1, 0.14, front_z + 0.17), Vector3(0.6, 0.24, 0.06), Color("7d8552"))
				"enredadera":
					bx("hoja", Vector3(-hw + 0.45, 1.5, front_z + 0.05), Vector3(0.24, 2.3, 0.08), c_leaf)
					bx("hoja", Vector3(-hw + 0.68, 2.0, front_z + 0.05), Vector3(0.2, 1.1, 0.08), c_leaf2)
				"jaula":
					var jp := Vector3(clampf(front_x - 1.35, -hw + 0.6, hw - 0.6), minf(2.4, upper_y + 0.36), front_z + 0.34)
					bx("madera", jp + Vector3(0, 0.28, 0), Vector3(0.03, 0.36, 0.03), c_wood_d)
					bx("madera", jp, Vector3(0.34, 0.42, 0.34), c_wood_d)
					bx("muro", jp, Vector3(0.26, 0.34, 0.26), Color("e0c078"))
				"cesta":
					cy("madera", Vector3(right_x, 0.2, front_z + 0.34), 0.22, 0.34, Color("b18a52"), 7)
				"escoba":
					bx("madera", Vector3(left_x + 0.55, 0.72, front_z + 0.26), Vector3(0.05, 1.36, 0.05), c_wood_d, Vector3(0.16, 0, 0.2))
					bx("madera", Vector3(left_x + 0.68, 0.14, front_z + 0.32), Vector3(0.14, 0.34, 0.3), Color("a88a4e"))
				"canalon":
					bx("madera", Vector3(0, minf(top_y - 1.25, upper_y + 1.3), front_z + 0.32), Vector3(w * 0.72, 0.09, 0.14), c_wood_d)
				"grieta":
					bx("muro", Vector3(-hw + 0.95, 1.5, front_z + 0.02), Vector3(0.045, 1.3, 0.03), Color("4a453e"), Vector3(0, 0, 0.18))
					bx("muro", Vector3(-hw + 1.12, 0.95, front_z + 0.02), Vector3(0.04, 0.6, 0.03), Color("4a453e"), Vector3(0, 0, -0.3))
				"aldaba":
					bx("madera", Vector3(front_x - 0.24, 1.32, front_z + 0.26), Vector3(0.11, 0.15, 0.05), c_gold)
					bx("madera", Vector3(front_x + 0.24, 1.32, front_z + 0.26), Vector3(0.11, 0.15, 0.05), c_gold)
