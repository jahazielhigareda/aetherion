extends RefCounted
# Monumentos del Barrio de las Campanas (Fase C): pabellon de campanas, arco ceremonial,
# pozo y parterres. Reciben una instancia de PB (city_barrio_props.gd).

const STONE := Color("9b968b")
const STONE_L := Color("b7b2a5")
const STONE_D := Color("74716a")
const WOOD_D := Color("55301f")
const RED := Color("a62a1f")
const GOLD := Color("d9b56a")
const TILE := Color("4e5a66")
const TILE_D := Color("2f3740")
const GLOW := Color("f2a34e")
const LAMP := Color("e04832")
const LEAF := Color("4f7a48")
const LEAF2 := Color("6b9552")
const BRONZE := Color("a8823a")
const PAPER := Color("b4a178")
const ACCENT := Color("d9b56a")


static func pabellon(pb, px: float, pz: float, yf: float) -> void:
	# Plataforma de piedra de 12 x 10 m con escalinatas este y oeste.
	pb.bx("piedra", px, yf + 0.06, pz, 12.8, 0.12, 10.8, STONE_D)
	pb.bx("piedra", px, yf + 0.26, pz, 12.0, 0.4, 10.0, STONE)
	pb.bx("piedra", px, yf + 0.48, pz, 12.24, 0.08, 10.24, STONE_L)
	var top: float = yf + 0.52
	for sx in [-1.0, 1.0]:
		var edge: float = px + sx * 6.0
		for i in 3:
			var top_i: float = yf + 0.13 * float(i + 1)
			var xc: float = edge + sx * (0.39 * float(2 - i) + 0.2)
			pb.bx("piedra", xc, (yf + top_i) * 0.5, pz, 0.4, top_i - yf, 3.4, STONE_L if i % 2 == 0 else STONE)
		for sz in [-1.0, 1.0]:
			pb.bx("piedra", edge + sx * 0.78, yf + 0.34, pz + sz * 1.86, 1.72, 0.68, 0.3, STONE_D)
	# 12 columnas rojas sobre basas de piedra.
	for cxo in [-5.0, -1.7, 1.7, 5.0]:
		for czo in [-4.1, 0.0, 4.1]:
			var cx: float = px + float(cxo)
			var cz: float = pz + float(czo)
			pb.bb("piedra", cx, top - 0.02, cz, 0.56, 0.2, 0.56, STONE_L)
			pb.cyb("madera", cx, top + 0.18, cz, 0.2, 3.56, RED, 10)
			pb.bb("madera", cx, top + 3.62, cz, 0.36, 0.16, 0.36, GOLD)
	# Vigas perimetrales.
	for sz in [-1.0, 1.0]:
		pb.bx("madera", px, top + 3.86, pz + sz * 4.1, 10.8, 0.24, 0.28, WOOD_D)
		pb.bx("madera", px, top + 3.86, pz + sz * 4.1, 11.0, 0.09, 0.36, GOLD)
	for sx in [-1.0, 1.0]:
		pb.bx("madera", px + sx * 5.0, top + 3.86, pz, 0.28, 0.24, 9.0, WOOD_D)
		pb.bx("madera", px + sx * 5.0, top + 3.86, pz, 0.36, 0.09, 9.2, GOLD)
	# Cierres laterales norte y sur: celosias alternando encendida y apagada.
	var bays := [[-5.0, -1.7], [-1.7, 1.7], [1.7, 5.0]]
	for sz in [-1.0, 1.0]:
		for bi in 3:
			var xa: float = px + float(bays[bi][0]) + 0.2
			var xb: float = px + float(bays[bi][1]) - 0.2
			var mid: float = (xa + xb) * 0.5
			var bw: float = xb - xa
			pb.bx("madera", mid, top + 0.32, pz + sz * 4.1, bw, 0.12, 0.16, WOOD_D)
			pb.bx("madera", mid, top + 1.12, pz + sz * 4.1, bw, 0.12, 0.18, WOOD_D)
			if bi == 1:
				pb.bx("emisiva", mid, top + 0.72, pz + sz * 4.1, bw - 0.12, 0.62, 0.06, GLOW)
			else:
				pb.bx("celosia", mid, top + 0.72, pz + sz * 4.1, bw - 0.12, 0.62, 0.06, PAPER)
			for k in 3:
				var pxk: float = lerpf(xa, xb, float(k) / 2.0)
				pb.bx("madera", pxk, top + 0.72, pz + sz * 4.1, 0.08, 0.8, 0.1, WOOD_D)
	# Lado oeste cerrado con dos bayas de celosia; el este queda abierto como frente.
	for bi in 2:
		var z0: float = pz + (-4.1 if bi == 0 else 0.0) + 0.2
		var z1: float = pz + (0.0 if bi == 0 else 4.1) - 0.2
		var zc: float = (z0 + z1) * 0.5
		var bw2: float = z1 - z0
		pb.bx("madera", px - 5.0, top + 0.32, zc, 0.16, 0.12, bw2, WOOD_D)
		pb.bx("madera", px - 5.0, top + 1.12, zc, 0.18, 0.12, bw2, WOOD_D)
		pb.bx("celosia", px - 5.0, top + 0.72, zc, 0.06, 0.62, bw2 - 0.12, PAPER)
		for k in 3:
			var pzk: float = lerpf(z0, z1, float(k) / 2.0)
			pb.bx("madera", px - 5.0, top + 0.72, pzk, 0.1, 0.8, 0.08, WOOD_D)
	# Vigas interiores y campanas.
	pb.bx("madera", px, top + 3.74, pz, 9.2, 0.2, 0.24, WOOD_D)
	pb.bx("madera", px, top + 3.74, pz, 0.24, 0.2, 7.6, WOOD_D)
	# Campana mayor central.
	pb.bx("madera", px, top + 3.38, pz, 0.07, 0.62, 0.07, WOOD_D)
	pb.cyb("madera", px, top + 3.12, pz, 0.2, 0.16, GOLD, 10)
	pb.cyb("madera", px, top + 2.94, pz, 0.36, 0.2, BRONZE, 12)
	pb.cyb("madera", px, top + 2.44, pz, 0.5, 0.8, BRONZE, 12)
	pb.cyb("madera", px, top + 2.46, pz, 0.53, 0.08, GOLD, 12)
	pb.cyb("madera", px, top + 2.08, pz, 0.62, 0.14, GOLD, 12)
	pb.bx("madera", px, top + 1.98, pz, 0.16, 0.28, 0.16, STONE_D)
	# Cuatro campanas menores.
	for off in [[-3.25, 0.0], [3.25, 0.0], [0.0, -3.0], [0.0, 3.0]]:
		var bx0: float = px + float(off[0])
		var bz0: float = pz + float(off[1])
		pb.bx("madera", bx0, top + 3.66, bz0, 0.05, 0.5, 0.05, WOOD_D)
		pb.cyb("madera", bx0, top + 3.3, bz0, 0.1, 0.14, GOLD, 8)
		pb.cyb("madera", bx0, top + 3.08, bz0, 0.22, 0.4, BRONZE, 10)
		pb.cyb("madera", bx0, top + 2.86, bz0, 0.3, 0.1, GOLD, 10)
		pb.bx("madera", bx0, top + 2.78, bz0, 0.1, 0.2, 0.1, STONE_D)
	# Placa en el frente este.
	pb.bx("madera", px + 5.22, top + 3.15, pz, 0.1, 0.62, 2.2, Color("3c1d16"))
	pb.bx("madera", px + 5.27, top + 3.47, pz, 0.08, 0.08, 2.36, GOLD)
	pb.bx("madera", px + 5.27, top + 2.83, pz, 0.08, 0.08, 2.36, GOLD)
	pb.bx("madera", px + 5.27, top + 3.15, pz - 1.12, 0.08, 0.72, 0.08, GOLD)
	pb.bx("madera", px + 5.27, top + 3.15, pz + 1.12, 0.08, 0.72, 0.08, GOLD)
	pb.bx("madera", px + 5.3, top + 3.15, pz, 0.05, 0.34, 1.2, ACCENT)
	# Farolillos colgantes bajo el alero.
	for lp in [[px + 5.5, pz - 3.0], [px + 5.5, pz - 1.0], [px + 5.5, pz + 1.0], [px + 5.5, pz + 3.0],
			[px - 3.4, pz - 4.5], [px + 3.4, pz - 4.5], [px - 3.4, pz + 4.5], [px + 3.4, pz + 4.5]]:
		var lx: float = float(lp[0])
		var lz: float = float(lp[1])
		pb.bx("madera", lx, top + 3.92, lz, 0.035, 0.42, 0.035, WOOD_D)
		pb.bx("farol", lx, top + 3.55, lz, 0.28, 0.34, 0.28, LAMP)
		pb.bx("madera", lx, top + 3.74, lz, 0.17, 0.06, 0.17, GOLD)
		pb.bx("madera", lx, top + 3.36, lz, 0.15, 0.06, 0.15, GOLD)
	# Primer alero (doble alero).
	pb.roof_hip(px, top + 3.98, pz, 13.8, 11.8, 1.35, 0.55, TILE, TILE_D)
	# Segundo cuerpo: tambor abierto con celosias y columnas rojas.
	var up_y: float = top + 5.15
	pb.bx("madera", px, up_y, pz, 5.6, 0.24, 4.0, WOOD_D)
	for sx in [-2.5, 2.5]:
		for sz in [-1.7, 0.0, 1.7]:
			pb.cyb("madera", px + sx, up_y + 0.12, pz + sz, 0.14, 1.9, RED, 8)
	for sz in [-1.7, 1.7]:
		pb.cyb("madera", px, up_y + 0.12, pz + sz, 0.14, 1.9, RED, 8)
	for sz in [-1.7, 1.7]:
		pb.bx("madera", px, up_y + 2.02, pz + sz, 5.2, 0.18, 0.22, WOOD_D)
		pb.bx("madera", px, up_y + 2.02, pz + sz, 5.34, 0.07, 0.28, GOLD)
	for sx in [-2.5, 2.5]:
		pb.bx("madera", px + sx, up_y + 2.02, pz, 0.22, 0.18, 3.6, WOOD_D)
	for sz in [-1.7, 1.7]:
		for k in 2:
			var wx: float = px - 1.25 + float(k) * 2.5
			var wcat: String = "emisiva" if k == 0 else "celosia"
			var wcol: Color = GLOW if k == 0 else PAPER
			pb.bx("madera", wx, up_y + 1.15, pz + sz, 1.28, 1.06, 0.1, WOOD_D)
			pb.bx(wcat, wx, up_y + 1.15, pz + sz, 1.04, 0.84, 0.14, wcol)
			pb.bx("madera", wx, up_y + 1.15, pz + sz, 0.06, 0.84, 0.17, WOOD_D)
			pb.bx("madera", wx, up_y + 1.15, pz + sz, 1.04, 0.06, 0.17, WOOD_D)
	pb.roof_hip(px, up_y + 2.15, pz, 8.8, 6.8, 1.75, 0.6, TILE, TILE_D)
	pb.cyb("madera", px, up_y + 3.98, pz, 0.2, 0.28, GOLD, 8)
	pb.cyb("madera", px, up_y + 4.26, pz, 0.11, 0.42, GOLD, 8)
	pb.bb("teja", px, up_y + 4.1, pz, 0.64, 0.12, 0.64, TILE_D, Vector3(0, PI * 0.25, 0))


