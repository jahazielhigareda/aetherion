"""Genera texturas pixel-art para el HUD temático (marcos, cinta, barras e iconos).

Salida: game/assets/ui/*.png y docs/ui_preview.png
"""
from PIL import Image, ImageDraw
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "game", "assets", "ui")
DOCS = os.path.join(ROOT, "docs")
os.makedirs(OUT, exist_ok=True)

OUTLINE = (9, 12, 19, 255)
DEEP = (14, 21, 33, 255)
DEEP2 = (18, 28, 43, 255)
DEEP3 = (27, 41, 61, 255)
DEEP4 = (42, 62, 90, 255)
GOLD_D = (118, 82, 40, 255)
GOLD = (202, 156, 82, 255)
GOLD_L = (244, 214, 150, 255)
GOLD_XL = (255, 242, 206, 255)
RUBY_D = (104, 22, 36, 255)
RUBY = (198, 52, 62, 255)
RUBY_L = (250, 120, 102, 255)
TEAL_D = (24, 92, 104, 255)
TEAL = (62, 176, 184, 255)
TEAL_L = (156, 232, 236, 255)
CRIM_D = (70, 22, 32, 255)
CRIM = (110, 36, 48, 255)
CRIM_L = (150, 56, 64, 255)
CREAM = (242, 230, 200, 255)


def px(im, x, y, col):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def diamond(im, cx, cy, r, col):
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if abs(dx) + abs(dy) <= r:
                px(im, cx + dx, cy + dy, col)


def hline(im, x0, x1, y, col):
    for x in range(x0, x1 + 1):
        px(im, x, y, col)


def vline(im, x, y0, y1, col):
    for y in range(y0, y1 + 1):
        px(im, x, y, col)


def add_outline(im, col=OUTLINE):
    w, h = im.size
    src = im.copy()
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 0:
                    im.putpixel((x, y), col)
                    break


# ---------- marco principal (9-slice, márgenes 24) ----------

