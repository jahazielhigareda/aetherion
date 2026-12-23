"""Genera las capas de creación de personaje (versión básica) en game/assets/wardrobe/.

Reutiliza make_hero.py (dibujo base, ahora con cuerpo A/B) y make_wardrobe.py (paletas y
guardado de hojas de 14 columnas x 8 filas). No reemplaza ninguna hoja existente.

Hojas nuevas:
  char_body_a.png, char_body_b.png  cuerpo (piel en gris: claro/medio/oscuro; pantalón y botas en color)
  char_eyes.png                     1 píxel por ojo (blanco: el shader aplica el color de ojos)
  char_hair_<id>.png (1..9)         10 peinados (id 0 = calvo, sin hoja); gris claro/medio/oscuro
  char_hairback_<id>.png             capa "pelo atrás" para los estilos largos (2, 6, 7, 8)
  char_beard_<id>.png (1..7)        8 barbas (id 0 = sin barba, sin hoja)
  clothes_<ropa>_b.png              ropa del cuerpo B (6 colores)
  docs/character_preview.png        vista previa para revisar a ojo
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_hero as mh
import make_wardrobe as mw
from PIL import Image

OUT = "game/assets/wardrobe"
os.makedirs(OUT, exist_ok=True)
CLEAR = (0, 0, 0, 0)
L, M, D = (255, 255, 255, 255), (153, 153, 153, 255), (64, 64, 64, 255)
HAIR_MAP = {"HAIR": M, "HAIR_D": D, "HAIR_L": L}
BODY_MAP = {
    "SKIN": M, "SKIN_D": D,
    "PANTS": mw.BODY_CATS["PANTS"], "PANTS_D": mw.BODY_CATS["PANTS_D"],
    "BOOT": mw.BODY_CATS["BOOT"], "BOOT_D": mw.BODY_CATS["BOOT_D"],
}


def mapped(d, a, f, colors, post=None, build="A"):
    mw.set_sentinel()
    c = mh.render(d, a, f, build)
    out = mh.Cell()
    for y in range(32):
        for x in range(32):
            p = c.get(x, y)
            if p[3] == 0:
                continue
            cat = mw.BY_R.get(p[0])
            if cat is not None and cat in colors:
                out.px[y][x] = colors[cat]
    if post is not None:
        post(out, d, a, f)
    return out


# ---------- ojos: 1 píxel por ojo ----------

def eyes_fn(d, a, f):
    mw.set_sentinel()
    c = mh.render(d, a, f)
    pts = set()
    for y in range(32):
        for x in range(32):
            p = c.get(x, y)
            if p[3] and mw.BY_R.get(p[0]) == "EYE":
                pts.add((x, y))
    out = mh.Cell()
    while pts:
        stack = [pts.pop()]
        comp = []
        while stack:
            x, y = stack.pop()
            comp.append((x, y))
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (nx, ny) in pts:
                    pts.remove((nx, ny))
                    stack.append((nx, ny))
        xs = [p[0] for p in comp]
        ys = [p[1] for p in comp]
        out.px[(min(ys) + max(ys)) // 2][(min(xs) + max(xs)) // 2] = L
    return out


# ---------- peinados (gris: L claro, M medio, D oscuro) ----------

def hair_post(style):
    def post(c, d, a, fr):
        by = mh.pose(a, fr)[0]
        front = d in ("S", "SE", "SW")
        back = d in ("N", "NE", "NW")
        if style == "calvo":
            for y in range(32):
                c.px[y] = [CLEAR] * 32
            return
        if style == "corto":
            return
        if style == "largo":
            if front:
                c.rect(8, 10 + by, 10, 18 + by, D)
                c.rect(21, 10 + by, 23, 18 + by, D)
                c.rect(9, 10 + by, 9, 14 + by, M)
                c.rect(22, 10 + by, 22, 14 + by, M)
                c.rect(9, 18 + by, 10, 19 + by, M)
                c.rect(21, 18 + by, 22, 19 + by, M)
            elif back:
                c.rect(10, 10 + by, 21, 19 + by, D)
                c.rect(12, 10 + by, 13, 17 + by, M)
                c.rect(18, 10 + by, 19, 15 + by, L)
                c.rect(10, 18 + by, 21, 19 + by, D)
            elif d == "E":
                c.rect(8, 8 + by, 12, 18 + by, D)
                c.rect(9, 9 + by, 10, 16 + by, M)
            else:
                c.rect(19, 8 + by, 23, 18 + by, D)
                c.rect(21, 9 + by, 22, 16 + by, M)
        elif style == "mono":
            if d == "E":
                c.rect(8, 2 + by, 11, 5 + by, M)
                c.rect(8, 2 + by, 9, 3 + by, L)
            elif d == "W":
                c.rect(20, 2 + by, 23, 5 + by, M)
                c.rect(22, 2 + by, 23, 3 + by, L)
            else:
                c.rect(14, 1 + by, 17, 3 + by, M)
                c.rect(15, 1 + by, 16, 2 + by, L)
                c.rect(14, 3 + by, 17, 3 + by, D)
        elif style == "cresta":
            c.rect(15, 0 + by, 16, 0 + by, L)
            if d == "E":
                c.rect(11, 0 + by, 19, 3 + by, M)
                c.rect(13, 0 + by, 17, 0 + by, L)
            elif d == "W":
                c.rect(12, 0 + by, 20, 3 + by, M)
                c.rect(14, 0 + by, 18, 0 + by, L)
            else:
                c.rect(14, 0 + by, 17, 3 + by, M)
                c.rect(15, 0 + by, 16, 1 + by, L)
                c.rect(14, 3 + by, 17, 3 + by, D)
        elif style == "rizado":
            if back:
                c.rect(9, 2 + by, 22, 5 + by, M)
                c.rect(8, 5 + by, 10, 13 + by, M)
                c.rect(21, 5 + by, 23, 13 + by, M)
                c.rect(11, 1 + by, 13, 2 + by, L)
                c.rect(17, 1 + by, 20, 2 + by, L)
                c.rect(10, 13 + by, 21, 14 + by, D)
                c.rect(9, 9 + by, 10, 12 + by, D)
                c.rect(21, 9 + by, 22, 12 + by, D)
            elif front:
                c.rect(7, 4 + by, 9, 12 + by, M)
                c.rect(22, 4 + by, 24, 12 + by, M)
                c.rect(9, 2 + by, 22, 4 + by, M)
                c.rect(10, 1 + by, 12, 2 + by, L)
                c.rect(15, 1 + by, 17, 2 + by, L)
                c.rect(19, 1 + by, 21, 2 + by, L)
                c.rect(7, 10 + by, 8, 13 + by, D)
                c.rect(23, 10 + by, 24, 13 + by, D)
                c.rect(13, 4 + by, 14, 4 + by, D)
            else:
                x0, x1 = (8, 12) if d == "E" else (19, 23)
                c.rect(x0, 3 + by, x1, 12 + by, M)
                c.rect(x0 + 1, 1 + by, x1 - 2, 2 + by, L)
                c.rect(x0, 11 + by, x1, 13 + by, D)
                c.rect(x0, 4 + by, x0, 8 + by, D)
        elif style == "ondas":
            if front:
                for i in range(5):
                    yy = 8 + by + i * 2
                    xo = 7 if i % 2 == 0 else 8
                    c.rect(xo, yy, xo + 2, yy + 1, D if i % 2 == 0 else M)
                    xo2 = 22 if i % 2 == 0 else 21
                    c.rect(xo2, yy, xo2 + 2, yy + 1, D if i % 2 == 0 else M)
                c.rect(10, 18 + by, 21, 19 + by, D)
            elif back:
                c.rect(9, 9 + by, 22, 20 + by, D)
                for i in range(4):
                    yy = 12 + by + i * 2
                    c.rect(11 + (i % 2), yy, 13 + (i % 2), yy + 1, M)
                    c.rect(18 - (i % 2), yy, 20 - (i % 2), yy + 1, L)
            else:
                x0, x1 = (7, 12) if d == "E" else (19, 24)
                c.rect(x0, 7 + by, x1, 19 + by, D)
                for i in range(4):
                    yy = 10 + by + i * 2
                    c.rect(x0 + 1 + (i % 2), yy, x0 + 3 + (i % 2), yy + 1, M)
        elif style == "coleta":
            if front:
                c.rect(23, 7 + by, 25, 15 + by, D)
                c.rect(24, 8 + by, 24, 13 + by, M)
                c.rect(22, 7 + by, 23, 8 + by, M)
            elif back:
                c.rect(14, 11 + by, 17, 21 + by, D)
                c.rect(15, 12 + by, 16, 19 + by, M)
                c.rect(15, 21 + by, 16, 22 + by, L)
            elif d == "E":
                c.rect(6, 6 + by, 10, 18 + by, D)
                c.rect(7, 8 + by, 9, 16 + by, M)
                c.rect(6, 17 + by, 8, 19 + by, L)
            else:
                c.rect(21, 6 + by, 25, 18 + by, D)
                c.rect(22, 8 + by, 24, 16 + by, M)
                c.rect(23, 17 + by, 25, 19 + by, L)
        elif style == "trenza":
            if front:
                for i in range(5):
                    yy = 11 + by + i * 2
                    c.rect(22 - (i % 2), yy, 24, yy + 1, M if i % 2 else D)
                c.rect(23, 21 + by, 23, 22 + by, L)
            elif back:
                for i in range(6):
                    yy = 10 + by + i * 2
                    c.rect(15 - (i % 2), yy, 17 + (i % 2), yy + 1, M if i % 2 else D)
                c.rect(15, 22 + by, 16, 23 + by, L)
            elif d == "E":
                for i in range(5):
                    yy = 9 + by + i * 2
                    c.rect(9 - (i % 2), yy, 11, yy + 1, M if i % 2 else D)
            else:
                for i in range(5):
                    yy = 9 + by + i * 2
                    c.rect(20, yy, 22 + (i % 2), yy + 1, M if i % 2 else D)
        elif style == "despeinado":
            if front:
                c.rect(10, 0 + by, 11, 2 + by, L)
                c.rect(14, 0 + by, 15, 2 + by, M)
                c.rect(18, 0 + by, 19, 2 + by, L)
                c.rect(8, 5 + by, 9, 8 + by, M)
                c.rect(22, 5 + by, 23, 9 + by, M)
                c.rect(8, 8 + by, 9, 11 + by, D)
                c.rect(22, 8 + by, 23, 11 + by, D)
                c.rect(20, 0 + by, 21, 1 + by, D)
            elif back:
                c.rect(9, 0 + by, 10, 2 + by, M)
                c.rect(13, 0 + by, 14, 1 + by, L)
                c.rect(17, 0 + by, 18, 1 + by, L)
                c.rect(21, 0 + by, 22, 2 + by, M)
                c.rect(8, 6 + by, 9, 10 + by, M)
                c.rect(22, 6 + by, 23, 10 + by, M)
            else:
                x0, x1 = (9, 13) if d == "E" else (18, 22)
                c.rect(x0, 0 + by, x1, 2 + by, M)
                c.rect(x0 + 1, 0 + by, x1 - 1, 0 + by, L)
                c.rect(x0, 2 + by, x1, 3 + by, D)
                c.rect(10 if d == "W" else 21, 7 + by, 11 if d == "W" else 22, 11 + by, D)
    return post


def hairback_fn(style):
    def fn(d, a, fr):
        by = mh.pose(a, fr)[0]
        c = mh.Cell()
        front = d in ("S", "SE", "SW")
        back = d in ("N", "NE", "NW")
        if style in ("largo", "ondas"):
            if front:
                c.rect(5, 7 + by, 8, 20 + by, D)
                c.rect(23, 7 + by, 26, 20 + by, D)
                c.rect(6, 8 + by, 7, 18 + by, M)
                c.rect(24, 8 + by, 25, 18 + by, M)
                c.rect(7, 18 + by, 9, 21 + by, D)
                c.rect(22, 18 + by, 24, 21 + by, D)
            elif back:
                c.rect(6, 9 + by, 9, 20 + by, D)
                c.rect(22, 9 + by, 25, 20 + by, D)
                c.rect(7, 10 + by, 8, 18 + by, M)
                c.rect(23, 10 + by, 24, 18 + by, M)
            elif d == "E":
                c.rect(7, 5 + by, 11, 10 + by, D)
                c.rect(5, 9 + by, 10, 19 + by, D)
                c.rect(6, 10 + by, 9, 18 + by, M)
                c.rect(5, 18 + by, 8, 20 + by, D)
            else:
                c.rect(20, 5 + by, 24, 10 + by, D)
                c.rect(21, 9 + by, 26, 19 + by, D)
                c.rect(22, 10 + by, 25, 18 + by, M)
                c.rect(23, 18 + by, 26, 20 + by, D)
        elif style == "coleta":
            if front:
                c.rect(24, 9 + by, 27, 17 + by, D)
                c.rect(25, 10 + by, 26, 15 + by, M)
            elif back:
                c.rect(13, 12 + by, 18, 22 + by, D)
                c.rect(14, 13 + by, 17, 20 + by, M)
            elif d == "E":
                c.rect(5, 6 + by, 9, 17 + by, D)
                c.rect(6, 8 + by, 8, 15 + by, M)
            else:
                c.rect(22, 6 + by, 26, 17 + by, D)
                c.rect(23, 8 + by, 25, 15 + by, M)
        elif style == "trenza":
            if front:
                c.rect(23, 11 + by, 26, 21 + by, D)
            elif back:
                c.rect(14, 11 + by, 18, 23 + by, D)
            elif d == "E":
                c.rect(7, 9 + by, 10, 21 + by, D)
                c.rect(8, 10 + by, 9, 19 + by, M)
            else:
                c.rect(21, 9 + by, 24, 21 + by, D)
                c.rect(22, 10 + by, 23, 19 + by, M)
        return c
    return fn


# ---------- barbas (id 0 = sin barba; 1..7 con hoja) ----------

def beard_cell(style, d, by):
    c = mh.Cell()
    src = d
    flip = False
    if d == "SW":
        src, flip = "SE", True
    elif d == "W":
        src, flip = "E", True
    if src in ("N", "NE", "NW"):
        return c
    if src in ("S", "SE"):
        if style == "sombra":
            for x in range(11, 21, 2):
                c.rect(x, 12 + by, x, 12 + by, M)
                c.rect(x + 1, 13 + by, x + 1, 13 + by, D)
        elif style == "bigote":
            c.rect(14, 11 + by, 17, 11 + by, M)
            c.rect(15, 12 + by, 16, 12 + by, D)
        elif style == "chivo":
            c.rect(14, 12 + by, 17, 14 + by, M)
            c.rect(15, 13 + by, 16, 15 + by, D)
            c.rect(15, 11 + by, 16, 11 + by, M)
        elif style == "corta":
            c.rect(11, 12 + by, 20, 13 + by, M)
            c.rect(11, 13 + by, 20, 14 + by, D)
            c.rect(12, 14 + by, 19, 14 + by, M)
            c.rect(10, 10 + by, 10, 13 + by, M)
            c.rect(21, 10 + by, 21, 13 + by, M)
        elif style == "media":
            c.rect(10, 11 + by, 21, 12 + by, M)
            c.rect(11, 12 + by, 20, 16 + by, M)
            c.rect(12, 16 + by, 19, 16 + by, D)
            c.rect(13, 13 + by, 18, 15 + by, D)
            c.rect(9, 9 + by, 10, 13 + by, M)
            c.rect(21, 9 + by, 22, 13 + by, M)
        elif style == "larga":
            c.rect(10, 11 + by, 21, 13 + by, M)
            c.rect(11, 13 + by, 20, 19 + by, M)
            c.rect(12, 19 + by, 19, 20 + by, D)
            c.rect(13, 14 + by, 18, 18 + by, D)
            c.rect(9, 9 + by, 10, 14 + by, M)
            c.rect(21, 9 + by, 22, 14 + by, M)
            c.rect(12, 16 + by, 13, 17 + by, L)
        elif style == "patillas":
            c.rect(9, 9 + by, 11, 15 + by, M)
            c.rect(20, 9 + by, 22, 15 + by, M)
            c.rect(10, 13 + by, 11, 15 + by, D)
            c.rect(20, 13 + by, 21, 15 + by, D)
            c.rect(15, 11 + by, 16, 11 + by, D)
    else:  # E
        if style == "sombra":
            for x in range(13, 20, 2):
                c.rect(x, 12 + by, x, 12 + by, M)
                c.rect(x + 1, 13 + by, x + 1, 13 + by, D)
        elif style == "bigote":
            c.rect(17, 11 + by, 20, 11 + by, M)
            c.rect(18, 12 + by, 19, 12 + by, D)
        elif style == "chivo":
            c.rect(15, 12 + by, 18, 14 + by, M)
            c.rect(16, 14 + by, 17, 15 + by, D)
        elif style == "corta":
            c.rect(12, 12 + by, 20, 13 + by, M)
            c.rect(12, 13 + by, 19, 14 + by, D)
            c.rect(13, 14 + by, 18, 14 + by, M)
        elif style == "media":
            c.rect(12, 11 + by, 20, 12 + by, M)
            c.rect(11, 12 + by, 19, 16 + by, M)
            c.rect(12, 16 + by, 18, 16 + by, D)
            c.rect(11, 9 + by, 11, 12 + by, M)
        elif style == "larga":
            c.rect(12, 11 + by, 20, 13 + by, M)
            c.rect(11, 13 + by, 19, 19 + by, M)
            c.rect(12, 19 + by, 18, 20 + by, D)
            c.rect(11, 9 + by, 11, 14 + by, M)
        elif style == "patillas":
            c.rect(11, 9 + by, 13, 15 + by, M)
            c.rect(18, 9 + by, 20, 14 + by, M)
            c.rect(12, 13 + by, 13, 15 + by, D)
            c.rect(17, 11 + by, 20, 11 + by, D)
    return c.mirror() if flip else c


def beard_post(style):
    def post(out, d, a, f):
        src = beard_cell(style, d, mh.pose(a, f)[0])
        for y in range(32):
            for x in range(32):
                if src.px[y][x][3]:
                    out.px[y][x] = src.px[y][x]
    return post


# ---------- paletas para la vista previa (solo docs) ----------

SKINS = [
    ((255, 226, 200), (244, 196, 160), (214, 154, 114)),
    ((255, 216, 180), (240, 185, 138), (206, 143, 96)),
    ((248, 207, 158), (230, 174, 122), (192, 136, 84)),
    ((240, 192, 144), (220, 160, 112), (180, 122, 78)),
    ((224, 170, 120), (198, 138, 88), (158, 104, 60)),
    ((214, 164, 112), (184, 134, 84), (144, 98, 56)),
    ((192, 138, 90), (162, 110, 66), (124, 80, 44)),
    ((168, 112, 63), (138, 86, 46), (102, 60, 30)),
    ((140, 90, 52), (110, 66, 36), (78, 44, 22)),
    ((110, 69, 38), (84, 50, 26), (58, 32, 16)),
    ((82, 48, 28), (60, 34, 18), (40, 20, 10)),
    ((62, 38, 24), (44, 26, 16), (28, 14, 8)),
]
HAIRCOLS = [
    ((74, 70, 88), (46, 44, 56), (28, 26, 36)),
    ((74, 48, 34), (47, 30, 20), (29, 18, 12)),
    ((138, 90, 54), (107, 66, 38), (74, 44, 24)),
    ((176, 122, 74), (140, 92, 50), (100, 64, 32)),
    ((184, 148, 88), (148, 114, 60), (106, 78, 38)),
    ((226, 190, 104), (191, 152, 70), (142, 108, 46)),
    ((242, 220, 150), (216, 188, 110), (168, 144, 76)),
    ((200, 100, 50), (156, 68, 32), (110, 44, 20)),
    ((216, 136, 72), (176, 100, 44), (126, 66, 26)),
    ((168, 168, 176), (126, 126, 136), (90, 90, 100)),
    ((242, 242, 246), (207, 207, 216), (168, 168, 180)),
    ((160, 90, 56), (122, 64, 36), (82, 42, 22)),
    ((106, 168, 240), (63, 123, 208), (41, 79, 156)),
    ((106, 208, 122), (58, 162, 84), (39, 110, 60)),
    ((240, 138, 200), (204, 88, 160), (148, 56, 116)),
    ((168, 136, 240), (122, 86, 204), (82, 52, 148)),
]
EYES = [(46, 32, 22), (90, 58, 34), (138, 106, 50), (184, 134, 46), (63, 122, 72),
        (106, 168, 96), (58, 106, 168), (106, 154, 216), (122, 136, 152), (200, 122, 42)]


def tint(c, pal):
    out = mh.Cell()
    for y in range(32):
        for x in range(32):
            p = c.px[y][x]
            if p[3] == 0:
                continue
            mx, mn = max(p[0], p[1], p[2]), min(p[0], p[1], p[2])
            if mx - mn < 8:
                s = 0 if p[0] > 209 else (1 if p[0] > 115 else 2)
                out.px[y][x] = pal[s] + (255,)
            else:
                out.px[y][x] = p
    return out


def comp_cell(d, build, skin, hair, hcol, beard, bcol, eyes, a="idle", fr=0):
    mw.set_sentinel()
    out = mh.Cell()
    def over(cell):
        for y in range(32):
            for x in range(32):
                if cell.px[y][x][3]:
                    out.px[y][x] = cell.px[y][x]
    if hair in (2, 6, 7, 8):
        over(tint(hairback_fn({2: "largo", 6: "ondas", 7: "coleta", 8: "trenza"}[hair])(d, a, fr), HAIRCOLS[hcol]))
    over(tint(mapped(d, a, fr, BODY_MAP, None, build), SKINS[skin]))
    over(tint(eyes_fn(d, a, fr), [EYES[eyes]] * 3))
    cloth = mapped(d, a, fr, mw.cloth_cats("verde"), None, build)
    over(cloth)
    if beard > 0:
        names = ["", "sombra", "bigote", "chivo", "corta", "media", "larga", "patillas"]
        bc = HAIRCOLS[hcol] if bcol < 0 else HAIRCOLS[bcol]
        over(tint(beard_cell(names[beard], d, mh.pose(a, fr)[0]), bc))
    if hair > 0:
        names = ["calvo", "corto", "largo", "mono", "cresta", "rizado", "ondas", "coleta", "trenza", "despeinado"]
        over(tint(mapped(d, a, fr, HAIR_MAP, hair_post(names[hair]), build), HAIRCOLS[hcol]))
    return out


def main():
    # cuerpos A y B
    mw.save_sheet("char_body_a", lambda d, a, f: mapped(d, a, f, BODY_MAP, None, "A"))
    mw.save_sheet("char_body_b", lambda d, a, f: mapped(d, a, f, BODY_MAP, None, "B"))
    # ojos (una hoja)
    mw.save_sheet("char_eyes", lambda d, a, f: eyes_fn(d, a, f))
    # peinados (id 1..9; 0 = calvo)
    styles = [None, "corto", "largo", "mono", "cresta", "rizado", "ondas", "coleta", "trenza", "despeinado"]
    for i in range(1, 10):
        post = hair_post(styles[i])
        mw.save_sheet("char_hair_%d" % i, lambda d, a, f, post=post: mapped(d, a, f, HAIR_MAP, post, "A"))
    for i, st in [(2, "largo"), (6, "ondas"), (7, "coleta"), (8, "trenza")]:
        fn = hairback_fn(st)
        mw.save_sheet("char_hairback_%d" % i, lambda d, a, f, fn=fn: fn(d, a, f))
    # barbas (id 1..7; 0 = sin barba)
    bnames = [None, "sombra", "bigote", "chivo", "corta", "media", "larga", "patillas"]
    for i in range(1, 8):
        fn = beard_post(bnames[i])
        mw.save_sheet("char_beard_%d" % i, lambda d, a, f, fn=fn: mapped(d, a, f, {}, fn, "A"))
    # ropa del cuerpo B
    for ck in mw.CLOTHES:
        if ck.startswith("_"):
            continue
        sheets_b = "clothes_%s_b" % ck
        mw.save_sheet(sheets_b, lambda d, a, f, ck=ck: mapped(d, a, f, mw.cloth_cats(ck), None, "B"))
        _ = sheets_b
    # vista previa (docs/character_preview.png): 6 columnas x 3 filas, celdas de 128 px
    rows = [
        [("S", "A", 0, 1, 0, 0, -1, 0), ("S", "A", 3, 2, 5, 4, -1, 4), ("S", "A", 7, 5, 7, 3, 0, 6),
         ("S", "A", 9, 4, 2, 2, -1, 2), ("S", "A", 2, 8, 8, 6, -1, 7), ("S", "A", 5, 9, 11, 7, -1, 1)],
        [("E", "A", 4, 1, 1, 5, -1, 5), ("W", "A", 4, 2, 3, 6, -1, 3), ("SE", "A", 6, 6, 4, 1, -1, 8),
         ("N", "A", 3, 6, 6, 0, -1, 0), ("NE", "A", 8, 7, 0, 5, -1, 9), ("NW", "A", 10, 9, 10, 7, -1, 4)],
        [("S", "B", 2, 1, 0, 1, -1, 0), ("S", "B", 5, 5, 2, 2, -1, 9), ("S", "B", 8, 8, 7, 5, -1, 5),
         ("S", "B", 11, 3, 5, 6, -1, 6), ("SE", "B", 7, 8, 3, 6, -1, 6), ("E", "B", 9, 7, 8, 4, -1, 8)],
    ]
    cell, sc = 32, 4
    big = Image.new("RGBA", (cell * sc * 6, cell * sc * len(rows) + 8 * sc), (54, 68, 58, 255))
    for ry, row in enumerate(rows):
        for cx, (d, bld, sk, hr, hc, bd, bc, ey) in enumerate(row):
            c = comp_cell(d, bld, sk, hr, hc, bd, bc, ey)
            for y in range(32):
                for x in range(32):
                    p = c.px[y][x]
                    if p[3]:
                        gx = cx * cell * sc + x * sc
                        gy = ry * cell * sc + y * sc + 8 * sc
                        for dy in range(sc):
                            for dx in range(sc):
                                big.putpixel((gx + dx, gy + dy), p)
    big.save("docs/character_preview.png")
    print("capas de personaje generadas")


if __name__ == "__main__":
    main()