static func arco(pb, x: float, y: float, z: float) -> void:
	# Paifang de 7.6 m de luz sobre la Calle Mayor, en el borde norte de la plaza.
	for sx in [-1.0, 1.0]:
		var px: float = x + sx * 3.8
		pb.bb("piedra", px, y, z, 0.78, 0.55, 0.78, STONE)
		pb.bb("piedra", px, y + 0.55, z, 0.56, 0.22, 0.56, STONE_D)
		pb.cyb("madera", px, y + 0.77, z, 0.21, 3.55, RED, 10)
		pb.bb("piedra", px, y + 4.18, z, 0.5, 0.18, 0.5, STONE_L)
	pb.bx("madera", x, y + 3.25, z, 8.3, 0.26, 0.3, WOOD_D)
	pb.bx("madera", x, y + 3.58, z, 7.4, 0.2, 0.26, WOOD_D)
	pb.bx("madera", x, y + 3.86, z, 9.2, 0.14, 0.34, GOLD)
	pb.bx("madera", x, y + 3.25, z + 0.18, 2.2, 0.52, 0.08, Color("3c1d16"))
	pb.bx("madera", x, y + 3.25, z + 0.23, 1.85, 0.34, 0.04, ACCENT)
	pb.bx("madera", x, y + 3.54, z + 0.2, 2.36, 0.07, 0.07, GOLD)
	pb.bx("madera", x, y + 2.96, z + 0.2, 2.36, 0.07, 0.07, GOLD)
	pb.bx("teja", x, y + 4.06, z, 9.6, 0.12, 1.9, TILE)
	for sz in [-1.0, 1.0]:
		pb.bx("teja", x, y + 4.36, z + sz * 0.42, 9.8, 0.12, 1.25, TILE, Vector3(sz * 0.5, 0, 0))
	pb.bx("teja", x, y + 4.68, z, 10.1, 0.16, 0.24, TILE_D)
	for sx in [-1.0, 1.0]:
		pb.bx("teja", x + sx * 4.9, y + 4.9, z, 0.3, 0.34, 0.3, TILE_D, Vector3(0, 0, -sx * 0.6))
	for sx in [-2.1, 2.1]:
		pb.bx("madera", x + sx, y + 3.14, z + 0.3, 0.04, 0.3, 0.04, WOOD_D)
		pb.bx("farol", x + sx, y + 2.86, z + 0.32, 0.26, 0.32, 0.26, LAMP)
		pb.bx("madera", x + sx, y + 3.05, z + 0.32, 0.16, 0.05, 0.16, GOLD)
		pb.bx("madera", x + sx, y + 2.67, z + 0.32, 0.14, 0.05, 0.14, GOLD)