def make_frame():
    S = 64
    im = Image.new("RGBA", (S, S), DEEP)
    for y in range(S):
        for x in range(S):
            ds = [(y, "t"), (x, "l"), (S - 1 - y, "b"), (S - 1 - x, "r")]
            d, side = min(ds)
            light_side = side in ("t", "l")
            if d == 0:
                c = OUTLINE
            elif d == 1:
                c = GOLD_L if light_side else GOLD
            elif d == 2:
                c = GOLD
            elif d == 3:
                c = GOLD_D
            elif d == 4:
                c = OUTLINE
            elif d == 5:
                c = DEEP4 if light_side else DEEP
            elif d == 6:
                c = DEEP3
            elif d == 7:
                c = DEEP3
            elif d == 8:
                c = DEEP2
            elif d == 9:
                c = DEEP2
            else:
                # relleno con grano sutil y repetible en el centro
                tx, ty = x % 16, y % 16
                pat = (tx * 5 + ty * 11 + (tx // 4) * 3) % 23
                c = DEEP if pat in (0, 7, 15) else (DEEP3 if pat == 11 else DEEP2)
            im.putpixel((x, y), c)

    # remaches en los bordes (centro de cada tira de 16 px)
    for cx, cy in ((32, 8), (32, 55), (8, 32), (55, 32)):
        diamond(im, cx, cy, 2, OUTLINE)
        diamond(im, cx, cy, 1, GOLD)
        px(im, cx - 0, cy - 1, GOLD_XL)
    # remaches extra en las esquinas de la tira
    for cx, cy in ((24, 8), (40, 8), (24, 55), (40, 55), (8, 24), (8, 40), (55, 24), (55, 40)):
        diamond(im, cx, cy, 1, GOLD_D)
        px(im, cx, cy, GOLD)

    # esquina ornamentada 24x24 (superior izquierda) y sus simetrías
    corner = Image.new("RGBA", (24, 24), (0, 0, 0, 0))

    def cpx(x, y, col):
        if 0 <= x < 24 and 0 <= y < 24:
            corner.putpixel((x, y), col)

    def cdia(cx, cy, r, col):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if abs(dx) + abs(dy) <= r:
                    cpx(cx + dx, cy + dy, col)

    # jefe de esquina con gema
    cx, cy = 8, 8
    cdia(cx, cy, 6, OUTLINE)
    cdia(cx, cy, 5, GOLD_D)
    cdia(cx, cy, 4, GOLD)
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            if abs(dx) + abs(dy) <= 4:
                if dx + dy <= -3:
                    cpx(cx + dx, cy + dy, GOLD_XL)
                elif dx + dy <= -1:
                    cpx(cx + dx, cy + dy, GOLD_L)
    cdia(cx, cy, 3, OUTLINE)
    cdia(cx, cy, 2, TEAL_D)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            if abs(dx) + abs(dy) <= 2:
                s = dx + dy
                cpx(cx + dx, cy + dy, TEAL_L if s <= -1 else (TEAL if s <= 1 else TEAL_D))
    cpx(cx - 1, cy - 1, GOLD_XL)

    # volutas doradas hacia el interior (hoja diagonal y ganchos)
    leaf = [(12, 12), (13, 12), (12, 13), (13, 13), (14, 13), (13, 14), (14, 14), (15, 14),
            (14, 15), (15, 15), (16, 15), (15, 16), (16, 16), (17, 16), (16, 17), (17, 17)]
    for (x, y) in leaf:
        cpx(x, y, GOLD)
    cpx(13, 12, GOLD_L)
    cpx(14, 13, GOLD_L)
    cpx(15, 14, GOLD_L)
    cpx(16, 15, GOLD_L)
    cpx(17, 17, GOLD_XL)
    # contorno oscuro de la hoja por el lado superior derecho
    for (x, y) in [(14, 12), (15, 13), (16, 14), (17, 15), (18, 16), (17, 18), (18, 17), (16, 18), (15, 17), (14, 16), (13, 15), (12, 14)]:
        cpx(x, y, OUTLINE)
    # ganchos: uno hacia la derecha y otro hacia abajo
    for i in range(4):
        cpx(15 + i, 8, GOLD)
        cpx(8, 15 + i, GOLD)
    cpx(19, 9, GOLD_L)
    cpx(19, 10, GOLD)
    cpx(18, 10, GOLD)
    cpx(9, 19, GOLD_L)
    cpx(10, 19, GOLD)
    cpx(10, 18, GOLD)
    for i in range(4):
        cpx(14 + i, 7, OUTLINE)
        cpx(7, 14 + i, OUTLINE)
    cpx(20, 8, OUTLINE)
    cpx(20, 11, OUTLINE)
    cpx(19, 11, OUTLINE)
    cpx(8, 20, OUTLINE)
    cpx(11, 20, OUTLINE)
    cpx(11, 19, OUTLINE)
    cpx(18, 12, GOLD_XL)
    cpx(12, 18, GOLD_XL)

    for i in range(4):
        c = corner
        if i & 1:
            c = c.transpose(Image.FLIP_LEFT_RIGHT)
        if i & 2:
            c = c.transpose(Image.FLIP_TOP_BOTTOM)
        im.alpha_composite(c, (0 if i in (0, 2) else S - 24, 0 if i in (0, 1) else S - 24))
    im.save(os.path.join(OUT, "frame.png"))


# ---------- cinta de título (9-slice, márgenes 14/10) ----------

def make_ribbon():
    W, H = 64, 24
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # colas detrás
    for tx0 in (0, 51):
        for y in range(3, 24):
            for x in range(tx0, tx0 + 13):
                if y == 23:
                    c = OUTLINE
                elif y == 22:
                    c = GOLD_D
                elif y == 3:
                    c = OUTLINE
                else:
                    c = CRIM_D
                im.putpixel((x, y), c)
    # muescas en V de las colas
    for y in range(8, 20):
        cut = max(0, 5 - abs(y - 13))
        for x in range(0, cut):
            im.putpixel((x, y), (0, 0, 0, 0))
            im.putpixel((W - 1 - x, y), (0, 0, 0, 0))

    # cuerpo
    bx0, bx1, by0, by1 = 7, 56, 0, 22
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            if y in (0, 22) or x in (bx0, bx1):
                c = OUTLINE
            elif y in (1, 21):
                c = GOLD_L if y == 1 else GOLD_D
            elif y in (2, 20):
                c = GOLD
            elif y == 3:
                c = RUBY_D
            elif y in (19,):
                c = CRIM_D
            else:
                c = CRIM if ((x % 8) < 4) else (98, 31, 43, 255)
                if y == 4:
                    c = CRIM_L
                if x in (bx0 + 1, bx1 - 1):
                    c = CRIM_D
            im.putpixel((x, y), c)
    # remache en las puntas del cuerpo
    for cx in (bx0 + 2, bx1 - 2):
        diamond(im, cx, 12, 1, GOLD_D)
        px(im, cx, 12, GOLD_XL)
    im.save(os.path.join(OUT, "ribbon.png"))


# ---------- barras (fondo 24x22 y relleno 16x12) ----------

def make_bars():
    W, H = 24, 22
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            xl = x < 7
            xr = x >= W - 7
            yt = y < 9
            yb = y >= H - 9
            if y in (0, H - 1) or x in (0, W - 1):
                c = OUTLINE
            elif y == 1 or x == 1:
                c = GOLD_D
            elif y == 2 or x == 2:
                c = GOLD
            elif y == 3 or x == 3:
                c = OUTLINE
            elif y in (4, 5):
                c = (7, 11, 19, 255)
            elif y == H - 4 or x == W - 4:
                c = OUTLINE
            elif y == H - 3 or x == W - 3:
                c = GOLD
            elif y == H - 2 or x == W - 2:
                c = GOLD_D
            else:
                c = (10, 15, 25, 255)
                if xl and (x == 5 or x == 6):
                    c = (8, 12, 20, 255) if x == 6 else (32, 48, 70, 255)
                if xr and (x == W - 6 or x == W - 7):
                    c = (8, 12, 20, 255) if x == W - 6 else (32, 48, 70, 255)
            im.putpixel((x, y), c)
    # brillo de esquinas metálicas
    for cx, cy in ((5, 5), (W - 6, 5), (5, H - 6), (W - 6, H - 6)):
        px(im, cx, cy, GOLD_L)
    im.save(os.path.join(OUT, "bar_bg.png"))

    W, H = 16, 12
    fill = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rows = [(255, 150, 122, 255), (238, 92, 88, 255), (232, 76, 82, 255), (216, 60, 70, 255),
            (204, 52, 62, 255), (198, 46, 58, 255), (188, 42, 54, 255), (176, 38, 50, 255),
            (162, 34, 46, 255), (146, 30, 42, 255), (128, 26, 38, 255), (104, 20, 32, 255)]
    for y in range(H):
        for x in range(W):
            c = rows[y]
            if x == 0 or x == W - 1:
                c = (min(255, c[0] + 14), min(255, c[1] + 14), min(255, c[2] + 14), 255) if x == 0 else (max(0, c[0] - 26), max(0, c[1] - 14), max(0, c[2] - 16), 255)
            elif x in (7, 8) and 1 <= y <= 9:
                c = (min(255, c[0] + 16), min(255, c[1] + 16), min(255, c[2] + 16), 255)
            fill.putpixel((x, y), c)
    fill.save(os.path.join(OUT, "bar_fill.png"))


# ---------- iconos 16x16 ----------

def save_icon(im, name):
    add_outline(im)
    im.save(os.path.join(OUT, name + ".png"))


def icon_from_rows(rows, pal):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        assert len(row) == 16, (len(row), row)
        for x, ch in enumerate(row):
            if ch in pal:
                im.putpixel((x, y), pal[ch])
    return im


def make_icons():
    # corazón (PV)
    rows = [
        "................",
        "................",
        "...rr....rr.....",
        "..rLLr..rLLr....",
        ".rLLLLrrLLRRr...",
        ".rLRRRRRRRRRd...",
        ".rRRRRRRRRRRd...",
        "..rRRRRRRRRd....",
        "...rRRRRRRd.....",
        "....rRRRRd......",
        ".....rRRd.......",
        "......rd........",
        "................",
        "................",
        "................",
        "................",
    ]
    pal = {"r": RUBY, "L": RUBY_L, "R": RUBY, "d": RUBY_D}
    save_icon(icon_from_rows(rows, pal), "icon_heart")

    # espada (ataque)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((12, 2, 6, 8), fill=(170, 184, 202, 255), width=3)
    d.line((12, 2, 8, 6), fill=(232, 240, 250, 255), width=1)
    px(im, 13, 1, (244, 250, 255, 255))
    d.line((4, 8, 8, 12), fill=GOLD, width=2)
    px(im, 4, 8, GOLD_L)
    px(im, 8, 12, GOLD_D)
    d.line((5, 11, 3, 13), fill=(122, 82, 48, 255), width=2)
    px(im, 2, 14, GOLD)
    px(im, 3, 13, GOLD_L)
    save_icon(im, "icon_sword")

    # escudo (defensa)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    widths = {2: 12, 3: 12, 4: 12, 5: 12, 6: 12, 7: 12, 8: 10, 9: 10, 10: 8, 11: 6, 12: 4, 13: 2}
    for y, w in widths.items():
        x0 = (16 - w) // 2
        for x in range(x0, x0 + w):
            im.putpixel((x, y), GOLD if y in (2, 3) else GOLD_D)
    inner = {4: 8, 5: 8, 6: 8, 7: 8, 8: 8, 9: 6, 10: 4, 11: 2}
    for y, w in inner.items():
        x0 = (16 - w) // 2
        for x in range(x0, x0 + w):
            c = (72, 110, 150, 255)
            if y <= 5 or x == x0:
                c = (116, 156, 194, 255) if (y <= 4 or x == x0) else c
            if x >= x0 + w - 1 and y >= 7:
                c = (52, 84, 122, 255)
            im.putpixel((x, y), c)
    for y in range(5, 11):
        for x in (7, 8):
            im.putpixel((x, y), CREAM)
    for x in range(5, 11):
        for y in (7, 8):
            im.putpixel((x, y), CREAM if y == 7 else GOLD)
    save_icon(im, "icon_shield")

    # armadura (peto)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    widths = {2: (4, 11), 3: (2, 13), 4: (2, 13), 5: (3, 12), 6: (3, 12), 7: (4, 11), 8: (4, 11),
              9: (4, 11), 10: (4, 11), 11: (4, 11), 12: (5, 10), 13: (4, 6), 14: (4, 6)}
    for y, (x0, x1) in widths.items():
        for x in range(x0, x1 + 1):
            c = (152, 168, 190, 255)
            if y in (2, 3, 4) or x in (x0, x1):
                c = (206, 218, 236, 255)
            if y >= 11:
                c = (118, 78, 44, 255)
            if y == 12 and x in (7, 8):
                c = GOLD
            if x >= x1 - 1 and y >= 5:
                c = (108, 124, 148, 255)
            im.putpixel((x, y), c)
    for x in (7, 8):
        im.putpixel((x, 2), TEAL_D)
        im.putpixel((x, 3), TEAL)
        im.putpixel((x, 4), TEAL_D)
    for x in (2, 3, 4, 5, 10, 11, 12, 13):
        im.putpixel((x, 3), GOLD)
        im.putpixel((x, 4), GOLD_D)
    # segundo hueco de pierna
    im2 = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    im2.paste(im, (0, 0))
    for y in range(12, 16):
        for x in range(9, 13):
            im2.putpixel((x, y), (0, 0, 0, 0))
    for y in range(13, 15):
        for x in (9, 10):
            im2.putpixel((x, y), (152, 168, 190, 255) if y == 13 else (118, 78, 44, 255))
    im2.putpixel((9, 13), (206, 218, 236, 255))
    save_icon(im2, "icon_armor")

    # amuleto
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    chain = [(2, 2), (3, 3), (4, 4), (5, 5), (6, 6), (7, 7), (13, 2), (12, 3), (11, 4), (10, 5), (9, 6), (8, 7)]
    for (x, y) in chain:
        px(im, x, y, GOLD)
    for (x, y) in [(2, 2), (13, 2), (7, 7), (8, 7)]:
        px(im, x, y, GOLD_L)
    diamond(im, 7, 10, 3, GOLD_D)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            if abs(dx) + abs(dy) <= 2:
                s = dx + dy
                px(im, 7 + dx, 10 + dy, TEAL_L if s <= -1 else (TEAL if s <= 1 else TEAL_D))
    px(im, 7, 14, GOLD_D)
    px(im, 8, 14, GOLD_D)
    save_icon(im, "icon_amulet")

    # bolsa (mochila)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y in range(6, 14):
        for x in range(3, 13):
            if (x in (3, 12)) and (y in (6, 13)):
                continue
            c = (150, 102, 62, 255)
            if y == 6 or x == 3:
                c = (188, 136, 84, 255)
            if x >= 11 or y >= 12:
                c = (118, 76, 44, 255)
            im.putpixel((x, y), c)
    for x in range(5, 11):
        im.putpixel((x, 9), (96, 60, 36, 255))
    for y in range(3, 6):
        for x in range(6, 10):
            im.putpixel((x, y), (188, 136, 84, 255) if x == 6 else (150, 102, 62, 255))
    for x in range(7, 9):
        px(im, x, 9, GOLD)
        px(im, x, 10, GOLD_D)
    px(im, 7, 8, GOLD_L)
    save_icon(im, "icon_bag")

    # reloj (tiempo) y nube (clima) para el panel de ambiente
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    diamond(im, 7, 7, 6, GOLD_D)
    diamond(im, 7, 7, 5, (62, 78, 102, 255))
    diamond(im, 7, 7, 4, (206, 220, 236, 255))
    for y in range(3, 8):
        px(im, 7, y, (40, 52, 74, 255))
    for x in range(7, 11):
        px(im, x, 7, (40, 52, 74, 255))
    px(im, 8, 7, GOLD)
    im.save(os.path.join(OUT, "icon_clock.png"))
    # (el reloj ya es un icono completo; se guarda sin contorno extra para no engordarlo)
    # quitar contorno añadido por save_icon si se usó: no se usó.

    # nube
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for (cx, cy, r) in [(5, 7, 3), (8, 5, 3), (11, 7, 3), (8, 8, 3)]:
        diamond(im, cx, cy, r, (210, 222, 238, 255))
        diamond(im, cx, cy + 1, max(0, r - 1), (162, 182, 206, 255))
    for x in range(4, 13):
        px(im, x, 6, (240, 246, 255, 255))
    for x in range(5, 12):
        px(im, x, 10, (130, 150, 176, 255))
    add_outline(im)
    im.save(os.path.join(OUT, "icon_cloud.png"))


# ---------- iconos de objetos de equipo ----------

def sword_icon(name, light, mid, dark, guard_l, guard, guard_d, grip, grip_d, gem=None):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((12, 2, 6, 8), fill=mid, width=3)
    d.line((12, 2, 9, 5), fill=light, width=1)
    d.line((10, 6, 7, 9), fill=dark, width=1)
    px(im, 13, 1, light)
    px(im, 12, 3, light)
    d.line((4, 8, 8, 12), fill=guard, width=2)
    px(im, 4, 8, guard_l)
    px(im, 7, 11, guard_d)
    px(im, 3, 9, guard_d)
    d.line((5, 11, 3, 13), fill=grip, width=2)
    px(im, 4, 12, grip_d)
    px(im, 2, 14, gem if gem else guard_l)
    px(im, 3, 13, guard_l)
    save_icon(im, name)


def armor_icon(name, base, light, dark, trim, belt, buckle, neck):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    widths = {2: (4, 11), 3: (2, 13), 4: (2, 13), 5: (3, 12), 6: (3, 12), 7: (4, 11), 8: (4, 11),
              9: (4, 11), 10: (4, 11), 11: (4, 11), 12: (5, 10), 13: (4, 6), 14: (4, 6)}
    for y, (x0, x1) in widths.items():
        for x in range(x0, x1 + 1):
            c = base
            if y in (2, 3, 4) or x in (x0, x1):
                c = light
            if y >= 11:
                c = belt
            if y == 12 and x in (7, 8):
                c = buckle
            if x >= x1 - 1 and y >= 5:
                c = dark
            im.putpixel((x, y), c)
    for x in (7, 8):
        im.putpixel((x, 2), neck[1])
        im.putpixel((x, 3), neck[0])
        im.putpixel((x, 4), neck[1])
    for x in (2, 3, 4, 5, 10, 11, 12, 13):
        im.putpixel((x, 3), trim)
        im.putpixel((x, 4), trim)
    im2 = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    im2.paste(im, (0, 0))
    for y in range(12, 16):
        for x in range(9, 13):
            im2.putpixel((x, y), (0, 0, 0, 0))
    for y in range(13, 15):
        for x in (9, 10):
            im2.putpixel((x, y), base if y == 13 else belt)
    im2.putpixel((9, 13), light)
    save_icon(im2, name)


def pendant_icon(name, chain, chain_l, gem_l, gem_m, gem_d, shape="gem"):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    ch = [(2, 2), (3, 3), (4, 4), (5, 5), (6, 6), (7, 7), (13, 2), (12, 3), (11, 4), (10, 5), (9, 6), (8, 7)]
    for (x, y) in ch:
        px(im, x, y, chain)
    for (x, y) in [(2, 2), (13, 2), (7, 7), (8, 7)]:
        px(im, x, y, chain_l)
    if shape == "gem":
        diamond(im, 7, 10, 3, gem_d)
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 2:
                    s = dx + dy
                    px(im, 7 + dx, 10 + dy, gem_l if s <= -1 else (gem_m if s <= 1 else gem_d))
        px(im, 7, 14, gem_d)
        px(im, 8, 14, gem_d)
    else:  # talisman de hierro: placa romboidal con cruz
        diamond(im, 7, 10, 4, gem_d)
        diamond(im, 7, 10, 3, gem_m)
        for y in range(8, 13):
            px(im, 7, y, gem_l)
        for x in range(5, 10):
            px(im, x, 10, gem_l)
        px(im, 6, 8, gem_l)
        px(im, 7, 14, gem_d)
    save_icon(im, name)


def make_item_icons():
    # armas
    sword_icon("icon_espada_hierro", (236, 240, 246, 255), (188, 196, 210, 255), (116, 124, 140, 255),
               (214, 172, 92, 255), (170, 126, 60, 255), (104, 72, 34, 255), (128, 84, 48, 255), (82, 52, 30, 255))
    sword_icon("icon_espada_acero", (246, 252, 255, 255), (198, 224, 244, 255), (110, 148, 190, 255),
               (255, 228, 142, 255), (226, 184, 92, 255), (146, 106, 46, 255), (64, 96, 166, 255), (38, 58, 112, 255),
               gem=(124, 226, 238, 255))
    # hacha de guerra
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y in range(4, 15):
        px(im, 6, y, (158, 106, 58, 255))
        px(im, 7, y, (100, 64, 36, 255))
    for x in range(5, 9):
        px(im, x, 14, GOLD_D)
    for x in (6, 7):
        px(im, x, 9, GOLD)
    steel_l, steel_m, steel_d = (240, 246, 252, 255), (182, 194, 210, 255), (108, 122, 144, 255)
    head = {2: (8, 11), 3: (7, 13), 4: (7, 14), 5: (7, 14), 6: (7, 13), 7: (8, 11)}
    for y, (x0, x1) in head.items():
        for x in range(x0, x1 + 1):
            if x <= x0 + 1:
                c = steel_l
            elif x >= x1 - 1:
                c = steel_d
            else:
                c = steel_m
            px(im, x, y, c)
    px(im, 14, 5, steel_l)
    save_icon(im, "icon_hacha_guerra")

    # armaduras
    armor_icon("icon_ropa_viaje", (63, 143, 90, 255), (88, 173, 114, 255), (45, 107, 66, 255),
               (201, 79, 61, 255), (107, 74, 43, 255), GOLD, ((120, 190, 140, 255), (86, 154, 106, 255)))
    armor_icon("icon_armadura_cuero", (146, 100, 60, 255), (192, 144, 92, 255), (102, 66, 38, 255),
               (150, 106, 62, 255), (74, 48, 28, 255), GOLD, ((190, 144, 92, 255), (120, 82, 48, 255)))
    armor_icon("icon_coraza_placas", (152, 168, 190, 255), (206, 218, 236, 255), (108, 124, 148, 255),
               GOLD, (118, 78, 44, 255), GOLD, (TEAL, TEAL_D))

    # amuletos
    pendant_icon("icon_amuleto_fuerza", GOLD, GOLD_L, (255, 136, 120, 255), (208, 60, 68, 255), (120, 26, 40, 255))
    pendant_icon("icon_amuleto_bosque", (154, 190, 124, 255), (206, 234, 180, 255), (178, 240, 140, 255), (78, 178, 98, 255), (34, 104, 62, 255))
    pendant_icon("icon_talisman_hierro", (180, 190, 204, 255), (236, 242, 250, 255), (244, 248, 255, 255), (156, 168, 186, 255), (92, 102, 124, 255), shape="plate")

    # armas nuevas
    # daga
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((11, 4, 8, 7), fill=(178, 190, 208, 255), width=2)
    d.line((11, 4, 9, 6), fill=(238, 244, 250, 255), width=1)
    px(im, 12, 3, (238, 244, 250, 255))
    px(im, 13, 2, (238, 244, 250, 255))
    d.line((6, 7, 9, 10), fill=(170, 126, 60, 255), width=2)
    px(im, 5, 6, (214, 172, 92, 255))
    px(im, 10, 11, (108, 76, 36, 255))
    d.line((6, 9, 4, 11), fill=(132, 50, 54, 255), width=2)
    px(im, 4, 10, (84, 30, 36, 255))
    px(im, 3, 12, (222, 180, 96, 255))
    px(im, 2, 13, (222, 180, 96, 255))
    save_icon(im, "icon_daga")

    # lanza
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((3, 13, 10, 6), fill=(172, 122, 70, 255), width=2)
    d.line((3, 13, 8, 8), fill=(108, 74, 42, 255), width=1)
    px(im, 9, 8, GOLD)
    px(im, 8, 9, GOLD_D)
    # punta
    px(im, 11, 5, (246, 250, 255, 255))
    px(im, 12, 4, (246, 250, 255, 255))
    px(im, 13, 3, (246, 250, 255, 255))
    px(im, 10, 5, (246, 250, 255, 255))
    px(im, 11, 4, (190, 204, 224, 255))
    px(im, 12, 3, (190, 204, 224, 255))
    px(im, 10, 6, (190, 204, 224, 255))
    px(im, 11, 6, (120, 138, 166, 255))
    px(im, 13, 4, (120, 138, 166, 255))
    px(im, 14, 2, (246, 250, 255, 255))
    save_icon(im, "icon_lanza")

    # mazo
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((4, 13, 9, 8), fill=(116, 80, 48, 255), width=2)
    px(im, 3, 14, GOLD_D)
    px(im, 8, 9, GOLD)
    for y in range(2, 8):
        for x in range(8, 14):
            if (x - 10.5) ** 2 + (y - 4.5) ** 2 <= 7.5:
                im.putpixel((x, y), (188, 200, 218, 255))
    for (x, y) in [(9, 3), (10, 3), (9, 4), (10, 4), (11, 3)]:
        px(im, x, y, (246, 250, 255, 255))
    for (x, y) in [(12, 5), (12, 6), (11, 6), (10, 6)]:
        px(im, x, y, (112, 126, 148, 255))
    for (x, y) in [(10, 1), (11, 2), (14, 4), (14, 5), (11, 7), (8, 4)]:
        px(im, x, y, (188, 200, 218, 255))
    save_icon(im, "icon_mazo")

    # baston arcano
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line((3, 14, 10, 7), fill=(158, 118, 78, 255), width=2)
    d.line((3, 14, 9, 8), fill=(96, 68, 42, 255), width=1)
    px(im, 9, 9, GOLD)
    px(im, 6, 11, GOLD_D)
    for (x, y) in [(10, 4), (11, 3), (12, 3), (13, 4), (13, 5), (12, 6), (11, 6), (10, 5), (11, 4), (12, 4), (11, 5), (12, 5)]:
        px(im, x, y, (98, 208, 226, 255))
    px(im, 11, 4, (206, 250, 255, 255))
    px(im, 12, 4, (206, 250, 255, 255))
    px(im, 11, 3, (206, 250, 255, 255))
    px(im, 13, 5, (46, 130, 162, 255))
    px(im, 12, 6, (46, 130, 162, 255))
    px(im, 9, 7, GOLD)
    px(im, 9, 6, GOLD_D)
    save_icon(im, "icon_baston_arcano")

    # ranura vacía (Ninguno): marco punteado tenue
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    col = (120, 132, 150, 255)
    for i in range(3, 13, 2):
        px(im, i, 3, col)
        px(im, i, 12, col)
        px(im, 3, i, col)
        px(im, 12, i, col)
    for i in range(4, 12):
        px(im, i, 15 - i, (86, 96, 112, 255))
    save_icon(im, "icon_none")


# ---------- hoja de vista previa ----------

def nine(im, margins, w, h):
    l, t, r, b = margins
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sw, sh = im.size
    xs = [(0, l, 0, l), (l, sw - r, l, w - r), (sw - r, sw, w - r, w)]
    ys = [(0, t, 0, t), (t, sh - b, t, h - b), (sh - b, sh, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if sx1 <= sx0 or sy1 <= sy0:
                continue
            part = im.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.NEAREST)
            out.paste(part, (dx0, dy0))
    return out



def helm_icon(name, base, light, dark, trim, gem=None):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rows = [
        (2, 5, 10), (3, 4, 11), (4, 3, 12), (5, 3, 12),
    ]
    for y, x0, x1 in rows:
        for x in range(x0, x1 + 1):
            im.putpixel((x, y), base)
    for x in range(5, 9):
        im.putpixel((x, 2), light)
    for x in range(4, 7):
        im.putpixel((x, 3), light)
    im.putpixel((3, 4), light)
    im.putpixel((4, 4), light)
    for x in range(10, 13):
        im.putpixel((x, 4), dark)
    im.putpixel((12, 5), dark)
    for x in range(3, 13):
        im.putpixel((x, 5), base)
    for x in range(3, 13):
        im.putpixel((x, 6), trim)
    for y in (7, 8, 9):
        im.putpixel((3, y), base)
        im.putpixel((4, y), base)
        im.putpixel((11, y), base)
        im.putpixel((12, y), dark if y >= 8 else base)
        im.putpixel((7, y), dark)
        im.putpixel((8, y), dark)
    for x in (4, 5, 10, 11):
        im.putpixel((x, 10), base if x < 8 else dark)
    if gem:
        im.putpixel((7, 4), gem)
        im.putpixel((8, 4), gem)
        im.putpixel((7, 3), (255, 255, 255, 255))
    save_icon(im, name)


def boots_icon(name, base, light, dark, trim):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    # dos botas: una al frente y otra detras
    d = ImageDraw.Draw(im)
    # bota trasera
    d.rectangle((9, 3, 12, 9), fill=dark)
    d.rectangle((9, 3, 12, 4), fill=base)
    d.rectangle((9, 9, 14, 11), fill=dark)
    d.rectangle((9, 12, 14, 13), fill=dark)
    # bota delantera
    d.rectangle((3, 3, 7, 9), fill=base)
    d.rectangle((3, 3, 7, 4), fill=trim)
    d.rectangle((3, 5, 4, 8), fill=light)
    d.rectangle((7, 5, 7, 9), fill=dark)
    d.rectangle((3, 10, 10, 12), fill=base)
    d.rectangle((3, 10, 4, 12), fill=light)
    d.rectangle((10, 10, 10, 12), fill=dark)
    d.rectangle((3, 13, 10, 13), fill=dark)
    im2 = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    im2.paste(im, (0, 0))
    save_icon(im2, name)


def shield_icon(name, base, light, dark, rim, rim_d, trim, tower=False):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    if tower:
        shape = [(1, 4, 14), (2, 3, 14), (3, 3, 14), (4, 3, 14), (5, 3, 14), (6, 3, 14), (7, 3, 14),
                 (8, 3, 14), (9, 3, 14), (10, 3, 14), (11, 3, 14), (12, 4, 13), (13, 5, 12)]
        for y, x0, x1 in shape:
            for x in range(x0, x1 + 1):
                c = rim if (y <= 3 or x in (x0, x1) or y >= 12) else base
                if c == base:
                    if x <= x0 + 1:
                        c = light
                    elif x >= x1 - 1:
                        c = dark
                im.putpixel((x, y), c)
        for y in range(5, 11):
            im.putpixel((7, y), trim)
            im.putpixel((8, y), trim)
        for x in range(5, 11):
            im.putpixel((x, 7), trim)
            im.putpixel((x, 8), rim_d)
        im.putpixel((7, 7), (255, 255, 255, 255))
    else:
        shape = [(2, 6, 9), (3, 4, 11), (4, 3, 12), (5, 3, 12), (6, 3, 12), (7, 3, 12), (8, 4, 11),
                 (9, 4, 11), (10, 5, 10), (11, 6, 9), (12, 7, 8)]
        for y, x0, x1 in shape:
            for x in range(x0, x1 + 1):
                c = rim if (y == 2 or x in (x0, x1) or y >= 11) else base
                if c == base:
                    if x == x0 + 1:
                        c = light
                    elif x == x1 - 1:
                        c = dark
                im.putpixel((x, y), c)
        # umbo
        for (x, y, c) in ((7, 6, trim), (8, 6, trim), (7, 7, trim), (8, 7, rim_d), (7, 8, rim_d), (8, 8, rim_d)):
            im.putpixel((x, y), c)
        im.putpixel((7, 6), (255, 255, 255, 255))
    save_icon(im, name)


def ring_icon(name, band_l, band, band_d, gem_l, gem_m, gem_d, plain=False):
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    cx, cy = 7.5, 9.0
    for y in range(16):
        for x in range(16):
            dx = x - cx
            dy = y - cy
            r = (dx * dx + dy * dy) ** 0.5
            if 3.2 <= r <= 4.6:
                c = band
                if dx + dy < -2.2:
                    c = band_l
                elif dx + dy > 2.4:
                    c = band_d
                im.putpixel((x, y), c)
    if plain:
        save_icon(im, name)
        return
    # gema arriba
    for (x, y, c) in ((7, 2, gem_l), (8, 2, gem_l), (6, 3, gem_m), (7, 3, gem_l), (8, 3, gem_m), (9, 3, gem_m),
                      (6, 4, gem_m), (7, 4, gem_m), (8, 4, gem_d), (9, 4, gem_d), (7, 5, gem_d), (8, 5, gem_d),
                      (7, 1, (255, 255, 255, 255))):
        im.putpixel((x, y), c)
    for x in (5, 6, 9, 10):
        im.putpixel((x, 5), band)
    save_icon(im, name)


def make_gear_icons():
    gold_l, gold, gold_d = (255, 236, 160, 255), (226, 186, 96, 255), (150, 110, 48, 255)
    helm_icon("icon_casco_cuero", (146, 100, 60, 255), (192, 144, 92, 255), (92, 58, 32, 255), (74, 48, 28, 255))
    helm_icon("icon_yelmo_hierro", (170, 184, 202, 255), (226, 236, 248, 255), (108, 122, 146, 255), (228, 188, 98, 255))
    helm_icon("icon_yelmo_alba", (226, 216, 192, 255), (252, 246, 232, 255), (156, 144, 120, 255), (240, 204, 110, 255),
              gem=(110, 216, 232, 255))
    boots_icon("icon_botas_viaje", (116, 80, 50, 255), (150, 108, 70, 255), (74, 48, 30, 255), (190, 150, 86, 255))
    boots_icon("icon_botas_cuero", (126, 82, 46, 255), (166, 116, 70, 255), (74, 46, 26, 255), (214, 172, 92, 255))
    boots_icon("icon_grebas_placas", (170, 184, 202, 255), (226, 236, 248, 255), (108, 122, 146, 255), (228, 188, 98, 255))
    shield_icon("icon_escudo_madera", (150, 108, 64, 255), (194, 148, 96, 255), (100, 68, 38, 255),
                (176, 186, 200, 255), (104, 114, 130, 255), (214, 172, 92, 255))
    shield_icon("icon_escudo_acero", (96, 132, 172, 255), (144, 180, 216, 255), (58, 86, 122, 255),
                (228, 188, 98, 255), (150, 110, 48, 255), (244, 250, 255, 255))
    shield_icon("icon_escudo_torre", (120, 128, 146, 255), (170, 180, 198, 255), (78, 86, 102, 255),
                (228, 188, 98, 255), (150, 110, 48, 255), (240, 200, 108, 255), tower=True)
    ring_icon("icon_anillo_fuerza", gold_l, gold, gold_d, (255, 146, 128, 255), (208, 60, 68, 255), (120, 26, 40, 255))
    ring_icon("icon_anillo_vida", (190, 226, 170, 255), (120, 178, 104, 255), (70, 118, 70, 255),
              (190, 244, 156, 255), (78, 178, 98, 255), (34, 104, 62, 255))
    ring_icon("icon_anillo_acero", (214, 222, 236, 255), (160, 172, 192, 255), (98, 108, 130, 255),
              (240, 246, 255, 255), (170, 184, 204, 255), (96, 108, 132, 255))
    ring_icon("icon_ring", gold_l, gold, gold_d, None, None, None, plain=True)




def make_loot_icons():
    # Aureus: moneda de oro con sol grabado
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 13, 13), fill=(146, 100, 40, 255))
    d.ellipse((3, 3, 12, 12), fill=(226, 178, 80, 255))
    for x, y in ((4, 5), (5, 4), (6, 4), (4, 6)):
        px(im, x, y, (255, 244, 196, 255))
    for x, y in ((7, 7), (8, 7), (7, 8), (8, 8)):
        px(im, x, y, (255, 250, 220, 255))
    for x, y in ((7, 5), (8, 5), (7, 10), (8, 10), (5, 7), (5, 8), (10, 7), (10, 8)):
        px(im, x, y, (255, 222, 128, 255))
    for x, y in ((6, 6), (9, 6), (6, 9), (9, 9)):
        px(im, x, y, (170, 112, 44, 255))
    save_icon(im, "icon_aureus")

    # Piel de lobo (piel enrollada)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    fur, fur_l, fur_d, tie = (132, 96, 62, 255), (188, 150, 104, 255), (88, 60, 36, 255), (214, 172, 92, 255)
    for y in range(4, 13):
        for x in range(3, 13):
            if (x < 5 and y < 6) or (x > 11 and y > 11):
                continue
            c = fur
            if y <= 5 or x <= 4:
                c = fur_l
            if y >= 10:
                c = fur_d
            px(im, x, y, c)
    for x, y in ((8, 7), (9, 7), (6, 9), (7, 9), (10, 6)):
        px(im, x, y, fur_d)
    for x, y in ((7, 5), (8, 5), (4, 8), (11, 8)):
        px(im, x, y, fur_l)
    for x in range(6, 10):
        px(im, x, 6, tie)
    for x, y in ((5, 12), (6, 13), (10, 12), (11, 13)):
        px(im, x, y, fur_d)
    save_icon(im, "icon_piel_lobo")

    # Colmillo
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 4), (9, 4), (9, 6), (8, 9), (6, 12), (4, 13), (5, 9), (5, 6)], fill=(244, 240, 224, 255))
    d.line((5, 5, 5, 9), fill=(255, 252, 240, 255))
    d.line((8, 6, 7, 10), fill=(196, 190, 172, 255))
    for x in range(3, 9):
        px(im, x, 3, (214, 196, 150, 255))
    px(im, 4, 3, (240, 226, 186, 255))
    px(im, 7, 12, (232, 226, 208, 255))
    px(im, 3, 14, (232, 226, 208, 255))
    save_icon(im, "icon_colmillo")

    # Hierba silvestre
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    stem, leaf, leaf_l, leaf_d, bloom = (74, 122, 54, 255), (104, 164, 70, 255), (150, 204, 96, 255), (56, 96, 44, 255), (244, 214, 110, 255)
    for y in range(6, 15):
        px(im, 8, y, stem)
    for cx, cy, col in ((5, 9, leaf), (11, 8, leaf), (4, 12, leaf_l), (12, 11, leaf_d), (10, 12, leaf)):
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            px(im, cx + dx, cy + dy, col)
    for x, y in ((8, 4), (7, 5), (8, 5), (9, 5), (8, 6)):
        px(im, x, y, bloom)
    px(im, 8, 5, (255, 244, 190, 255))
    px(im, 7, 11, leaf_l)
    px(im, 8, 11, leaf_l)
    px(im, 9, 10, leaf_l)
    save_icon(im, "icon_hierba_silvestre")

    # Hueso
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    bone, shade = (238, 234, 218, 255), (186, 180, 160, 255)
    for i in range(9):
        x = 4 + i
        y = 11 - i
        px(im, x, y, bone)
        px(im, x, y + 1, shade)
        px(im, x + 1, y, bone)
    for x, y in ((3, 10), (4, 9), (2, 11), (3, 12), (5, 12), (11, 4), (10, 5), (12, 3), (11, 2), (9, 3)):
        px(im, x, y, bone)
    for x, y in ((4, 12), (12, 4), (10, 2), (2, 12)):
        px(im, x, y, shade)
    save_icon(im, "icon_hueso")

    # Reliquia del alba (tesoro de jefes)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    gold, gold_l, gold_d = (226, 178, 80, 255), (255, 236, 160, 255), (150, 104, 42, 255)
    teal, teal_l = (62, 176, 184, 255), (190, 244, 248, 255)
    d.ellipse((4, 2, 11, 9), fill=gold)
    d.ellipse((5, 3, 10, 8), fill=gold_l)
    d.ellipse((6, 4, 9, 7), fill=teal)
    px(im, 7, 5, teal_l)
    px(im, 8, 5, teal_l)
    for x, y in ((7, 1), (8, 1), (2, 3), (1, 5), (2, 7), (13, 3), (14, 5), (13, 7), (7, 10), (8, 10)):
        px(im, x, y, gold_l)
    for x in range(5, 11):
        px(im, x, 11, gold_d)
    for x in range(6, 10):
        px(im, x, 12, gold)
    for x in range(4, 12):
        px(im, x, 13, gold_d)
    save_icon(im, "icon_reliquia_alba")

    # Icono provisional para objetos sin icono propio (bolsa)
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    sack, sack_l, sack_d, tie, gold = (150, 108, 68, 255), (196, 154, 100, 255), (96, 64, 38, 255), (214, 172, 92, 255), (255, 224, 120, 255)
    for y in range(6, 14):
        half = 2 if y < 8 else (3 if y < 12 else 2)
        for x in range(8 - half, 8 + half + 1):
            px(im, x, y, sack)
    for x, y in ((6, 7), (6, 8), (7, 9), (7, 10), (6, 10)):
        px(im, x, y, sack_l)
    for x, y in ((10, 8), (10, 9), (11, 9), (9, 13), (10, 13), (7, 13)):
        px(im, x, y, sack_d)
    for x in range(6, 11):
        px(im, x, 5, sack_l)
    for x in range(6, 11):
        px(im, x, 6, tie)
    for x, y in ((5, 4), (10, 4), (6, 4), (9, 4)):
        px(im, x, y, sack_l if x == 6 else sack_d)
    for x, y in ((9, 10), (8, 11), (9, 9)):
        px(im, x, y, gold)
    save_icon(im, "icon_loot")


