extends RefCounted
# Tipos 1-3 del generador de casas chinas (Fase B): casa de patio, casa de aldea y taller con soportal.

# ---------------- Tipo 1: Casa de patio ----------------

static func build_type1(b) -> void:
	var w: float = b.w
	var d: float = b.d
	var hw: float = b.hw
	var hd: float = b.hd
	var yb := 0.36
	var two_patios: bool = b.has("two_patios")
	var storeys: int = int(b.spec.get("storeys", 1))
	var double_eave: bool = b.has("double_eave")
	var wall: Color = b.c_wall
	b.plinth(-hw - 0.12, -hd - 0.12, hw + 0.12, hd + 0.12, yb)
	# Crujia frontal (porton), sala al fondo y patio en medio.
	var front_d := 2.0
	var front_z0: float = hd - 0.15 - front_d
	var front_z1: float = hd - 0.15
	var front_h := 2.75
	var hall_z0: float = -hd + 0.15
	var hall_d := 3.9
	var back_garden := false
	if two_patios:
		hall_z0 = -hd + 1.5
		hall_d = minf(3.2, maxf(2.6, (hd - 1.6) * 0.42))
		back_garden = true
	var hall_z1: float = hall_z0 + hall_d
	var h1 := 2.95
	var hall_w0: float = -hw + 0.35
	var hall_w1: float = hw - 0.35
	var hall_w: float = hall_w1 - hall_w0
	if back_garden:
		b.bx("muro", Vector3(0, 0.4, -hd + 0.7), Vector3(w - 1.2, 0.1, 1.0), Color("6d7a4e"))
		b.tree(Vector3(-hw + 1.9, 0.36, -hd + 0.75), 2.2)
	# Muro frontal con porton.
	b.body(-hw + 0.95, front_z0, hw - 0.95, front_z1, yb, front_h, wall)
	var dw: float = 1.75
	b.door_panel(Vector3(0, yb, front_z1 + 0.02), 0.0, dw, 2.3)
	if b.has("red_columns"):
		b.column(-dw * 0.5 - 0.35, front_z1 + 0.18, yb, front_h - 0.15, 0.13)
		b.column(dw * 0.5 + 0.35, front_z1 + 0.18, yb, front_h - 0.15, 0.13)
	var fr_win_y: float = yb + 1.85
	if b.has("shop"):
		var shop_x: float = -(hw - 2.55)
		b.window_panel(Vector3(shop_x, yb + 1.6, front_z1 + 0.02), 0.0, minf(2.3, w * 0.3), 1.85, {"counter": true})
		b.plaque(Vector3(shop_x, yb + 2.82, front_z1 + 0.06), 0.0, 1.5, 0.46)
		if w > 9.5:
			b.window_panel(Vector3(hw - 2.25, fr_win_y, front_z1 + 0.02), 0.0, 1.2, 1.25)
	elif w >= 9.4:
		b.window_panel(Vector3(-(hw - 2.15), fr_win_y, front_z1 + 0.02), 0.0, 1.25, 1.3)
		b.window_panel(Vector3(hw - 2.15, fr_win_y, front_z1 + 0.02), 0.0, 1.25, 1.3)
	elif w >= 8.0:
		b.window_panel(Vector3(hw - 2.0, fr_win_y, front_z1 + 0.02), 0.0, 1.15, 1.25)
	b.roof_two(0.0, yb + front_h + 0.04, (front_z0 + front_z1) * 0.5, w - 0.9, front_d + 1.55, 1.05, 0.42, b.c_roof, b.c_ridge, 0.0, str(b.spec.get("state", "")) == "tejado_roto")
	b.gable_steps(-(hw - 1.0), front_z0 - 0.15, front_z1 + 0.15, yb + front_h - 0.1, 1.0, wall, 0.4)
	b.gable_steps(hw - 1.0, front_z0 - 0.15, front_z1 + 0.15, yb + front_h - 0.1, 1.0, wall, 0.4)
	# Alas laterales con tejadillo.
	var wing_len: float = front_z0 - hall_z1 - 0.2
	var wing_zc: float = (front_z0 + hall_z1) * 0.5
	if wing_len > 1.1:
		var do_right: bool = b.has("wings") or b.has("one_wing") or b.has("l_wing") or b.has("two_patios")
		var do_left: bool = b.has("wings") or b.has("two_patios")
		if do_right:
			b.body(hw - 1.05, hall_z1 + 0.05, hw - 0.05, front_z0 - 0.05, yb, 2.35, wall)
			b.roof_two(hw - 0.55, yb + 2.39, wing_zc, wing_len + 0.5, 1.85, 0.6, 0.22, b.c_roof, b.c_ridge, PI * 0.5)
		if do_left:
			b.body(-hw + 0.05, hall_z1 + 0.05, -hw + 1.05, front_z0 - 0.05, yb, 2.35, wall)
			b.roof_two(-hw + 0.55, yb + 2.39, wing_zc, wing_len + 0.5, 1.85, 0.6, 0.22, b.c_roof, b.c_ridge, PI * 0.5)
		if b.has("l_wing"):
			for i in 3:
				var gz: float = lerpf(hall_z1 + 0.5, front_z0 - 0.5, float(i) * 0.5)
				b.column(hw - 1.45, gz, yb, 2.2, 0.12)
			b.bx("madera", Vector3(hw - 1.45, yb + 2.28, wing_zc), Vector3(0.16, 0.18, wing_len), b.c_wood_d)
	# Segundo patio: sala intermedia.
	if two_patios:
		var mid_z: float = lerpf(hall_z1, front_z0, 0.5)
		var mw: float = w - 2.3
		var md: float = 1.05
		b.body(-mw * 0.5, mid_z - md * 0.5, mw * 0.5, mid_z + md * 0.5, yb, 2.35, wall)
		b.roof_two(0.0, yb + 2.39, mid_z, mw + 0.7, md + 1.2, 0.72, 0.3, b.c_roof, b.c_ridge)
		b.door_panel(Vector3(0, yb, mid_z + md * 0.5 + 0.02), 0.0, 1.2, 2.05)
	# Pantalla ante la puerta.
	if b.has("screen"):
		var sz: float = front_z0 - 0.55
		if sz > hall_z1 + 1.0:
			b.bx("muro", Vector3(0, yb + 1.22, sz), Vector3(2.5, 2.45, 0.34), wall)
			b.bx("teja", Vector3(0, yb + 2.53, sz), Vector3(2.9, 0.14, 0.72), b.c_ridge)
			b.bx("muro", Vector3(0, yb + 1.45, sz + 0.18), Vector3(0.85, 0.62, 0.05), b.c_accent)
			b.bx("piedra", Vector3(0, yb + 0.06, sz), Vector3(2.8, 0.12, 0.6), b.c_stone_l)
	# Sala principal.
	b.body(hall_w0, hall_z0, hall_w1, hall_z1, yb, h1, wall)
	b.door_panel(Vector3(0.0, yb, hall_z1 + 0.02), 0.0, 1.65, 2.2)
	if hall_w >= 8.6:
		b.window_panel(Vector3(-(hall_w * 0.5 - 1.45), yb + 1.8, hall_z1 + 0.02), 0.0, 1.15, 1.3)
		b.window_panel(Vector3(hall_w * 0.5 - 1.45, yb + 1.8, hall_z1 + 0.02), 0.0, 1.15, 1.3)
	elif hall_w >= 4.2:
		b.window_panel(Vector3(hall_w * 0.5 - 1.25, yb + 1.8, hall_z1 + 0.02), 0.0, 1.1, 1.25)
	b.column(hall_w0 + 0.25, hall_z1 + 0.2, yb, h1 - 0.05, 0.13)
	b.column(hall_w1 - 0.25, hall_z1 + 0.2, yb, h1 - 0.05, 0.13)
	var top_y := 0.0
	if storeys >= 2:
		var uw: float = hall_w - 1.1
		var uz0: float = hall_z0 + 0.35
		var uz1: float = hall_z1 - 0.45
		var uh := 2.3
		b.body(-uw * 0.5, uz0, uw * 0.5, uz1, yb + h1, uh, wall)
		b.skirt(0.0, yb + h1 + 0.16, (hall_z0 + hall_z1) * 0.5, w - 0.15, hall_d + 1.25, uw, uz1 - uz0, 0.48, b.c_roof)
		if uw >= 8.2:
			b.window_panel(Vector3(-(uw * 0.5 - 1.4), yb + h1 + 1.35, uz1 + 0.04), 0.0, 1.1, 1.2)
			b.window_panel(Vector3(uw * 0.5 - 1.4, yb + h1 + 1.35, uz1 + 0.04), 0.0, 1.1, 1.2)
		else:
			b.window_panel(Vector3(uw * 0.36, yb + h1 + 1.35, uz1 + 0.04), 0.0, 1.05, 1.2)
		if b.has("balcony"):
			var by: float = yb + h1 + 0.06
			b.bx("madera", Vector3(0, by, uz1 + 0.44), Vector3(uw - 0.2, 0.12, 0.9), b.c_wood_d)
			for sx in [-1.0, 1.0]:
				b.bx("madera", Vector3(sx * (uw * 0.5 - 0.2), by + 0.45, uz1 + 0.86), Vector3(0.09, 0.9, 0.09), b.c_wood_d)
				b.bx("madera", Vector3(sx * (uw * 0.5 - 0.2), by + 0.9, uz1 + 0.44), Vector3(0.08, 0.08, 0.9), b.c_wood_d)
			b.bx("madera", Vector3(0, by + 0.9, uz1 + 0.88), Vector3(uw - 0.5, 0.08, 0.08), b.c_wood_d)
			for i in 3:
				b.bx("madera", Vector3(-uw * 0.3 + float(i) * uw * 0.3, by + 0.46, uz1 + 0.87), Vector3(0.06, 0.8, 0.06), b.c_wood_d)
		var try_: float = yb + h1 + uh + 0.05
		if double_eave:
			b.skirt(0.0, try_ + 0.35, (uz0 + uz1) * 0.5, uw + 1.35, (uz1 - uz0) + 1.8, uw - 0.4, (uz1 - uz0) - 0.5, 0.5, b.c_roof)
		b.roof_two(0.0, try_ + (0.3 if double_eave else 0.0), (uz0 + uz1) * 0.5, uw + 1.15, (uz1 - uz0) + 1.6, 1.2, 0.48, b.c_roof, b.c_ridge)
		top_y = try_ + (0.3 if double_eave else 0.0) + 1.2 + 0.55
	else:
		if double_eave:
			b.skirt(0.0, yb + h1 + 0.3, (hall_z0 + hall_z1) * 0.5, w - 0.05, hall_d + 1.35, hall_w - 0.4, hall_d - 0.5, 0.5, b.c_roof)
			b.roof_two(0.0, yb + h1 + 0.4, (hall_z0 + hall_z1) * 0.5, hall_w + 1.05, hall_d + 1.55, 1.25, 0.48, b.c_roof, b.c_ridge)
			top_y = yb + h1 + 0.4 + 1.25 + 0.55
		else:
			b.roof_two(0.0, yb + h1 + 0.05, (hall_z0 + hall_z1) * 0.5, hall_w + 1.5, hall_d + 1.55, 1.3, 0.5, b.c_roof, b.c_ridge)
			top_y = yb + h1 + 0.05 + 1.3 + 0.55
		b.gable_steps(hw - 0.3, hall_z0 - 0.1, hall_z1 + 0.1, yb + h1 - 0.15, 1.35, wall, 0.42)
		b.gable_steps(-(hw - 0.3), hall_z0 - 0.1, hall_z1 + 0.1, yb + h1 - 0.15, 1.35, wall, 0.42)
	# Patio: arbol, perjola, bambu y puerta lunar.
	var court_z: float = (hall_z1 + front_z0) * 0.5
	var court_len: float = front_z0 - hall_z1
	if b.has("tree") and court_len > 1.0:
		b.tree(Vector3(-hw + 2.1, yb, court_z), 2.8)
	if b.has("pergola") and court_len > 1.6:
		var px0: float = 0.7
		var px1: float = hw - 1.55
		if px1 - px0 > 1.8:
			for sx in [px0, px1]:
				for sz in [court_z - 0.7, court_z + 0.7]:
					b.column(sx, sz, yb, 2.45, 0.1, b.c_col if b.has("red_columns") else b.c_wood)
			b.bx("madera", Vector3((px0 + px1) * 0.5, yb + 2.55, court_z - 0.7), Vector3(px1 - px0 + 0.5, 0.13, 0.13), b.c_wood_d)
			b.bx("madera", Vector3((px0 + px1) * 0.5, yb + 2.55, court_z + 0.7), Vector3(px1 - px0 + 0.5, 0.13, 0.13), b.c_wood_d)
			for i in 4:
				var gx: float = lerpf(px0, px1, float(i) / 3.0)
				b.bx("madera", Vector3(gx, yb + 2.66, court_z), Vector3(0.12, 0.1, 1.7), b.c_wood_d)
			if b.has("red_columns"):
				b.bx("muro", Vector3((px0 + px1) * 0.5, yb + 2.74, court_z), Vector3(px1 - px0, 0.12, 0.5), Color("b48ac9"))
	if b.has("bamboo") and court_len > 0.8:
		for i in 3:
			var bx0: float = -hw + 2.0 + float(i) * 0.32
			var bz: float = front_z0 - 0.55 - float(i % 2) * 0.3
			b.cy("hoja", Vector3(bx0, yb + 1.6, bz), 0.055, 3.2, Color("8c9a4c"), 6)
			b.bx("hoja", Vector3(bx0 + 0.12, yb + 2.5, bz), Vector3(0.5, 0.18, 0.3), b.c_leaf, Vector3(0, 0.4 * float(i), 0.15))
	if b.has("moon_gate") and w >= 9.0:
		var mg_x: float = -(hw - 2.0)
		var mg_y: float = yb + 1.45
		var ring := Transform3D(Basis(Vector3.UP, 0.0), Vector3(mg_x, mg_y, front_z1 + 0.07))
		b.pbx("muro", ring, Vector3(0, 0, 0.0), Vector3(1.2, 1.2, 0.03), b.c_dark)
		for i in 10:
			var ang: float = TAU * float(i) / 10.0
			b.pbx("piedra", ring, Vector3(cos(ang) * 0.68, sin(ang) * 0.68, 0.03), Vector3(0.44, 0.1, 0.12), b.c_stone_l, Vector3(0, 0, ang + PI * 0.5))
	b.face_z = front_z1
	b.front_x = 0.0
	b.top_y = top_y