static func pozo(pb, x: float, y: float, z: float) -> void:
	pb.cyb("piedra", x, y, z, 0.66, 0.72, STONE, 10)
	pb.cyb("piedra", x, y + 0.72, z, 0.74, 0.12, STONE_L, 10)
	pb.cyb("agua", x, y + 0.78, z, 0.5, 0.05, Color("3b6b74"), 10)
	for sx in [-0.62, 0.62]:
		pb.cyb("madera", x + sx, y + 0.5, z, 0.08, 1.8, WOOD_D, 6)
	pb.bx("madera", x, y + 2.2, z, 1.7, 0.1, 0.1, WOOD_D)
	pb.roof_gable(x, y + 2.35, z, 2.0, 1.5, 0.5, TILE, TILE_D, true)
	pb.bx("madera", x, y + 1.65, z, 0.03, 0.9, 0.03, Color("8a7a62"))
	pb.cyb("madera", x, y + 1.2, z, 0.16, 0.26, Color("8a5a3a"), 8)


static func ting(pb, px: float, pz: float, yf: float, sc := 1.0) -> void:
	# Pabellon pequeno de jardin (ting): base de piedra, 4 columnas rojas, tejado piramidal.
	var bw: float = 4.9 * sc
	pb.bx("piedra", px, yf + 0.08, pz, bw + 0.5, 0.16, bw + 0.5, STONE_D)
	pb.bx("piedra", px, yf + 0.26, pz, bw, 0.36, bw, STONE)
	pb.bx("piedra", px, yf + 0.48, pz, bw + 0.16, 0.08, bw + 0.16, STONE_L)
	var top: float = yf + 0.52
	for sx in [-1.0, 1.0]:
		var edge: float = px + sx * bw * 0.5
		for i in 2:
			var ti: float = yf + 0.18 * float(i + 1)
			pb.bx("piedra", edge + sx * (0.35 * float(1 - i) + 0.18), (yf + ti) * 0.5, pz, 0.36, ti - yf, 1.7 * sc, STONE_L if i % 2 == 0 else STONE)
	var half: float = 1.85 * sc
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cx: float = px + sx * half
			var cz: float = pz + sz * half
			pb.bb("piedra", cx, top - 0.02, cz, 0.5 * sc, 0.18, 0.5 * sc, STONE_L)
			pb.cyb("madera", cx, top + 0.16, cz, 0.17 * sc, 2.9 * sc, RED, 10)
			pb.bb("madera", cx, top + 0.16 + 2.9 * sc, cz, 0.32 * sc, 0.14, 0.32 * sc, GOLD)
	var beam_y: float = top + 0.2 + 2.9 * sc
	for sz in [-1.0, 1.0]:
		pb.bx("madera", px, beam_y, pz + sz * half, 2.0 * half + 0.4, 0.24 * sc, 0.26 * sc, WOOD_D)
		pb.bx("madera", px, beam_y, pz + sz * half, 2.0 * half + 0.5, 0.08 * sc, 0.32 * sc, GOLD)
	for sx in [-1.0, 1.0]:
		pb.bx("madera", px + sx * half, beam_y, pz, 0.26 * sc, 0.24 * sc, 2.0 * half, WOOD_D)
		pb.bx("madera", px + sx * half, beam_y, pz, 0.32 * sc, 0.08 * sc, 2.0 * half + 0.1, GOLD)
	# Barandillas laterales y trasera; el frente sur queda abierto.
	for sx in [-1.0, 1.0]:
		pb.bx("madera", px + sx * half, top + 0.55, pz, 0.1 * sc, 0.1 * sc, 2.0 * half, WOOD_D)
		for sz in [-0.62, 0.62]:
			pb.bx("madera", px + sx * half, top + 0.28, pz + sz * half, 0.09 * sc, 0.56 * sc, 0.09 * sc, WOOD_D)
	pb.bx("madera", px, top + 0.55, pz - half, 2.0 * half, 0.1 * sc, 0.1 * sc, WOOD_D)
	for sx2 in [-0.62, 0.62]:
		pb.bx("madera", px + sx2 * half, top + 0.28, pz - half, 0.09 * sc, 0.56 * sc, 0.09 * sc, WOOD_D)
	# Banco interior y mesa baja.
	pb.bb("piedra", px, top, pz - half + 0.55 * sc, 1.8 * sc, 0.36 * sc, 0.4 * sc, STONE_L)
	pb.bb("madera", px, top, pz + 0.1, 1.1 * sc, 0.42 * sc, 0.6 * sc, WOOD_D)
	# Farolillos en las esquinas.
	for sx3 in [-1.0, 1.0]:
		for sz3 in [-1.0, 1.0]:
			var lx: float = px + sx3 * (half + 0.18 * sc)
			var lz: float = pz + sz3 * (half + 0.18 * sc)
			pb.bx("madera", lx, beam_y - 0.28 * sc, lz, 0.03, 0.36 * sc, 0.03, WOOD_D)
			pb.bx("farol", lx, beam_y - 0.6 * sc, lz, 0.24 * sc, 0.3 * sc, 0.24 * sc, LAMP)
			pb.bx("madera", lx, beam_y - 0.43 * sc, lz, 0.15 * sc, 0.05 * sc, 0.15 * sc, GOLD)
	pb.roof_hip(px, beam_y + 0.14 * sc, pz, bw + 2.3 * sc, bw + 2.3 * sc, 1.5 * sc, 0.55 * sc, TILE, TILE_D)
	pb.cyb("madera", px, beam_y + 0.14 * sc + 1.5 * sc, pz, 0.16 * sc, 0.3 * sc, GOLD, 8)
	pb.bb("teja", px, beam_y + 0.14 * sc + 1.72 * sc, pz, 0.5 * sc, 0.1 * sc, 0.5 * sc, TILE_D, Vector3(0, PI * 0.25, 0))