def make_loot_bag_fx():
    fx_dir = os.path.join(ROOT, "game", "assets", "fx")
    os.makedirs(fx_dir, exist_ok=True)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # sombra
    for y in range(26, 30):
        for x in range(5, 27):
            if ((x - 16) / 11.0) ** 2 + ((y - 28) / 2.0) ** 2 <= 1.0:
                px(im, x, y, (10, 14, 20, 120))
    # cuerpo de la bolsa
    d.polygon([(8, 13), (23, 13), (27, 23), (24, 28), (8, 28), (5, 23)], fill=(150, 108, 68, 255))
    d.ellipse((5, 17, 27, 29), fill=(150, 108, 68, 255))
    d.rectangle((8, 12, 23, 18), fill=(150, 108, 68, 255))
    # luz y sombra
    d.polygon([(9, 14), (12, 14), (11, 24), (7, 22)], fill=(196, 154, 100, 255))
    d.polygon([(22, 15), (25, 20), (23, 27), (19, 27)], fill=(96, 64, 38, 255))
    d.arc((7, 18, 24, 28), 20, 150, fill=(196, 154, 100, 255))
    # cuello y cuerda
    d.polygon([(9, 9), (22, 9), (23, 14), (8, 14)], fill=(176, 134, 86, 255))
    d.rectangle((8, 14, 23, 16), fill=(214, 172, 92, 255))
    px(im, 12, 15, (255, 226, 150, 255))
    px(im, 18, 15, (140, 100, 48, 255))
    # moneda asomando
    d.ellipse((14, 6, 21, 12), fill=(244, 200, 96, 255))
    d.ellipse((15, 7, 20, 11), fill=(255, 232, 150, 255))
    px(im, 17, 8, (255, 250, 220, 255))
    px(im, 18, 9, (190, 130, 52, 255))
    # destello
    px(im, 6, 8, (255, 244, 190, 255))
    px(im, 7, 7, (255, 244, 190, 255))
    px(im, 7, 9, (255, 214, 120, 255))
    px(im, 26, 11, (255, 244, 190, 255))
    px(im, 25, 12, (255, 214, 120, 255))
    add_outline(im)
    im.save(os.path.join(fx_dir, "loot_bag.png"))


