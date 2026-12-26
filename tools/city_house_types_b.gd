extends RefCounted
# Tipos 4-5 del generador de casas chinas (Fase B): pabellon y casa de esquina.

# ---------------- Tipo 4: Pabellon ----------------

static func build_type4(b) -> void:
	var w: float = b.w
	var d: float = b.d
	var hw: float = b.hw
	var hd: float = b.hd
	var yb := 0.55
	var storeys: int = int(b.spec.get("storeys", 1))
	var cols: int = int(b.spec.get("bays", 4))
	var half_walls: bool = b.has("half_walls")
	var lattice: bool = b.has("lattice")
	var shrine: bool = b.has("shrine")
	var double_eave: bool = b.has("double_eave")
	var wall: Color = b.c_wall
	var px: float = hw - 0.55
	var pz: float = hd - 0.55
	var extra: float = 0.45 if (b.has("veranda") or b.has("balcony") or b.has("gallery")) else 0.0
	# Plataforma de piedra con escalinata frontal.
	b.bx("piedra", Vector3(0, yb * 0.5, 0), Vector3(w - 0.5, yb, d - 0.5), b.c_stone)
	b.bx("piedra", Vector3(0, yb + 0.025, 0), Vector3(w - 0.9, 0.05, d - 0.9), b.c_stone_l)
	b.step_run(0.0, hd - 0.32, minf(2.6, w * 0.3), 3, yb / 3.0, 0.3)
	# Columnas.
	var col_h: float = 2.65 if storeys >= 2 else 2.85
	var col_pos: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			col_pos.append(Vector2(sx * px, sz * pz))
	if cols >= 6:
		col_pos.append(Vector2(0.0, pz))
		col_pos.append(Vector2(0.0, -pz))
	if b.has("veranda") or b.has("balcony") or b.has("gallery"):
		for sx in [-1.0, 1.0]:
			col_pos.append(Vector2(sx * (px + extra), pz + extra))
	for cp in col_pos:
		b.column(cp.x, cp.y, yb, col_h, 0.17)
		b.bx("piedra", Vector3(cp.x, yb + 0.13, cp.y), Vector3(0.54, 0.26, 0.54), b.c_stone_l)
	var eave_y: float = yb + col_h
	# Vigas en la cabeza de las columnas.
	b.bx("madera", Vector3(0, eave_y - 0.14, pz), Vector3(px * 2.0 + 0.4, 0.22, 0.22), b.c_wood_d)
	b.bx("madera", Vector3(0, eave_y - 0.14, -pz), Vector3(px * 2.0 + 0.4, 0.22, 0.22), b.c_wood_d)
	for sx in [-1.0, 1.0]:
		b.bx("madera", Vector3(sx * px, eave_y - 0.14, 0), Vector3(0.22, 0.22, pz * 2.0 + 0.4), b.c_wood_d)
	# Cerramientos.
	if shrine:
		b.body(-px, -pz - 0.05, px, -pz + 0.22, yb, col_h + 0.02, wall)
		b.bx("madera", Vector3(0, yb + 0.52, -pz + 0.75), Vector3(minf(2.2, w * 0.45), 0.95, 0.62), Color("8a2f22"))
		b.bx("madera", Vector3(0, yb + 1.02, -pz + 0.75), Vector3(minf(2.5, w * 0.5), 0.1, 0.74), b.c_accent)
		b.bx("madera", Vector3(0, yb + 1.55, -pz + 0.58), Vector3(0.62, 0.9, 0.5), b.c_gold)
		b.bx("madera", Vector3(0, yb + 2.16, -pz + 0.58), Vector3(0.4, 0.42, 0.4), b.c_gold)
		b.bx("muro", Vector3(0, yb + 2.52, -pz + 0.52), Vector3(0.95, 0.16, 0.75), Color("a62a1f"))
		b.plaque(Vector3(0, yb + 3.05, -pz + 0.28), 0.0, 1.9, 0.5)
	else:
		for sx in [-1.0, 1.0]:
			var xw: float = sx * px
			if half_walls or lattice:
				var wh: float = col_h - 0.1 if lattice else 1.15
				if lattice:
					b.bx("madera", Vector3(xw, yb + wh * 0.5, 0), Vector3(0.22, wh, pz * 2.0 - 0.3), b.c_wood_d)
					for k in 3:
						var zk: float = lerpf(-pz + 0.55, pz - 0.55, float(k) / 2.0)
						var wg1: Array = b.next_window()
						b.bx(str(wg1[0]), Vector3(xw + sx * 0.125, yb + 1.45, zk), Vector3(0.04, 1.2, 0.85), wg1[1])
						b.bx("madera", Vector3(xw + sx * 0.16, yb + 1.45, zk), Vector3(0.05, 1.2, 0.06), b.c_wood_d)
						b.bx("madera", Vector3(xw + sx * 0.16, yb + 1.45, zk), Vector3(0.05, 0.06, 0.85), b.c_wood_d)
				else:
					b.bx("muro", Vector3(xw, yb + wh * 0.5, 0), Vector3(0.22, wh, pz * 2.0 - 0.3), wall)
					for k in 2:
						var zk: float = -pz * 0.42 + float(k) * pz * 0.84
						b.window_panel(Vector3(xw + sx * 0.14, yb + 1.78, zk), PI * 0.5 * sx, 1.15, 0.92, {"frame": b.c_wood_d})
			else:
				b.bx("madera", Vector3(xw, yb + 0.62, 0), Vector3(0.1, 0.08, pz * 2.0 - 0.4), b.c_wood_d)
				b.bx("madera", Vector3(xw, yb + 0.34, 0), Vector3(0.08, 0.07, pz * 2.0 - 0.4), b.c_wood_d)
				for k in 4:
					var zk: float = lerpf(-pz + 0.25, pz - 0.25, float(k) / 3.0)
					b.bx("madera", Vector3(xw, yb + 0.36, zk), Vector3(0.08, 0.58, 0.08), b.c_wood_d)
		if half_walls or lattice:
			var wh2: float = col_h - 0.1 if lattice else 1.15
			if lattice:
				b.bx("madera", Vector3(0, yb + wh2 * 0.5, -pz), Vector3(px * 2.0 - 0.3, wh2, 0.22), b.c_wood_d)
				for k in 3:
					var xk: float = lerpf(-px + 0.6, px - 0.6, float(k) / 2.0)
					var wg2: Array = b.next_window()
					b.bx(str(wg2[0]), Vector3(xk, yb + 1.45, -pz + 0.125), Vector3(0.85, 1.2, 0.04), wg2[1])
					b.bx("madera", Vector3(xk, yb + 1.45, -pz + 0.16), Vector3(0.06, 1.2, 0.05), b.c_wood_d)
					b.bx("madera", Vector3(xk, yb + 1.45, -pz + 0.16), Vector3(0.85, 0.06, 0.05), b.c_wood_d)
			else:
				b.bx("muro", Vector3(0, yb + wh2 * 0.5, -pz), Vector3(px * 2.0 - 0.3, wh2, 0.22), wall)
				for k in 2:
					b.window_panel(Vector3(-px * 0.4 + float(k) * px * 0.8, yb + 1.78, -pz + 0.14), PI, 1.15, 0.92)
		else:
			b.bx("madera", Vector3(0, yb + 0.62, -pz), Vector3(px * 2.0 - 0.4, 0.08, 0.1), b.c_wood_d)
			b.bx("madera", Vector3(0, yb + 0.34, -pz), Vector3(px * 2.0 - 0.4, 0.07, 0.08), b.c_wood_d)
			for k in 4:
				var xk: float = lerpf(-px + 0.25, px - 0.25, float(k) / 3.0)
				b.bx("madera", Vector3(xk, yb + 0.36, -pz), Vector3(0.08, 0.58, 0.08), b.c_wood_d)
		if b.has("stage"):
			b.bx("madera", Vector3(0, yb + 0.11, 0.25), Vector3(px * 2.0 - 0.7, 0.22, pz * 1.15), Color("8a5a3a"))
	# Ventana lunar en el muro del fondo.
	if b.has("moon_window"):
		var mw := Transform3D(Basis(Vector3.UP, PI), Vector3(0, yb + 1.72, -pz - 0.02))
		b.pbx("muro", mw, Vector3(0, 0, 0), Vector3(minf(2.5, w * 0.5), 2.1, 0.16), wall)
		var wg3: Array = b.next_window()
		b.pbx(str(wg3[0]), mw, Vector3(0, 0, -0.1), Vector3(1.15, 1.15, 0.03), wg3[1])
		for i in 10:
			var ang: float = TAU * float(i) / 10.0
			b.pbx("piedra", mw, Vector3(cos(ang) * 0.68, sin(ang) * 0.68, 0.02), Vector3(0.44, 0.1, 0.1), b.c_stone_l, Vector3(0, 0, ang + PI * 0.5))
	# Veranda o galeria delantera.
	if extra > 0.0:
		b.bx("madera", Vector3(0, yb + 0.02, pz + extra * 0.5), Vector3(px * 2.0 + extra * 2.0, 0.12, extra), Color("8a6242"))
		b.bx("madera", Vector3(0, yb + 0.62, pz + extra), Vector3(px * 2.0 + extra * 2.0, 0.08, 0.1), b.c_wood_d)
		for sx in [-1.0, 1.0]:
			b.bx("madera", Vector3(sx * (px + extra), yb + 0.34, pz + extra), Vector3(0.09, 0.58, 0.09), b.c_wood_d)
		for k in 5:
			var xk: float = lerpf(-(px + extra), px + extra, float(k) / 4.0)
			b.bx("madera", Vector3(xk, yb + 0.36, pz + extra), Vector3(0.07, 0.56, 0.07), b.c_wood_d)
	# Tejados.
	var rw: float = w + 1.25 + extra * 1.8
	var rd: float = d + 1.25 + extra * 1.8
	var kind := str(b.spec.get("roof", "piramide"))
	var top_y := 0.0
	if storeys >= 2:
		b.skirt(0.0, eave_y + 0.14, 0.0, w + 1.15 + extra * 1.5, d + 1.15 + extra * 1.5, w * 0.55, d * 0.55, 0.55, b.c_roof)
		var uy: float = eave_y + 0.22
		var upx: float = px * 0.55
		var upz: float = pz * 0.55
		var uh: float = 2.1
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				b.column(sx * upx, sz * upz, uy, uh, 0.14)
		for sx in [-1.0, 1.0]:
			b.bx("madera", Vector3(sx * upx, uy + uh * 0.5, 0), Vector3(0.16, uh - 0.2, upz * 2.0 - 0.3), wall)
			b.window_panel(Vector3(sx * (upx + 0.1), uy + 1.2, 0), PI * 0.5 * sx, 1.0, 1.05)
		for sz in [-1.0, 1.0]:
			b.bx("madera", Vector3(0, uy + uh * 0.5, sz * upz), Vector3(upx * 2.0 - 0.3, uh - 0.2, 0.16), wall)
			b.window_panel(Vector3(0, uy + 1.2, sz * (upz + 0.1)), 0.0 if sz > 0.0 else PI, 1.0, 1.05)
		var ry2: float = uy + uh + 0.03
		b.roof_hip(0.0, ry2, 0.0, upx * 2.0 + 1.7, upz * 2.0 + 1.7, 1.85, 0.55, b.c_roof, b.c_ridge)
		top_y = ry2 + 1.85 + 0.55
	else:
		var ry: float = eave_y + 0.04
		if double_eave:
			b.skirt(0.0, eave_y + 0.45, 0.0, rw + 0.35, rd + 0.35, w - 0.4, d - 0.4, 0.55, b.c_roof)
			ry = eave_y + 0.4
			rw -= 0.4
			rd -= 0.4
		if kind == "piramide":
			var ps: float = maxf(rw, rd)
			b.roof_hip(0.0, ry, 0.0, ps, ps, 1.95, 0.62, b.c_roof, b.c_ridge)
			top_y = ry + 1.95 + 0.55
		else:
			b.roof_hip(0.0, ry, 0.0, rw, rd, 1.65, 0.55, b.c_roof, b.c_ridge)
			top_y = ry + 1.65 + 0.55
	# Placa y adornos.
	b.plaque(Vector3(0, eave_y - 0.12, pz + 0.22), 0.0, 1.75, 0.46)
	if b.has("censer"):
		var cz: float = pz - 0.95
		for i in 3:
			var ang: float = TAU * float(i) / 3.0
			b.bx("piedra", Vector3(cos(ang) * 0.22, yb + 0.22, cz + sin(ang) * 0.22), Vector3(0.08, 0.44, 0.08), Color("6e6046"))
		b.cy("piedra", Vector3(0, yb + 0.52, cz), 0.32, 0.36, Color("7a6a4e"), 8)
		b.cy("piedra", Vector3(0, yb + 0.72, cz), 0.2, 0.06, Color("5e523c"), 8)
		b.bx("farol", Vector3(0, yb + 0.86, cz), Vector3(0.16, 0.2, 0.16), Color("ffb070"))
		for sx in [-1.0, 1.0]:
			b.bx("piedra", Vector3(sx * 0.36, yb + 0.62, cz), Vector3(0.08, 0.22, 0.08), Color("7a6a4e"))
	if b.has("lantern_strings"):
		for sz in [pz + 0.25, -pz - 0.25]:
			b.bx("madera", Vector3(0, eave_y + 0.42, sz), Vector3(px * 2.0 + 0.5, 0.035, 0.035), b.c_wood_d)
			for i in 5:
				var lx: float = lerpf(-px + 0.3, px - 0.3, float(i) / 4.0)
				b.lantern(Vector3(lx, eave_y + 0.1, sz), 0.8, 0.0, false)
	b.face_z = pz
	b.front_x = 0.0
	b.top_y = top_y


