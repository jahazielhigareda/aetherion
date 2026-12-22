"""Genera las hojas de aspecto del personaje en game/assets/wardrobe/.

Capas humanas (32 px, 10 columnas x 8 filas, mismas animaciones que hero_sheet):
  body.png, clothes_<ropa>.png, hair_<peinado>_<color>.png, mask_<mascara>.png
Conjuntos completos:
  outfit_guerrero.png, outfit_orco.png, outfit_mago.png
Monturas (48 px por celda):
  mount_<montura>_<ropa>.png
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_hero as mh
from PIL import Image
from death_frames import add_death_columns

OUT = "game/assets/wardrobe"
os.makedirs(OUT, exist_ok=True)
COLS = 10
COLS_TOTAL = 14
DIRS = mh.DIRS
FRAMES = [("idle", 0), ("idle", 1)] + [("walk", i) for i in range(4)] + [("run", i) for i in range(4)]
NONE = (0, 0, 0, 0)

# ---------- paletas ----------

SKIN = (241, 192, 143, 255)
SKIN_D = (211, 154, 104, 255)
EYE = (35, 32, 46, 255)

CLOTHES = {
    "verde": {
        "tunic": ((63, 143, 90, 255), (45, 107, 66, 255), (88, 173, 114, 255)),
        "scarf": ((201, 79, 61, 255), (156, 57, 44, 255)),
        "pants": ((59, 74, 107, 255), (42, 53, 80, 255)),
        "boot": ((90, 58, 34, 255), (63, 40, 23, 255)),
        "belt": (107, 74, 43, 255), "gold": (230, 193, 92, 255),
    },
    "azul": {
        "tunic": ((62, 110, 190, 255), (45, 82, 148, 255), (92, 140, 220, 255)),
        "scarf": ((232, 190, 80, 255), (170, 132, 44, 255)),
        "pants": ((70, 64, 66, 255), (50, 46, 48, 255)),
        "boot": ((74, 52, 34, 255), (52, 36, 22, 255)),
        "belt": (92, 66, 40, 255), "gold": (230, 193, 92, 255),
    },
    "rojo": {
        "tunic": ((176, 62, 52, 255), (132, 44, 38, 255), (210, 90, 74, 255)),
        "scarf": ((232, 220, 190, 255), (180, 168, 140, 255)),
        "pants": ((62, 62, 78, 255), (44, 44, 58, 255)),
        "boot": ((80, 54, 32, 255), (56, 38, 22, 255)),
        "belt": (96, 68, 42, 255), "gold": (230, 193, 92, 255),
    },
    "cuero": {
        "tunic": ((150, 110, 66, 255), (112, 80, 46, 255), (180, 140, 92, 255)),
        "scarf": ((86, 140, 80, 255), (62, 104, 58, 255)),
        "pants": ((92, 74, 52, 255), (68, 54, 38, 255)),
        "boot": ((70, 46, 28, 255), (48, 32, 18, 255)),
        "belt": (70, 48, 28, 255), "gold": (206, 172, 86, 255),
    },
    "paladin": {
        "tunic": ((214, 206, 190, 255), (160, 150, 136, 255), (244, 238, 224, 255)),
        "scarf": ((70, 110, 180, 255), (48, 80, 138, 255)),
        "pants": ((90, 86, 96, 255), (66, 62, 72, 255)),
        "boot": ((120, 112, 122, 255), (86, 80, 90, 255)),
        "belt": (98, 86, 66, 255), "gold": (240, 206, 108, 255),
    },
    "negro": {
        "tunic": ((58, 54, 70, 255), (38, 36, 48, 255), (86, 82, 104, 255)),
        "scarf": ((170, 44, 52, 255), (122, 30, 38, 255)),
        "pants": ((42, 40, 50, 255), (30, 28, 38, 255)),
        "boot": ((38, 32, 36, 255), (26, 22, 26, 255)),
        "belt": (70, 60, 52, 255), "gold": (196, 170, 96, 255),
    },
}

HAIRS = {
    "castano": ((107, 62, 38, 255), (78, 44, 26, 255), (143, 86, 52, 255)),
    "negro": ((48, 46, 60, 255), (30, 29, 40, 255), (78, 76, 98, 255)),
    "rubio": ((226, 190, 104, 255), (176, 140, 66, 255), (246, 224, 158, 255)),
    "blanco": ((232, 232, 236, 255), (174, 174, 188, 255), (250, 250, 255, 255)),
}

# colores "centinela" para separar capas del dibujo base
SENT_R = {
    "TUNIC": 10, "TUNIC_D": 11, "TUNIC_L": 12, "SCARF": 20, "SCARF_D": 21,
    "BELT": 30, "GOLD": 31, "PANTS": 40, "PANTS_D": 41, "BOOT": 50, "BOOT_D": 51,
    "HAIR": 60, "HAIR_D": 61, "HAIR_L": 62, "SKIN": 70, "SKIN_D": 71, "EYE": 80,
}
BY_R = {v: k for k, v in SENT_R.items()}


def set_sentinel():
    for k, r in SENT_R.items():
        setattr(mh, k, (r, 0, 0, 255))


def cloth_cats(key):
    c = CLOTHES[key]
    return {
        "TUNIC": c["tunic"][0], "TUNIC_D": c["tunic"][1], "TUNIC_L": c["tunic"][2],
        "SCARF": c["scarf"][0], "SCARF_D": c["scarf"][1],
        "BELT": c["belt"], "GOLD": c["gold"],
        "PANTS": c["pants"][0], "PANTS_D": c["pants"][1],
        "BOOT": c["boot"][0], "BOOT_D": c["boot"][1],
    }


BODY_CATS = {
    "SKIN": SKIN, "SKIN_D": SKIN_D, "EYE": EYE,
    "PANTS": (58, 60, 74, 255), "PANTS_D": (42, 44, 56, 255),
    "BOOT": (74, 54, 38, 255), "BOOT_D": (52, 36, 24, 255),
}


def hair_cats(col):
    h = HAIRS[col]
    return {"HAIR": h[0], "HAIR_D": h[1], "HAIR_L": h[2]}


def mapped(direction, action, frame, colors, post=None):
    set_sentinel()
    c = mh.render(direction, action, frame)
    out = mh.Cell()
    for y in range(32):
        for x in range(32):
            p = c.get(x, y)
            if p[3] == 0:
                continue
            cat = BY_R.get(p[0])
            if cat is not None and cat in colors:
                out.px[y][x] = colors[cat]
    if post is not None:
        post(out, direction, action, frame)
    return out


def save_sheet(name, fn, size=32):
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


# ---------- peinados ----------

def hair_post(style, col):
    H, HD, HL = HAIRS[col]

    def post(c, d, a, fr):
        if style == "calvo":
            for y in range(32):
                c.px[y] = [NONE] * 32
            return
        by = mh.pose(a, fr)[0]
        front = d in ("S", "SE", "SW")
        back = d in ("N", "NE", "NW")
        if style == "largo":
            if front:
                c.rect(8, 10 + by, 10, 17 + by, HD)
                c.rect(21, 10 + by, 23, 17 + by, HD)
                c.rect(9, 10 + by, 9, 13 + by, H)
                c.rect(22, 10 + by, 22, 13 + by, H)
            elif back:
                c.rect(10, 10 + by, 21, 18 + by, HD)
                c.rect(12, 10 + by, 13, 16 + by, H)
                c.rect(10, 17 + by, 21, 18 + by, HD)
            elif d == "E":
                c.rect(8, 8 + by, 12, 17 + by, HD)
                c.rect(9, 9 + by, 10, 15 + by, H)
            else:
                c.rect(19, 8 + by, 23, 17 + by, HD)
                c.rect(21, 9 + by, 22, 15 + by, H)
        elif style == "mono":
            if d == "E":
                c.rect(8, 2 + by, 11, 5 + by, H)
                c.rect(8, 2 + by, 9, 3 + by, HL)
            elif d == "W":
                c.rect(20, 2 + by, 23, 5 + by, H)
                c.rect(22, 2 + by, 23, 3 + by, HL)
            else:
                c.rect(14, 1 + by, 17, 3 + by, H)
                c.rect(15, 1 + by, 16, 2 + by, HL)
        elif style == "cresta":
            if d == "E":
                c.rect(11, 0 + by, 19, 3 + by, H)
                c.rect(13, 0 + by, 17, 0 + by, HL)
            elif d == "W":
                c.rect(12, 0 + by, 20, 3 + by, H)
                c.rect(14, 0 + by, 18, 0 + by, HL)
            else:
                c.rect(14, 0 + by, 17, 3 + by, H)
                c.rect(15, 0 + by, 16, 1 + by, HL)

    return post


# ---------- mascaras ----------

def mask_post(style):
    def post(c, d, a, fr):
        by = mh.pose(a, fr)[0]
        front = d in ("S", "SE", "SW")
        back = d in ("N", "NE", "NW")
        if style == "antifaz":
            c1, c2 = (50, 42, 92, 255), (104, 88, 176, 255)
            if front or d in ("SE", "SW", "NE", "NW"):
                c.rect(10, 8 + by, 21, 10 + by, c1)
                c.rect(12, 8 + by, 13, 8 + by, c2)
                c.rect(18, 8 + by, 19, 8 + by, c2)
            elif d == "E":
                c.rect(12, 8 + by, 20, 10 + by, c1)
                c.rect(10, 8 + by, 11, 9 + by, c2)
            elif d == "W":
                c.rect(11, 8 + by, 19, 10 + by, c1)
                c.rect(20, 8 + by, 21, 9 + by, c2)
            else:
                c.rect(12, 8 + by, 19, 9 + by, c1)
        elif style == "calavera":
            bone, dark = (232, 230, 218, 255), (36, 32, 40, 255)
            if front:
                c.rect(10, 7 + by, 21, 13 + by, bone)
                c.rect(12, 9 + by, 13, 10 + by, dark)
                c.rect(18, 9 + by, 19, 10 + by, dark)
                c.rect(15, 11 + by, 16, 11 + by, dark)
                c.rect(13, 13 + by, 18, 13 + by, dark)
            elif d == "SE" or d == "SW":
                c.rect(11, 7 + by, 21, 13 + by, bone)
                c.rect(13, 9 + by, 14, 10 + by, dark)
                c.rect(19, 9 + by, 19, 10 + by, dark)
                c.rect(16, 11 + by, 17, 11 + by, dark)
            elif d == "E":
                c.rect(12, 7 + by, 20, 13 + by, bone)
                c.rect(17, 9 + by, 18, 10 + by, dark)
                c.rect(19, 11 + by, 19, 11 + by, dark)
            elif d == "W":
                c.rect(11, 7 + by, 19, 13 + by, bone)
                c.rect(13, 9 + by, 14, 10 + by, dark)
                c.rect(12, 11 + by, 12, 11 + by, dark)
        elif style == "gato":
            fur, pink = (54, 48, 68, 255), (226, 140, 160, 255)
            if front:
                c.rect(9, 3 + by, 11, 5 + by, fur)
                c.rect(20, 3 + by, 22, 5 + by, fur)
                c.rect(10, 4 + by, 10, 4 + by, pink)
                c.rect(21, 4 + by, 21, 4 + by, pink)
                c.rect(10, 8 + by, 21, 10 + by, fur)
                c.rect(15, 11 + by, 16, 11 + by, pink)
                c.rect(7, 11 + by, 8, 11 + by, fur)
                c.rect(23, 11 + by, 24, 11 + by, fur)
            elif d in ("SE", "SW"):
                c.rect(10, 3 + by, 12, 5 + by, fur)
                c.rect(19, 3 + by, 21, 5 + by, fur)
                c.rect(11, 8 + by, 21, 10 + by, fur)
                c.rect(16, 11 + by, 17, 11 + by, pink)
                c.rect(23, 11 + by, 24, 11 + by, fur)
            elif d == "E":
                c.rect(12, 3 + by, 14, 5 + by, fur)
                c.rect(13, 8 + by, 21, 10 + by, fur)
                c.rect(22, 11 + by, 24, 11 + by, fur)
                c.rect(20, 11 + by, 20, 11 + by, pink)
            elif d == "W":
                c.rect(17, 3 + by, 19, 5 + by, fur)
                c.rect(10, 8 + by, 18, 10 + by, fur)
                c.rect(7, 11 + by, 9, 11 + by, fur)
                c.rect(11, 11 + by, 11, 11 + by, pink)
            else:
                c.rect(10, 3 + by, 12, 5 + by, fur)
                c.rect(19, 3 + by, 21, 5 + by, fur)
        elif style == "banda":
            cloth, dark = (62, 128, 138, 255), (40, 90, 100, 255)
            if front:
                c.rect(10, 10 + by, 21, 13 + by, cloth)
                c.rect(10, 13 + by, 21, 13 + by, dark)
                c.rect(21, 11 + by, 23, 13 + by, cloth)
            elif d in ("SE", "SW"):
                c.rect(11, 10 + by, 21, 13 + by, cloth)
                c.rect(11, 13 + by, 21, 13 + by, dark)
                c.rect(21, 11 + by, 23, 13 + by, cloth)
            elif d == "E":
                c.rect(13, 10 + by, 21, 13 + by, cloth)
                c.rect(13, 13 + by, 21, 13 + by, dark)
                c.rect(9, 11 + by, 12, 14 + by, dark)
            elif d == "W":
                c.rect(10, 10 + by, 18, 13 + by, cloth)
                c.rect(10, 13 + by, 18, 13 + by, dark)
                c.rect(19, 11 + by, 22, 14 + by, dark)
            else:
                c.rect(12, 11 + by, 15, 15 + by, cloth)
                c.rect(16, 11 + by, 18, 16 + by, dark)

    return post


# ---------- conjuntos completos ----------

def full_colors(cloth_key, hair_col, skin=SKIN, skin_d=SKIN_D, eye=EYE):
    d = cloth_cats(cloth_key)
    d.update({"SKIN": skin, "SKIN_D": skin_d, "EYE": eye})
    h = HAIRS[hair_col]
    d.update({"HAIR": h[0], "HAIR_D": h[1], "HAIR_L": h[2]})
    return d


WARRIOR_CLOTH = {
    "tunic": ((142, 152, 168, 255), (98, 108, 126, 255), (188, 198, 210, 255)),
    "scarf": ((186, 54, 48, 255), (132, 36, 34, 255)),
    "pants": ((96, 104, 120, 255), (70, 78, 94, 255)),
    "boot": ((72, 78, 92, 255), (52, 58, 70, 255)),
    "belt": (74, 58, 40, 255), "gold": (240, 206, 108, 255),
}
ORC_CLOTH = {
    "tunic": ((112, 84, 58, 255), (82, 60, 42, 255), (142, 112, 80, 255)),
    "scarf": ((208, 196, 166, 255), (160, 148, 120, 255)),
    "pants": ((76, 64, 54, 255), (56, 46, 40, 255)),
    "boot": ((62, 44, 30, 255), (44, 30, 20, 255)),
    "belt": (70, 50, 34, 255), "gold": (196, 170, 96, 255),
}
MAGE_CLOTH = {
    "tunic": ((66, 70, 160, 255), (46, 48, 120, 255), (100, 104, 200, 255)),
    "scarf": ((232, 200, 96, 255), (176, 146, 60, 255)),
    "pants": ((52, 54, 110, 255), (38, 40, 84, 255)),
    "boot": ((52, 44, 86, 255), (36, 30, 62, 255)),
    "belt": (232, 200, 96, 255), "gold": (120, 220, 255, 255),
}


CLOTHES["_guerrero"] = WARRIOR_CLOTH
CLOTHES["_orco"] = ORC_CLOTH
CLOTHES["_mago"] = MAGE_CLOTH


def _with_hair_custom(d, h):
    d.update({"HAIR": h[0], "HAIR_D": h[1], "HAIR_L": h[2]})
    return d


def _warrior():
    d = cloth_cats("_guerrero")
    d.update({"SKIN": (170, 180, 194, 255), "SKIN_D": (118, 128, 146, 255), "EYE": (28, 32, 44, 255)})
    return _with_hair_custom(d, ((200, 62, 52, 255), (140, 40, 36, 255), (236, 110, 92, 255)))


def _orc():
    d = cloth_cats("_orco")
    d.update({"SKIN": (106, 154, 74, 255), "SKIN_D": (76, 116, 54, 255), "EYE": (28, 26, 22, 255)})
    return _with_hair_custom(d, ((42, 44, 36, 255), (28, 30, 24, 255), (66, 70, 56, 255)))


def _mage():
    d = cloth_cats("_mago")
    d.update({"SKIN": SKIN, "SKIN_D": SKIN_D, "EYE": EYE})
    return _with_hair_custom(d, ((58, 62, 150, 255), (40, 42, 110, 255), (90, 96, 190, 255)))


def orc_post(c, d, a, fr):
    by = mh.pose(a, fr)[0]
    tusk = (242, 238, 220, 255)
    if d in ("S", "N"):
        c.rect(14, 12 + by, 14, 13 + by, tusk)
        c.rect(17, 12 + by, 17, 13 + by, tusk)
    elif d in ("SE", "NE"):
        c.rect(15, 11 + by, 15, 12 + by, tusk)
        c.rect(18, 12 + by, 18, 13 + by, tusk)
    elif d in ("SW", "NW"):
        c.rect(16, 12 + by, 16, 13 + by, tusk)
        c.rect(13, 11 + by, 13, 12 + by, tusk)
    elif d == "E":
        c.rect(19, 11 + by, 19, 12 + by, tusk)
        c.rect(21, 12 + by, 21, 13 + by, tusk)
    elif d == "W":
        c.rect(12, 11 + by, 12, 12 + by, tusk)
        c.rect(10, 12 + by, 10, 13 + by, tusk)


def mage_post(c, d, a, fr):
    by = mh.pose(a, fr)[0]
    hat = (58, 62, 150, 255)
    hat_d = (40, 42, 110, 255)
    gold = (240, 206, 108, 255)
    if d in ("E", "W"):
        m = (lambda x: 31 - x) if d == "W" else (lambda x: x)
        c.rect(m(10), 3 + by, m(22), 4 + by, hat_d)
        rn = sorted((m(11), m(15)))
        c.rect(rn[0], 2 + by, rn[1], 2 + by, hat)
        rn = sorted((m(10), m(13)))
        c.rect(rn[0], 1 + by, rn[1], 1 + by, hat)
        rn = sorted((m(9), m(10)))
        c.rect(rn[0], 0 + by, rn[1], 0 + by, hat)
        c.rect(m(11), 2 + by, m(11), 2 + by, gold)
    else:
        c.rect(8, 3 + by, 23, 4 + by, hat_d)
        c.rect(13, 2 + by, 18, 2 + by, hat)
        c.rect(14, 1 + by, 17, 1 + by, hat)
        c.rect(15, 0 + by, 16, 0 + by, hat)
        c.rect(15, 1 + by, 15, 1 + by, gold)


# ---------- monturas (dibujo propio) ----------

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


def quad_pose(a, fr):
    if a == "idle":
        return (1 if fr == 1 else 0), 0
    ph = [1, 0, -1, 0][fr % 4]
    bob = -1 if ph == 0 else 0
    return bob, ph * (3 if a == "run" else 2)


HORSES = {
    "caballo": ((126, 88, 54, 255), (88, 58, 34, 255), (160, 118, 74, 255), (58, 40, 28, 255)),
    "caballo_blanco": ((228, 226, 220, 255), (178, 178, 186, 255), (248, 248, 246, 255), (196, 196, 206, 255)),
}
MS = 48


def mount_rider_colors(cloth_key):
    cc = CLOTHES[cloth_key]
    h = HAIRS["castano"]
    return {
        "tunic": cc["tunic"], "scarf": cc["scarf"], "pants": cc["pants"], "boot": cc["boot"],
        "belt": cc["belt"], "gold": cc["gold"], "skin": SKIN, "skin_d": SKIN_D, "eye": EYE,
        "hair": h, "saddle": cc["tunic"][1], "saddle_l": cc["tunic"][2],
    }


def mount_side(hm, rp, a, fr):
    c = G(MS)
    body, body_d, body_l, mane = hm
    bob, sw = quad_pose(a, fr)
    y0 = 8  # desplazamiento vertical del caballo
    # patas lejanas
    for lx, s in ((14, -sw), (34, sw)):
        c.rect(lx, 36 + y0 + bob, lx + 3, 41 + y0 + bob, body_d)
        c.rect(lx, 42 + y0 + bob, lx + 3, 43 + y0 + bob, mane)
    # cuerpo
    c.rect(7, 24 + y0 + bob, 38, 34 + y0 + bob, body)
    c.rect(7, 24 + y0 + bob, 38, 25 + y0 + bob, body_l)
    c.rect(7, 32 + y0 + bob, 38, 34 + y0 + bob, body_d)
    # cuello y cabeza
    c.rect(33, 16 + y0 + bob, 40, 26 + y0 + bob, body)
    c.rect(38, 12 + y0 + bob, 46, 20 + y0 + bob, body)
    c.rect(43, 15 + y0 + bob, 46, 20 + y0 + bob, body_l)
    c.rect(39, 9 + y0 + bob, 41, 12 + y0 + bob, body)
    c.rect(41, 17 + y0 + bob, 42, 18 + y0 + bob, mane)
    c.rect(45, 18 + y0 + bob, 45, 19 + y0 + bob, mane)
    # crin
    for i in range(5):
        c.rect(34 + i, 14 + y0 + bob + i, 36 + i, 15 + y0 + bob + i, mane)
    # cola
    tx = 3 + (1 if sw > 0 else 0)
    c.rect(tx, 23 + y0 + bob, tx + 3, 35 + y0 + bob, mane)
    # patas cercanas
    for lx, s in ((11, sw), (31, -sw)):
        lift = abs(s) if s > 0 else 0
        c.rect(lx, 36 + y0 + bob, lx + 3, 41 + y0 + bob - lift, body)
        c.rect(lx, 42 + y0 + bob - lift, lx + 3, 43 + y0 + bob - lift, mane)
    # montura
    c.rect(15, 22 + y0 + bob, 28, 25 + y0 + bob, rp["saddle"])
    c.rect(15, 22 + y0 + bob, 28, 22 + y0 + bob, rp["saddle_l"])
    # jinete
    jy = y0 + bob - 10
    tunic, tunic_d, tunic_l = rp["tunic"]
    scarf, scarf_d = rp["scarf"]
    pants, pants_d = rp["pants"]
    boot, boot_d = rp["boot"]
    hx, hy, hl = rp["hair"]
    # pierna
    c.rect(18, 27 + jy, 23, 32 + jy, pants)
    c.rect(18, 33 + jy, 22, 35 + jy, boot)
    c.rect(21, 31 + jy, 25, 32 + jy, pants_d)
    # torso
    c.rect(18, 15 + jy, 28, 26 + jy, tunic)
    c.rect(18, 15 + jy, 19, 20 + jy, tunic_l)
    c.rect(26, 16 + jy, 28, 24 + jy, tunic_d)
    c.rect(18, 24 + jy, 28, 25 + jy, rp["belt"])
    c.rect(22, 24 + jy, 23, 25 + jy, rp["gold"])
    # brazo
    c.rect(25, 16 + jy, 29, 21 + jy, tunic_l)
    c.rect(27, 22 + jy, 29, 23 + jy, rp["skin"])
    # bufanda
    c.rect(18, 13 + jy, 28, 15 + jy, scarf)
    c.rect(18, 15 + jy, 28, 15 + jy, scarf_d)
    # cabeza (mira a la derecha)
    c.rect(18, 4 + jy, 27, 12 + jy, rp["skin"])
    c.rect(18, 12 + jy, 27, 12 + jy, rp["skin_d"])
    c.rect(18, 2 + jy, 28, 5 + jy, hx)
    c.rect(18, 5 + jy, 19, 11 + jy, hx)
    c.rect(21, 4 + jy, 24, 4 + jy, hl)
    c.rect(24, 8 + jy, 24, 9 + jy, rp["eye"])
    c.rect(26, 8 + jy, 26, 9 + jy, rp["eye"])
    return c


def mount_front(back, hm, rp, a, fr):
    c = G(MS)
    body, body_d, body_l, mane = hm
    bob, sw = quad_pose(a, fr)
    y0 = 8
    if back:
        for lx, s in ((18, sw), (26, -sw)):
            c.rect(lx, 36 + y0 + bob, lx + 4, 43 + y0 + bob, body_d)
        c.rect(16, 24 + y0 + bob, 31, 35 + y0 + bob, body)
        c.rect(16, 24 + y0 + bob, 30, 25 + y0 + bob, body_l)
        c.rect(16, 33 + y0 + bob, 31, 35 + y0 + bob, body_d)
        c.rect(22, 25 + y0 + bob, 25, 41 + y0 + bob, mane)
        c.rect(21, 40 + y0 + bob, 25, 43 + y0 + bob, mane)
        c.rect(16, 10 + y0 + bob, 17, 13 + y0 + bob, body)
        c.rect(30, 10 + y0 + bob, 31, 13 + y0 + bob, body)
    else:
        for lx, s in ((18, sw), (26, -sw)):
            c.rect(lx, 36 + y0 + bob, lx + 4, 43 + y0 + bob, body_d)
        c.rect(16, 24 + y0 + bob, 31, 35 + y0 + bob, body)
        c.rect(16, 24 + y0 + bob, 30, 25 + y0 + bob, body_l)
        c.rect(16, 33 + y0 + bob, 31, 35 + y0 + bob, body_d)
        c.rect(18, 16 + y0 + bob, 29, 27 + y0 + bob, body)
        c.rect(20, 12 + y0 + bob, 27, 18 + y0 + bob, body)
        c.rect(18, 9 + y0 + bob, 20, 13 + y0 + bob, body)
        c.rect(27, 9 + y0 + bob, 29, 13 + y0 + bob, body)
        c.rect(21, 12 + y0 + bob, 26, 13 + y0 + bob, mane)
        c.rect(22, 15 + y0 + bob, 25, 16 + y0 + bob, body_l)
        c.rect(20, 19 + y0 + bob, 21, 20 + y0 + bob, mane)
        c.rect(26, 19 + y0 + bob, 27, 20 + y0 + bob, mane)
        c.rect(22, 24 + y0 + bob, 25, 26 + y0 + bob, mane)
    c.rect(14, 23 + y0 + bob, 33, 26 + y0 + bob, rp["saddle"])
    jy = y0 + bob - 10
    tunic, tunic_d, tunic_l = rp["tunic"]
    scarf, scarf_d = rp["scarf"]
    pants, pants_d = rp["pants"]
    boot, boot_d = rp["boot"]
    hx, hy, hl = rp["hair"]
    # piernas a los lados
    c.rect(13, 26 + jy, 17, 33 + jy, pants_d)
    c.rect(30, 26 + jy, 34, 33 + jy, pants)
    c.rect(13, 33 + jy, 16, 35 + jy, boot_d)
    c.rect(31, 33 + jy, 34, 35 + jy, boot)
    # torso
    c.rect(18, 15 + jy, 29, 26 + jy, tunic)
    c.rect(18, 15 + jy, 19, 20 + jy, tunic_l)
    c.rect(27, 16 + jy, 29, 25 + jy, tunic_d)
    c.rect(18, 24 + jy, 29, 25 + jy, rp["belt"])
    c.rect(23, 24 + jy, 24, 25 + jy, rp["gold"])
    # brazos
    c.rect(15, 16 + jy, 18, 22 + jy, tunic_d)
    c.rect(29, 16 + jy, 32, 22 + jy, tunic)
    c.rect(16, 23 + jy, 18, 24 + jy, rp["skin"])
    c.rect(29, 23 + jy, 31, 24 + jy, rp["skin"])
    # bufanda
    c.rect(18, 13 + jy, 29, 15 + jy, scarf)
    c.rect(18, 15 + jy, 29, 15 + jy, scarf_d)
    # cabeza
    if back:
        c.rect(18, 3 + jy, 29, 12 + jy, hx)
        c.rect(18, 3 + jy, 29, 4 + jy, hl)
        c.rect(18, 10 + jy, 29, 12 + jy, hy)
        c.rect(17, 6 + jy, 18, 11 + jy, rp["skin"])
        c.rect(29, 6 + jy, 30, 11 + jy, rp["skin"])
    else:
        c.rect(18, 4 + jy, 29, 12 + jy, rp["skin"])
        c.rect(18, 12 + jy, 29, 12 + jy, rp["skin_d"])
        c.rect(17, 2 + jy, 30, 5 + jy, hx)
        c.rect(21, 3 + jy, 26, 3 + jy, hl)
        c.rect(17, 5 + jy, 18, 10 + jy, hx)
        c.rect(29, 5 + jy, 30, 10 + jy, hx)
        c.rect(20, 8 + jy, 21, 9 + jy, rp["eye"])
        c.rect(26, 8 + jy, 27, 9 + jy, rp["eye"])
        c.rect(23, 11 + jy, 24, 11 + jy, rp["skin_d"])
    return c


def draw_mount(d, a, fr, hm, rp):
    if d == "E" or d == "SE" or d == "NE":
        return mount_side(hm, rp, a, fr)
    if d == "W" or d == "SW" or d == "NW":
        return mount_side(hm, rp, a, fr).mirror()
    if d == "S":
        return mount_front(False, hm, rp, a, fr)
    return mount_front(True, hm, rp, a, fr)


# ---------- generacion ----------

def main():
    sheets = {}
    # cuerpo base
    sheets["body"] = save_sheet("body", lambda d, a, f: mapped(d, a, f, BODY_CATS))
    # ropa
    for ck in CLOTHES:
        if ck.startswith("_"):
            continue
        sheets["clothes_" + ck] = save_sheet("clothes_" + ck, lambda d, a, f, ck=ck: mapped(d, a, f, cloth_cats(ck)))
    # peinados
    for hs in ("corto", "largo", "mono", "cresta", "calvo"):
        for hc in HAIRS:
            name = "hair_%s_%s" % (hs, hc)
            post = hair_post(hs, hc)
            sheets[name] = save_sheet(name, lambda d, a, f, hc=hc, post=post: mapped(d, a, f, hair_cats(hc), post))
    # mascaras
    for mk in ("antifaz", "calavera", "gato", "banda"):
        post = mask_post(mk)
        sheets["mask_" + mk] = save_sheet("mask_" + mk, lambda d, a, f, post=post: mapped(d, a, f, {}, post))
    # conjuntos
    sheets["outfit_guerrero"] = save_sheet("outfit_guerrero", lambda d, a, f: mapped(d, a, f, _warrior()))
    sheets["outfit_orco"] = save_sheet("outfit_orco", lambda d, a, f: mapped(d, a, f, _orc(), orc_post))
    sheets["outfit_mago"] = save_sheet("outfit_mago", lambda d, a, f: mapped(d, a, f, _mage(), mage_post))
    # las monturas y el jinete en capas se generan en tools/make_mounts.py

    # hoja de vista previa para revisar
    keys = [
        ("body", 0, 0), ("body", 1, 1), ("clothes_azul", 0, 0), ("hair_largo_rubio", 1, 1),
        ("hair_mono_blanco", 2, 0), ("hair_cresta_negro", 4, 0), ("mask_antifaz", 0, 0),
        ("mask_calavera", 1, 1), ("mask_gato", 0, 0), ("mask_banda", 1, 0),
        ("outfit_guerrero", 0, 0), ("outfit_guerrero", 2, 0), ("outfit_orco", 0, 0),
        ("outfit_orco", 3, 0), ("outfit_mago", 0, 0), ("outfit_mago", 4, 0),
    ]
    scale = 3
    cell = 48
    rows = (len(keys) + 5) // 6
    big = Image.new("RGBA", (cell * scale * 6, cell * scale * rows), (58, 74, 62, 255))
    for i, (nm, row, col) in enumerate(keys):
        img = sheets[nm]
        w = img.width // COLS_TOTAL
        crop = img.crop((col * w, row * w, col * w + w, row * w + w))
        crop = crop.resize((w * scale, w * scale), Image.Resampling.NEAREST)
        gx = (i % 6) * cell * scale
        gy = (i // 6) * cell * scale
        big.alpha_composite(crop, (gx, gy + (cell - w) * scale))
    big.save("docs/wardrobe_preview.png")
    print("hojas:", len(sheets))


if __name__ == "__main__":
    main()