def make_fx():
    fx_dir = os.path.join(ROOT, "game", "assets", "fx")
    os.makedirs(fx_dir, exist_ok=True)
    sheet = Image.new("RGBA", (32 * 4, 32), (0, 0, 0, 0))
    W = (255, 255, 255, 255)
    LY = (255, 244, 190, 255)
    G = (255, 214, 120, 255)
    O = (255, 170, 80, 255)

    def put(im, x, y, c):
        if 0 <= x < 32 and 0 <= y < 32:
            im.putpixel((x, y), c)

    for f in range(4):
        fr = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        cx = cy = 16
        if f == 0:
            for k in range(0, 5):
                for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    put(fr, cx + d[0] * k, cy + d[1] * k, W if k < 2 else LY)
                for d in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                    put(fr, cx + d[0] * k, cy + d[1] * k, G if k < 3 else O)
            for yy in range(-1, 2):
                for xx in range(-1, 2):
                    put(fr, cx + xx, cy + yy, W)
        elif f == 1:
            for k in range(0, 11):
                c = W if k < 3 else (LY if k < 6 else (G if k < 9 else O))
                for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    put(fr, cx + d[0] * k, cy + d[1] * k, c)
                    if k < 6:
                        put(fr, cx + d[0] * k + (1 if d[0] == 0 else 0), cy + d[1] * k + (1 if d[1] == 0 else 0), c)
            for k in range(0, 7):
                c = W if k < 2 else (LY if k < 4 else G)
                for d in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                    put(fr, cx + d[0] * k, cy + d[1] * k, c)
            for yy in range(-2, 3):
                for xx in range(-2, 3):
                    if abs(xx) + abs(yy) <= 3:
                        put(fr, cx + xx, cy + yy, W)
        elif f == 2:
            # anillo en expansion + chispas
            for a in range(0, 360, 6):
                r = 9.0
                x = cx + round(r * __import__("math").cos(__import__("math").radians(a)))
                y = cy + round(r * __import__("math").sin(__import__("math").radians(a)))
                put(fr, x, y, LY if a % 24 < 12 else G)
            for a in range(0, 360, 45):
                for k in (11, 12, 13):
                    x = cx + round(k * __import__("math").cos(__import__("math").radians(a)))
                    y = cy + round(k * __import__("math").sin(__import__("math").radians(a)))
                    put(fr, x, y, W if k == 11 else (G if k == 12 else O))
            for yy in range(-1, 2):
                for xx in range(-1, 2):
                    put(fr, cx + xx, cy + yy, G if (xx + yy) % 2 else LY)
        else:
            m = __import__("math")
            for i, a in enumerate(range(0, 360, 36)):
                r = 13 + (i % 3)
                x = cx + round(r * m.cos(m.radians(a + 12)))
                y = cy + round(r * m.sin(m.radians(a + 12)))
                put(fr, x, y, W if i % 4 == 0 else (G if i % 2 == 0 else O))
                put(fr, x + (1 if i % 2 else 0), y, LY if i % 3 == 0 else O)
            for a in range(0, 360, 18):
                r = 15.5
                x = cx + round(r * m.cos(m.radians(a)))
                y = cy + round(r * m.sin(m.radians(a)))
                put(fr, x, y, O)
        sheet.alpha_composite(fr, (f * 32, 0))
    sheet.save(os.path.join(fx_dir, "hit.png"))