# ---------------- Tipo 5: Casa de esquina ----------------

static func build_type5(b) -> void:
	var w: float = b.w
	var d: float = b.d
	var hw: float = b.hw
	var hd: float = b.hd
	var yb := 0.36
	var storeys: int = clampi(int(b.spec.get("storeys", 2)), 1, 3)
	var wall: Color = b.c_wall
	var c: float = clampf(minf(w, d) * 0.2, 1.6, 2.2)
	var wing_d: float = clampf(minf(w, d) * 0.34, 2.9, 3.4)
	var front_x0: float = -hw + 0.25
	var front_x1: float = hw - c
	var front_z0: float = hd - wing_d
	var front_z1: float = hd - 0.22
	var right_x0: float = hw - wing_d
	var right_x1: float = hw - 0.22
	var right_z0: float = -hd + 0.25
	var right_z1: float = hd - c
	var tower: bool = b.has("tower")
	var double_eave: bool = b.has("double_eave")
	var h1: float = 2.9
	var h2: float = 2.2
	var total_h: float = yb + h1 + h2 * float(storeys - 1)
	var corner_h: float = total_h + (h2 if tower else 0.0)
	# Bloque girado 45 grados para la esquina achaflanada.
	var sC: float = c * 1.4142
	var cxC: float = hw - c - 0.09
	var czC: float = hd - c - 0.09
	var face_c: Vector2 = Vector2(cxC + sC * 0.35355, czC + sC * 0.35355)
	var ne := Vector2(0.7071, 0.7071)
	# Zocalos.
	b.bx("piedra", Vector3((front_x0 + front_x1) * 0.5, yb * 0.5, (front_z0 + front_z1) * 0.5), Vector3(front_x1 - front_x0 + 0.24, yb, front_z1 - front_z0 + 0.24), b.c_stone)
	b.bx("piedra", Vector3((right_x0 + right_x1) * 0.5, yb * 0.5, (right_z0 + right_z1) * 0.5), Vector3(right_x1 - right_x0 + 0.24, yb, right_z1 - right_z0 + 0.24), b.c_stone)
	b.bx("piedra", Vector3(cxC, yb * 0.5, czC), Vector3(sC + 0.24, yb, sC + 0.24), b.c_stone, Vector3(0, PI * 0.25, 0))
	# Cuerpos en L y torre de esquina.
	b.body(front_x0, front_z0, front_x1, front_z1, yb, total_h - yb, wall)
	b.body(right_x0, right_z0, right_x1, right_z1, yb, total_h - yb, wall)
	b.bx("muro", Vector3(cxC, (yb + corner_h) * 0.5, czC), Vector3(sC, corner_h - yb, sC), wall, Vector3(0, PI * 0.25, 0))
	# Forjados de las plantas altas.
	for f in range(1, storeys):
		var fy: float = yb + h1 + h2 * float(f - 1)
		b.skirt((front_x0 + front_x1) * 0.5, fy + 0.14, (front_z0 + front_z1) * 0.5, front_x1 - front_x0 + 0.8, front_z1 - front_z0 + 0.8, front_x1 - front_x0 - 0.2, front_z1 - front_z0 - 0.3, 0.38, b.c_roof)
		b.skirt((right_x0 + right_x1) * 0.5, fy + 0.14, (right_z0 + right_z1) * 0.5, right_x1 - right_x0 + 0.8, right_z1 - right_z0 + 0.8, right_x1 - right_x0 - 0.2, right_z1 - right_z0 - 0.3, 0.38, b.c_roof)
		b.bx("madera", Vector3((front_x0 + front_x1) * 0.5, fy - 0.06, front_z1 + 0.04), Vector3(front_x1 - front_x0 + 0.14, 0.2, 0.12), b.c_wood_d)
		b.bx("madera", Vector3(right_x1 + 0.04, fy - 0.06, (right_z0 + right_z1) * 0.5), Vector3(0.12, 0.2, right_z1 - right_z0 + 0.14), b.c_wood_d)
	# Puerta en la cara diagonal y marco de la torre.
	b.face_z = front_z1
	b.front_x = 0.0
	b.door_diag = true
	b.door_panel(Vector3(face_c.x, yb, face_c.y), PI * 0.25, 1.75, 2.3)
	var dlx := Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(face_c.x, 0.0, face_c.y))
	for sx in [-1.0, 1.0]:
		b.pbx("madera", dlx, Vector3(sx * sC * 0.42, (yb + corner_h) * 0.5, 0.02), Vector3(0.24, corner_h - yb, 0.18), b.c_col if b.has("red_columns") else b.c_wood_d)
	b.pbx("madera", dlx, Vector3(0, total_h - 0.22, 0.03), Vector3(sC * 0.9, 0.24, 0.18), b.c_wood_d)
	if storeys >= 2:
		b.window_panel(Vector3(face_c.x + ne.x * 0.1, yb + h1 + 1.25, face_c.y + ne.y * 0.1), PI * 0.25, 0.95, 1.1)
	if tower:
		b.window_panel(Vector3(face_c.x + ne.x * 0.1, total_h + 1.2, face_c.y + ne.y * 0.1), PI * 0.25, 0.9, 1.05)
	elif storeys == 1:
		b.window_panel(Vector3(face_c.x + ne.x * 0.1, yb + 2.85, face_c.y + ne.y * 0.1), PI * 0.25, 1.45, 0.62)
	else:
		b.window_panel(Vector3(face_c.x + ne.x * 0.1, yb + h1 - 0.95, face_c.y + ne.y * 0.1), PI * 0.25, 1.4, 0.72)
	# Escaparate y ventanas de planta baja.
	var a_len: float = front_x1 - front_x0
	var b_len: float = right_z1 - right_z0
	var shop_ax: float = front_x0 + minf(2.6, a_len * 0.3)
	var shop_bz: float = right_z0 + minf(2.6, b_len * 0.28)
	var ground_shop_w: float = clampf(minf(a_len * 0.3, b_len * 0.3), 1.4, 2.3)
	var wopts := {"counter": true, "shutters": b.has("shutters")}
	if b.has("tea"):
		wopts = {"counter": false, "shutters": false}
	b.window_panel(Vector3(shop_ax, yb + 1.55, front_z1 + 0.02), 0.0, ground_shop_w, 1.65, wopts)
	b.window_panel(Vector3(right_x1 + 0.02, yb + 1.55, shop_bz), PI * 0.5, ground_shop_w, 1.65, wopts)
	if a_len >= 8.4:
		b.window_panel(Vector3(front_x1 - 1.75, yb + 1.65, front_z1 + 0.02), 0.0, 1.3, 1.35)
	if b_len >= 8.4:
		b.window_panel(Vector3(right_x1 + 0.02, yb + 1.65, right_z1 - 1.75), PI * 0.5, 1.3, 1.35)
	if b.has("tea"):
		# Celosias iluminadas de casa de te en ambos frentes.
		b.window_panel(Vector3(shop_ax, yb + 1.55, front_z1 + 0.02), 0.0, ground_shop_w, 1.65, {})
		b.window_panel(Vector3(right_x1 + 0.02, yb + 1.55, shop_bz), PI * 0.5, ground_shop_w, 1.65, {})
	# Ventanas de plantas altas.
	for f in range(1, storeys):
		var wy: float = yb + h1 + h2 * float(f - 1) + 1.3
		if a_len >= 8.0:
			b.window_panel(Vector3(front_x0 + 1.65, wy, front_z1 + 0.02), 0.0, 1.05, 1.25)
			b.window_panel(Vector3(front_x1 - 1.65, wy, front_z1 + 0.02), 0.0, 1.05, 1.25)
		else:
			b.window_panel(Vector3((front_x0 + front_x1) * 0.5, wy, front_z1 + 0.02), 0.0, 1.0, 1.2)
		if b_len >= 8.0:
			b.window_panel(Vector3(right_x1 + 0.02, wy, right_z0 + 1.85), PI * 0.5, 1.05, 1.25)
			b.window_panel(Vector3(right_x1 + 0.02, wy, right_z1 - 1.85), PI * 0.5, 1.05, 1.25)
		else:
			b.window_panel(Vector3(right_x1 + 0.02, wy, (right_z0 + right_z1) * 0.5), PI * 0.5, 1.0, 1.2)
	# Balcon.
	if b.has("balcony") and storeys >= 2:
		var by: float = yb + h1 + 0.03
		var bx0: float = front_x0 + 0.2
		var bx1: float = front_x1 - 0.2
		b.bx("madera", Vector3((bx0 + bx1) * 0.5, by, front_z1 + 0.3), Vector3(bx1 - bx0, 0.12, 0.6), b.c_wood_d)
		for sx in [bx0, bx1]:
			b.bx("madera", Vector3(sx, by + 0.48, front_z1 + 0.55), Vector3(0.09, 0.92, 0.09), b.c_wood_d)
		b.bx("madera", Vector3((bx0 + bx1) * 0.5, by + 0.93, front_z1 + 0.55), Vector3(bx1 - bx0, 0.08, 0.08), b.c_wood_d)
		for i in 4:
			b.bx("madera", Vector3(lerpf(bx0, bx1, float(i) / 3.0), by + 0.47, front_z1 + 0.55), Vector3(0.06, 0.84, 0.06), b.c_wood_d)
	# Toldo sobre los escaparates.
	if b.has("awning"):
		b.bx("muro", Vector3(shop_ax, yb + h1 - 0.6, front_z1 + 0.22), Vector3(minf(3.2, a_len * 0.45), 0.07, 1.05), b.c_accent, Vector3(0.3, 0, 0))
		b.bx("muro", Vector3(right_x1 + 0.22, yb + h1 - 0.6, shop_bz), Vector3(1.05, 0.07, minf(3.2, b_len * 0.45)), b.c_accent, Vector3(0, 0, -0.3))
	# Postes para caballos.
	if b.has("hitching"):
		var hz: float = front_z1 + 0.14
		var hx0: float = front_x0 + 0.6
		for sx in [hx0, hx0 + 1.4]:
			b.cy("madera", Vector3(sx, 0.95, hz), 0.08, 1.25, b.c_wood_d, 6)
		b.bx("madera", Vector3(hx0 + 0.7, 1.3, hz), Vector3(1.65, 0.08, 0.08), b.c_wood_d)
	# Tejados de las alas y de la esquina.
	if double_eave:
		b.skirt((front_x0 + front_x1) * 0.5, total_h + 0.42, (front_z0 + front_z1) * 0.5, front_x1 - front_x0 + 1.1, front_z1 - front_z0 + 1.4, front_x1 - front_x0 - 0.2, front_z1 - front_z0 - 0.3, 0.45, b.c_roof)
		b.skirt((right_x0 + right_x1) * 0.5, total_h + 0.42, (right_z0 + right_z1) * 0.5, right_x1 - right_x0 + 1.4, right_z1 - right_z0 + 1.1, right_x1 - right_x0 - 0.2, right_z1 - right_z0 - 0.3, 0.45, b.c_roof)
	var ry: float = total_h + (0.35 if double_eave else 0.03)
	var fa_cx: float = (front_x0 + front_x1) * 0.5
	var fa_cz: float = (front_z0 + front_z1) * 0.5
	b.roof_two(fa_cx, ry, fa_cz, front_x1 - front_x0 + 1.0, front_z1 - front_z0 + 1.35, 1.2, 0.42, b.c_roof, b.c_ridge, 0.0, str(b.spec.get("state", "")) == "tejado_roto")
	var rb_cx: float = (right_x0 + right_x1) * 0.5
	var rb_cz: float = (right_z0 + right_z1) * 0.5
	b.roof_two(rb_cx, ry, rb_cz, right_z1 - right_z0 + 1.0, right_x1 - right_x0 + 1.35, 1.2, 0.42, b.c_roof, b.c_ridge, PI * 0.5)
	var cr_y: float = corner_h + (0.95 if tower else (0.35 if double_eave else 0.03))
	b.roof_hip(cxC, cr_y, czC, sC + 1.5, sC + 1.5, 1.75 if tower else 1.55, 0.55, b.c_roof, b.c_ridge, PI * 0.25)
	# Patio trasero en la esquina interior de la L.
	var cx0: float = front_x0 + 0.1
	var cz0: float = -hd + 0.25
	var cx1: float = right_x0 - 0.1
	var cz1: float = front_z0 - 0.1
	if cx1 - cx0 > 1.5 and cz1 - cz0 > 1.5:
		b.bx("piedra", Vector3((cx0 + cx1) * 0.5, 0.1, (cz0 + cz1) * 0.5), Vector3(cx1 - cx0, 0.2, cz1 - cz0), Color("6f7d50") if b.has("side_garden") else b.c_stone_l)
		b.bx("muro", Vector3(front_x0 - 0.02, 0.36 + 0.95, (cz0 + front_z0) * 0.5), Vector3(0.24, 1.9, front_z0 - cz0), wall)
		b.bx("teja", Vector3(front_x0 - 0.02, 2.36, (cz0 + front_z0) * 0.5), Vector3(0.46, 0.12, front_z0 - cz0 + 0.2), b.c_ridge)
		b.bx("muro", Vector3((front_x0 + right_x0) * 0.5, 0.36 + 0.95, cz0), Vector3(right_x0 - front_x0, 1.9, 0.24), wall)
		b.bx("teja", Vector3((front_x0 + right_x0) * 0.5, 2.36, cz0), Vector3(right_x0 - front_x0 + 0.2, 0.12, 0.46), b.c_ridge)
		b.tree(Vector3((cx0 + cx1) * 0.5 - 0.55, 0.2, (cz0 + cz1) * 0.5), 2.6)
		if b.has("side_garden"):
			b.bx("hoja", Vector3((cx0 + cx1) * 0.5 + 0.5, 0.3, (cz0 + cz1) * 0.5 + 0.35), Vector3(1.2, 0.2, 1.0), b.c_leaf2)
		for i in 3:
			b.pot(Vector3(cx0 + 0.55 + float(i) * 0.62, 0.2, cz1 - 0.45), Color("d94a3a") if i % 2 == 0 else Color("e8d8a0"), 0.9)
		if b.has("two_wings"):
			for i in 3:
				var px0: float = lerpf(cx0 + 0.4, cx1 - 0.4, float(i) / 2.0)
				b.cy("madera", Vector3(px0, 1.25, cz0 + 0.85), 0.08, 1.9, b.c_wood_d, 6)
			b.bx("teja", Vector3((cx0 + cx1) * 0.5, 2.27, cz0 + 1.0), Vector3(cx1 - cx0, 0.1, 1.9), b.c_roof, Vector3(0.15, 0, 0))
		if b.has("rear_patio"):
			b.bench(Vector3((cx0 + cx1) * 0.5 + 0.2, 0.2, (cz0 + cz1) * 0.5 + 0.55), PI * 0.5)
	# Soportales y jardineras.
	if b.has("corner_arcade"):
		for i in 3:
			var ax: float = lerpf(front_x0 + 0.6, front_x1 - 0.6, float(i) / 2.0)
			b.column(ax, hd - 0.35, yb, h1 - 0.3, 0.14)
		b.bx("madera", Vector3((front_x0 + front_x1) * 0.5, yb + h1 - 0.2, hd - 0.35), Vector3(front_x1 - front_x0 - 0.7, 0.22, 0.24), b.c_wood_d)
	if b.has("flower_row"):
		for i in 4:
			var fx: float = lerpf(front_x0 + 1.0, front_x1 - 1.2, float(i) / 3.0)
			b.pot(Vector3(fx, 0.0, front_z1 + 0.32), Color("d94a3a") if i % 2 == 0 else Color("e0b84a"), 1.0)
	# Placas.
	var sign_y: float = yb + h1 - 0.62
	if b.has("two_signs"):
		b.plaque(Vector3((front_x0 + front_x1) * 0.5, sign_y, front_z1 + 0.16), 0.0, 1.7, 0.46)
		b.plaque(Vector3(right_x1 + 0.16, sign_y, (right_z0 + right_z1) * 0.5), PI * 0.5, 1.7, 0.46)
	else:
		b.plaque(Vector3(shop_ax, sign_y, front_z1 + 0.16), 0.0, 1.55, 0.44)
		b.plaque(Vector3(right_x1 + 0.16, sign_y, shop_bz), PI * 0.5, 1.55, 0.44)
	b.plaque(Vector3(face_c.x + ne.x * 0.3, yb + 2.92, face_c.y + ne.y * 0.3), PI * 0.25, 1.35, 0.44)
	# Farolillos en ambos frentes.
	b.lantern(Vector3(front_x1 - 0.75, yb + 2.45, front_z1 + 0.3), 0.9)
	b.lantern(Vector3(right_x1 + 0.3, yb + 2.45, right_z1 - 0.75), 0.9, PI * 0.5)
	var wing_top: float = ry + 1.2 + 0.55
	var corner_top: float = cr_y + (1.75 if tower else 1.55) + 0.55
	b.top_y = maxf(wing_top, corner_top)