# ---------------- Tipo 2: Casa de aldea ----------------

static func build_type2(b) -> void:
	var w: float = b.w
	var d: float = b.d
	var hw: float = b.hw
	var hd: float = b.hd
	var yb := 0.36
	var storeys: int = int(b.spec.get("storeys", 1))
	var garden: bool = b.has("fence") or b.has("garden") or b.has("orchard") or b.has("well")
	var l_shape: bool = b.has("l_shape")
	var porch: bool = b.has("porch")
	var shed: bool = b.has("shed")
	var has_shed: bool = shed and not l_shape
	var gstrip: float = 2.0 if garden else 0.0
	var back_extra: float = gstrip
	if has_shed:
		back_extra = maxf(back_extra, 1.75)
	var hz0: float = -hd + 0.35 + back_extra
	var hz1: float = hd - 0.55 - (1.35 if porch else 0.0)
	var wall: Color = b.c_wall
	b.plinth(-hw - 0.1, -hd - 0.1, hw + 0.1, hd - 0.1, yb)
	var stairs: bool = b.has("outer_stairs") and not l_shape
	var main_x0: float = -hw + 0.35
	var main_x1: float = hw - 0.35
	if stairs:
		main_x1 = hw - 1.5
	if has_shed:
		main_x0 = -hw + 2.35
	var h1: float = 2.85
	var h2: float = 2.25 if storeys >= 2 else 0.0
	var parts: Array = []
	var lx1: float = hw - 3.25
	if l_shape:
		if lx1 - main_x0 < 3.6:
			lx1 = main_x0 + 3.9
		parts = [[main_x0, hz0, lx1, hz1], [lx1, 0.4, main_x1, hz1]]
	else:
		parts = [[main_x0, hz0, main_x1, hz1]]
	for p in parts:
		b.body(p[0], p[1], p[2], p[3], yb, h1, wall)
	if storeys >= 2:
		for p in parts:
			var ux0: float = float(p[0]) + 0.22
			var ux1: float = float(p[2]) - 0.22
			var uz0: float = float(p[1]) + 0.22
			var uz1: float = float(p[3]) - 0.42
			b.body(ux0, uz0, ux1, uz1, yb + h1, h2, wall)
			b.skirt((ux0 + ux1) * 0.5, yb + h1 + 0.15, (uz0 + uz1) * 0.5, (ux1 - ux0) + 0.9, (uz1 - uz0) + 1.0, ux1 - ux0 - 0.1, uz1 - uz0 - 0.1, 0.42, b.c_roof)
	# Puerta y ventanas.
	b.face_z = hz1
	if l_shape:
		b.front_x = (lx1 + main_x1) * 0.5
		b.door_panel(Vector3(b.front_x, yb, hz1 + 0.02), 0.0, 1.55, 2.25)
		b.window_panel(Vector3((main_x0 + lx1) * 0.5, yb + 1.65, hz1 + 0.02), 0.0, 1.1, 1.25)
		if storeys >= 2:
			b.window_panel(Vector3((main_x0 + lx1) * 0.5, yb + h1 + 1.25, hz1 - 0.4), 0.0, 1.05, 1.15)
			b.window_panel(Vector3(b.front_x, yb + h1 + 1.25, hz1 - 0.4), 0.0, 1.0, 1.15)
	else:
		var dw: float = clampf(w * 0.19, 1.4, 1.8)
		if w >= 9.4:
			b.front_x = 0.0
		elif w >= 7.3:
			b.front_x = -0.75
		else:
			b.front_x = -0.45
		b.door_panel(Vector3(b.front_x, yb, hz1 + 0.02), 0.0, dw, 2.25)
		var wy: float = yb + 1.75
		if w >= 9.4:
			b.window_panel(Vector3(-(hw - 2.05), wy, hz1 + 0.02), 0.0, 1.3, 1.35)
			b.window_panel(Vector3(hw - 2.05, wy, hz1 + 0.02), 0.0, 1.3, 1.35)
		else:
			b.window_panel(Vector3(hw - 1.45, wy, hz1 + 0.02), 0.0, 1.15, 1.3)
		if storeys >= 2:
			var uy: float = yb + h1 + 1.25
			if w >= 9.4:
				b.window_panel(Vector3(-(hw - 2.15), uy, hz1 - 0.4), 0.0, 1.15, 1.2)
				b.window_panel(Vector3(hw - 2.15, uy, hz1 - 0.4), 0.0, 1.15, 1.2)
			else:
				b.window_panel(Vector3(hw - 1.55, uy, hz1 - 0.4), 0.0, 1.05, 1.15)
	# Tejados.
	var total_top: float = yb + h1 + h2
	var roof_top := 0.0
	for p in parts:
		var inset: float = 0.22 if storeys >= 2 else 0.0
		var rx0: float = float(p[0]) + inset
		var rx1: float = float(p[2]) - inset
		var rz0: float = float(p[1]) + inset
		var rz1: float = float(p[3]) - (0.42 if storeys >= 2 else 0.0)
		var rxc: float = (rx0 + rx1) * 0.5
		var rzc: float = (rz0 + rz1) * 0.5
		var rwid: float = rx1 - rx0
		var rdep: float = rz1 - rz0
		var ry: float = total_top + 0.05
		if l_shape:
			if rwid < rdep:
				b.roof_two(rxc, ry, rzc, rdep + 1.05, rwid + 1.15, 1.2, 0.32, b.c_roof, b.c_ridge, PI * 0.5)
			else:
				b.roof_two(rxc, ry, rzc, rwid + 1.05, rdep + 1.15, 1.2, 0.32, b.c_roof, b.c_ridge)
			roof_top = maxf(roof_top, 1.2)
		else:
			match str(b.spec.get("roof", "dos_aguas")):
				"cuatro_aguas":
					b.roof_hip(rxc, ry, rzc, rwid + 1.25, rdep + 1.3, 1.45, 0.42, b.c_roof, b.c_ridge)
					roof_top = 1.45
				"cresta_redonda":
					b.roof_cresta(rxc, ry, rzc, rwid + 1.25, rdep + 1.35, 1.05, 0.32, b.c_roof, b.c_ridge)
					roof_top = 1.5
				_:
					b.roof_two(rxc, ry, rzc + (0.55 if porch else 0.0), rwid + 1.2, rdep + 1.35 + (1.4 if porch else 0.0), 1.45, 0.42, b.c_roof, b.c_ridge, 0.0, str(b.spec.get("state", "")) == "tejado_roto")
					roof_top = 1.45
	var top_y: float = total_top + 0.05 + roof_top + 0.55
	# Escalera exterior de piedra.
	if stairs:
		var sx0: float = hw - 1.32
		var n: int = 7
		var rise: float = h1 / float(n)
		var run: float = 0.36
		var sz_front: float = hz1 - 0.1
		for i in n:
			var sh: float = rise * float(i + 1)
			b.bx("piedra", Vector3(sx0 + 0.55, yb + sh * 0.5, sz_front - run * (float(i) + 0.5)), Vector3(1.1, sh, run), b.c_stone_l if i % 2 == 0 else b.c_stone)
		var land_z0: float = sz_front - run * float(n) - 1.5
		var land_z1: float = sz_front - run * float(n)
		b.bx("piedra", Vector3(sx0 + 0.55, yb + h1 * 0.5, (land_z0 + land_z1) * 0.5), Vector3(1.1, h1, 1.5), b.c_stone_l)
		b.door_panel(Vector3(main_x1 - 0.02, yb + h1, (land_z0 + land_z1) * 0.5), PI * 0.5, 0.95, 1.85)
	# Porche delantero.
	if porch:
		var pz0: float = hz1
		var pz1: float = hd - 0.35
		b.bx("madera", Vector3(0, yb + 0.04, (pz0 + pz1) * 0.5), Vector3(w - 0.9, 0.12, pz1 - pz0), Color("8a6242"))
		for sx in [-hw + 1.0, hw - 1.0]:
			b.column(sx, pz1 - 0.35, yb, h1 - 0.1, 0.13)
			b.bx("madera", Vector3(sx, yb + 0.85, pz1 - 0.35), Vector3(0.08, 0.7, 0.08), b.c_wood_d)
		b.bx("madera", Vector3(0, yb + 1.15, pz1 - 0.35), Vector3(w - 2.0, 0.07, 0.07), b.c_wood_d)
		if b.has("stilts"):
			for sx in [-hw + 1.0, 0.0, hw - 1.0]:
				b.bx("piedra", Vector3(sx, 0.2, pz1 - 0.35), Vector3(0.46, 0.4, 0.46), b.c_stone)
	# Cobertizo lateral para aperos.
	if has_shed:
		var sx0: float = -hw + 0.45
		var sx1: float = -hw + 2.2
		var sz0: float = -hd + 0.5
		var sz1: float = hd - 1.0
		for sz in [sz0 + 0.15, sz1 - 0.15]:
			b.cy("madera", Vector3(sx0 + 0.15, yb + 1.0, sz), 0.08, 1.9, b.c_wood_d, 6)
		b.bx("teja", Vector3((sx0 + sx1) * 0.5, yb + 2.05, (sz0 + sz1) * 0.5), Vector3(sx1 - sx0 + 0.5, 0.1, sz1 - sz0 + 0.3), b.c_roof, Vector3(0, 0, 0.16))
		for i in 5:
			b.cy("madera", Vector3(sx0 + 0.35 + float(i % 3) * 0.26, yb + 0.16 + float(i / 3) * 0.26, sz0 + 0.5), 0.11, 0.85, Color("7a5838"), 6)
		b.bx("madera", Vector3(sx0 + 0.85, yb + 0.5, sz1 - 0.7), Vector3(0.7, 0.55, 0.8), Color("8a6a4a"))
	# Huerto trasero vallado, arbol frutal y pozo.
	if garden:
		var gz0: float = -hd + 0.25
		var gz1: float = -hd + 0.35 + gstrip - 0.15
		b.bx("muro", Vector3(0, 0.4, (gz0 + gz1) * 0.5), Vector3(w - 0.8, 0.1, gz1 - gz0), Color("6a563c"))
		for i in 3:
			b.bx("hoja", Vector3(-hw + 1.25 + float(i) * 1.0, 0.5, (gz0 + gz1) * 0.5), Vector3(0.66, 0.18, gz1 - gz0 - 0.3), b.c_leaf2 if i % 2 == 0 else b.c_leaf)
		for sx in [-hw + 0.3, hw - 0.3]:
			for k in 4:
				var pz: float = lerpf(gz0, gz1, float(k) / 3.0)
				b.bx("madera", Vector3(sx, 0.62, pz), Vector3(0.09, 0.65, 0.09), b.c_wood_d)
			b.bx("madera", Vector3(sx, 0.82, (gz0 + gz1) * 0.5), Vector3(0.06, 0.07, gz1 - gz0), b.c_wood_d)
			b.bx("madera", Vector3(sx, 0.52, (gz0 + gz1) * 0.5), Vector3(0.06, 0.07, gz1 - gz0), b.c_wood_d)
		b.bx("madera", Vector3(0, 0.82, gz0), Vector3(w - 0.6, 0.07, 0.06), b.c_wood_d)
		b.bx("madera", Vector3(0, 0.52, gz0), Vector3(w - 0.6, 0.07, 0.06), b.c_wood_d)
		if b.has("orchard"):
			b.tree(Vector3(-hw + 1.7, 0.4, (gz0 + gz1) * 0.5), 2.4, true)
		if b.has("well"):
			var wx: float = hw - 1.6
			var wz: float = (gz0 + gz1) * 0.5
			b.cy("piedra", Vector3(wx, 0.42, wz), 0.5, 0.6, b.c_stone_l, 8)
			b.cy("muro", Vector3(wx, 0.72, wz), 0.38, 0.04, Color("3b6b74"), 8)
			for sx in [-0.42, 0.42]:
				b.bx("madera", Vector3(wx + sx, 1.25, wz), Vector3(0.09, 1.5, 0.09), b.c_wood_d)
			b.bx("teja", Vector3(wx, 2.05, wz), Vector3(1.3, 0.1, 0.9), b.c_roof)
	# Gallinero y lena.
	if b.has("coop"):
		var cx0: float = hw - 2.0
		var cz0: float = -hd + 0.55
		b.bx("madera", Vector3(cx0, yb + 0.4, cz0 + 0.3), Vector3(0.95, 0.8, 0.75), Color("8a6a4a"))
		b.bx("teja", Vector3(cx0, yb + 0.86, cz0 + 0.3), Vector3(1.15, 0.1, 0.95), b.c_roof, Vector3(0.12, 0, 0))
		b.bx("muro", Vector3(cx0 - 0.7, yb + 0.14, cz0 + 0.5), Vector3(0.22, 0.28, 0.2), Color("e8dfcb"))
		b.bx("muro", Vector3(cx0 - 1.05, yb + 0.14, cz0 + 0.2), Vector3(0.22, 0.28, 0.2), Color("b98a5a"))
	if b.has("firewood") and not has_shed:
		for i in 4:
			b.cy("madera", Vector3(hw - 0.75, yb + 0.18 + float(i / 2) * 0.26, -hd + 0.9 + float(i % 2) * 0.3), 0.11, 0.9, Color("7a5838"), 6)
	# Entramado de madera visto.
	if b.has("timber"):
		for sx in [-1.0, 0.0, 1.0]:
			var tx: float = sx * (hw - 1.3) if sx != 0.0 else 0.0
			if absf(tx - b.front_x) > 0.95:
				b.bx("madera", Vector3(tx, yb + h1 * 0.5, hz1 + 0.06), Vector3(0.16, h1, 0.1), b.c_wood_d)
		b.bx("madera", Vector3(0, yb + h1 - 0.25, hz1 + 0.07), Vector3(w - 1.0, 0.16, 0.1), b.c_wood_d)
		b.bx("madera", Vector3(0, yb + 1.15, hz1 + 0.07), Vector3(w - 1.0, 0.13, 0.1), b.c_wood_d)
		for sz in [-1.0, 1.0]:
			b.bx("madera", Vector3(-hw + 0.3, yb + h1 * 0.5, sz * (hd * 0.35)), Vector3(0.08, h1 * 0.8, 0.15), b.c_wood_d, Vector3(0.7 * sz, 0, 0))
			b.bx("madera", Vector3(hw - 0.3, yb + h1 * 0.5, sz * (hd * 0.35)), Vector3(0.08, h1 * 0.8, 0.15), b.c_wood_d, Vector3(0.7 * sz, 0, 0))
	# Parches de reparacion.
	if b.has("patches"):
		b.bx("muro", Vector3(-hw + 2.0, yb + 1.7, hz1 + 0.03), Vector3(1.1, 1.3, 0.05), b.c_wall.lightened(0.12))
		b.bx("muro", Vector3(hw - 2.5, yb + 1.2, hz1 + 0.03), Vector3(0.8, 0.8, 0.05), b.c_wall.darkened(0.1))
	b.top_y = top_y