static func estanque(pb, x0: float, z0: float, x1: float, z1: float, y: float, rim := STONE, water_y := 0.24) -> void:
	# Estanque rectangular: borde de piedra, cama oscura y lamina de agua transparente.
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (z0 + z1) * 0.5
	var w: float = x1 - x0
	var d: float = z1 - z0
	pb.bb("piedra", cx, y, cz, w, 0.08, d, Color("3a4240"))
	for sx in [-1.0, 1.0]:
		pb.bb("piedra", cx + sx * (w * 0.5 - 0.2), y, cz, 0.42, 0.42, d, rim)
		pb.bb("piedra", cx + sx * (w * 0.5 - 0.2), y + 0.42, cz, 0.52, 0.08, d + 0.1, STONE_L)
	for sz in [-1.0, 1.0]:
		pb.bb("piedra", cx, y, cz + sz * (d * 0.5 - 0.2), w - 0.8, 0.42, 0.42, rim)
		pb.bb("piedra", cx, y + 0.42, cz + sz * (d * 0.5 - 0.2), w - 0.8, 0.08, 0.52, STONE_L)
	pb.bb("agua", cx, y + water_y, cz, w - 0.74, 0.06, d - 0.74, Color("3b7f96"))


static func roca(pb, x: float, y: float, z: float, s := 1.0, sd := 0) -> void:
	var cols := [Color("8f8c84"), Color("7c7a74"), Color("a19d92"), Color("6c6e68")]
	for i in 5:
		var a: float = float((sd * 37 + i * 53) % 360) * PI / 180.0
		var rr: float = (0.0 if i == 0 else 0.38 + 0.18 * float(i % 2)) * s
		var hh: float = (1.15 if i == 0 else 0.55 + 0.2 * float((sd + i) % 2)) * s
		var bw: float = (0.62 if i == 0 else 0.42 + 0.12 * float(i % 2)) * s
		pb.bx("piedra", x + cos(a) * rr, y + hh * 0.5, z + sin(a) * rr, bw, hh, bw * 0.86, cols[(sd + i) % cols.size()], Vector3(0.12 * float((i + sd) % 3 - 1), a, 0.1 * float((i + 1) % 2)))