def make_preview():
    frame = Image.open(os.path.join(OUT, "frame.png"))
    ribbon = Image.open(os.path.join(OUT, "ribbon.png"))
    bg = Image.new("RGBA", (520, 356), (92, 122, 70, 255))
    bg.alpha_composite(frame.resize((64, 64), Image.NEAREST), (8, 8))
    bg.alpha_composite(nine(frame, (24, 24, 24, 24), 200, 120), (84, 8))
    bg.alpha_composite(nine(ribbon, (14, 10, 14, 10), 200, 34), (300, 20))
    bg.alpha_composite(nine(Image.open(os.path.join(OUT, "bar_bg.png")), (7, 9, 7, 9), 220, 22), (300, 70))
    fill = nine(Image.open(os.path.join(OUT, "bar_fill.png")), (4, 0, 4, 0), 150, 12)
    bg.alpha_composite(fill, (305, 75))
    names = ["icon_heart", "icon_sword", "icon_shield", "icon_armor", "icon_amulet", "icon_bag", "icon_clock", "icon_cloud"]
    for i, n in enumerate(names):
        ic = Image.open(os.path.join(OUT, n + ".png")).resize((48, 48), Image.NEAREST)
        bg.alpha_composite(ic, (10 + i * 62, 150))
    items = ["icon_espada_hierro", "icon_espada_acero", "icon_hacha_guerra", "icon_ropa_viaje",
             "icon_armadura_cuero", "icon_coraza_placas", "icon_amuleto_fuerza", "icon_amuleto_bosque",
             "icon_talisman_hierro", "icon_none", "icon_daga", "icon_lanza", "icon_mazo", "icon_baston_arcano"]
    for i, n in enumerate(items):
        ic = Image.open(os.path.join(OUT, n + ".png")).resize((48, 48), Image.NEAREST)
        bg.alpha_composite(ic, (10 + (i % 8) * 62, 224 + (i // 8) * 62))
    bg.resize((1040, 712), Image.NEAREST).convert("RGB").save(os.path.join(DOCS, "ui_preview.png"))


if __name__ == "__main__":
    make_frame()
    make_ribbon()
    make_bars()
    make_icons()
    make_item_icons()
    make_gear_icons()
    make_loot_icons()
    make_loot_bag_fx()
    make_fx()
    make_preview()
    print("ui ok")