# ---------------- Tipo 3: Taller con soportal ----------------

static func build_type3(b) -> void:
	var w: float = b.w
	var d: float = b.d
	var hw: float = b.hw
	var hd: float = b.hd
	var yb := 0.36
	var storeys: int = clampi(int(b.spec.get("storeys", 2)), 1, 3)
	var bays: int = int(b.spec.get("bays", 3))
	var arcade: bool = b.has("arcade")
	var arc_d: float = 1.35 if arcade else 0.5
	var body_x0: float = -hw + 0.25
	var body_x1: float = hw - 0.25
	var body_z0: float = -hd + 0.25
	var body_z1: float = hd - arc_d
	var body_w: float = body_x1 - body_x0
	var body_d: float = body_z1 - body_z0
	var zc: float = (body_z0 + body_z1) * 0.5
	var ground_h := 2.85
	var upper_h := 2.3
	var wall: Color = b.c_wall
	var double_eave: bool = b.has("double_eave")
	var wall_front: float = hd - 0.15
	b.plinth(body_x0 - 0.1, body_z0 - 0.1, body_x1 + 0.1, hd - 0.1, yb)
	b.body(body_x0, body_z0, body_x1, body_z1, yb, ground_h, wall)
	if storeys >= 2:
		b.body(body_x0, body_z0, body_x1, wall_front, yb + ground_h, upper_h * float(storeys - 1), wall)
	# Forjados: banda de madera y tejadillo.
	for f in range(1, storeys):
		var fy: float = yb + ground_h + upper_h * float(f - 1)
		b.bx("madera", Vector3(0, fy - 0.08, wall_front + 0.03), Vector3(body_w + 0.14, 0.22, 0.12), b.c_wood_d)
		b.skirt(0.0, fy + 0.15, (body_z0 + wall_front) * 0.5, w + 0.15, (wall_front - body_z0) + 0.8, body_w - 0.25, (wall_front - body_z0) - 0.25, 0.36, b.c_roof)
	# Techo de la planta baja bajo el soportal.
	if storeys >= 2 and arcade:
		b.bx("madera", Vector3(0, yb + ground_h - 0.06, (body_z1 + wall_front) * 0.5), Vector3(body_w + 0.1, 0.12, wall_front - body_z1), b.c_wood_d)
	# Ventanas de las plantas altas.
	for f in range(1, storeys):
		var wy: float = yb + ground_h + upper_h * float(f - 1) + 1.3
		var nwin: int = 1 if w < 8.2 else (2 if w < 11.0 else 3)
		var ww: float = 0.95 if nwin == 1 else 1.05
		var xs: Array = []
		if nwin == 1:
			xs = [0.0 if bays != 1 else 0.0]
		elif nwin == 2:
			xs = [-body_w * 0.23, body_w * 0.23]
		else:
			xs = [-body_w * 0.29, 0.0, body_w * 0.29]
		for wx in xs:
			b.window_panel(Vector3(wx, wy, wall_front + 0.02), 0.0, ww, 1.3)
	# Frente de la planta baja (tienda o taller).
	b.face_z = body_z1
	b.front_x = 0.0
	var stable: bool = b.has("stable_door")
	var dw: float = 2.4 if stable else 1.5
	b.door_panel(Vector3(0, yb, body_z1 + 0.02), 0.0, dw, 2.35 if stable else 2.25, {"color": b.c_wood_d if stable else b.c_wood})
	if not stable:
		if w >= 8.4:
			var sxw: float = minf(1.9, (body_w - dw) * 0.5 - 0.45)
			if sxw > 1.0:
				var wopts := {"shutters": b.has("shutters"), "counter": b.has("counter")}
				b.window_panel(Vector3(-(hw - 1.85), yb + 1.55, body_z1 + 0.02), 0.0, sxw, 1.7, wopts)
				b.window_panel(Vector3(hw - 1.85, yb + 1.55, body_z1 + 0.02), 0.0, sxw, 1.7, wopts)
		elif w >= 6.2:
			if hw - 1.35 - (dw * 0.5 + 0.55) > 0.6:
				b.window_panel(Vector3(hw - 1.35, yb + 1.55, body_z1 + 0.02), 0.0, 0.95, 1.5, {"shutters": b.has("shutters"), "counter": b.has("counter")})
	else:
		b.bx("muro", Vector3(-hw + 2.1, yb + 0.25, body_z1 + 0.45), Vector3(1.0, 0.5, 0.7), Color("c7a85a"))
	# Columnas y viga del soportal.
	if arcade:
		var ncol: int = bays + 1
		if bays >= 5 and w < 9.6:
			ncol = 4
		if ncol < 2:
			ncol = 2
		var cx0: float = -hw + 0.42
		var cx1: float = hw - 0.42
		for i in ncol:
			var cx: float = lerpf(cx0, cx1, float(i) / float(ncol - 1))
			b.column(cx, hd - 0.3, yb, ground_h - 0.25, 0.15)
		b.bx("madera", Vector3(0, yb + ground_h - 0.14, hd - 0.3), Vector3(w - 0.7, 0.24, 0.26), b.c_wood_d)
		b.bx("madera", Vector3(0, yb + ground_h - 0.02, (body_z1 + wall_front) * 0.5), Vector3(body_w + 0.12, 0.14, wall_front - body_z1 + 0.2), b.c_wood_d)
	# Tejado superior.
	var total_top: float = yb + ground_h + upper_h * float(storeys - 1)
	var upper_z0: float = body_z0
	var upper_z1: float = wall_front if storeys >= 2 else body_z1
	var upper_d: float = upper_z1 - upper_z0
	var upper_zc: float = (upper_z0 + upper_z1) * 0.5
	var roof_y: float = total_top + 0.05
	if double_eave:
		b.skirt(0.0, total_top + 0.42, upper_zc, w + 0.55, upper_d + 1.25, body_w - 0.15, upper_d - 0.4, 0.52, b.c_roof)
		roof_y = total_top + 0.38
	var roof_rise := 1.3
	if str(b.spec.get("roof", "dos_aguas")) == "cuatro_aguas":
		b.roof_hip(0.0, roof_y, upper_zc, w + 0.95, upper_d + 1.3, roof_rise, 0.45, b.c_roof, b.c_ridge)
	else:
		b.roof_two(0.0, roof_y, upper_zc, w + 0.95, upper_d + 1.35, roof_rise, 0.45, b.c_roof, b.c_ridge, 0.0, str(b.spec.get("state", "")) == "tejado_roto")
	var top_y: float = roof_y + roof_rise + 0.55
	# Hastiales escalonados en los muros laterales.
	b.gable_steps(hw - 0.25, body_z0, upper_z1 + 0.12, total_top - 0.12, roof_rise + 0.15, wall, 0.4)
	b.gable_steps(-(hw - 0.25), body_z0, upper_z1 + 0.12, total_top - 0.12, roof_rise + 0.15, wall, 0.4)
	# Balcon corrido.
	if b.has("balcony") and storeys >= 2:
		var by: float = yb + ground_h + 0.02
		var bd: float = 0.55
		b.bx("madera", Vector3(0, by, wall_front + bd * 0.5), Vector3(body_w + 0.1, 0.12, bd), b.c_wood_d)
		for sx in [-1.0, 0.0, 1.0]:
			b.bx("madera", Vector3(sx * (body_w * 0.5 - 0.25), by + 0.48, wall_front + bd - 0.05), Vector3(0.09, 0.96, 0.09), b.c_wood_d)
		b.bx("madera", Vector3(0, by + 0.95, wall_front + bd - 0.05), Vector3(body_w - 0.3, 0.08, 0.08), b.c_wood_d)
		for i in 4:
			b.bx("madera", Vector3(-body_w * 0.32 + float(i) * body_w * 0.213, by + 0.48, wall_front + bd - 0.05), Vector3(0.055, 0.84, 0.055), b.c_wood_d)
		b.bx("madera", Vector3(-body_w * 0.3, by - 0.2, wall_front + 0.28), Vector3(0.1, 0.12, 0.6), b.c_wood_d, Vector3(-0.6, 0, 0))
		b.bx("madera", Vector3(body_w * 0.3, by - 0.2, wall_front + 0.28), Vector3(0.1, 0.12, 0.6), b.c_wood_d, Vector3(-0.6, 0, 0))
	# Toldo de lona.
	if b.has("awning"):
		b.bx("muro", Vector3(0, yb + ground_h - 0.55, hd + 0.06), Vector3(body_w * 0.86, 0.07, 1.15), b.c_accent, Vector3(0.32, 0, 0))
		for sx in [-1.0, 1.0]:
			b.bx("madera", Vector3(sx * (body_w * 0.43 - 0.05), yb + ground_h - 0.95, hd + 0.3), Vector3(0.07, 1.9, 0.07), b.c_wood_d)
	# Horno o fragua en el soportal.
	if b.has("furnace"):
		var fx: float = hw - 1.0
		b.bx("piedra", Vector3(fx, yb + 0.42, hd - 0.8), Vector3(0.95, 0.84, 0.9), b.c_stone_d)
		b.bx("piedra", Vector3(fx, yb + 0.97, hd - 0.8), Vector3(0.72, 0.3, 0.68), b.c_stone, Vector3(0.78, 0.78, 0))
		b.bx("emisiva", Vector3(fx, yb + 0.52, hd - 0.33), Vector3(0.48, 0.36, 0.05), b.c_glow)
		b.bx("muro", Vector3(fx, yb + 1.95, hd - 0.75), Vector3(0.85, 0.55, 0.75), b.c_wall2)
		b.bx("piedra", Vector3(fx, yb + 2.6, hd - 0.9), Vector3(0.26, 1.0, 0.26), b.c_stone_d)
	# Rotulo colgante y placa.
	if b.has("hanging_sign"):
		var hx: float = hw - 1.25
		var hy: float = yb + ground_h - 0.72
		b.bx("madera", Vector3(hx, hy + 0.42, hd + 0.02), Vector3(0.07, 0.07, 0.65), b.c_wood_d)
		b.plaque(Vector3(hx, hy, hd + 0.16), PI * 0.5, 0.95, 0.44)
	if b.has("plaque"):
		b.plaque(Vector3(0, yb + ground_h - 0.12, hd - 0.12), 0.0, 1.85, 0.42)
	if b.has("lattice_corner"):
		var lx: float = hw - 1.25
		var ly: float = yb + ground_h + 1.3
		b.bx("muro", Vector3(lx, ly, wall_front + 0.04), Vector3(0.95, 1.15, 0.04), b.c_accent)
		b.bx("madera", Vector3(lx, ly, wall_front + 0.08), Vector3(1.25, 0.075, 0.055), b.c_wood_d, Vector3(0, 0, 0.72))
		b.bx("madera", Vector3(lx, ly, wall_front + 0.08), Vector3(1.25, 0.075, 0.055), b.c_wood_d, Vector3(0, 0, -0.72))
	# Variante de esquina con dos frentes.
	if b.has("corner"):
		for f in range(1, storeys):
			var sy: float = yb + ground_h + upper_h * float(f - 1) + 1.3
			b.window_panel(Vector3(hw - 0.23, sy, zc - body_d * 0.2), PI * 0.5, 1.05, 1.3)
			b.window_panel(Vector3(hw - 0.23, sy, zc + body_d * 0.2), PI * 0.5, 1.05, 1.3)
		b.window_panel(Vector3(hw - 0.23, yb + 1.6, zc), PI * 0.5, 1.5, 1.6, {"counter": true})
	b.top_y = top_y
