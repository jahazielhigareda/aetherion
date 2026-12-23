"""Genera hojas de equipo visible sobre el personaje (32 px a pie, 48 px montado).

Capas (10 columnas x 8 filas, mismas animaciones que hero_sheet):
  equip_<objeto>.png        armadura, amuleto o arma a pie (32 px)
  ride<objeto>.png          lo mismo sobre el jinete montado (48 px)
Objetos con gráfico: espada_hierro, espada_acero, hacha_guerra,
  armadura_cuero, coraza_placas, amuleto_fuerza, amuleto_bosque, talisman_hierro.
Salida: game/assets/wardrobe/*.png y docs/equipment_preview.png
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_hero as mh
import make_wardrobe as mw
import make_mounts as mm
from PIL import Image
from death_frames import add_death_columns

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "game", "assets", "wardrobe")
DOCS = os.path.join(ROOT, "docs")
COLS = 10
DIRS = mh.DIRS
FRAMES = mw.FRAMES
NONE = mw.NONE

# ---------- paletas ----------

LEATHER = {"base": (146, 100, 60, 255), "light": (192, 144, 92, 255), "dark": (102, 66, 38, 255),
           "strap": (74, 48, 28, 255), "gold": (224, 184, 96, 255), "gold_d": (146, 106, 46, 255)}
PLATE = {"base": (170, 184, 202, 255), "light": (226, 236, 248, 255), "dark": (108, 122, 146, 255),
         "trim": (228, 188, 98, 255), "trim_d": (150, 110, 48, 255)}

AMULETS = {
    "amuleto_fuerza": {"chain": (226, 186, 96, 255), "chain_d": (150, 110, 48, 255),
                       "gem": ((255, 136, 120, 255), (208, 60, 68, 255), (120, 26, 40, 255)),
                       "drop": (172, 44, 54, 255)},
    "amuleto_bosque": {"chain": (154, 190, 124, 255), "chain_d": (92, 126, 74, 255),
                       "gem": ((178, 240, 140, 255), (78, 178, 98, 255), (34, 104, 62, 255)),
                       "drop": (56, 146, 82, 255)},
    "talisman_hierro": {"chain": (180, 190, 204, 255), "chain_d": (104, 114, 132, 255),
                        "gem": ((244, 248, 255, 255), (156, 168, 186, 255), (92, 102, 124, 255)),
                        "drop": (108, 118, 136, 255)},
}

SWORDS = {
    "espada_hierro": {"outline": (32, 36, 48, 255), "light": (232, 238, 246, 255), "mid": (176, 186, 200, 255),
                      "dark": (116, 126, 144, 255), "guard_l": (214, 172, 92, 255), "guard": (170, 126, 60, 255),
                      "guard_d": (108, 76, 36, 255), "grip": (128, 84, 48, 255), "grip_d": (84, 54, 30, 255),
                      "pommel": (222, 180, 96, 255)},
    "espada_acero": {"outline": (26, 40, 64, 255), "light": (246, 252, 255, 255), "mid": (196, 224, 244, 255),
                     "dark": (122, 160, 200, 255), "guard_l": (255, 228, 142, 255), "guard": (226, 184, 92, 255),
                     "guard_d": (148, 108, 48, 255), "grip": (64, 96, 166, 255), "grip_d": (38, 58, 112, 255),
                     "pommel": (124, 226, 238, 255)},
}
AXE = {"outline": (30, 34, 46, 255), "light": (240, 246, 252, 255), "mid": (182, 194, 210, 255),
       "dark": (112, 126, 146, 255), "wood": (158, 106, 58, 255), "wood_d": (100, 64, 36, 255),
       "band": (228, 188, 98, 255), "band_d": (150, 110, 48, 255)}
DAGGER = {"outline": (30, 34, 46, 255), "light": (236, 242, 248, 255), "mid": (176, 188, 206, 255),
          "dark": (110, 122, 142, 255), "guard_l": (214, 172, 92, 255), "guard": (170, 126, 60, 255),
          "guard_d": (108, 76, 36, 255), "grip": (132, 50, 54, 255), "grip_d": (84, 30, 36, 255),
          "pommel": (222, 180, 96, 255)}
SPEAR = {"outline": (34, 34, 40, 255), "light": (246, 250, 255, 255), "mid": (190, 204, 224, 255),
         "dark": (120, 138, 166, 255), "wood": (172, 122, 70, 255), "wood_d": (108, 74, 42, 255),
         "band": (228, 188, 98, 255), "band_d": (150, 110, 48, 255)}
MACE = {"outline": (30, 34, 46, 255), "light": (246, 250, 255, 255), "mid": (188, 200, 218, 255),
        "dark": (112, 126, 148, 255), "wood": (116, 80, 48, 255), "wood_d": (72, 48, 30, 255),
        "band": (228, 188, 98, 255), "band_d": (150, 110, 48, 255)}
STAFF = {"outline": (30, 32, 42, 255), "light": (206, 250, 255, 255), "mid": (98, 208, 226, 255),
         "dark": (46, 130, 162, 255), "wood": (158, 118, 78, 255), "wood_d": (96, 68, 42, 255),
         "band": (232, 192, 100, 255), "band_d": (150, 110, 48, 255)}
SWING_ANGLES = [35, -5, -60, -112]
SWING_WEAPONS = ["espada_hierro", "espada_acero", "hacha_guerra", "daga", "lanza", "mazo", "baston_arcano"]


def mirror_dir(d):
    return {"W": "E", "SW": "SE", "NW": "NE"}.get(d, d)


def is_left(d):
    return d in ("W", "SW", "NW")


# ---------- armadura ----------

def _shoulder(c, x0, x1, y, p):
    c.rect(x0, y, x1, y, p["light"])
    c.rect(x0, y + 1, x1, y + 1, p["base"])
    c.rect(x0, y + 2, x1, y + 2, p["dark"])


def _torso_plate(c, x0, x1, y0, y1, p, plate, detail):
    """Peto rectangular con brillo a la izquierda, sombra a la derecha y detalle al centro."""
    c.rect(x0, y0, x1, y1, p["base"])
    c.rect(x0, y0, x0 + 1, y1, p["light"])
    c.rect(x1 - 1, y0, x1, y1, p["dark"])
    c.rect(x1, y0, x1, y1, p["dark"])
    c.rect(x0, y0, x1, y0, p["light"] if not plate else p["trim"])
    c.rect(x0, y1, x1, y1, p["dark"])
    cx = (x0 + x1) // 2
    if plate:
        if detail == "emblem":
            c.rect(cx, y0 + 2, cx + 1, y0 + 3, p["trim"])
            c.rect(cx, y0 + 2, cx, y0 + 2, (255, 244, 206, 255))
        elif detail == "seam":
            c.rect(cx, y0 + 1, cx + 1, y1 - 1, p["dark"])
        elif detail == "edge":
            c.rect(x1 - 2, y0 + 1, x1 - 2, y1 - 1, p["trim"])
    else:
        if detail == "strap":
            c.rect(cx, y0 + 1, cx + 1, y1 - 1, p["strap"])
            c.rect(cx, y0 + 2, cx + 1, y0 + 2, p["gold"])
        elif detail == "back":
            c.rect(cx, y0 + 1, cx + 1, y1 - 1, p["strap"])
        elif detail == "edge":
            c.rect(x1 - 2, y0 + 1, x1 - 2, y1 - 1, p["dark"])


def armor_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    plate = item == "coraza_placas"
    p = PLATE if plate else LEATHER
    src = mirror_dir(d)
    if src in ("S", "N"):
        ady_l = -swing * ph
        ady_r = swing * ph
        detail = "emblem" if plate else "strap"
        if src == "N":
            detail = "seam" if plate else "back"
        _torso_plate(c, 10, 21, 15 + by, 19 + by, p, plate, detail)
        _shoulder(c, 8, 10, 15 + by + ady_l, p)
        _shoulder(c, 21, 23, 15 + by + ady_r, p)
    elif src in ("SE", "NE"):
        s = ph * swing
        detail = "emblem" if plate else "strap"
        if src == "NE":
            detail = "seam" if plate else "back"
        _torso_plate(c, 11, 21, 15 + by, 19 + by, p, plate, detail)
        _shoulder(c, 8, 10, 15 + by - s, p)
        _shoulder(c, 21, 23, 15 + by + s, p)
    else:  # E
        s = ph * swing * (2 if a == "run" else 1)
        ax = 15 - s
        detail = "edge"
        _torso_plate(c, 12, 20, 15 + by, 19 + by, p, plate, detail)
        _shoulder(c, ax, ax + 3, 15 + by, p)
    return c.mirror() if is_left(d) else c


# ---------- amuleto ----------

def _gem(c, gx, gy, pal):
    c.rect(gx, gy, gx + 1, gy + 1, pal["gem"][1])
    c.rect(gx, gy, gx, gy, pal["gem"][0])
    c.rect(gx + 1, gy + 1, gx + 1, gy + 1, pal["gem"][2])
    c.rect(gx, gy - 1, gx + 1, gy - 1, pal["chain"])
    c.rect(gx, gy - 1, gx, gy - 1, pal["chain"])
    c.rect(gx + 1, gy - 1, gx + 1, gy - 1, pal["chain_d"])
    c.rect(gx, gy + 2, gx + 1, gy + 2, pal["drop"])
    c.rect(gx + 1, gy + 2, gx + 1, gy + 2, pal["chain_d"])


def amulet_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    pal = AMULETS[item]
    src = mirror_dir(d)
    ch, chd = pal["chain"], pal["chain_d"]
    if src == "S":
        for x, y, k in ((12, 14, ch), (13, 15, chd), (14, 16, ch), (20, 14, ch), (19, 15, chd), (18, 16, ch)):
            c.rect(x, y + by, x, y + by, k)
        _gem(c, 15, 17 + by, pal)
    elif src in ("SE", "NE"):
        for x, y, k in ((12, 14, ch), (13, 15, chd), (14, 16, ch), (20, 14, ch), (19, 15, chd), (19, 16, ch)):
            c.rect(x, y + by, x, y + by, k)
        _gem(c, 15, 17 + by, pal)
    elif src == "E":
        for x, y, k in ((16, 14, ch), (17, 15, chd), (18, 16, ch), (19, 15, ch), (19, 16, chd)):
            c.rect(x, y + by, x, y + by, k)
        _gem(c, 18, 17 + by, pal)
    return c.mirror() if is_left(d) else c


# ---------- armas ----------

def _sword(c, wx, hy, p):
    # hoja
    c.rect(wx - 1, hy - 12, wx + 2, hy - 2, p["outline"])
    c.rect(wx, hy - 12, wx, hy - 2, p["light"])
    c.rect(wx + 1, hy - 12, wx + 1, hy - 2, p["mid"])
    c.rect(wx + 1, hy - 8, wx + 1, hy - 3, p["dark"])
    # punta
    c.rect(wx - 1, hy - 13, wx + 2, hy - 13, p["outline"])
    c.rect(wx, hy - 13, wx + 1, hy - 13, p["light"])
    # guarda
    c.rect(wx - 2, hy - 2, wx + 3, hy - 2, p["guard"])
    c.rect(wx - 2, hy - 2, wx - 2, hy - 2, p["guard_d"])
    c.rect(wx + 3, hy - 2, wx + 3, hy - 2, p["guard_d"])
    c.rect(wx - 1, hy - 2, wx + 2, hy - 2, p["guard_l"])
    # empunadura
    c.rect(wx - 1, hy - 1, wx + 2, hy + 2, p["outline"])
    c.rect(wx, hy - 1, wx, hy + 2, p["grip"])
    c.rect(wx + 1, hy - 1, wx + 1, hy + 2, p["grip_d"])
    # pomo
    c.rect(wx - 1, hy + 3, wx + 2, hy + 3, p["outline"])
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["pommel"])


def _axe(c, wx, hy, p):
    # mango
    c.rect(wx - 1, hy - 6, wx + 2, hy + 2, p["outline"])
    c.rect(wx, hy - 6, wx, hy + 2, p["wood"])
    c.rect(wx + 1, hy - 6, wx + 1, hy + 2, p["wood_d"])
    # abrazaderas
    c.rect(wx, hy - 1, wx + 1, hy - 1, p["band"])
    c.rect(wx + 1, hy - 1, wx + 1, hy - 1, p["band_d"])
    c.rect(wx, hy + 1, wx + 1, hy + 1, p["band_d"])
    # pomo
    c.rect(wx - 1, hy + 3, wx + 2, hy + 3, p["outline"])
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["band"])
    # cabeza (hacha a la derecha del mango)
    o, L, M, D = p["outline"], p["light"], p["mid"], p["dark"]
    head = [
        (-12, [(0, o), (1, o), (2, M), (3, M), (4, o)]),
        (-11, [(0, o), (1, L), (2, L), (3, M), (4, M), (5, o)]),
        (-10, [(0, o), (1, L), (2, M), (3, M), (4, D), (5, D), (6, o)]),
        (-9, [(0, o), (1, L), (2, M), (3, M), (4, D), (5, D), (6, M), (7, o)]),
        (-8, [(0, o), (1, L), (2, M), (3, M), (4, D), (5, D), (6, M), (7, o)]),
        (-7, [(0, o), (1, L), (2, L), (3, M), (4, M), (5, D), (6, o)]),
        (-6, [(0, o), (1, o), (2, M), (3, o)]),
    ]
    for dy, cells in head:
        for dx, col in cells:
            c.rect(wx + dx, hy + dy, wx + dx, hy + dy, col)
    # filo brillante
    c.rect(wx + 6, hy - 9, wx + 6, hy - 8, L)
    # anillo de unión
    c.rect(wx, hy - 10, wx + 1, hy - 7, p["band_d"])
    c.rect(wx, hy - 10, wx, hy - 7, p["band"])


def _dagger(c, wx, hy, p):
    o, L, M, D = p["outline"], p["light"], p["mid"], p["dark"]
    c.rect(wx - 1, hy - 9, wx + 2, hy - 2, o)
    c.rect(wx, hy - 9, wx, hy - 2, L)
    c.rect(wx + 1, hy - 9, wx + 1, hy - 2, M)
    c.rect(wx + 1, hy - 5, wx + 1, hy - 2, D)
    c.rect(wx - 1, hy - 2, wx - 2, hy - 2, o)
    # guarda
    c.rect(wx - 2, hy - 1, wx + 3, hy - 1, p["guard"])
    c.rect(wx - 2, hy - 1, wx - 2, hy - 1, p["guard_d"])
    c.rect(wx + 3, hy - 1, wx + 3, hy - 1, p["guard_d"])
    c.rect(wx - 1, hy - 1, wx + 2, hy - 1, p["guard_l"])
    # empunadura
    c.rect(wx - 1, hy, wx + 2, hy + 2, o)
    c.rect(wx, hy, wx, hy + 2, p["grip"])
    c.rect(wx + 1, hy, wx + 1, hy + 2, p["grip_d"])
    c.rect(wx - 1, hy + 3, wx + 2, hy + 3, o)
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["pommel"])


def _spear(c, wx, hy, p):
    o, L, M, D = p["outline"], p["light"], p["mid"], p["dark"]
    # asta
    c.rect(wx - 1, hy - 9, wx + 2, hy + 3, o)
    c.rect(wx, hy - 9, wx, hy + 3, p["wood"])
    c.rect(wx + 1, hy - 9, wx + 1, hy + 3, p["wood_d"])
    c.rect(wx, hy - 6, wx + 1, hy - 6, p["band"])
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["band_d"])
    # collar
    c.rect(wx - 1, hy - 10, wx + 2, hy - 10, o)
    c.rect(wx, hy - 10, wx + 1, hy - 10, p["band"])
    # punta de lanza
    c.rect(wx - 1, hy - 15, wx + 2, hy - 11, o)
    c.rect(wx, hy - 15, wx, hy - 11, L)
    c.rect(wx + 1, hy - 15, wx + 1, hy - 11, M)
    c.rect(wx + 1, hy - 13, wx + 1, hy - 11, D)
    # hoja ancha
    c.rect(wx - 2, hy - 13, wx - 2, hy - 12, o)
    c.rect(wx + 3, hy - 13, wx + 3, hy - 12, o)
    c.rect(wx - 1, hy - 13, wx, hy - 12, L)
    c.rect(wx + 2, hy - 13, wx + 2, hy - 12, D)


def _mace(c, wx, hy, p):
    o, L, M, D = p["outline"], p["light"], p["mid"], p["dark"]
    # mango
    c.rect(wx - 1, hy - 4, wx + 2, hy + 3, o)
    c.rect(wx, hy - 4, wx, hy + 3, p["wood"])
    c.rect(wx + 1, hy - 4, wx + 1, hy + 3, p["wood_d"])
    c.rect(wx, hy - 5, wx + 1, hy - 5, p["band"])
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["band_d"])
    # cabeza y pinchos
    c.rect(wx - 4, hy - 12, wx + 5, hy - 5, o)
    c.rect(wx - 5, hy - 10, wx + 6, hy - 8, o)
    c.rect(wx - 1, hy - 13, wx + 2, hy - 13, o)
    c.rect(wx - 3, hy - 11, wx + 4, hy - 6, M)
    c.rect(wx - 3, hy - 11, wx + 1, hy - 10, L)
    c.rect(wx + 2, hy - 8, wx + 4, hy - 6, D)
    c.rect(wx - 5, hy - 10, wx - 5, hy - 8, L)
    c.rect(wx + 6, hy - 10, wx + 6, hy - 8, D)
    c.rect(wx - 1, hy - 12, wx + 2, hy - 12, L)
    c.rect(wx, hy - 13, wx + 1, hy - 13, L)


def _staff(c, wx, hy, p):
    o, L, M, D = p["outline"], p["light"], p["mid"], p["dark"]
    # baston
    c.rect(wx - 1, hy - 10, wx + 2, hy + 3, o)
    c.rect(wx, hy - 10, wx, hy + 3, p["wood"])
    c.rect(wx + 1, hy - 10, wx + 1, hy + 3, p["wood_d"])
    c.rect(wx, hy - 7, wx + 1, hy - 7, p["band_d"])
    c.rect(wx, hy - 2, wx + 1, hy - 2, p["band_d"])
    c.rect(wx, hy + 3, wx + 1, hy + 3, p["band_d"])
    # orbe
    c.rect(wx - 2, hy - 14, wx + 3, hy - 10, o)
    c.rect(wx - 1, hy - 14, wx + 2, hy - 11, D)
    c.rect(wx - 1, hy - 13, wx + 1, hy - 12, M)
    c.rect(wx - 1, hy - 14, wx - 1, hy - 13, L)
    c.rect(wx, hy - 14, wx, hy - 14, L)
    c.rect(wx + 2, hy - 11, wx + 2, hy - 11, M)
    # garras doradas
    c.rect(wx - 1, hy - 10, wx - 1, hy - 9, p["band"])
    c.rect(wx + 2, hy - 10, wx + 2, hy - 9, p["band_d"])
    c.rect(wx, hy - 10, wx + 1, hy - 10, p["band"])


def draw_weapon(c, item, wx, hy):
    if item == "hacha_guerra":
        _axe(c, wx, hy, AXE)
    elif item == "daga":
        _dagger(c, wx, hy, DAGGER)
    elif item == "lanza":
        _spear(c, wx, hy, SPEAR)
    elif item == "mazo":
        _mace(c, wx, hy, MACE)
    elif item == "baston_arcano":
        _staff(c, wx, hy, STAFF)
    else:
        _sword(c, wx, hy, SWORDS[item])


def weapon_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    src = mirror_dir(d)
    if src in ("S", "N"):
        hy = 21 + by + swing * ph
        wx = 24
    elif src in ("SE", "NE"):
        hy = 21 + by + ph * swing
        wx = 24
    else:  # E
        s = ph * swing * (2 if a == "run" else 1)
        ax = 15 - s
        hy = 21 + by
        wx = 22
    draw_weapon(c, item, wx, hy)
    return c.mirror() if is_left(d) else c


# ---------- montado (48 px, jinete) ----------

def armor_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    plate = item == "coraza_placas"
    p = PLATE if plate else LEATHER
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    # en montura, SE/NE usan la vista lateral
    if view == "side":
        _torso_plate(c, 16, 25, 11 + b, 17 + b, p, plate, "edge")
        _shoulder(c, 21, 25, 11 + b, p)
    elif view == "front":
        _torso_plate(c, 17, 30, 11 + b, 17 + b, p, plate, "emblem" if plate else "strap")
        _shoulder(c, 13, 17, 11 + b, p)
        _shoulder(c, 30, 34, 11 + b, p)
    else:  # back
        _torso_plate(c, 17, 30, 11 + b, 17 + b, p, plate, "seam" if plate else "back")
        _shoulder(c, 13, 17, 11 + b, p)
        _shoulder(c, 30, 34, 11 + b, p)
    return c.mirror() if had_mirror else c


def amulet_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    pal = AMULETS[item]
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    ch, chd = pal["chain"], pal["chain_d"]
    if view == "front":
        for x, y, k in ((21, 11, ch), (22, 12, chd), (23, 13, ch), (26, 11, ch), (25, 12, chd), (24, 13, ch)):
            c.rect(x, y + b, x, y + b, k)
        _gem(c, 23, 15 + b, pal)
    elif view == "side":
        for x, y, k in ((22, 12, ch), (23, 13, chd), (24, 14, ch), (25, 13, ch), (25, 14, chd)):
            c.rect(x, y + b, x, y + b, k)
        _gem(c, 24, 15 + b, pal)
    return c.mirror() if had_mirror else c


def weapon_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    if view == "side":
        wx, hy = 29, 15 + b
    else:
        wx, hy = 34, 17 + b
    draw_weapon(c, item, wx, hy)
    return c.mirror() if had_mirror else c



# ---------- cascos, botas y escudos ----------

HELMETS = {
    "casco_cuero": {"base": (146, 100, 60, 255), "light": (192, 144, 92, 255), "dark": (92, 58, 32, 255),
                    "rim": (74, 48, 28, 255), "gem": None},
    "yelmo_hierro": {"base": (170, 184, 202, 255), "light": (226, 236, 248, 255), "dark": (108, 122, 146, 255),
                     "rim": (228, 188, 98, 255), "gem": None},
    "yelmo_alba": {"base": (226, 216, 192, 255), "light": (252, 246, 232, 255), "dark": (156, 144, 120, 255),
                   "rim": (240, 204, 110, 255), "gem": (110, 216, 232, 255)},
}
BOOTS = {
    "botas_cuero": {"base": (126, 82, 46, 255), "light": (166, 116, 70, 255), "dark": (74, 46, 26, 255),
                    "trim": (214, 172, 92, 255)},
    "grebas_placas": {"base": (170, 184, 202, 255), "light": (226, 236, 248, 255), "dark": (108, 122, 146, 255),
                      "trim": (228, 188, 98, 255)},
}
SHIELDS = {
    "escudo_madera": {"base": (150, 108, 64, 255), "light": (194, 148, 96, 255), "dark": (100, 68, 38, 255),
                      "rim": (176, 186, 200, 255), "rim_d": (104, 114, 130, 255), "trim": (214, 172, 92, 255)},
    "escudo_acero": {"base": (96, 132, 172, 255), "light": (144, 180, 216, 255), "dark": (58, 86, 122, 255),
                     "rim": (228, 188, 98, 255), "rim_d": (150, 110, 48, 255), "trim": (244, 250, 255, 255)},
    "escudo_torre": {"base": (120, 128, 146, 255), "light": (170, 180, 198, 255), "dark": (78, 86, 102, 255),
                     "rim": (228, 188, 98, 255), "rim_d": (150, 110, 48, 255), "trim": (240, 200, 108, 255)},
}


def helm_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    p = HELMETS[item]
    B, L, D, R, G = p["base"], p["light"], p["dark"], p["rim"], p["gem"]
    src = mirror_dir(d)
    if src in ("S", "SE", "NE"):
        c.rect(12, 2 + by, 19, 2 + by, B)
        c.rect(11, 3 + by, 20, 3 + by, B)
        c.rect(12, 3 + by, 16, 3 + by, L)
        c.rect(10, 4 + by, 21, 4 + by, B)
        c.rect(11, 4 + by, 12, 4 + by, L)
        c.rect(19, 4 + by, 21, 4 + by, D)
        c.rect(9, 5 + by, 22, 5 + by, B)
        c.rect(10, 5 + by, 11, 5 + by, L)
        c.rect(20, 5 + by, 22, 5 + by, D)
        c.rect(9, 6 + by, 22, 6 + by, R)
        c.rect(9, 7 + by, 10, 9 + by, B)
        c.rect(21, 7 + by, 22, 9 + by, B)
        c.rect(21, 8 + by, 22, 9 + by, D)
        c.rect(15, 7 + by, 16, 9 + by, D)
        if G is not None:
            c.rect(15, 4 + by, 16, 4 + by, G)
            c.rect(15, 4 + by, 15, 4 + by, (255, 255, 255, 255))
    elif src == "N":
        c.rect(12, 2 + by, 19, 2 + by, B)
        c.rect(11, 3 + by, 20, 3 + by, B)
        c.rect(12, 3 + by, 16, 3 + by, L)
        c.rect(10, 4 + by, 21, 4 + by, B)
        c.rect(11, 4 + by, 12, 4 + by, L)
        c.rect(19, 4 + by, 21, 4 + by, D)
        c.rect(9, 5 + by, 22, 5 + by, B)
        c.rect(10, 5 + by, 11, 5 + by, L)
        c.rect(20, 5 + by, 22, 5 + by, D)
        c.rect(9, 6 + by, 22, 6 + by, R)
        c.rect(9, 7 + by, 22, 9 + by, B)
        c.rect(10, 7 + by, 11, 9 + by, L)
        c.rect(20, 7 + by, 22, 9 + by, D)
        c.rect(15, 7 + by, 16, 10 + by, D)
        c.rect(14, 10 + by, 17, 10 + by, D)
        if G is not None:
            c.rect(15, 4 + by, 16, 4 + by, G)
    else:  # E
        c.rect(12, 2 + by, 18, 2 + by, B)
        c.rect(11, 3 + by, 19, 3 + by, B)
        c.rect(12, 3 + by, 15, 3 + by, L)
        c.rect(10, 4 + by, 20, 4 + by, B)
        c.rect(11, 4 + by, 12, 4 + by, L)
        c.rect(18, 4 + by, 20, 4 + by, D)
        c.rect(10, 5 + by, 20, 5 + by, B)
        c.rect(11, 5 + by, 12, 5 + by, L)
        c.rect(19, 5 + by, 20, 5 + by, D)
        c.rect(10, 6 + by, 20, 6 + by, R)
        c.rect(10, 7 + by, 12, 10 + by, B)
        c.rect(10, 7 + by, 10, 10 + by, L)
        c.rect(19, 7 + by, 20, 9 + by, B)
        c.rect(19, 8 + by, 20, 9 + by, D)
        if G is not None:
            c.rect(18, 4 + by, 19, 4 + by, G)
    return c.mirror() if is_left(d) else c


def boots_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    p = BOOTS[item]
    B, L, D, T = p["base"], p["light"], p["dark"], p["trim"]
    src = mirror_dir(d)

    def boot(x0, top, bottom, w=4):
        c.rect(x0, top, x0 + w - 1, bottom, B)
        c.rect(x0, top, x0, bottom, L)
        c.rect(x0 + w - 1, top, x0 + w - 1, bottom, D)
        c.rect(x0, bottom, x0 + w - 1, bottom, D)
        c.rect(x0, top, x0 + w - 1, top, T)

    if src in ("S", "N"):
        ll = max(0, ph) * (lift + 1)
        lr = max(0, -ph) * (lift + 1)
        if item == "grebas_placas":
            c.rect(11, 25 + by - ll, 14, 26 + by - ll, B)
            c.rect(11, 25 + by - ll, 11, 26 + by - ll, L)
            c.rect(14, 25 + by - ll, 14, 26 + by - ll, D)
            c.rect(11, 25 + by - ll, 14, 25 + by - ll, T)
            c.rect(17, 25 + by - lr, 20, 26 + by - lr, B)
            c.rect(17, 25 + by - lr, 17, 26 + by - lr, L)
            c.rect(20, 25 + by - lr, 20, 26 + by - lr, D)
            c.rect(17, 25 + by - lr, 20, 25 + by - lr, T)
        boot(11, 27 + by - ll, 30 + by - ll)
        boot(17, 27 + by - lr, 30 + by - lr)
    elif src in ("SE", "NE"):
        s = ph * swing
        lf = lift + 1 if s > 0 else 0
        if item == "grebas_placas":
            c.rect(11 - s, 25 + by, 14 - s, 26 + by, B)
            c.rect(11 - s, 25 + by, 11 - s, 26 + by, L)
            c.rect(15 + s, 25 + by - lf, 18 + s, 26 + by - lf, B)
            c.rect(15 + s, 25 + by - lf, 15 + s, 26 + by - lf, L)
        boot(11 - s, 27 + by, 30 + by)
        c.rect(14 - s, 29 + by, 15 - s, 30 + by, B)
        boot(15 + s, 27 + by - lf, 30 + by - lf)
        c.rect(18 + s, 29 + by - lf, 19 + s, 30 + by - lf, B)
    else:
        s = ph * swing * (2 if a == "run" else 1)
        lf = lift + 1 if s > 0 else 0
        if item == "grebas_placas":
            c.rect(13 - s, 25 + by, 16 - s, 26 + by, B)
            c.rect(13 - s, 25 + by, 13 - s, 26 + by, L)
            c.rect(15 + s, 25 + by - lf, 18 + s, 26 + by - lf, B)
            c.rect(15 + s, 25 + by - lf, 15 + s, 26 + by - lf, L)
        boot(13 - s, 27 + by, 30 + by)
        c.rect(16 - s, 29 + by, 17 - s, 30 + by, B)
        boot(15 + s, 27 + by - lf, 30 + by - lf)
        c.rect(18 + s, 29 + by - lf, 20 + s, 30 + by - lf, B)
    return c.mirror() if is_left(d) else c


def _shield_shape(c, item, x0, y0, big):
    p = SHIELDS[item]
    B, L, D, R, RD, T = p["base"], p["light"], p["dark"], p["rim"], p["rim_d"], p["trim"]
    WHITE = (255, 255, 255, 255)
    if item == "escudo_torre":
        if big:
            c.rect(x0 + 1, y0, x0 + 9, y0, R)
            c.rect(x0, y0 + 1, x0 + 10, y0 + 14, R)
            c.rect(x0 + 1, y0 + 15, x0 + 9, y0 + 15, R)
            c.rect(x0 + 1, y0 + 1, x0 + 9, y0 + 14, B)
            c.rect(x0 + 1, y0 + 1, x0 + 2, y0 + 14, L)
            c.rect(x0 + 8, y0 + 2, x0 + 9, y0 + 14, D)
            c.rect(x0 + 1, y0 + 1, x0 + 9, y0 + 1, RD)
            c.rect(x0 + 1, y0 + 15, x0 + 9, y0 + 15, RD)
            c.rect(x0 + 4, y0 + 6, x0 + 6, y0 + 9, T)
            c.rect(x0 + 5, y0 + 7, x0 + 5, y0 + 8, WHITE)
            c.rect(x0 + 3, y0 + 3, x0 + 7, y0 + 3, RD)
            c.rect(x0 + 3, y0 + 12, x0 + 7, y0 + 12, RD)
        else:
            c.rect(x0 + 1, y0, x0 + 7, y0, R)
            c.rect(x0, y0 + 1, x0 + 8, y0 + 12, R)
            c.rect(x0 + 1, y0 + 13, x0 + 7, y0 + 13, R)
            c.rect(x0 + 1, y0 + 1, x0 + 7, y0 + 12, B)
            c.rect(x0 + 1, y0 + 1, x0 + 2, y0 + 12, L)
            c.rect(x0 + 6, y0 + 2, x0 + 7, y0 + 12, D)
            c.rect(x0 + 1, y0 + 1, x0 + 7, y0 + 1, RD)
            c.rect(x0 + 1, y0 + 13, x0 + 7, y0 + 13, RD)
            c.rect(x0 + 3, y0 + 5, x0 + 5, y0 + 8, T)
            c.rect(x0 + 4, y0 + 6, x0 + 4, y0 + 7, WHITE)
        return
    if big:
        rows = [(0, 1, 7), (1, 0, 8), (2, 0, 8), (3, 0, 8), (4, 0, 8), (5, 0, 8), (6, 0, 8), (7, 0, 8),
                (8, 0, 8), (9, 1, 7), (10, 2, 6), (11, 3, 5)]
        cx, cy = x0 + 4, y0 + 5
    else:
        rows = [(0, 1, 5), (1, 0, 6), (2, 0, 6), (3, 0, 6), (4, 0, 6), (5, 0, 6), (6, 0, 6), (7, 0, 6),
                (8, 1, 5), (9, 2, 4), (10, 3, 3)]
        cx, cy = x0 + 3, y0 + 4
    for dy, xa, xb in rows:
        c.rect(x0 + xa, y0 + dy, x0 + xb, y0 + dy, R)
    for dy, xa, xb in rows[1:-2]:
        c.rect(x0 + xa + 1, y0 + dy, x0 + xb - 1, y0 + dy, B)
        c.rect(x0 + xa + 1, y0 + dy, x0 + xa + 1, y0 + dy, L)
        c.rect(x0 + xb - 1, y0 + dy, x0 + xb - 1, y0 + dy, D)
        if dy == rows[1][0]:
            c.rect(x0 + xa + 1, y0 + dy, x0 + xb - 1, y0 + dy, RD)
    if item == "escudo_madera":
        for dy in (2, 4, 6):
            c.rect(cx - 1, y0 + dy, cx + 1, y0 + dy, D)
        c.rect(cx, y0 + 2, cx, y0 + 6, R)
        c.rect(cx - 1, y0 + 4, cx + 1, y0 + 4, R)
        c.rect(cx, y0 + 4, cx, y0 + 4, T)
    else:
        c.rect(cx, cy, cx + 1, cy + 1, T)
        c.rect(cx, cy, cx, cy, WHITE)
        c.rect(cx + 1, cy + 1, cx + 1, cy + 1, RD)
        c.rect(x0 + 2, y0 + 2, x0 + 2, y0 + 2, WHITE)


def shield_walk(item, d, a, fr):
    c = mh.Cell()
    by, ph, lift, swing = mh.pose(a, fr)
    src = mirror_dir(d)
    if src == "E":
        _shield_shape(c, item, 5, 15 + by, False)
    elif src in ("SE", "NE"):
        _shield_shape(c, item, 4, 15 + by, False)
    else:
        _shield_shape(c, item, 3, 15 + by, False)
    return c.mirror() if is_left(d) else c


def helm_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    p = HELMETS[item]
    B, L, D, R, G = p["base"], p["light"], p["dark"], p["rim"], p["gem"]
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    WHITE = (255, 255, 255, 255)
    if view in ("front", "back"):
        c.rect(20, 0 + b, 27, 0 + b, B)
        c.rect(19, 1 + b, 28, 1 + b, B)
        c.rect(20, 1 + b, 23, 1 + b, L)
        c.rect(18, 2 + b, 29, 2 + b, B)
        c.rect(19, 2 + b, 20, 2 + b, L)
        c.rect(27, 2 + b, 29, 2 + b, D)
        c.rect(17, 3 + b, 30, 3 + b, B)
        c.rect(18, 3 + b, 19, 3 + b, L)
        c.rect(28, 3 + b, 30, 3 + b, D)
        c.rect(16, 4 + b, 31, 4 + b, R)
        if view == "front":
            c.rect(16, 5 + b, 17, 8 + b, B)
            c.rect(30, 5 + b, 31, 8 + b, B)
            c.rect(30, 6 + b, 31, 8 + b, D)
            c.rect(23, 5 + b, 24, 8 + b, D)
        else:
            c.rect(16, 5 + b, 31, 10 + b, B)
            c.rect(17, 5 + b, 18, 10 + b, L)
            c.rect(29, 6 + b, 31, 10 + b, D)
            c.rect(23, 5 + b, 24, 10 + b, D)
            c.rect(18, 10 + b, 29, 11 + b, D)
        if G is not None:
            c.rect(23, 2 + b, 24, 3 + b, G)
            c.rect(23, 2 + b, 23, 2 + b, WHITE)
    else:  # side
        c.rect(18, 0 + b, 24, 0 + b, B)
        c.rect(17, 1 + b, 25, 1 + b, B)
        c.rect(18, 1 + b, 21, 1 + b, L)
        c.rect(16, 2 + b, 26, 2 + b, B)
        c.rect(17, 2 + b, 18, 2 + b, L)
        c.rect(24, 2 + b, 26, 2 + b, D)
        c.rect(16, 3 + b, 26, 3 + b, B)
        c.rect(17, 3 + b, 18, 3 + b, L)
        c.rect(25, 3 + b, 26, 3 + b, D)
        c.rect(15, 4 + b, 27, 4 + b, R)
        c.rect(15, 5 + b, 17, 8 + b, B)
        c.rect(15, 5 + b, 15, 8 + b, L)
        c.rect(25, 5 + b, 26, 8 + b, B)
        c.rect(25, 6 + b, 26, 8 + b, D)
        c.rect(26, 5 + b, 27, 7 + b, B)
        if G is not None:
            c.rect(22, 1 + b, 23, 2 + b, G)
    return c.mirror() if had_mirror else c


def boots_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    p = BOOTS[item]
    B, L, D, T = p["base"], p["light"], p["dark"], p["trim"]
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    if view in ("front", "back"):
        for flip in (False, True):
            def mx(x, flip=flip):
                return 47 - x if flip else x

            def rr(xa, xb, y, col):
                x0, x1 = sorted((mx(xa), mx(xb)))
                c.rect(x0, y, x1, y, col)

            if item == "grebas_placas":
                for y in (27, 28, 29):
                    rr(12, 15, y + b, B)
                rr(13, 14, 27 + b, L)
                rr(13, 14, 28 + b, L)
                rr(12, 15, 27 + b, T)
            else:
                rr(12, 15, 29 + b, T)
            for y in range(30, 36):
                rr(11, 16, y + b, B if y < 35 else D)
                edge = mx(16) if flip else mx(11)
                c.rect(edge, y + b, edge, y + b, D)
            rr(11, 16, 30 + b, T if item == "grebas_placas" else L)
            rr(9, 16, 34 + b, B)
            rr(9, 16, 35 + b, D)
    else:
        if item == "grebas_placas":
            c.rect(23, 28 + b, 26, 31 + b, B)
            c.rect(23, 28 + b, 23, 31 + b, L)
            c.rect(26, 29 + b, 26, 31 + b, D)
            c.rect(23, 28 + b, 26, 28 + b, T)
        else:
            c.rect(23, 31 + b, 26, 31 + b, T)
        for y in range(32, 37):
            c.rect(23, y + b, 27, y + b, B if y < 36 else D)
            c.rect(23, y + b, 23, y + b, L)
            c.rect(27, y + b, 27, y + b, D)
        c.rect(23, 32 + b, 27, 32 + b, T if item == "grebas_placas" else L)
        c.rect(27, 34 + b, 29, 35 + b, B)
        c.rect(27, 36 + b, 29, 36 + b, D)
    return c.mirror() if had_mirror else c


def shield_ride(item, d, a, fr):
    c = mm.G(mm.MS)
    b, s = mm.pose_quad(a, fr)
    view = mm.view_of(d)[0]
    had_mirror = mm.view_of(d)[1]
    # Escudo pequeno sujeto al brazo lejano del jinete y pegado a su costado:
    # detras en la vista lateral y junto a su brazo izquierdo de frente o de
    # espaldas, en todos los angulos. No tapa al jinete ni a la montura.
    if item == "escudo_torre":
        _shield_shape(c, item, 10, 12 + b, False)
    else:
        _shield_shape(c, item, 12, 14 + b, False)
    return c.mirror() if had_mirror else c


# ---------- barrido de ataque (4 fotogramas) ----------

def _swing_cell(item, d, f, size, ride):
    import math
    if ride:
        view = mm.view_of(d)[0]
        had_mirror = mm.view_of(d)[1]
        if view == "side":
            ax, ay = 30, 18
        else:
            ax, ay = 32, 20
        base = mm.G(size)
        tmp = mm.G(size)
    else:
        had_mirror = is_left(d)
        ax, ay = 16, 21
        base = mh.Cell()
        tmp = mh.Cell()
    draw_weapon(tmp, item, ax, ay)
    # estela del arco (detras del arma)
    if f > 0:
        prev = SWING_ANGLES[f - 1]
        cur = SWING_ANGLES[f]
        steps = 18
        for r, col in ((13, (255, 246, 214, 255)), (12, (255, 222, 140, 255)), (11, (142, 214, 232, 255))):
            for i in range(steps + 1):
                t = i / float(steps)
                if f == 3 and t < 0.4:
                    continue
                ang = math.radians(prev + (cur - prev) * t)
                tx = int(round(ax - r * math.sin(ang)))
                ty = int(round(ay - r * math.cos(ang)))
                if 0 <= tx < size and 0 <= ty < size:
                    base.px[ty][tx] = col
    wim = Image.new("RGBA", (size, size), NONE)
    for y in range(size):
        for x in range(size):
            pv = tmp.px[y][x]
            if pv[3]:
                wim.putpixel((x, y), pv)
    angle = SWING_ANGLES[f]
    rot = wim if angle == 0 else wim.rotate(angle, resample=Image.NEAREST, center=(ax, ay))
    for y in range(size):
        for x in range(size):
            pv = rot.getpixel((x, y))
            if pv[3]:
                base.px[y][x] = pv
    return base.mirror() if had_mirror else base


def swing_walk(item, d, f):
    return _swing_cell(item, d, f, 32, False)


def swing_ride(item, d, f):
    return _swing_cell(item, d, f, 48, True)


def save_swing_sheet(name, fn, size):
    img = Image.new("RGBA", (4 * size, len(DIRS) * size), NONE)
    for row, d in enumerate(DIRS):
        for col in range(4):
            c = fn(d, col)
            for y in range(size):
                for x in range(size):
                    pv = c.px[y][x]
                    if pv[3]:
                        img.putpixel((col * size + x, row * size + y), pv)
    img.save(os.path.join(OUT, name + ".png"))
    return img


# ---------- hojas ----------

def save_sheet(name, fn, size):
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


GEAR = {
    "armadura_cuero": armor_walk,
    "coraza_placas": armor_walk,
    "amuleto_fuerza": amulet_walk,
    "amuleto_bosque": amulet_walk,
    "talisman_hierro": amulet_walk,
    "espada_hierro": weapon_walk,
    "espada_acero": weapon_walk,
    "hacha_guerra": weapon_walk,
    "daga": weapon_walk,
    "lanza": weapon_walk,
    "mazo": weapon_walk,
    "baston_arcano": weapon_walk,
    "casco_cuero": helm_walk,
    "yelmo_hierro": helm_walk,
    "yelmo_alba": helm_walk,
    "botas_cuero": boots_walk,
    "grebas_placas": boots_walk,
    "escudo_madera": shield_walk,
    "escudo_acero": shield_walk,
    "escudo_torre": shield_walk,
}
RIDE_GEAR = {
    "armadura_cuero": armor_ride,
    "coraza_placas": armor_ride,
    "amuleto_fuerza": amulet_ride,
    "amuleto_bosque": amulet_ride,
    "talisman_hierro": amulet_ride,
    "espada_hierro": weapon_ride,
    "espada_acero": weapon_ride,
    "hacha_guerra": weapon_ride,
    "daga": weapon_ride,
    "lanza": weapon_ride,
    "mazo": weapon_ride,
    "baston_arcano": weapon_ride,
    "casco_cuero": helm_ride,
    "yelmo_hierro": helm_ride,
    "yelmo_alba": helm_ride,
    "botas_cuero": boots_ride,
    "grebas_placas": boots_ride,
    "escudo_madera": shield_ride,
    "escudo_acero": shield_ride,
    "escudo_torre": shield_ride,
}


def main():
    sheets = {}
    for item, fn in GEAR.items():
        sheets["equip_" + item] = save_sheet("equip_" + item, lambda d, a, f, fn=fn, item=item: fn(item, d, a, f), 32)
    for item, fn in RIDE_GEAR.items():
        sheets["ride" + item] = save_sheet("ride" + item, lambda d, a, f, fn=fn, item=item: fn(item, d, a, f), 48)
    for extra in ("botas_viaje",):
        pass
    for item in SWING_WEAPONS:
        sheets["swing_" + item] = save_swing_sheet("swing_" + item, lambda d, f, item=item: swing_walk(item, d, f), 32)
        sheets["rideswing_" + item] = save_swing_sheet("rideswing_" + item, lambda d, f, item=item: swing_ride(item, d, f), 48)

    # vista previa: personajes con equipo
    base = {}
    for nm in ("body", "clothes_verde", "clothes_rojo", "clothes_azul", "hair_corto_castano", "hair_largo_rubio", "outfit_guerrero", "mount_caballo_verde", "ride_verde", "ridemask_gato"):
        path = os.path.join(OUT, nm + ".png")
        if os.path.exists(path):
            base[nm] = Image.open(path).convert("RGBA")

    def cell(img, row, col, size):
        return img.crop((col * size, row * size, col * size + size, row * size + size))

    def comp(names, row, col, size):
        out = Image.new("RGBA", (size, size), NONE)
        for nm in names:
            out.alpha_composite(cell(sheets.get(nm) or base[nm], row, col, size))
        return out

    samples = [
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_amuleto_fuerza", "equip_espada_hierro"], 0, 0, 32),
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_amuleto_fuerza", "equip_espada_hierro"], 1, 1, 32),
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_amuleto_fuerza", "equip_espada_hierro"], 2, 3, 32),
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_amuleto_fuerza", "equip_espada_hierro"], 4, 0, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "hair_largo_rubio", "equip_amuleto_bosque", "equip_hacha_guerra"], 0, 0, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "hair_largo_rubio", "equip_amuleto_bosque", "equip_hacha_guerra"], 2, 3, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "hair_largo_rubio", "equip_talisman_hierro", "equip_espada_acero"], 3, 1, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "hair_largo_rubio", "equip_talisman_hierro", "equip_espada_acero"], 6, 3, 32),
        (["outfit_guerrero", "equip_coraza_placas", "equip_espada_acero", "equip_amuleto_fuerza"], 0, 0, 32),
        (["mount_caballo_verde", "ride_verde", "ridearmadura_cuero", "ridemask_gato", "rideamuleto_fuerza", "rideespada_hierro"], 2, 3, 48),
        (["mount_caballo_verde", "ride_verde", "ridearmadura_cuero", "rideamuleto_fuerza", "rideespada_hierro"], 0, 0, 48),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "rideamuleto_bosque", "ridehacha_guerra"], 0, 0, 48),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "rideamuleto_bosque", "ridehacha_guerra"], 4, 0, 48),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "rideamuleto_bosque", "ridehacha_guerra"], 2, 3, 48),
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_daga"], 0, 0, 32),
        (["body", "clothes_verde", "equip_armadura_cuero", "hair_corto_castano", "equip_lanza"], 2, 0, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "equip_mazo"], 0, 0, 32),
        (["body", "clothes_azul", "equip_coraza_placas", "equip_baston_arcano"], 0, 0, 32),
        (["body", "clothes_azul", "equip_coraza_placas", "swing_espada_acero"], 0, 1, 32),
        (["body", "clothes_azul", "equip_coraza_placas", "swing_espada_acero"], 0, 2, 32),
        (["body", "clothes_azul", "equip_coraza_placas", "swing_espada_acero"], 0, 3, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "swing_hacha_guerra"], 2, 2, 32),
        (["body", "clothes_verde", "equip_armadura_cuero", "swing_lanza"], 2, 2, 32),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "rideswing_espada_acero"], 2, 2, 48),
        (["body", "clothes_azul", "equip_armadura_cuero", "equip_botas_cuero", "hair_corto_castano", "equip_escudo_madera", "equip_yelmo_hierro", "equip_amuleto_fuerza", "equip_espada_acero"], 0, 0, 32),
        (["body", "clothes_azul", "equip_armadura_cuero", "equip_botas_cuero", "hair_corto_castano", "equip_escudo_madera", "equip_yelmo_hierro", "equip_amuleto_fuerza", "equip_espada_acero"], 1, 1, 32),
        (["body", "clothes_azul", "equip_armadura_cuero", "equip_botas_cuero", "hair_corto_castano", "equip_escudo_madera", "equip_yelmo_hierro", "equip_amuleto_fuerza", "equip_espada_acero"], 2, 0, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "equip_grebas_placas", "hair_largo_rubio", "equip_escudo_torre", "equip_yelmo_alba", "equip_amuleto_bosque", "equip_hacha_guerra"], 0, 0, 32),
        (["body", "clothes_rojo", "equip_coraza_placas", "equip_grebas_placas", "hair_largo_rubio", "equip_escudo_torre", "equip_yelmo_alba", "equip_amuleto_bosque", "equip_hacha_guerra"], 4, 0, 32),
        (["body", "clothes_verde", "equip_botas_cuero", "hair_corto_castano", "equip_escudo_acero", "equip_casco_cuero", "equip_daga", "equip_amuleto_fuerza"], 2, 3, 32),
        (["mount_caballo_verde", "ride_verde", "ridearmadura_cuero", "ridebotas_cuero", "rideescudo_madera", "ridecasco_cuero", "rideamuleto_fuerza", "rideespada_acero"], 0, 0, 48),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "ridegrebas_placas", "rideescudo_torre", "rideyelmo_alba", "rideamuleto_bosque", "ridehacha_guerra"], 2, 1, 48),
        (["mount_caballo_verde", "ride_verde", "ridecoraza_placas", "ridegrebas_placas", "rideescudo_torre", "rideyelmo_hierro", "rideamuleto_bosque", "ridehacha_guerra"], 4, 0, 48),
    ]
    scale = 4
    cw = 40 * scale
    cols = 6
    rows = (len(samples) + cols - 1) // cols
    big = Image.new("RGBA", (cw * cols, 56 * scale * rows), (62, 82, 64, 255))
    for i, (names, row, col, size) in enumerate(samples):
        cc = comp(names, row, col, size).resize((size * scale, size * scale), Image.Resampling.NEAREST)
        gx = (i % cols) * cw
        gy = (i // cols) * 56 * scale
        big.alpha_composite(cc, (gx + (40 - size) * scale // 2, gy + (56 - size) * scale))
    big.convert("RGB").save(os.path.join(DOCS, "equipment_preview.png"))
    print("hojas de equipo:", len(sheets))


if __name__ == "__main__":
    main()
