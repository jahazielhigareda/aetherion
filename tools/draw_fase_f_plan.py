# -*- coding: utf-8 -*-
"""Fase F: plano de planta y perfil de alturas reales desde game/city_meta.json."""
import json
from PIL import Image, ImageDraw, ImageFont

META = json.load(open("game/city_meta.json", encoding="utf-8"))
OUT = "docs/valdoria_faseF_plano.png"
OUT2 = "docs/valdoria_faseF_perfil.png"


def F(sz):
    return ImageFont.load_default(size=sz)


def hx(h, fallback=(138, 125, 100)):
    h = h.strip().lstrip("#")
    if len(h) == 6:
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    return fallback


def text_box(d, xy, text, font, fill, bg=(255, 255, 255, 220), pad=4, anchor="la"):
    b = d.multiline_textbbox(xy, text, font=font, anchor=anchor, align="center", spacing=2)
    if bg is not None:
        d.rounded_rectangle((b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad), radius=4, fill=bg)
    d.multiline_text(xy, text, font=font, fill=fill, anchor=anchor, align="center", spacing=2)


def draw_plan():
    mm = META["fase_e"]["minimap"]
    W, H = 1960, 1900
    img = Image.new("RGB", (W, H), (247, 243, 233))
    d = ImageDraw.Draw(img, "RGBA")
    s = 4.25
    ox, oy = 100, 170

    def P(x, z):
        return (ox + (x + 150.0) * s, oy + (z + 286.0) * s)

    def R(x0, z0, x1, z1, **kw):
        a = P(x0, z0)
        b = P(x1, z1)
        d.rectangle((min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])), **kw)

    def T(x, z, t, font, fill=(30, 30, 35), bg=(255, 252, 244, 215), anchor="mm", pad=3):
        text_box(d, P(x, z), t, font, fill, bg, pad, anchor)

    d.text((60, 40), "VALDORIA  /  FASE F  /  PLANO DE PLANTA REAL (300 x 300 m)", font=F(40), fill=(25, 25, 30))
    d.text((60, 92), "Semilla %d. 100 bloques, 250 casas, 8 barrios y casco antiguo preservado. Datos: game/city_meta.json (generado por bash tools/city_gen.sh)." % int(META["seed"]), font=F(19), fill=(80, 75, 70))

    # Campos del sur y marco de la ciudad
    R(-150, 14, 150, 70, fill=(226, 231, 205, 255))
    T(55, 43, "CAMPOS DEL SUR (exterior preservado)", F(20), (70, 85, 55))
    R(-150, -286, 150, 14, fill=(250, 247, 240, 255), outline=(45, 40, 35, 255), width=4)
    base = META["budgets"].get("draw_calls_avg", 900)
    # Barrios con el color de la paleta de cada distrito.
    for dist in mm["districts"]:
        col = hx(dist.get("color", "#b0a590"))
        pale = tuple(min(255, int(c * 0.45 + 255 * 0.55)) for c in col)
        for rc in dist.get("rects", []):
            R(rc[0], rc[1], rc[2], rc[3], fill=pale + (255,))
    # Lotes de las 250 casas (huellas reales).
    for lot in META.get("lots", []):
        rc = lot.get("rect", [])
        if len(rc) == 4:
            R(rc[0] + 0.4, rc[1] + 0.4, rc[2] - 0.4, rc[3] - 0.4, fill=(92, 78, 64, 70), outline=(72, 60, 48, 150), width=1)
    # Casco preservado.
    pr = META.get("preserved", {}).get("rect", [-14, -25, 14, 14])
    R(pr[0], pr[1], pr[2], pr[3], fill=(244, 222, 164, 200), outline=(120, 92, 45, 255), width=2)
    # Calles, plazas y canal.
    for st in mm.get("streets", []):
        R(st["x0"], st["z0"], st["x1"], st["z1"], fill=hx(st.get("color", "#9a958b")) + (235,))
    for pz in mm.get("plazas", []):
        R(pz["x0"], pz["z0"], pz["x1"], pz["z1"], fill=hx(pz.get("color", "#d9c59a")) + (255,), outline=(110, 92, 68, 255), width=2)
    canal = mm.get("canal", {})
    if "x0" in canal:
        R(canal["x0"], canal["z0"], canal["x1"], canal["z1"], fill=(105, 168, 210, 255), outline=(50, 105, 150, 255), width=2)
    for br in mm.get("bridges", []):
        bh = float(br.get("width", 4.0)) * 0.5
        R(br["x"] - bh, br["z0"], br["x"] + bh, br["z1"], fill=(226, 204, 164, 255), outline=(90, 70, 50, 255), width=2)
    # Muros perimetrales y puertas.
    for a, b in [((-150, 14), (-4, 14)), ((4, 14), (150, 14)), ((-150, -286), (150, -286)), ((-150, -286), (-150, 14)), ((150, -286), (150, 14))]:
        pa, pb = P(*a), P(*b)
        d.line((pa[0], pa[1], pb[0], pb[1]), fill=(50, 42, 36, 255), width=6)
    for gt in mm.get("gates", []):
        c = P(gt["x"], gt["z"])
        r = 11
        d.polygon([(c[0], c[1] - r), (c[0] + r, c[1]), (c[0], c[1] + r), (c[0] - r, c[1])], fill=(245, 194, 108, 255), outline=(60, 35, 10, 255))
    # 25 casas visitables y 11 apariciones nuevas.
    for v in mm.get("visitable", []):
        c = P(v["pos"][0], v["pos"][1])
        col = (212, 160, 55, 255) if v.get("kind") == "servicio" else (250, 242, 220, 255)
        d.ellipse((c[0] - 6, c[1] - 6, c[0] + 6, c[1] + 6), fill=col, outline=(40, 30, 18, 255), width=2)
    for i, sp in enumerate(mm.get("spawns", [])):
        c = P(sp["pos"][0], sp["pos"][1])
        d.rectangle((c[0] - 5, c[1] - 5, c[0] + 5, c[1] + 5), fill=(108, 224, 228, 255), outline=(15, 50, 55, 255), width=2)
    # Etiquetas de barrios (centros aproximados).
    labels = [
        (-96, -5, "PUERTA SUR (oeste)\n30 casas · 1,0 m", (92, 38, 28)),
        (96, -5, "PUERTA SUR (este)\n30 casas · 1,0 m", (92, 38, 28)),
        (-34, -16.5, "BARRIO VIEJO oeste\n10 casas · 1,0 m", (72, 48, 30)),
        (34, -16.5, "BARRIO VIEJO este\n10 casas · 1,0 m", (72, 48, 30)),
        (0, 3, "PLAZA DE ALBA\ncasco preservado", (105, 68, 25)),
        (-105, -44, "RIBERA\n30 casas · 0 m", (20, 78, 58)),
        (105, -44, "RIBERA\n30 casas · 0 m", (20, 78, 58)),
        (-100, -64, "MERCADO\n40 casas · 3,6 m", (102, 52, 20)),
        (100, -64, "MERCADO\n40 casas · 3,6 m", (102, 52, 20)),
        (-98, -92, "OFICIOS\n20 casas · 4,6 m", (28, 65, 88)),
        (98, -92, "OFICIOS\n20 casas · 4,6 m", (28, 65, 88)),
        (0, -111, "OFICIOS · 20 casas", (28, 65, 88)),
        (0, -126, "PLAZA DE LAS CAMPANAS\n50 casas · 7,6 / 9,2 m", (58, 42, 92)),
        (-141, -126, "MURALLAS\nOESTE\n10 casas", (55, 48, 40)),
        (141, -126, "MURALLAS\nESTE\n10 casas", (55, 48, 40)),
        (-72, -204, "COLINA ALTA\n20 casas · 12,5 / 15 / 18 m", (92, 62, 22)),
        (72, -204, "COLINA ALTA", (92, 62, 22)),
        (0, -277, "PLAZA DE LA COLINA\n18 m", (92, 62, 22)),
    ]
    for x, z, txt, col in labels:
        T(x, z, txt, F(16), col, (255, 250, 238, 220), pad=2)
    T(112, -33, "CANAL · 8 m · 5 puentes", F(15), (20, 60, 105), (235, 245, 255, 228), pad=2)
    T(0, -291, "PUERTA NORTE (18 m)", F(13), (45, 35, 28), (255, 250, 235, 228), pad=2)
    T(-153, -78, "P. OESTE", F(12), (45, 35, 28), (255, 250, 235, 228), anchor="rm", pad=2)
    T(153, -78, "P. ESTE", F(12), (45, 35, 28), (255, 250, 235, 228), anchor="lm", pad=2)

    # Escala grafica
    x0, y0 = ox, oy + (70 + 286) * s + 44
    for i in range(3):
        d.rectangle((x0 + i * 100 * s, y0, x0 + (i + 1) * 100 * s, y0 + 10), fill=(40, 35, 30) if i % 2 == 0 else (245, 240, 230), outline=(40, 35, 30))
    for i, lab in enumerate(("0", "100", "200", "300 m")):
        d.text((x0 + i * 100 * s, y0 + 16), lab, font=F(16), fill=(40, 35, 30), anchor="ma")

    # Leyenda
    lx, ly = 1510, 206
    d.rounded_rectangle((lx - 20, ly - 20, W - 40, ly + 820), radius=10, fill=(255, 252, 244, 238), outline=(150, 140, 125, 255), width=2)
    d.text((lx, ly - 8), "LEYENDA", font=F(24), fill=(35, 30, 25))
    yy = ly + 34
    for dist in mm["districts"]:
        col = hx(dist.get("color", "#b0a590"))
        pale = tuple(min(255, int(c * 0.45 + 255 * 0.55)) for c in col)
        d.rectangle((lx, yy, lx + 26, yy + 20), fill=pale, outline=(80, 70, 55))
        d.text((lx + 36, yy + 1), dist.get("name", dist.get("id", "")), font=F(17), fill=(35, 30, 25))
        yy += 30
    items = [
        ((244, 222, 164), "Casco antiguo preservado"),
        ((92, 78, 64), "Huellas de las 250 casas"),
        ((105, 168, 210), "Canal (5 puentes)"),
        ((245, 194, 108), "Portales (N, E, O)"),
    ]
    for col, lab in items:
        d.rectangle((lx, yy, lx + 26, yy + 20), fill=col, outline=(80, 70, 55))
        d.text((lx + 36, yy + 1), lab, font=F(17), fill=(35, 30, 25))
        yy += 30
    d.ellipse((lx + 2, yy, lx + 24, yy + 22), fill=(212, 160, 55), outline=(40, 30, 18), width=2)
    d.text((lx + 36, yy + 1), "Casa visitable de servicio (11)", font=F(17), fill=(35, 30, 25))
    yy += 30
    d.ellipse((lx + 2, yy, lx + 24, yy + 22), fill=(250, 242, 220), outline=(40, 30, 18), width=2)
    d.text((lx + 36, yy + 1), "Casa visitable de vecino (14)", font=F(17), fill=(35, 30, 25))
    yy += 30
    d.rectangle((lx + 5, yy + 3, lx + 21, yy + 19), fill=(108, 224, 228), outline=(15, 50, 55), width=2)
    d.text((lx + 36, yy + 1), "Aparicion nueva (11)", font=F(17), fill=(35, 30, 25))
    yy += 40
    d.text((lx, yy), "DATOS DEL MANIFIESTO", font=F(19), fill=(40, 34, 28))
    lines = [
        "Semilla: %d" % int(META["seed"]),
        "Manifiesto: %s..." % str(META["manifest_sha256"])[:16],
        "Bloques: 100 (32 x 32 m)",
        "Lotes/casas: 250 (5 tipos x 10 variantes)",
        "Suelos: 299 · Solidos: 432 · Suelos pisables: 250",
        "Puentes: 5 · Escaleras/rampas: 39",
        "Arboles: 327 · Macetas: 869",
        "Faroles nuevos: 14 · Visibles maximo: 16",
        "Presupuesto dc a pie: media <= %d, pico <= 1400" % int(base),
        "Presupuesto dc aereo: <= 1800",
        "Regenerar: bash tools/city_gen.sh",
    ]
    for i, ln in enumerate(lines):
        d.text((lx, yy + 30 + i * 25), ln, font=F(15), fill=(55, 48, 40))

    # Norte
    nx, ny = W - 90, 140
    d.polygon([(nx, ny - 55), (nx - 20, ny + 10), (nx, ny - 2), (nx + 20, ny + 10)], fill=(40, 35, 30))
    d.text((nx, ny + 22), "N", font=F(28), fill=(40, 35, 30), anchor="ma")
    d.text((60, H - 58), "Datos reales del manifiesto: 30+20+30+40+40+50+20+20 = 250 casas. Suelo: Ribera 0 m / Mercado 3,6 m / Oficios 4,6 m / Campanas 7,6-9,2 m / Colina 12,5-18 m.", font=F(17), fill=(65, 58, 50))
    img.save(OUT)
    print("guardado", OUT, img.size)