static func cana(pb, x: float, y: float, z: float, h: float, sd := 0) -> void:
	var c1 := Color("6f8f4a")
	var c2 := Color("8aa85a")
	var c3 := Color("b0a060")
	for i in 4:
		var ox: float = (float((sd + i * 3) % 5) - 2.0) * 0.11
		var oz: float = (float((sd * 2 + i) % 5) - 2.0) * 0.11
		var hh: float = h * (0.78 + 0.12 * float((sd + i) % 3))
		pb.cyb("hoja", x + ox, y, z + oz, 0.028, hh, c1 if i % 2 == 0 else c2, 5)
		if i == 0:
			pb.cyb("madera", x + ox, y + hh, z + oz, 0.055, 0.26, c3, 6)
		pb.bx("hoja", x + ox + 0.1, y + hh * 0.72, z + oz, 0.34, 0.05, 0.12, c2, Vector3(0, 0.6 * float(i), 0.3))


static func nenufar(pb, x: float, y: float, z: float, r: float, flower: Color, with_flower := false, sd := 0) -> void:
	pb.cyb("hoja", x, y, z, r, 0.035, Color("4f8a52") if sd % 2 == 0 else Color("5f9a5a"), 8)
	if with_flower:
		pb.bb("muro", x + 0.04, y + 0.035, z, 0.16, 0.13, 0.16, flower)
		pb.bb("muro", x + 0.04, y + 0.16, z, 0.08, 0.08, 0.08, Color("f2e6c8"))


