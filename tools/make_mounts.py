"""Genera las hojas de montura y jinete (48 px) en game/assets/wardrobe/.

Capas (10 columnas x 8 filas, mismas animaciones que hero_sheet):
  mount_<caballo>_<clave>.png  caballo + montura (sin jinete)
  ride_<clave>.png             jinete (ropa de aventurero o conjunto)
  ridehair_<peinado>_<color>.png  pelo del jinete (solo aventurero)
  ridemask_<mascara>.png       mascara del jinete (todos los aspectos)
clave = ropa (verde..negro) o conjunto (guerrero, orco, mago).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_wardrobe as mw
from PIL import Image
from death_frames import add_death_columns

OUT = mw.OUT
COLS = mw.COLS
DIRS = mw.DIRS
FRAMES = mw.FRAMES
NONE = mw.NONE

SKIN = mw.SKIN
SKIN_D = mw.SKIN_D
EYE = mw.EYE

MS = 48
HORSE_EYE = (32, 26, 30, 255)
HORSE_HOOF = (52, 44, 40, 255)
REIN = (74, 52, 36, 255)

COW_MOUNT = "vaca"

HORSES = {
    "caballo": ((126, 88, 54, 255), (88, 58, 34, 255), (160, 118, 74, 255), (58, 40, 28, 255)),
    "caballo_blanco": ((228, 226, 220, 255), (178, 178, 186, 255), (248, 248, 246, 255), (196, 196, 206, 255)),
    "caballo_negro": ((74, 68, 82, 255), (44, 40, 54, 255), (112, 106, 126, 255), (26, 22, 32, 255)),
    "lobo": ((122, 128, 142, 255), (82, 88, 104, 255), (162, 170, 186, 255), (56, 60, 74, 255)),
    "jabali": ((124, 90, 60, 255), (84, 58, 38, 255), (162, 124, 88, 255), (62, 42, 28, 255)),
}


class G:
    def __init__(self, s):
        self.s = s
        self.px = [[NONE for _ in range(s)] for _ in range(s)]

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                if 0 <= x < self.s and 0 <= y < self.s:
                    self.px[y][x] = c

    def mirror(self):
        out = G(self.s)
        for y in range(self.s):
            for x in range(self.s):
                out.px[y][x] = self.px[y][self.s - 1 - x]
        return out


def pose_quad(a, fr):
    if a == "idle":
        return (1 if fr == 1 else 0), 0
    ph = [2, 0, -2, 0] if a == "walk" else [3, 0, -3, 0]
    s = ph[fr % 4]
    return (1 if s == 0 else 0), s


def view_of(d):
    if d in ("E", "SE", "NE"):
        return "side", False
    if d in ("W", "SW", "NW"):
        return "side", True
    if d == "S":
        return "front", False
    return "back", False


def _leg(c, x, top, foot, dx, color, width=3, hoof=HORSE_HOOF, toe=0):
    n = max(1, foot - top)
    for y in range(int(top), int(foot) + 1):
        ox = int(round(dx * (y - top) / n))
        c.rect(x + ox, y, x + ox + width - 1 + (toe if y >= foot - 1 else 0), y, hoof if y >= foot - 1 else color)


def saddle_cols(pal):
    t = pal["tunic"]
    return t[2], t[0], t[1]


def horse_side(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    # patas lejanas
    for x, d in ((9, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 44 - lift, d, body_d)
    # cola
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    for y in range(22 + b, 38 + b):
        t = (y - (22 + b)) / 15.0
        x = 5 - int(round(t * 3)) + int(round(sway * t))
        c.rect(x, y, x + 2, y, mane)
    # cuerpo
    c.rect(6, 23 + b, 35, 34 + b, body)
    c.rect(9, 23 + b, 31, 23 + b, body_l)
    c.rect(8, 33 + b, 34, 34 + b, body_d)
    c.rect(6, 23 + b, 6, 23 + b, NONE)
    c.rect(35, 23 + b, 35, 23 + b, NONE)
    # cuello
    for y in range(12 + b, 25 + b):
        x0 = 29 + int(round((24 - (y - b)) * 0.45))
        c.rect(x0, y, x0 + 6, y, body)
        if y >= 16 + b:
            c.rect(x0 + 6, y, x0 + 6, y, body_l if y < 23 + b else body)
    # cabeza
    c.rect(35, 9 + b, 42, 16 + b, body)
    c.rect(41, 12 + b, 46, 17 + b, body)
    c.rect(43, 13 + b, 45, 14 + b, body_l)
    c.rect(37, 17 + b, 45, 17 + b, body_d)
    c.rect(40, 11 + b, 41, 11 + b, HORSE_EYE)
    c.rect(45, 15 + b, 45, 15 + b, HORSE_EYE)
    c.rect(46, 12 + b, 46, 16 + b, body_d)
    # oreja
    c.rect(36, 6 + b, 38, 8 + b, body)
    c.rect(36, 6 + b, 36, 6 + b, NONE)
    c.rect(38, 6 + b, 38, 6 + b, NONE)
    c.rect(37, 7 + b, 37, 8 + b, body_d)
    # crin y flequillo
    c.rect(35, 8 + b, 40, 10 + b, mane)
    for y in range(10 + b, 25 + b):
        x0 = 29 + int(round((24 - (y - b)) * 0.45))
        c.rect(x0, y, x0 + 1, y, mane)
        if (y - b) % 3 == 0:
            c.rect(x0 - 1, y, x0 - 1, y + 1, mane)
    # rienda
    c.rect(30, 16 + b, 42, 16 + b, mane)
    c.rect(43, 15 + b, 44, 15 + b, mane)
    # montura
    c.rect(12, 20 + b, 27, 21 + b, blanket)
    c.rect(13, 22 + b, 25, 26 + b, flap)
    c.rect(13, 26 + b, 25, 26 + b, trim)
    c.rect(13, 22 + b, 13, 26 + b, trim)
    c.rect(14, 25 + b, 24, 25 + b, trim)
    c.rect(14, 27 + b, 15, 33 + b, trim)
    # patas cercanas
    for x, d in ((12, s), (27, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 45 - lift, d, body, toe=1 if x > 20 else 0)


def horse_front(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    # patas traseras lejanas (asoman entre las delanteras)
    for x, d in ((16, -s), (28, s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    # cuerpo / pecho
    c.rect(11, 22 + b, 36, 35 + b, body)
    for x, y in ((11, 22 + b), (36, 22 + b), (12, 22 + b), (35, 22 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(15, 22 + b, 32, 22 + b, body_l)
    c.rect(13, 34 + b, 34, 35 + b, body_d)
    c.rect(11, 25 + b, 12, 33 + b, body_d)
    c.rect(35, 25 + b, 36, 33 + b, body_d)
    # patas delanteras
    for x, d in ((14, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 45 - lift, 0, body, width=4)
    # montura
    c.rect(10, 20 + b, 37, 22 + b, flap)
    c.rect(10, 22 + b, 37, 22 + b, trim)
    c.rect(10, 20 + b, 12, 21 + b, blanket)
    c.rect(35, 20 + b, 37, 21 + b, blanket)


def horse_front_head(c, hm, b, s):
    # cuello y cabeza en primer plano sobre el regazo del jinete (debajo de su cara)
    body, body_d, body_l, mane = hm
    # cuello
    c.rect(20, 21 + b, 27, 31 + b, body)
    c.rect(20, 23 + b, 21, 31 + b, body_l)
    c.rect(26, 22 + b, 27, 31 + b, body_d)
    c.rect(20, 31 + b, 27, 31 + b, body_d)
    # cabeza
    c.rect(19, 15 + b, 28, 23 + b, body)
    for x, y in ((19, 15 + b), (28, 15 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(20, 15 + b, 27, 15 + b, body_l)
    c.rect(19, 17 + b, 20, 22 + b, body_l)
    c.rect(28, 17 + b, 28, 23 + b, body_d)
    # hocico
    c.rect(21, 22 + b, 26, 26 + b, body_l)
    c.rect(21, 25 + b, 26, 26 + b, body_d)
    c.rect(22, 23 + b, 22, 23 + b, HORSE_EYE)
    c.rect(25, 23 + b, 25, 23 + b, HORSE_EYE)
    # ojos
    c.rect(21, 19 + b, 22, 20 + b, HORSE_EYE)
    c.rect(25, 19 + b, 26, 20 + b, HORSE_EYE)
    c.rect(21, 19 + b, 21, 19 + b, (255, 255, 255, 255))
    c.rect(25, 19 + b, 25, 19 + b, (255, 255, 255, 255))
    # orejas
    for ex in (18, 28):
        c.rect(ex, 11 + b, ex + 2, 15 + b, body)
        c.rect(ex, 11 + b, ex, 11 + b, NONE)
        c.rect(ex + 2, 11 + b, ex + 2, 11 + b, NONE)
        c.rect(ex + 1, 12 + b, ex + 1, 15 + b, body_d)
    # crin, flequillo y correas
    c.rect(20, 14 + b, 27, 15 + b, mane)
    c.rect(19, 16 + b, 19, 21 + b, mane)
    c.rect(28, 16 + b, 28, 21 + b, mane)
    c.rect(19, 21 + b, 28, 21 + b, mane)
    c.rect(19, 24 + b, 20, 30 + b, mane)
    c.rect(27, 24 + b, 28, 30 + b, mane)


def horse_back(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    # patas delanteras lejanas
    for x, d in ((16, s), (28, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    # cabeza y orejas asomando por encima del jinete
    c.rect(21, 5 + b, 27, 11 + b, body)
    for ex in (17, 28):
        c.rect(ex, 5 + b, ex + 2, 9 + b, body)
        c.rect(ex, 5 + b, ex, 5 + b, NONE)
        c.rect(ex + 2, 5 + b, ex + 2, 5 + b, NONE)
        c.rect(ex + 1, 6 + b, ex + 1, 9 + b, body_d)
    c.rect(22, 5 + b, 26, 10 + b, mane)
    # grupa
    c.rect(11, 21 + b, 36, 35 + b, body)
    for x, y in ((11, 21 + b), (36, 21 + b), (12, 21 + b), (35, 21 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(15, 21 + b, 32, 21 + b, body_l)
    c.rect(13, 34 + b, 34, 35 + b, body_d)
    c.rect(11, 24 + b, 12, 33 + b, body_d)
    c.rect(35, 24 + b, 36, 33 + b, body_d)
    # patas traseras
    for x, d in ((14, -s), (29, s)):
        lift = max(0, d - 1)
        _leg(c, x, 33 + b, 45 - lift, 0, body, width=4)
    # cola
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    for y in range(21 + b, 40 + b):
        t = (y - (21 + b)) / 18.0
        x = 23 + int(round(sway * t))
        w = 1 if y > 34 + b else 0
        c.rect(x - w, y, x + 2 + w, y, mane)
    # montura
    c.rect(10, 20 + b, 37, 23 + b, flap)
    c.rect(10, 23 + b, 37, 23 + b, trim)
    c.rect(10, 20 + b, 12, 22 + b, blanket)
    c.rect(35, 20 + b, 37, 22 + b, blanket)
    c.rect(13, 24 + b, 14, 33 + b, trim)
    c.rect(33, 24 + b, 34, 33 + b, trim)



# ---------- lobo y jabali ----------

def wolf_side(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((13, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, d, body_d, width=3)
    # cola poblada
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    for i in range(12):
        y = 24 + b + i
        x = 8 - min(3, i // 3) + (sway if i > 6 else 0)
        w = 2 + (1 if 3 <= i <= 9 else 0)
        c.rect(x, y, x + w, y, mane if i % 3 else body_d)
    c.rect(5, 31 + b, 8, 34 + b, body_l)
    # cuerpo
    c.rect(8, 25 + b, 34, 34 + b, body)
    c.rect(10, 25 + b, 31, 25 + b, body_l)
    c.rect(9, 33 + b, 33, 34 + b, body_d)
    c.rect(8, 26 + b, 8, 32 + b, body_d)
    # cuello y cabeza
    c.rect(31, 17 + b, 38, 27 + b, body)
    c.rect(31, 17 + b, 33, 20 + b, mane)
    c.rect(37, 15 + b, 45, 22 + b, body)
    c.rect(38, 15 + b, 43, 15 + b, body_l)
    c.rect(43, 19 + b, 47, 23 + b, body_l)
    c.rect(46, 19 + b, 47, 20 + b, HORSE_EYE)
    c.rect(40, 18 + b, 41, 19 + b, HORSE_EYE)
    c.rect(45, 22 + b, 47, 22 + b, body_d)
    for ex, ey in ((36, 11), (40, 12)):
        c.rect(ex, ey + b, ex + 2, ey + 4 + b, body)
        c.rect(ex, ey + b, ex, ey + b, NONE)
        c.rect(ex + 2, ey + b, ex + 2, ey + b, NONE)
        c.rect(ex + 1, ey + 2 + b, ex + 1, ey + 4 + b, body_d)
    for x in range(32, 44, 2):
        c.rect(x, 13 + b + (1 if x % 3 == 0 else 0), x, 16 + b, mane)
    # montura
    c.rect(13, 22 + b, 28, 23 + b, blanket)
    c.rect(14, 24 + b, 26, 27 + b, flap)
    c.rect(14, 27 + b, 26, 27 + b, trim)
    c.rect(14, 24 + b, 14, 27 + b, trim)
    c.rect(15, 28 + b, 16, 33 + b, trim)
    # patas cercanas
    for x, d in ((16, s), (25, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 35 + b, 45 - lift, d, body, width=3)


def wolf_front(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((16, -s), (28, s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    c.rect(12, 24 + b, 35, 35 + b, body)
    for x, y in ((12, 24 + b), (35, 24 + b), (13, 24 + b), (34, 24 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(16, 24 + b, 31, 24 + b, body_l)
    c.rect(20, 27 + b, 27, 34 + b, body_l)
    c.rect(14, 34 + b, 33, 35 + b, body_d)
    c.rect(12, 27 + b, 13, 33 + b, body_d)
    c.rect(34, 27 + b, 35, 33 + b, body_d)
    for x, d in ((14, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 45 - lift, 0, body, width=4)
    c.rect(11, 22 + b, 36, 24 + b, flap)
    c.rect(11, 24 + b, 36, 24 + b, trim)
    c.rect(11, 22 + b, 13, 23 + b, blanket)
    c.rect(34, 22 + b, 36, 23 + b, blanket)


def wolf_front_head(c, hm, b, s):
    body, body_d, body_l, mane = hm
    c.rect(20, 21 + b, 27, 31 + b, body)
    c.rect(21, 23 + b, 23, 31 + b, body_l)
    c.rect(18, 15 + b, 29, 24 + b, body)
    for x, y in ((18, 15 + b), (29, 15 + b), (18, 24 + b), (29, 24 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(20, 15 + b, 27, 15 + b, body_l)
    c.rect(18, 17 + b, 19, 23 + b, body_l)
    c.rect(28, 17 + b, 29, 23 + b, body_d)
    c.rect(20, 22 + b, 27, 27 + b, body_l)
    c.rect(21, 25 + b, 23, 26 + b, HORSE_EYE)
    c.rect(24, 25 + b, 26, 26 + b, HORSE_EYE)
    c.rect(20, 27 + b, 27, 27 + b, body_d)
    c.rect(17, 20 + b, 18, 23 + b, body_l)
    c.rect(29, 20 + b, 30, 23 + b, body_l)
    c.rect(20, 19 + b, 21, 20 + b, HORSE_EYE)
    c.rect(26, 19 + b, 27, 20 + b, HORSE_EYE)
    for ex in (17, 28):
        c.rect(ex, 10 + b, ex + 2, 15 + b, body)
        c.rect(ex, 10 + b, ex, 10 + b, NONE)
        c.rect(ex + 2, 10 + b, ex + 2, 10 + b, NONE)
        c.rect(ex + 1, 12 + b, ex + 1, 15 + b, body_d)
    for x in range(20, 28, 2):
        c.rect(x, 13 + b, x, 15 + b, mane)


def wolf_back(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((16, s), (28, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    c.rect(21, 5 + b, 27, 11 + b, body)
    for ex in (17, 28):
        c.rect(ex, 5 + b, ex + 2, 10 + b, body)
        c.rect(ex, 5 + b, ex, 5 + b, NONE)
        c.rect(ex + 2, 5 + b, ex + 2, 5 + b, NONE)
        c.rect(ex + 1, 7 + b, ex + 1, 10 + b, body_d)
    c.rect(22, 5 + b, 26, 10 + b, mane)
    c.rect(12, 23 + b, 35, 35 + b, body)
    for x, y in ((12, 23 + b), (35, 23 + b), (13, 23 + b), (34, 23 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(16, 23 + b, 31, 23 + b, body_l)
    c.rect(14, 34 + b, 33, 35 + b, body_d)
    c.rect(12, 26 + b, 13, 33 + b, body_d)
    c.rect(34, 26 + b, 35, 33 + b, body_d)
    for x, d in ((14, -s), (29, s)):
        lift = max(0, d - 1)
        _leg(c, x, 33 + b, 45 - lift, 0, body, width=4)
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    for y in range(23 + b, 41 + b):
        t = (y - (23 + b)) / 18.0
        x = 22 + int(round(sway * t * 1.5))
        w = 2 + (1 if y > 28 + b else 0)
        c.rect(x, y, x + w, y, mane if y % 4 else body_d)
    c.rect(22, 39 + b, 25, 41 + b, body_l)
    c.rect(11, 22 + b, 36, 24 + b, flap)
    c.rect(11, 24 + b, 36, 24 + b, trim)
    c.rect(11, 22 + b, 13, 23 + b, blanket)
    c.rect(34, 22 + b, 36, 23 + b, blanket)
    c.rect(14, 25 + b, 15, 33 + b, trim)
    c.rect(32, 25 + b, 33, 33 + b, trim)


def boar_side(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((12, s), (28, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 35 + b, 43 - lift, d, body_d, width=4)
    c.rect(7, 24 + b, 34, 35 + b, body)
    c.rect(9, 24 + b, 33, 24 + b, body_l)
    c.rect(8, 34 + b, 33, 35 + b, body_d)
    c.rect(7, 26 + b, 7, 32 + b, body_d)
    for x in range(10, 34, 2):
        c.rect(x, 22 + b + (1 if x % 4 == 0 else 0), x, 23 + b, mane)
    c.rect(32, 20 + b, 42, 31 + b, body)
    c.rect(33, 20 + b, 41, 20 + b, body_l)
    c.rect(40, 24 + b, 46, 29 + b, body_l)
    c.rect(44, 25 + b, 47, 29 + b, body_l)
    c.rect(46, 26 + b, 47, 27 + b, HORSE_EYE)
    c.rect(37, 23 + b, 38, 24 + b, HORSE_EYE)
    c.rect(44, 29 + b, 47, 30 + b, body_d)
    # colmillo
    c.rect(42, 28 + b, 43, 30 + b, (240, 232, 206, 255))
    c.rect(42, 28 + b, 42, 28 + b, (255, 255, 255, 255))
    c.rect(34, 16 + b, 37, 20 + b, body)
    c.rect(35, 17 + b, 36, 19 + b, body_d)
    c.rect(5, 26 + b, 7, 27 + b, mane)
    c.rect(4, 27 + b, 5, 30 + b, mane)
    c.rect(13, 21 + b, 28, 22 + b, blanket)
    c.rect(14, 23 + b, 26, 27 + b, flap)
    c.rect(14, 27 + b, 26, 27 + b, trim)
    c.rect(14, 23 + b, 14, 27 + b, trim)
    c.rect(15, 28 + b, 16, 34 + b, trim)
    for x, d in ((15, s), (24, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 44 - lift, d, body, width=5)


def boar_front(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((15, -s), (29, s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    c.rect(10, 23 + b, 37, 35 + b, body)
    for x, y in ((10, 23 + b), (37, 23 + b), (11, 23 + b), (36, 23 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(14, 23 + b, 33, 23 + b, body_l)
    c.rect(12, 34 + b, 35, 35 + b, body_d)
    c.rect(10, 26 + b, 11, 33 + b, body_d)
    c.rect(36, 26 + b, 37, 33 + b, body_d)
    for x, d in ((13, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 34 + b, 45 - lift, 0, body, width=5)
    c.rect(9, 21 + b, 38, 24 + b, flap)
    c.rect(9, 24 + b, 38, 24 + b, trim)
    c.rect(9, 21 + b, 12, 23 + b, blanket)
    c.rect(35, 21 + b, 38, 23 + b, blanket)


def boar_front_head(c, hm, b, s):
    body, body_d, body_l, mane = hm
    c.rect(17, 14 + b, 31, 22 + b, body)
    c.rect(19, 14 + b, 29, 14 + b, body_l)
    c.rect(17, 15 + b, 18, 21 + b, body_l)
    c.rect(30, 16 + b, 31, 22 + b, body_d)
    # hocico
    c.rect(19, 21 + b, 29, 28 + b, body_l)
    c.rect(19, 27 + b, 29, 28 + b, body_d)
    c.rect(21, 24 + b, 22, 25 + b, HORSE_EYE)
    c.rect(26, 24 + b, 27, 25 + b, HORSE_EYE)
    # colmillos
    for x in (18, 29):
        c.rect(x, 23 + b, x + 1, 27 + b, (240, 232, 206, 255))
        c.rect(x, 23 + b, x, 23 + b, (255, 255, 255, 255))
    # ojos y orejas
    c.rect(20, 18 + b, 21, 19 + b, HORSE_EYE)
    c.rect(27, 18 + b, 28, 19 + b, HORSE_EYE)
    for ex in (17, 29):
        c.rect(ex, 10 + b, ex + 2, 15 + b, body)
        c.rect(ex, 10 + b, ex, 10 + b, NONE)
        c.rect(ex + 2, 10 + b, ex + 2, 10 + b, NONE)
        c.rect(ex + 1, 12 + b, ex + 1, 15 + b, body_d)
    for x in range(19, 30, 2):
        c.rect(x, 12 + b, x, 14 + b, mane)


def boar_back(c, hm, pal, b, s):
    body, body_d, body_l, mane = hm
    blanket, flap, trim = saddle_cols(pal)
    for x, d in ((15, s), (29, -s)):
        lift = max(0, d - 1)
        _leg(c, x, 36 + b, 44 - lift, 0, body_d, width=3)
    c.rect(22, 5 + b, 26, 11 + b, body)
    for ex in (17, 28):
        c.rect(ex, 5 + b, ex + 2, 10 + b, body)
        c.rect(ex, 5 + b, ex, 5 + b, NONE)
        c.rect(ex + 2, 5 + b, ex + 2, 5 + b, NONE)
        c.rect(ex + 1, 7 + b, ex + 1, 10 + b, body_d)
    c.rect(22, 5 + b, 26, 10 + b, mane)
    c.rect(10, 22 + b, 37, 35 + b, body)
    for x, y in ((10, 22 + b), (37, 22 + b), (11, 22 + b), (36, 22 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(14, 22 + b, 33, 22 + b, body_l)
    c.rect(12, 34 + b, 35, 35 + b, body_d)
    c.rect(10, 25 + b, 11, 33 + b, body_d)
    c.rect(36, 25 + b, 37, 33 + b, body_d)
    for x in range(12, 36, 2):
        c.rect(x, 20 + b + (1 if x % 4 == 0 else 0), x, 21 + b, mane)
    for x, d in ((13, -s), (29, s)):
        lift = max(0, d - 1)
        _leg(c, x, 33 + b, 45 - lift, 0, body, width=5)
    # rabo
    c.rect(23, 23 + b, 25, 25 + b, mane)
    c.rect(24, 26 + b, 26, 29 + b, mane)
    c.rect(23, 29 + b, 24, 31 + b, mane)
    c.rect(9, 21 + b, 38, 24 + b, flap)
    c.rect(9, 24 + b, 38, 24 + b, trim)
    c.rect(9, 21 + b, 12, 23 + b, blanket)
    c.rect(35, 21 + b, 38, 23 + b, blanket)
    c.rect(13, 25 + b, 14, 33 + b, trim)
    c.rect(33, 25 + b, 34, 33 + b, trim)


def ride_palette(key):
    if key in ("guerrero", "orco", "mago"):
        d = mw.CLOTHES["_" + key]
        if key == "guerrero":
            skin, skin_d, eye = (176, 186, 200, 255), (120, 130, 148, 255), (28, 32, 44, 255)
            hair = ((200, 62, 52, 255), (140, 40, 36, 255), (236, 110, 92, 255))
        elif key == "orco":
            skin, skin_d, eye = (106, 154, 74, 255), (76, 116, 54, 255), (28, 26, 22, 255)
            hair = ((42, 44, 36, 255), (28, 30, 24, 255), (66, 70, 56, 255))
        else:
            skin, skin_d, eye = SKIN, SKIN_D, EYE
            hair = ((58, 62, 150, 255), (40, 42, 110, 255), (90, 96, 190, 255))
        return {
            "tunic": d["tunic"], "scarf": d["scarf"], "pants": d["pants"], "boot": d["boot"],
            "belt": d["belt"], "gold": d["gold"], "skin": skin, "skin_d": skin_d, "eye": eye,
            "extra": key, "hair": hair, "robe": key == "mago",
        }
    c = mw.CLOTHES[key]
    return {
        "tunic": c["tunic"], "scarf": c["scarf"], "pants": c["pants"], "boot": c["boot"],
        "belt": c["belt"], "gold": c["gold"],
        "skin": SKIN, "skin_d": SKIN_D, "eye": EYE, "extra": "", "hair": None, "robe": False,
    }


def rider_side(c, pal, b, s):
    t, td, tl = pal["tunic"]
    sc, sd = pal["scarf"]
    p, pd = pal["pants"]
    bo, bd = pal["boot"]
    sk, skd = pal["skin"], pal["skin_d"]
    gold = pal["gold"]
    # pierna
    c.rect(17, 19 + b, 25, 23 + b, p)
    c.rect(17, 23 + b, 25, 23 + b, pd)
    c.rect(23, 24 + b, 26, 31 + b, p)
    c.rect(23, 24 + b, 23, 31 + b, pd)
    c.rect(23, 32 + b, 27, 36 + b, bo)
    c.rect(27, 34 + b, 29, 36 + b, bo)
    c.rect(23, 36 + b, 29, 36 + b, bd)
    # torso
    c.rect(16, 10 + b, 25, 20 + b, t)
    c.rect(23, 11 + b, 25, 17 + b, tl)
    c.rect(16, 11 + b, 17, 20 + b, td)
    c.rect(16, 20 + b, 25, 20 + b, td)
    if pal.get("robe"):
        c.rect(15, 18 + b, 27, 25 + b, t)
        c.rect(15, 25 + b, 27, 25 + b, gold)
        c.rect(15, 18 + b, 16, 25 + b, td)
    # cinturon
    c.rect(16, 18 + b, 25, 19 + b, pal["belt"])
    c.rect(21, 18 + b, 22, 19 + b, gold)
    # brazo
    c.rect(21, 11 + b, 25, 14 + b, td)
    c.rect(25, 14 + b, 29, 16 + b, t)
    c.rect(28, 16 + b, 30, 17 + b, sk)
    # bufanda
    c.rect(16, 8 + b, 26, 10 + b, sc)
    c.rect(16, 10 + b, 26, 10 + b, sd)
    sw = 1 if s > 0 else (-1 if s < 0 else 0)
    c.rect(14 + sw, 9 + b, 16 + sw, 14 + b, sd)
    # cabeza
    c.rect(17, 1 + b, 25, 9 + b, sk)
    c.rect(26, 5 + b, 26, 6 + b, sk)
    c.rect(18, 9 + b, 25, 9 + b, skd)
    c.rect(17, 2 + b, 17, 8 + b, skd)
    c.rect(22, 5 + b, 23, 6 + b, pal["eye"])
    c.rect(24, 8 + b, 25, 8 + b, skd)


def rider_legs(c, b, p, pd, bo, bd):
    """Piernas del jinete en vistas frontal y trasera (simetricas, con bota)."""
    for flip in (False, True):
        def mx(x, flip=flip):
            return 47 - x if flip else x
        def rr(xa, xb, y, col):
            x0, x1 = sorted((mx(xa), mx(xb)))
            c.rect(x0, y, x1, y, col)
        # muslo hacia fuera
        for y, xa, xb in ((21, 15, 20), (22, 14, 20), (23, 13, 19), (24, 13, 18), (25, 12, 17)):
            rr(xa, xb, y + b, p)
            inner = mx(xa) if flip else mx(xb)
            c.rect(inner, y + b, inner, y + b, pd)
        # pantorrilla
        for y in range(26, 30):
            rr(12, 15, y + b, p)
            outer = mx(15) if flip else mx(12)
            c.rect(outer, y + b, outer, y + b, pd)
        # bota
        for y in range(30, 36):
            rr(11, 16, y + b, bo if y < 35 else bd)
            edge = mx(16) if flip else mx(11)
            c.rect(edge, y + b, edge, y + b, bd)
        rr(9, 16, 34 + b, bo)
        rr(9, 16, 35 + b, bd)


def rider_front(c, pal, b, s):
    t, td, tl = pal["tunic"]
    sc, sd = pal["scarf"]
    p, pd = pal["pants"]
    bo, bd = pal["boot"]
    sk, skd = pal["skin"], pal["skin_d"]
    gold = pal["gold"]
    # piernas a los lados: muslo hacia fuera, pantorrilla y bota sobre el flanco
    rider_legs(c, b, p, pd, bo, bd)
    # torso
    c.rect(17, 10 + b, 30, 20 + b, t)
    c.rect(17, 11 + b, 19, 19 + b, tl)
    c.rect(28, 11 + b, 30, 19 + b, td)
    c.rect(18, 20 + b, 29, 20 + b, td)
    if pal.get("robe"):
        c.rect(14, 17 + b, 33, 25 + b, t)
        c.rect(14, 25 + b, 33, 25 + b, gold)
        c.rect(14, 17 + b, 16, 25 + b, td)
        c.rect(31, 17 + b, 33, 25 + b, td)
    # cinturon
    c.rect(17, 18 + b, 30, 19 + b, pal["belt"])
    c.rect(23, 18 + b, 24, 19 + b, gold)
    # brazos
    c.rect(13, 11 + b, 17, 18 + b, td)
    c.rect(30, 11 + b, 34, 18 + b, t)
    c.rect(14, 18 + b, 16, 19 + b, sk)
    c.rect(31, 18 + b, 33, 19 + b, sk)
    # riendas
    for i in range(4):
        c.rect(15 + i, 20 + b - i, 16 + i, 20 + b - i, REIN)
        c.rect(29 - i, 20 + b - i, 30 - i, 20 + b - i, REIN)
    # bufanda
    c.rect(16, 8 + b, 31, 10 + b, sc)
    c.rect(16, 10 + b, 31, 10 + b, sd)
    c.rect(13, 10 + b, 15, 15 + b, sd)
    # cabeza
    c.rect(18, 1 + b, 29, 9 + b, sk)
    c.rect(17, 4 + b, 17, 5 + b, sk)
    c.rect(30, 4 + b, 30, 5 + b, sk)
    c.rect(19, 9 + b, 28, 9 + b, skd)
    c.rect(20, 5 + b, 21, 6 + b, pal["eye"])
    c.rect(26, 5 + b, 27, 6 + b, pal["eye"])
    c.rect(23, 8 + b, 24, 8 + b, skd)


def rider_back(c, pal, b, s):
    t, td, tl = pal["tunic"]
    sc, sd = pal["scarf"]
    p, pd = pal["pants"]
    bo, bd = pal["boot"]
    sk, skd = pal["skin"], pal["skin_d"]
    gold = pal["gold"]
    # piernas a los lados: muslo hacia fuera, pantorrilla y bota sobre el flanco
    rider_legs(c, b, p, pd, bo, bd)
    # torso (espalda)
    c.rect(17, 10 + b, 30, 20 + b, t)
    c.rect(17, 11 + b, 19, 19 + b, tl)
    c.rect(28, 11 + b, 30, 19 + b, td)
    c.rect(18, 20 + b, 29, 20 + b, td)
    c.rect(23, 11 + b, 24, 17 + b, td)
    if pal.get("robe"):
        c.rect(14, 17 + b, 33, 25 + b, t)
        c.rect(14, 25 + b, 33, 25 + b, gold)
        c.rect(14, 17 + b, 16, 25 + b, td)
        c.rect(31, 17 + b, 33, 25 + b, td)
    # cinturon
    c.rect(17, 18 + b, 30, 19 + b, pal["belt"])
    c.rect(21, 18 + b, 22, 19 + b, gold)
    # brazos
    c.rect(13, 11 + b, 17, 18 + b, t)
    c.rect(30, 11 + b, 34, 18 + b, td)
    c.rect(14, 18 + b, 16, 19 + b, sk)
    c.rect(31, 18 + b, 33, 19 + b, sk)
    # bufanda
    c.rect(16, 8 + b, 31, 10 + b, sc)
    c.rect(16, 10 + b, 31, 10 + b, sd)
    sw = 1 if s > 0 else (-1 if s < 0 else 0)
    c.rect(32 + sw, 10 + b, 34 + sw, 15 + b, sd)
    # cabeza (nuca)
    c.rect(18, 1 + b, 29, 9 + b, sk)
    c.rect(17, 4 + b, 17, 5 + b, sk)
    c.rect(30, 4 + b, 30, 5 + b, sk)
    c.rect(19, 9 + b, 28, 9 + b, skd)


def rider_extra(c, pal, view, b, s):
    ex = pal.get("extra", "")
    t, td, tl = pal["tunic"]
    gold = pal["gold"]
    if ex == "warrior":
        if view == "side":
            c.rect(18, 10 + b, 23, 12 + b, tl)
            c.rect(18, 12 + b, 23, 12 + b, gold)
            c.rect(19, 10 + b, 19, 11 + b, gold)
        else:
            for x0 in (13, 30):
                c.rect(x0, 10 + b, x0 + 4, 12 + b, tl)
                c.rect(x0, 12 + b, x0 + 4, 12 + b, gold)
    elif ex == "orc":
        white = (238, 232, 206, 255)
        if view == "side":
            c.rect(24, 8 + b, 25, 9 + b, white)
            c.rect(21, 4 + b, 23, 4 + b, pal["skin_d"])
        elif view == "front":
            c.rect(21, 8 + b, 22, 9 + b, white)
            c.rect(25, 8 + b, 26, 9 + b, white)
            c.rect(20, 4 + b, 22, 4 + b, pal["skin_d"])
            c.rect(26, 4 + b, 28, 4 + b, pal["skin_d"])
    elif ex == "mage":
        hat = (58, 62, 150, 255)
        hatd = (36, 38, 96, 255)
        hatl = (92, 98, 196, 255)
        beard = (236, 234, 228, 255)
        beardd = (190, 186, 182, 255)
        if view == "side":
            c.rect(15, 4 + b, 28, 5 + b, hatd)
            c.rect(19, 3 + b, 25, 3 + b, hat)
            c.rect(20, 2 + b, 24, 2 + b, hat)
            c.rect(21, 1 + b, 23, 1 + b, hat)
            c.rect(22, 0 + b, 23, 0 + b, hat)
            c.rect(21, 2 + b, 22, 2 + b, hatl)
            c.rect(24, 3 + b, 24, 3 + b, gold)
            c.rect(22, 9 + b, 26, 11 + b, beard)
            c.rect(23, 12 + b, 25, 13 + b, beard)
            c.rect(24, 14 + b, 24, 14 + b, beard)
            c.rect(23, 13 + b, 25, 13 + b, beardd)
        elif view == "front":
            c.rect(13, 4 + b, 34, 5 + b, hatd)
            c.rect(16, 3 + b, 31, 3 + b, hat)
            c.rect(19, 2 + b, 28, 2 + b, hat)
            c.rect(21, 1 + b, 26, 1 + b, hat)
            c.rect(23, 0 + b, 24, 0 + b, hat)
            c.rect(20, 2 + b, 21, 2 + b, hatl)
            c.rect(23, 3 + b, 24, 3 + b, gold)
            c.rect(20, 9 + b, 27, 11 + b, beard)
            c.rect(22, 12 + b, 25, 13 + b, beard)
            c.rect(23, 14 + b, 24, 14 + b, beard)
            c.rect(21, 11 + b, 26, 11 + b, beardd)
        else:
            c.rect(13, 4 + b, 34, 5 + b, hatd)
            c.rect(16, 3 + b, 31, 3 + b, hat)
            c.rect(19, 2 + b, 28, 2 + b, hat)
            c.rect(21, 1 + b, 26, 1 + b, hat)
            c.rect(23, 0 + b, 24, 0 + b, hat)
            c.rect(20, 2 + b, 21, 2 + b, hatl)


def draw_baked_hair(c, pal, view, b):
    h = pal.get("hair")
    if not h:
        return
    H, HD, HL = h
    if view == "side":
        c.rect(16, 1 + b, 26, 3 + b, H)
        c.rect(15, 2 + b, 18, 7 + b, H)
        c.rect(24, 3 + b, 26, 4 + b, H)
        c.rect(19, 1 + b, 24, 1 + b, HL)
        c.rect(16, 3 + b, 25, 3 + b, HD)
        c.rect(15, 5 + b, 16, 7 + b, HD)
    elif view == "front":
        c.rect(17, 1 + b, 30, 3 + b, H)
        c.rect(17, 4 + b, 18, 6 + b, H)
        c.rect(29, 4 + b, 30, 6 + b, H)
        for x in (19, 20, 23, 24, 25, 28):
            c.rect(x, 4 + b, x, 4 + b, H)
        c.rect(20, 1 + b, 26, 1 + b, HL)
        c.rect(18, 3 + b, 29, 3 + b, HD)
    else:
        c.rect(16, 1 + b, 31, 8 + b, H)
        c.rect(20, 2 + b, 27, 2 + b, HL)
        c.rect(17, 7 + b, 30, 8 + b, HD)


def draw_hair_view(c, style, col, view, b, s):
    if style == "calvo":
        return
    H, HD, HL = mw.HAIRS[col]
    sw = 1 if s > 0 else (-1 if s < 0 else 0)
    if view == "side":
        if style == "corto":
            c.rect(16, 1 + b, 26, 3 + b, H)
            c.rect(15, 2 + b, 18, 7 + b, H)
            c.rect(24, 3 + b, 26, 4 + b, H)
            c.rect(19, 1 + b, 24, 1 + b, HL)
            c.rect(16, 3 + b, 25, 3 + b, HD)
            c.rect(15, 5 + b, 16, 7 + b, HD)
        elif style == "largo":
            c.rect(16, 1 + b, 26, 3 + b, H)
            c.rect(24, 3 + b, 26, 4 + b, H)
            c.rect(13 + sw, 2 + b, 19, 15 + b, HD)
            c.rect(15 + sw, 3 + b, 19, 14 + b, H)
            c.rect(19, 1 + b, 24, 1 + b, HL)
            c.rect(16, 3 + b, 25, 3 + b, HD)
            c.rect(17 + sw, 8 + b, 18 + sw, 13 + b, HL)
        elif style == "mono":
            c.rect(16, 1 + b, 26, 3 + b, H)
            c.rect(15, 2 + b, 18, 7 + b, H)
            c.rect(24, 3 + b, 26, 4 + b, H)
            c.rect(13, 1 + b, 18, 5 + b, H)
            c.rect(13, 1 + b, 13, 1 + b, NONE)
            c.rect(18, 5 + b, 18, 5 + b, NONE)
            c.rect(15, 1 + b, 17, 2 + b, HL)
            c.rect(16, 3 + b, 25, 3 + b, HD)
        elif style == "cresta":
            c.rect(17, 0 + b, 26, 2 + b, H)
            c.rect(18, 0 + b, 24, 0 + b, HL)
            c.rect(23, 2 + b, 26, 2 + b, HD)
    elif view == "front":
        if style == "corto":
            c.rect(17, 1 + b, 30, 3 + b, H)
            c.rect(17, 4 + b, 18, 6 + b, H)
            c.rect(29, 4 + b, 30, 6 + b, H)
            for x in (19, 20, 23, 24, 25, 28):
                c.rect(x, 4 + b, x, 4 + b, H)
            c.rect(20, 1 + b, 26, 1 + b, HL)
            c.rect(18, 3 + b, 29, 3 + b, HD)
        elif style == "largo":
            c.rect(17, 1 + b, 30, 3 + b, H)
            c.rect(14, 3 + b, 18, 15 + b, HD)
            c.rect(29, 3 + b, 33, 15 + b, HD)
            c.rect(15, 3 + b, 18, 14 + b, H)
            c.rect(29, 3 + b, 32, 14 + b, H)
            c.rect(20, 1 + b, 26, 1 + b, HL)
            c.rect(18, 3 + b, 29, 3 + b, HD)
            c.rect(16, 8 + b, 17, 13 + b, HL)
            c.rect(30, 8 + b, 31, 13 + b, HL)
        elif style == "mono":
            c.rect(17, 2 + b, 30, 4 + b, H)
            c.rect(17, 5 + b, 18, 6 + b, H)
            c.rect(29, 5 + b, 30, 6 + b, H)
            c.rect(21, 0 + b, 26, 3 + b, H)
            c.rect(21, 0 + b, 21, 0 + b, NONE)
            c.rect(26, 0 + b, 26, 0 + b, NONE)
            c.rect(22, 0 + b, 24, 1 + b, HL)
            c.rect(18, 4 + b, 29, 4 + b, HD)
        elif style == "cresta":
            c.rect(21, 0 + b, 26, 3 + b, H)
            c.rect(22, 0 + b, 24, 0 + b, HL)
            c.rect(21, 3 + b, 26, 3 + b, HD)
    else:
        if style in ("corto", "mono"):
            c.rect(16, 1 + b, 31, 7 + b, H)
            c.rect(20, 2 + b, 27, 2 + b, HL)
            c.rect(17, 7 + b, 30, 8 + b, HD)
            if style == "mono":
                c.rect(21, 0 + b, 26, 3 + b, H)
                c.rect(21, 0 + b, 21, 0 + b, NONE)
                c.rect(26, 0 + b, 26, 0 + b, NONE)
                c.rect(22, 0 + b, 24, 1 + b, HL)
        elif style == "largo":
            c.rect(14, 1 + b, 33, 16 + b, HD)
            c.rect(15, 1 + b, 32, 15 + b, H)
            c.rect(20, 2 + b, 27, 2 + b, HL)
            c.rect(18, 10 + b, 19, 14 + b, HL)
            c.rect(28, 10 + b, 29, 14 + b, HL)
        elif style == "cresta":
            c.rect(21, 0 + b, 26, 5 + b, H)
            c.rect(22, 0 + b, 24, 0 + b, HL)
            c.rect(21, 5 + b, 26, 5 + b, HD)


def draw_mask_view(c, style, view, b):
    if style == "antifaz":
        c1, c2 = (50, 42, 92, 255), (104, 88, 176, 255)
        if view == "side":
            c.rect(17, 4 + b, 26, 6 + b, c1)
            c.rect(22, 4 + b, 23, 4 + b, c2)
            c.rect(27, 5 + b, 28, 6 + b, c1)
        elif view == "front":
            c.rect(18, 4 + b, 29, 6 + b, c1)
            c.rect(20, 4 + b, 21, 4 + b, c2)
            c.rect(26, 4 + b, 27, 4 + b, c2)
            c.rect(17, 4 + b, 17, 5 + b, c1)
            c.rect(30, 4 + b, 30, 5 + b, c1)
        else:
            c.rect(17, 4 + b, 30, 5 + b, c1)
            c.rect(23, 5 + b, 24, 7 + b, c2)
    elif style == "calavera":
        bone, dark = (232, 230, 218, 255), (36, 32, 40, 255)
        if view == "side":
            c.rect(17, 2 + b, 26, 9 + b, bone)
            c.rect(18, 2 + b, 18, 2 + b, NONE)
            c.rect(22, 5 + b, 23, 6 + b, dark)
            c.rect(21, 8 + b, 21, 8 + b, dark)
            c.rect(25, 8 + b, 26, 8 + b, dark)
        elif view == "front":
            c.rect(18, 2 + b, 29, 9 + b, bone)
            c.rect(18, 2 + b, 18, 2 + b, NONE)
            c.rect(29, 2 + b, 29, 2 + b, NONE)
            c.rect(20, 4 + b, 22, 6 + b, dark)
            c.rect(25, 4 + b, 27, 6 + b, dark)
            c.rect(23, 7 + b, 24, 7 + b, dark)
            for x in (20, 22, 24, 26, 28):
                c.rect(x, 9 + b, x, 9 + b, dark)
    elif style == "gato":
        fur, pink = (54, 48, 68, 255), (226, 140, 160, 255)
        if view == "side":
            c.rect(19, 0 + b, 21, 2 + b, fur)
            c.rect(20, 0 + b, 20, 0 + b, NONE)
            c.rect(20, 1 + b, 20, 1 + b, pink)
            c.rect(17, 4 + b, 26, 6 + b, fur)
            c.rect(26, 6 + b, 26, 7 + b, pink)
            c.rect(27, 6 + b, 29, 6 + b, fur)
            c.rect(27, 7 + b, 29, 7 + b, fur)
        elif view == "front":
            c.rect(17, 0 + b, 20, 3 + b, fur)
            c.rect(28, 0 + b, 31, 3 + b, fur)
            c.rect(17, 0 + b, 17, 0 + b, NONE)
            c.rect(20, 0 + b, 20, 0 + b, NONE)
            c.rect(28, 0 + b, 28, 0 + b, NONE)
            c.rect(31, 0 + b, 31, 0 + b, NONE)
            c.rect(18, 1 + b, 19, 2 + b, pink)
            c.rect(29, 1 + b, 30, 2 + b, pink)
            c.rect(18, 4 + b, 29, 6 + b, fur)
            c.rect(23, 7 + b, 24, 7 + b, pink)
            c.rect(15, 6 + b, 17, 6 + b, fur)
            c.rect(30, 6 + b, 32, 6 + b, fur)
            c.rect(15, 8 + b, 17, 8 + b, fur)
            c.rect(30, 8 + b, 32, 8 + b, fur)
        else:
            c.rect(17, 0 + b, 20, 3 + b, fur)
            c.rect(28, 0 + b, 31, 3 + b, fur)
            c.rect(17, 0 + b, 17, 0 + b, NONE)
            c.rect(20, 0 + b, 20, 0 + b, NONE)
            c.rect(28, 0 + b, 28, 0 + b, NONE)
            c.rect(31, 0 + b, 31, 0 + b, NONE)
            c.rect(18, 4 + b, 29, 5 + b, fur)
            c.rect(23, 5 + b, 24, 7 + b, fur)
    elif style == "banda":
        cloth, dark = (62, 128, 138, 255), (40, 90, 100, 255)
        if view == "side":
            c.rect(18, 6 + b, 26, 9 + b, cloth)
            c.rect(18, 9 + b, 26, 9 + b, dark)
            c.rect(13, 6 + b, 17, 7 + b, dark)
            c.rect(12, 7 + b, 12, 9 + b, dark)
        elif view == "front":
            c.rect(18, 6 + b, 29, 9 + b, cloth)
            c.rect(19, 7 + b, 28, 7 + b, dark)
            c.rect(18, 9 + b, 29, 9 + b, dark)
        else:
            c.rect(18, 6 + b, 29, 8 + b, cloth)
            c.rect(24, 6 + b, 26, 10 + b, dark)


# ---------- vaca (montura) ----------

COW_W = (236, 236, 230, 255)
COW_WL = (248, 248, 246, 255)
COW_WD = (194, 194, 190, 255)
COW_B = (42, 44, 52, 255)
COW_P = (228, 152, 162, 255)
COW_PL = (244, 184, 190, 255)
COW_PD = (190, 114, 126, 255)
COW_HN = (232, 220, 190, 255)
COW_HDK = (62, 46, 34, 255)


def _cow_leg(c, x, top, foot, dx, color, width=3, toe=0):
    _leg(c, x, top, foot, dx, color, width=width, hoof=COW_HDK, toe=toe)


def cow_mount_side(c, hm, pal, b, s):
    blanket, flap, trim = saddle_cols(pal)
    # patas lejanas
    for x, d in ((9, s), (29, -s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 34 + b, 44 - lift, d, COW_WD)
    # cola
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    c.rect(5, 21 + b, 5, 34 + b, COW_WD)
    c.rect(4 + sway, 33 + b, 6 + sway, 38 + b, COW_B)
    c.rect(5 + sway, 37 + b, 5 + sway, 38 + b, COW_B)
    # cuerpo
    c.rect(6, 23 + b, 35, 34 + b, COW_W)
    c.rect(6, 23 + b, 6, 23 + b, NONE)
    c.rect(35, 23 + b, 35, 23 + b, NONE)
    c.rect(7, 23 + b, 33, 23 + b, COW_WL)
    c.rect(7, 33 + b, 34, 34 + b, COW_WD)
    # manchas negras
    c.rect(9, 25 + b, 14, 29 + b, COW_B)
    c.rect(11, 24 + b, 12, 24 + b, COW_B)
    c.rect(19, 29 + b, 26, 33 + b, COW_B)
    c.rect(22, 28 + b, 24, 28 + b, COW_B)
    c.rect(16, 24 + b, 18, 26 + b, COW_B)
    # ubres
    c.rect(18, 35 + b, 23, 37 + b, COW_P)
    c.rect(18, 37 + b, 23, 37 + b, COW_PD)
    c.rect(19, 38 + b, 19, 38 + b, COW_PD)
    c.rect(22, 38 + b, 22, 38 + b, COW_PD)
    # cuello
    for y in range(13 + b, 25 + b):
        x0 = 29 + int(round((24 - (y - b)) * 0.45))
        c.rect(x0, y, x0 + 6, y, COW_W)
        c.rect(x0, y, x0, y, COW_WD)
    c.rect(33, 19 + b, 35, 21 + b, COW_B)
    # cabeza
    c.rect(35, 10 + b, 42, 17 + b, COW_W)
    c.rect(35, 10 + b, 35, 10 + b, NONE)
    c.rect(42, 10 + b, 42, 10 + b, NONE)
    c.rect(36, 10 + b, 41, 10 + b, COW_WL)
    c.rect(36, 17 + b, 41, 17 + b, COW_WD)
    c.rect(36, 11 + b, 38, 14 + b, COW_B)
    c.rect(37, 10 + b, 38, 10 + b, COW_B)
    # hocico rosado
    c.rect(41, 13 + b, 46, 18 + b, COW_P)
    c.rect(42, 13 + b, 45, 13 + b, COW_PL)
    c.rect(41, 18 + b, 45, 18 + b, COW_PD)
    c.rect(43, 16 + b, 43, 16 + b, COW_HDK)
    c.rect(45, 16 + b, 45, 16 + b, COW_HDK)
    # ojo
    c.rect(39, 12 + b, 40, 13 + b, HORSE_EYE)
    c.rect(39, 12 + b, 39, 12 + b, (255, 255, 255, 255))
    # oreja y cuerno
    c.rect(34, 8 + b, 37, 11 + b, COW_W)
    c.rect(35, 9 + b, 36, 9 + b, COW_P)
    c.rect(37, 5 + b, 38, 8 + b, COW_HN)
    c.rect(36, 4 + b, 37, 5 + b, COW_HN)
    # montura
    c.rect(12, 20 + b, 27, 21 + b, blanket)
    c.rect(13, 22 + b, 25, 26 + b, flap)
    c.rect(13, 26 + b, 25, 26 + b, trim)
    c.rect(13, 22 + b, 13, 26 + b, trim)
    c.rect(14, 25 + b, 24, 25 + b, trim)
    c.rect(14, 27 + b, 15, 33 + b, trim)
    # patas cercanas
    for x, d in ((12, s), (27, -s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 34 + b, 45 - lift, d, COW_W, toe=1 if x > 20 else 0)


def cow_mount_front(c, hm, pal, b, s):
    blanket, flap, trim = saddle_cols(pal)
    # patas traseras lejanas
    for x, d in ((16, -s), (28, s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 36 + b, 44 - lift, 0, COW_WD)
    # cuerpo / pecho
    c.rect(11, 22 + b, 36, 35 + b, COW_W)
    for x, y in ((11, 22 + b), (36, 22 + b), (12, 22 + b), (35, 22 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(15, 22 + b, 32, 22 + b, COW_WL)
    c.rect(13, 34 + b, 34, 35 + b, COW_WD)
    c.rect(11, 25 + b, 12, 33 + b, COW_WD)
    c.rect(35, 25 + b, 36, 33 + b, COW_WD)
    # manchas negras
    c.rect(12, 24 + b, 16, 28 + b, COW_B)
    c.rect(31, 26 + b, 35, 32 + b, COW_B)
    c.rect(22, 29 + b, 27, 33 + b, COW_B)
    # ubres
    c.rect(19, 35 + b, 28, 37 + b, COW_P)
    c.rect(19, 37 + b, 28, 37 + b, COW_PD)
    c.rect(21, 38 + b, 21, 38 + b, COW_PD)
    c.rect(26, 38 + b, 26, 38 + b, COW_PD)
    # patas delanteras
    for x, d in ((14, s), (29, -s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 34 + b, 45 - lift, 0, COW_W, width=4)
    # montura
    c.rect(10, 20 + b, 37, 22 + b, flap)
    c.rect(10, 22 + b, 37, 22 + b, trim)
    c.rect(10, 20 + b, 12, 21 + b, blanket)
    c.rect(35, 20 + b, 37, 21 + b, blanket)


def cow_mount_back(c, hm, pal, b, s):
    blanket, flap, trim = saddle_cols(pal)
    # patas delanteras lejanas
    for x, d in ((16, s), (28, -s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 36 + b, 44 - lift, 0, COW_WD)
    # cuernos y orejas asomando por encima del jinete
    for hx in (18, 29):
        c.rect(hx, 4 + b, hx + 1, 6 + b, COW_HN)
        if hx < 24:
            c.rect(hx - 1, 3 + b, hx, 4 + b, COW_HN)
        else:
            c.rect(hx + 1, 3 + b, hx + 2, 4 + b, COW_HN)
    c.rect(21, 5 + b, 27, 11 + b, COW_W)
    c.rect(24, 5 + b, 27, 8 + b, COW_B)
    for ex in (17, 28):
        c.rect(ex, 6 + b, ex + 2, 10 + b, COW_W)
        c.rect(ex, 6 + b, ex, 6 + b, NONE)
        c.rect(ex + 2, 6 + b, ex + 2, 6 + b, NONE)
        c.rect(ex + 1, 8 + b, ex + 1, 10 + b, COW_P)
    # grupa
    c.rect(11, 21 + b, 36, 35 + b, COW_W)
    for x, y in ((11, 21 + b), (36, 21 + b), (12, 21 + b), (35, 21 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(15, 21 + b, 32, 21 + b, COW_WL)
    c.rect(13, 34 + b, 34, 35 + b, COW_WD)
    c.rect(11, 24 + b, 12, 33 + b, COW_WD)
    c.rect(35, 24 + b, 36, 33 + b, COW_WD)
    # manchas negras
    c.rect(15, 25 + b, 19, 30 + b, COW_B)
    c.rect(28, 24 + b, 34, 28 + b, COW_B)
    c.rect(24, 30 + b, 26, 32 + b, COW_B)
    # patas traseras
    for x, d in ((14, -s), (29, s)):
        lift = max(0, d - 1)
        _cow_leg(c, x, 33 + b, 45 - lift, 0, COW_W, width=4)
    # cola
    sway = 1 if s > 0 else (-1 if s < 0 else 0)
    for y in range(22 + b, 35 + b):
        t = (y - (22 + b)) / 12.0
        x = 23 + int(round(sway * t))
        c.rect(x, y, x + 1, y, COW_WD)
    tx = 23 + sway
    c.rect(tx - 1, 34 + b, tx + 2, 39 + b, COW_B)
    # montura
    c.rect(10, 20 + b, 37, 23 + b, flap)
    c.rect(10, 23 + b, 37, 23 + b, trim)
    c.rect(10, 20 + b, 12, 22 + b, blanket)
    c.rect(35, 20 + b, 37, 22 + b, blanket)
    c.rect(13, 24 + b, 14, 33 + b, trim)
    c.rect(33, 24 + b, 34, 33 + b, trim)


def cow_front_head(c, hm, b, s):
    # cuernos y orejas
    c.rect(15, 10 + b, 16, 13 + b, COW_HN)
    c.rect(14, 9 + b, 15, 10 + b, COW_HN)
    c.rect(31, 10 + b, 32, 13 + b, COW_HN)
    c.rect(32, 9 + b, 33, 10 + b, COW_HN)
    for ex in (13, 30):
        c.rect(ex, 14 + b, ex + 4, 17 + b, COW_W)
        c.rect(ex + 1, 15 + b, ex + 2, 16 + b, COW_P)
        outer = ex if ex < 20 else ex + 4
        c.rect(outer, 14 + b, outer, 14 + b, NONE)
    # cuello
    c.rect(20, 21 + b, 27, 31 + b, COW_W)
    c.rect(20, 23 + b, 21, 31 + b, COW_WD)
    c.rect(26, 22 + b, 27, 31 + b, COW_WD)
    c.rect(20, 31 + b, 27, 31 + b, COW_WD)
    # cabeza
    c.rect(18, 14 + b, 29, 23 + b, COW_W)
    for x, y in ((18, 14 + b), (29, 14 + b)):
        c.rect(x, y, x, y, NONE)
    c.rect(20, 14 + b, 27, 14 + b, COW_WL)
    c.rect(18, 16 + b, 19, 22 + b, COW_WD)
    c.rect(29, 16 + b, 29, 23 + b, COW_WD)
    # mancha negra
    c.rect(18, 14 + b, 21, 18 + b, COW_B)
    c.rect(20, 13 + b, 21, 13 + b, COW_B)
    # ojos
    c.rect(20, 18 + b, 21, 19 + b, HORSE_EYE)
    c.rect(26, 18 + b, 27, 19 + b, HORSE_EYE)
    c.rect(20, 18 + b, 20, 18 + b, (255, 255, 255, 255))
    c.rect(26, 18 + b, 26, 18 + b, (255, 255, 255, 255))
    # hocico rosado
    c.rect(20, 21 + b, 27, 27 + b, COW_P)
    c.rect(21, 21 + b, 26, 21 + b, COW_PD)
    c.rect(22, 23 + b, 23, 24 + b, COW_HDK)
    c.rect(25, 23 + b, 26, 24 + b, COW_HDK)
    c.rect(22, 26 + b, 25, 26 + b, COW_PD)


def draw_mount_sheet(d, a, fr, hm, pal, mk="caballo"):
    b, s = pose_quad(a, fr)
    side_fn = {"lobo": wolf_side, "jabali": boar_side, "vaca": cow_mount_side}.get(mk, horse_side)
    front_fn = {"lobo": wolf_front, "jabali": boar_front, "vaca": cow_mount_front}.get(mk, horse_front)
    back_fn = {"lobo": wolf_back, "jabali": boar_back, "vaca": cow_mount_back}.get(mk, horse_back)
    if d in ("E", "SE", "NE"):
        c = G(MS)
        side_fn(c, hm, pal, b, s)
        return c
    if d in ("W", "SW", "NW"):
        c = G(MS)
        side_fn(c, hm, pal, b, s)
        return c.mirror()
    c = G(MS)
    if d == "S":
        front_fn(c, hm, pal, b, s)
    else:
        back_fn(c, hm, pal, b, s)
    return c


def draw_head_sheet(d, a, fr, hm, mk="caballo"):
    b, s = pose_quad(a, fr)
    c = G(MS)
    if d == "S":
        head_fn = {"lobo": wolf_front_head, "jabali": boar_front_head, "vaca": cow_front_head}.get(mk, horse_front_head)
        head_fn(c, hm, b, s)
    return c


def draw_rider_sheet(d, a, fr, pal):
    b, s = pose_quad(a, fr)
    view, mirror = view_of(d)
    c = G(MS)
    if view == "side":
        rider_side(c, pal, b, s)
    elif view == "front":
        rider_front(c, pal, b, s)
    else:
        rider_back(c, pal, b, s)
    draw_baked_hair(c, pal, view, b)
    rider_extra(c, pal, view, b, s)
    return c.mirror() if mirror else c


def draw_ride_hair_sheet(d, a, fr, style, col):
    b, s = pose_quad(a, fr)
    view, mirror = view_of(d)
    c = G(MS)
    draw_hair_view(c, style, col, view, b, s)
    return c.mirror() if mirror else c


def draw_ride_mask_sheet(d, a, fr, mk):
    b, s = pose_quad(a, fr)
    view, mirror = view_of(d)
    c = G(MS)
    draw_mask_view(c, mk, view, b)
    return c.mirror() if mirror else c


RIDE_KEYS = [k for k in mw.CLOTHES if not k.startswith("_")] + ["guerrero", "orco", "mago"]
MOUNT_KINDS = list(HORSES.keys()) + [COW_MOUNT]


def save_sheet(name, fn, size=MS):
    img = Image.new("RGBA", (COLS * size, len(DIRS) * size), NONE)
    for row, d in enumerate(DIRS):
        for col, (a, f) in enumerate(FRAMES):
            c = fn(d, a, f)
            for y in range(size):
                for x in range(size):
                    px = c.px[y][x]
                    if px[3]:
                        img.putpixel((col * size + x, row * size + y), px)
    img = add_death_columns(img, size)
    img.save(os.path.join(OUT, name + ".png"))
    return img


def cell(img, row, col, size=MS):
    return img.crop((col * size, row * size, col * size + size, row * size + size))


def main():
    sheets = {}
    for mk in MOUNT_KINDS:
        hm = HORSES.get(mk)
        for key in RIDE_KEYS:
            pal = ride_palette(key)
            name = "mount_%s_%s" % (mk, key)
            sheets[name] = save_sheet(name, lambda d, a, f, hm=hm, pal=pal, mk=mk: draw_mount_sheet(d, a, f, hm, pal, mk))
    for mk in MOUNT_KINDS:
        hm = HORSES.get(mk)
        name = "mounthead_" + mk
        sheets[name] = save_sheet(name, lambda d, a, f, hm=hm, mk=mk: draw_head_sheet(d, a, f, hm, mk))
    for key in RIDE_KEYS:
        pal = ride_palette(key)
        name = "ride_" + key
        sheets[name] = save_sheet(name, lambda d, a, f, pal=pal: draw_rider_sheet(d, a, f, pal))
    for hs in ("corto", "largo", "mono", "cresta", "calvo"):
        for hc in mw.HAIRS:
            name = "ridehair_%s_%s" % (hs, hc)
            sheets[name] = save_sheet(name, lambda d, a, f, hs=hs, hc=hc: draw_ride_hair_sheet(d, a, f, hs, hc))
    for mk in ("antifaz", "calavera", "gato", "banda"):
        name = "ridemask_" + mk
        sheets[name] = save_sheet(name, lambda d, a, f, mk=mk: draw_ride_mask_sheet(d, a, f, mk))

    # vista previa de monturas (capas apiladas)
    looks = [
        (["mount_caballo_verde", "ride_verde"], 0, 0),
        (["mount_caballo_verde", "ride_verde"], 2, 1),
        (["mount_caballo_verde", "ride_verde"], 4, 0),
        (["mount_caballo_verde", "ride_verde"], 6, 0),
        (["mount_caballo_rojo", "ride_rojo", "ridehair_largo_rubio", "ridemask_gato"], 2, 1),
        (["mount_caballo_blanco_azul", "ride_azul", "ridehair_mono_blanco", "ridemask_antifaz"], 0, 0),
        (["mount_caballo_negro_guerrero", "ride_guerrero", "ridemask_calavera"], 2, 1),
        (["mount_caballo_negro_negro", "ride_negro", "ridehair_cresta_negro"], 4, 0),
        (["mount_lobo_verde", "ride_verde", "ridehair_largo_castano"], 2, 1),
        (["mount_lobo_cuero", "ride_cuero", "ridemask_gato"], 0, 0),
        (["mount_lobo_paladin", "ride_paladin", "ridehair_corto_blanco"], 4, 0),
        (["mount_lobo_mago", "ride_mago", "ridemask_banda"], 2, 1),
        (["mount_jabali_orco", "ride_orco"], 2, 1),
        (["mount_jabali_rojo", "ride_rojo", "ridehair_mono_castano"], 0, 0),
        (["mount_jabali_guerrero", "ride_guerrero"], 4, 0),
        (["mount_vaca_verde", "ride_verde"], 2, 1),
        (["mount_vaca_verde", "ride_verde"], 0, 0),
        (["mount_vaca_rojo", "ride_rojo", "ridehair_largo_rubio"], 0, 0),
        (["mount_vaca_guerrero", "ride_guerrero"], 4, 0),
    ]
    scale = 3
    cols = 4
    rows = (len(looks) + cols - 1) // cols
    big = Image.new("RGBA", (MS * scale * cols, MS * scale * rows), (58, 74, 62, 255))
    for i, (names, row, col) in enumerate(looks):
        comp = Image.new("RGBA", (MS, MS), NONE)
        horse = names[0].split("_")[1]
        if names[0].startswith("mount_caballo_blanco_"):
            horse = "caballo_blanco"
        if names[0].startswith("mount_caballo_negro_"):
            horse = "caballo_negro"
        head = "mounthead_" + horse
        for nm in names[:2] + [head] + names[2:]:
            comp.alpha_composite(cell(sheets[nm], row, col))
        comp = comp.resize((MS * scale, MS * scale), Image.Resampling.NEAREST)
        big.alpha_composite(comp, ((i % cols) * MS * scale, (i // cols) * MS * scale))
    big.save("docs/wardrobe_mounts.png")
    print("hojas de montura:", len(sheets))


if __name__ == "__main__":
    main()