def floor_y_at(x, z):
    for f in META["terrain"]["floors"]:
        if f.get("type", "land") != "land":
            continue
        x0, x1 = min(f["x"], f["X"]), max(f["x"], f["X"])
        z0, z1 = min(f["z"], f["Z"]), max(f["z"], f["Z"])
        if x0 - 0.01 <= x <= x1 + 0.01 and z0 - 0.01 <= z <= z1 + 0.01:
            return float(f.get("y", 0.0))
    return None


def draw_profile():
    W, H = 1960, 980
    img = Image.new("RGB", (W, H), (247, 243, 233))
    d = ImageDraw.Draw(img, "RGBA")
    sl = -20.0
    d.text((60, 34), "VALDORIA  /  FASE F  /  PERFIL DE ALTURAS REAL (corte por x = -20 m)", font=F(38), fill=(25, 25, 30))
    d.text((60, 84), "De sur (izquierda, Puerta Sur) a norte (derecha, Colina alta). Corte por el eje de casas x = -20 m; cotas reales de game/city_meta.json.", font=F(18), fill=(80, 75, 70))
    mx0, mx1 = 120, 1500

    def X(z):
        return mx0 + (14.0 - z) / 300.0 * (mx1 - mx0)

    y0 = 740.0
    sy = 24.0

    def Y(h):
        return y0 - h * sy

    layers = [
        (0.0, 3.6, (174, 214, 196, 60), "RIBERA  /  0 m"),
        (3.6, 7.6, (238, 196, 150, 60), "CIUDAD BAJA  /  3,6-4,6 m"),
        (7.6, 12.5, (213, 205, 226, 65), "CIUDAD MEDIA  /  7,6-9,2 m"),
        (12.5, 18.0, (232, 211, 166, 85), "COLINA ALTA  /  12,5-18 m"),
    ]
    for h0, h1, col, lab in layers:
        d.rectangle((mx0, Y(h1), mx1, Y(h0)), fill=col)
        d.text((mx1 + 14, (Y(h0) + Y(h1)) / 2), lab, font=F(17), fill=(70, 62, 52), anchor="lm")
        d.line((mx0, Y(h0), mx1, Y(h0)), fill=(130, 120, 105, 150), width=1)
    canal = META["terrain"]["canal"]
    d.rectangle((X(canal["z1"]), Y(canal.get("water_y", -1.1) + 1.3), X(canal["z0"]), Y(canal.get("water_y", -1.1))), fill=(116, 176, 216, 255))
    # Perfil del terreno muestreado cada 1.0 m en x = sl.
    pts = []
    z = 14.0
    last = 1.0
    while z >= -286.0:
        fy = floor_y_at(sl, z)
        if fy is None:
            if canal["z0"] - 0.01 <= z <= canal["z1"] + 0.01:
                fy = float(canal.get("bed_y", -1.6))
            else:
                fy = last
        last = fy
        pts.append((X(z), Y(fy)))
        z -= 1.0
    pts.append((X(-286.0), Y(last)))
    poly = [(X(14.0), Y(-1.6))] + pts + [(X(-286.0), Y(-1.6))]
    d.polygon(poly, fill=(198, 184, 162, 255))
    d.line(pts, fill=(58, 48, 40, 255), width=5, joint="curve")
    # Casas reales que cruzan x = sl.
    shown = 0
    for lot in META.get("lots", []):
        rc = lot.get("rect", [])
        if len(rc) != 4:
            continue
        if not (rc[0] <= sl <= rc[2]):
            continue
        z0, z1 = rc[1], rc[3]
        base = float(lot.get("floor_y", 0.0))
        h = 5.0 + (0.8 if lot.get("type", 1.0) == 4 else 0.0)
        x0, x1 = X(z1) - 8, X(z0) + 8
        if x1 - x0 < 14:
            mid = (X(z1) + X(z0)) * 0.5
            x0, x1 = mid - 10, mid + 10
        yb, yt = Y(base), Y(base + h)
        d.rectangle((x0, yt, x1, yb), fill=(246, 238, 222), outline=(90, 80, 70), width=2)
        wlen = x1 - x0
        d.rectangle((x0 + wlen * 0.25, Y(base + h * 0.72), x0 + wlen * 0.43, Y(base + h * 0.38)), fill=(245, 200, 110), outline=(80, 60, 40))
        d.rectangle((x0 + wlen * 0.57, Y(base + h * 0.72), x0 + wlen * 0.75, Y(base + h * 0.38)), fill=(245, 200, 110), outline=(80, 60, 40))
        d.polygon([(x0 - 8, yt + 2), ((x0 + x1) / 2, yt - 20), (x1 + 8, yt + 2)], fill=(84, 72, 68), outline=(45, 45, 50))
        d.text(((x0 + x1) / 2, yt - 26), lot.get("district", ""), font=F(10), fill=(90, 80, 70), anchor="mb")
        shown += 1
    # Puente Mayor sobre el canal y campanario preservado.
    bx0, bx1 = X(canal["z1"]), X(canal["z0"])
    d.arc((bx0 - 6, Y(0.0) - 8, bx1 + 6, Y(-1.8) + 8), 180, 360, fill=(140, 110, 78), width=5)
    x0, x1 = X(-19), X(-24)
    d.rectangle((x0, Y(12), x1, Y(1.8)), fill=(228, 214, 190), outline=(80, 60, 45), width=3)
    d.polygon([(x0 - 16, Y(12)), ((x0 + x1) / 2, Y(14.5)), (x1 + 16, Y(12))], fill=(64, 74, 88), outline=(40, 45, 55))
    d.text(((x0 + x1) / 2, Y(14.5) - 8), "Campanario (12 m)", font=F(15), fill=(60, 44, 30), anchor="mb")
    labels = [
        (14, "Puerta Sur\n1,0 m", 0), (-2, "Casco antiguo\n0 / 1,8 m", 1), (-33, "Canal\ny puente", 1),
        (-48, "Ribera\n0 m", 0), (-75, "Mercado\n3,6 m", 0), (-104, "Oficios\n4,6 m", 1),
        (-136, "Campanas\n7,6 m", 0), (-173, "Campanas\n9,2 m", 0), (-214, "Colina T1\n12,5 m", 0),
        (-243, "Colina T2\n15 m", 0), (-274, "Colina T3\n18 m", 0),
    ]
    row_y = [24, 62, 100]
    for zz, lab, row in labels:
        xx = X(zz)
        d.line((xx, Y(0) + 4, xx, Y(0) + 16), fill=(90, 80, 70), width=1)
        anchor = "ma"
        if zz == 14:
            anchor = "la"
        elif zz == -274:
            anchor = "ra"
        d.text((xx, Y(0) + row_y[row]), lab, font=F(15), fill=(55, 48, 40), anchor=anchor, align="center")
    d.line((mx0, y0, mx1, y0), fill=(60, 52, 44), width=2)
    d.text((mx0, y0 + 140), "SUR (z = +14)", font=F(16), fill=(60, 52, 44), anchor="la")
    d.text((mx1, y0 + 140), "NORTE (z = -286)", font=F(16), fill=(60, 52, 44), anchor="ra")
    d.rectangle((132, 128, 780, 396), fill=(255, 252, 244, 238), outline=(150, 140, 125), width=2)
    d.text((148, 140), "COTAS REALES DEL MANIFIESTO (game/city_meta.json)", font=F(18), fill=(40, 34, 28))
    lines = [
        "Ribera: 0 m (casco antiguo preservado: 0 y 1,8 m)",
        "Ciudad baja: Mercado 3,6 m / Oficios 4,6 m",
        "Ciudad media: Campanas 7,6 m y 9,2 m",
        "Colina alta: 12,5 / 15,0 / 18,0 m",
        "Campanario preservado: base 1,8 m / cumbre 12 m",
        "Muros de contencion: 47 · escaleras y rampas: 39",
        "Corte x = %.0f m: %d casas del manifiesto dibujadas" % (sl, shown),
    ]
    for i, ln in enumerate(lines):
        d.text((148, 174 + i * 26), ln, font=F(15), fill=(55, 48, 40))
    img.save(OUT2)
    print("guardado", OUT2, img.size, "casas", shown)


if __name__ == "__main__":
    draw_plan()
    draw_profile()