static func glicina(pb, x: float, y: float, z: float, sgn: float, w: float, h: float, sd := 0) -> void:
	# Glicina colgante sobre un muro orientado en z (sgn = -1 cara sur, +1 cara norte).
	var leafs: Array = [Color("4f7a48"), Color("6b9552"), Color("5d8a4e")]
	var flowers: Array = [Color("9a86d0"), Color("b49ae0"), Color("c8b4e8"), Color("8a74c8")]
	var wood := Color("5a3a28")
	pb.bx("madera", x - w * 0.42, y + h * 0.5, z + sgn * 0.06, 0.05, h, 0.05, wood)
	pb.bx("madera", x + w * 0.42, y + h * 0.5, z + sgn * 0.06, 0.05, h, 0.05, wood)
	for j in 3:
		pb.bx("madera", x, y + h * (0.28 + 0.24 * float(j)), z + sgn * 0.06, w, 0.045, 0.045, wood)
	var n: int = 4 + (sd % 2)
	for j in n:
		var t: float = float(j) / float(maxi(1, n - 1))
		var bw: float = w * (0.85 - 0.3 * t)
		pb.bx("hoja", x + 0.1 * float((sd + j) % 3 - 1) * w, y + 0.3 + t * (h - 0.7), z + sgn * 0.14, bw, h * 0.28, 0.13, leafs[(sd + j) % leafs.size()])
	for j in 3:
		var fx: float = x + (0.32 * float((sd + j) % 3) - 0.32) * w
		var fy: float = y + h * (0.86 + 0.06 * float(j % 2))
		for k in 2:
			pb.bx("hoja", fx, fy - 0.16 * float(k), z + sgn * 0.24, 0.17, 0.34, 0.16, flowers[(sd + j + k) % flowers.size()])


static func arco_pequeno(pb, x: float, y: float, z: float, width: float, along_x := true, yaw_cols := false) -> void:
	# Arco de bienvenida de 2 postes y tejadillo; along_x: la viga corre en x (cruza una calle norte-sur).
	var half: float = width * 0.5
	var px := func(s: float) -> Vector3:
		if along_x:
			return Vector3(x + s * half, y, z)
		return Vector3(x, y, z + s * half)
	var sxv: float = 1.0 if along_x else 0.0
	var szv: float = 0.0 if along_x else 1.0
	for s in [-1.0, 1.0]:
		var p: Vector3 = px.call(s)
		pb.bb("piedra", p.x, y, p.z, 0.62, 0.5, 0.62, STONE)
		pb.bb("piedra", p.x, y + 0.5, p.z, 0.46, 0.2, 0.46, STONE_D)
		pb.cyb("madera", p.x, y + 0.7, p.z, 0.17, 3.0, RED, 10)
		pb.bb("piedra", p.x, y + 3.62, p.z, 0.42, 0.16, 0.42, STONE_L)
		# Farolillo colgante
		pb.bx("madera", p.x - sxv * s * 0.32, y + 2.98, p.z - szv * s * 0.32, 0.04, 0.32, 0.04, WOOD_D)
		pb.bx("farol", p.x - sxv * s * 0.32, y + 2.72, p.z - szv * s * 0.32, 0.24, 0.3, 0.24, LAMP)
		pb.bx("madera", p.x - sxv * s * 0.32, y + 2.88, p.z - szv * s * 0.32, 0.15, 0.05, 0.15, GOLD)
	var beam_len: float = width + 0.6
	var bx_sz := Vector3(beam_len, 0.24, 0.26) if along_x else Vector3(0.26, 0.24, beam_len)
	pb.bx("madera", x, y + 3.0, z, bx_sz.x, bx_sz.y, bx_sz.z, WOOD_D)
	pb.bx("madera", x, y + 3.28, z, bx_sz.x + (0.1 if along_x else 0.0), 0.18, bx_sz.z + (0.0 if along_x else 0.1), WOOD_D)
	pb.bx("madera", x, y + 3.54, z, (beam_len + 0.5) if along_x else 0.3, 0.12, 0.3 if along_x else (beam_len + 0.5), GOLD)
	# Placa central.
	if along_x:
		pb.bx("madera", x, y + 3.0, z + 0.16, 1.3, 0.42, 0.07, Color("3c1d16"))
		pb.bx("madera", x, y + 3.0, z + 0.2, 1.05, 0.26, 0.04, ACCENT)
	else:
		pb.bx("madera", x + 0.16, y + 3.0, z, 0.07, 0.42, 1.3, Color("3c1d16"))
		pb.bx("madera", x + 0.2, y + 3.0, z, 0.04, 0.26, 1.05, ACCENT)
	# Tejadillo a dos aguas.
	if along_x:
		for sz in [-1.0, 1.0]:
			pb.bx("teja", x, y + 3.82, z + sz * 0.4, beam_len + 1.0, 0.1, 1.1, TILE, Vector3(sz * 0.48, 0, 0))
		pb.bx("teja", x, y + 4.12, z, beam_len + 1.1, 0.14, 0.22, TILE_D)
		for s2 in [-1.0, 1.0]:
			pb.bx("teja", x + s2 * (beam_len * 0.5 + 0.45), y + 4.32, z, 0.26, 0.3, 0.26, TILE_D, Vector3(0, 0, -s2 * 0.6))
	else:
		for sx in [-1.0, 1.0]:
			pb.bx("teja", x + sx * 0.4, y + 3.82, z, 1.1, 0.1, beam_len + 1.0, TILE, Vector3(0, 0, -sx * 0.48))
		pb.bx("teja", x, y + 4.12, z, 0.22, 0.14, beam_len + 1.1, TILE_D)
		for s2 in [-1.0, 1.0]:
			pb.bx("teja", x, y + 4.32, z + s2 * (beam_len * 0.5 + 0.45), 0.26, 0.3, 0.26, TILE_D, Vector3(s2 * 0.6, 0, 0))


static func puente_zigzag(pb, pts: Array, y: float, width := 1.7) -> void:
	# Puentecillo de madera en zigzag sobre un estanque; pts = [[x,z],...] a cota de agua y.
	var deck_y: float = y + 0.42
	for i in range(pts.size() - 1):
		var ax: float = float(pts[i][0])
		var az: float = float(pts[i][1])
		var bx: float = float(pts[i + 1][0])
		var bz: float = float(pts[i + 1][1])
		var dx: float = bx - ax
		var dz: float = bz - az
		var ln: float = sqrt(dx * dx + dz * dz) + 0.3
		var yaw: float = atan2(dx, dz)
		var mx: float = (ax + bx) * 0.5
		var mz: float = (az + bz) * 0.5
		var nx: float = cos(yaw)
		var nz: float = -sin(yaw)
		pb.bx("madera", mx, deck_y, mz, width, 0.12, ln, WOOD_D, Vector3(0, yaw, 0))
		pb.bx("madera", mx, deck_y + 0.04, mz, width + 0.16, 0.05, ln + 0.2, Color("9a744e"), Vector3(0, yaw, 0))
		for s in [-1.0, 1.0]:
			for k in 2:
				var t: float = 0.22 + 0.56 * float(k)
				var px: float = ax + dx * t + s * nx * (width * 0.5 - 0.06)
				var pz: float = az + dz * t + s * nz * (width * 0.5 - 0.06)
				pb.cyb("madera", px, y - 0.1, pz, 0.075, deck_y - y + 0.76, WOOD_D, 6)
				pb.bx("madera", px, deck_y + 0.72, pz, 0.11, 0.11, 0.11, GOLD)
			var rx: float = s * nx * (width * 0.5 - 0.06)
			var rz: float = s * nz * (width * 0.5 - 0.06)
			pb.bx("madera", mx + rx, deck_y + 0.62, mz + rz, 0.09, 0.09, ln, WOOD_D, Vector3(0, yaw, 0))


static func parterre(pb, x0: float, z0: float, x1: float, z1: float, y: float, kind: int) -> void:
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (z0 + z1) * 0.5
	var w: float = x1 - x0
	var d: float = z1 - z0
	pb.bb("piedra", cx, y, cz, w, 0.18, d, STONE_D)
	pb.bb("muro", cx, y + 0.18, cz, w - 0.24, 0.1, d - 0.24, Color("4f3f2e"))
	var along_x: bool = w >= d
	var length: float = w if along_x else d
	var n: int = maxi(2, int(length / 1.2))
	var fcol_a := Color("c9a6e0")
	var fcol_b := Color("e6d2f0")
	if kind == 1:
		fcol_a = Color("e0a5b8")
		fcol_b = Color("f2c8d4")
	elif kind == 2:
		fcol_a = Color("d94a3a")
		fcol_b = Color("e0b84a")
	elif kind == 3:
		fcol_a = Color("e8e4d8")
		fcol_b = Color("8fa8e0")
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		var px: float = lerpf(x0 + 0.35, x1 - 0.35, t) if along_x else cx
		var pz: float = cz if along_x else lerpf(z0 + 0.35, z1 - 0.35, t)
		var leaf_col: Color = LEAF if (i + kind) % 2 == 0 else LEAF2
		pb.bb("hoja", px, y + 0.28, pz, 0.42, 0.36, 0.42, leaf_col)
		pb.bb("muro", px + 0.05, y + 0.56, pz + 0.03, 0.22, 0.18, 0.22, fcol_a if i % 2 == 0 else fcol_b)
		if i % 2 == 0:
			pb.bb("muro", px - 0.1, y + 0.64, pz - 0.05, 0.15, 0.14, 0.15, fcol_b)
	if kind == 1 or kind == 3:
		for i in 3:
			var bx0: float = lerpf(x0 + 0.3, x1 - 0.3, 0.2 + 0.3 * float(i)) if along_x else cx + (float(i) - 1.0) * 0.32
			var bz0: float = cz + (float(i) - 1.0) * 0.24 if along_x else lerpf(z0 + 0.3, z1 - 0.3, 0.25 + 0.25 * float(i))
			pb.cyb("hoja", bx0, y + 0.26, bz0, 0.045, 2.0 + 0.25 * float(i % 2), Color("8c9a4c"), 6)
			pb.bb("hoja", bx0 + 0.08, y + 1.8, bz0, 0.42, 0.16, 0.26, LEAF, Vector3(0, 0.4 * float(i), 0.15))
