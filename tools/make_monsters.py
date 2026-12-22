"""Genera las hojas de sprites del trol y el orco (32x32 celdas, 8 direcciones).
Mismo formato que el heroe: 10 columnas (0-1 reposo, 2-5 caminar, 6-9 correr),
filas S, SE, E, NE, N, NW, W, SW.
Salida: game/assets/troll_sheet.png, game/assets/orc_sheet.png y docs/monsters_x4.png.
"""
from PIL import Image
from death_frames import add_death_columns
from combat_frames import add_combat_columns

CELL = 32
DIRS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
COLS = 10
NONE = (0, 0, 0, 0)


class Cell:
    def __init__(self):
        self.px = [[NONE for _ in range(CELL)] for _ in range(CELL)]

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                if 0 <= x < CELL and 0 <= y < CELL:
                    self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < CELL and 0 <= y < CELL:
            return self.px[y][x]
        return NONE

    def mirror(self):
        out = Cell()
        for y in range(CELL):
            for x in range(CELL):
                out.px[y][x] = self.px[y][CELL - 1 - x]
        return out


def pose(action, frame):
    if action == "idle":
        return (1 if frame == 1 else 0), 0, 0, 0
    ph = [1, 0, -1, 0][frame % 4]
    if action == "walk":
        return (0 if ph != 0 else -1), ph, 1, 1
    return (0 if ph != 0 else -1), ph, 2, 2


# ============================ ORCO ============================
O_SKIN = (98, 142, 70, 255)
O_SKIN_D = (68, 102, 50, 255)
O_SKIN_L = (130, 174, 92, 255)
O_ARMOR = (86, 82, 94, 255)
O_ARMOR_L = (122, 118, 134, 255)
O_ARMOR_D = (56, 52, 64, 255)
O_LEATHER = (128, 88, 48, 255)
O_LEATHER_D = (92, 60, 32, 255)
O_CLOTH = (158, 48, 40, 255)
O_CLOTH_D = (112, 34, 30, 255)
O_TUSK = (242, 234, 202, 255)
O_EYE = (255, 178, 58, 255)
O_BLACK = (30, 28, 34, 255)
O_HAIR = (36, 34, 40, 255)
O_WOOD = (124, 82, 44, 255)
O_STEEL = (186, 192, 204, 255)
O_STEEL_D = (120, 128, 142, 255)

# ============================ TROL ============================
T_SKIN = (112, 128, 106, 255)
T_SKIN_D = (78, 94, 80, 255)
T_SKIN_L = (148, 164, 136, 255)
T_BELLY = (176, 182, 150, 255)
T_WART = (96, 112, 74, 255)
T_CLOTH = (142, 102, 58, 255)
T_CLOTH_D = (104, 72, 40, 255)
T_HORN = (224, 208, 168, 255)
T_HORN_D = (172, 152, 112, 255)
T_EYE = (255, 214, 92, 255)
T_BLACK = (34, 32, 30, 255)
T_WOOD = (118, 76, 40, 255)
T_WOOD_D = (82, 52, 26, 255)
T_WOOD_L = (156, 108, 62, 255)
T_MOSS = (86, 122, 62, 255)


def orc_axe(c, hx, hy, dy=0):
    """Hacha de guerra sujeta a la derecha del cuerpo."""
    c.rect(hx, hy - 9 + dy, hx + 1, hy + 3 + dy, O_WOOD)
    c.rect(hx + 2, hy - 10 + dy, hx + 5, hy - 4 + dy, O_STEEL)
    c.rect(hx + 2, hy - 10 + dy, hx + 2, hy - 4 + dy, O_STEEL_D)
    c.rect(hx + 5, hy - 9 + dy, hx + 5, hy - 5 + dy, O_STEEL)
    c.rect(hx + 1, hy - 8 + dy, hx + 1, hy - 6 + dy, O_STEEL_D)


def orc_head_front(c, by, dx=0):
    c.rect(11 + dx, 4 + by, 21 + dx, 12 + by, O_SKIN)
    c.rect(10 + dx, 8 + by, 22 + dx, 12 + by, O_SKIN)      # mandibula ancha
    c.rect(10 + dx, 12 + by, 22 + dx, 12 + by, O_SKIN_D)
    c.rect(9 + dx, 3 + by, 22 + dx, 5 + by, O_HAIR)        # pelo corto
    c.rect(10 + dx, 3 + by, 12 + dx, 6 + by, O_HAIR)
    c.rect(15 + dx, 2 + by, 17 + dx, 3 + by, O_HAIR)       # cresta
    c.rect(8 + dx, 7 + by, 10 + dx, 9 + by, O_SKIN)        # orejas puntiagudas
    c.rect(7 + dx, 6 + by, 8 + dx, 7 + by, O_SKIN_D)
    c.rect(22 + dx, 7 + by, 24 + dx, 9 + by, O_SKIN)
    c.rect(23 + dx, 6 + by, 24 + dx, 7 + by, O_SKIN_D)
    for ex in (13, 19):                                    # ojos furiosos
        c.rect(ex + dx, 8 + by, ex + 1 + dx, 9 + by, O_EYE)
        c.rect(ex + dx, 8 + by, ex + dx, 8 + by, O_BLACK)
    c.rect(12 + dx, 7 + by, 14 + dx, 7 + by, O_SKIN_D)     # cejas
    c.rect(18 + dx, 7 + by, 20 + dx, 7 + by, O_SKIN_D)
    c.rect(16 + dx, 9 + by, 17 + dx, 10 + by, O_SKIN_D)    # nariz chata
    c.rect(16 + dx, 11 + by, 17 + dx, 11 + by, O_BLACK)    # boca
    c.rect(12 + dx, 11 + by, 13 + dx, 13 + by, O_TUSK)     # colmillos
    c.rect(19 + dx, 11 + by, 20 + dx, 13 + by, O_TUSK)
    c.rect(12 + dx, 13 + by, 13 + dx, 13 + by, O_SKIN_L)
    c.rect(19 + dx, 13 + by, 20 + dx, 13 + by, O_SKIN_L)


def orc_head_back(c, by):
    c.rect(11, 4 + by, 21, 12 + by, O_SKIN)
    c.rect(13, 6 + by, 19, 11 + by, O_HAIR)
    c.rect(15, 2 + by, 17, 5 + by, O_HAIR)
    c.rect(8, 7 + by, 10, 9 + by, O_SKIN)
    c.rect(22, 7 + by, 24, 9 + by, O_SKIN)
    c.rect(11, 12 + by, 21, 12 + by, O_SKIN_D)


def orc_head_side(c, by, right=True):
    c.rect(12, 4 + by, 21, 12 + by, O_SKIN)
    c.rect(13, 12 + by, 22, 12 + by, O_SKIN_D)
    c.rect(11, 4 + by, 20, 6 + by, O_HAIR)
    c.rect(14, 3 + by, 16, 4 + by, O_HAIR)
    c.rect(10, 7 + by, 12, 9 + by, O_SKIN)                 # oreja atras
    c.rect(9, 6 + by, 10, 7 + by, O_SKIN_D)
    c.rect(15, 8 + by, 16, 9 + by, O_EYE)
    c.rect(16, 8 + by, 16, 8 + by, O_BLACK)
    c.rect(14, 7 + by, 16, 7 + by, O_SKIN_D)
    c.rect(18, 9 + by, 21, 10 + by, O_SKIN_D)              # nariz
    c.rect(21, 11 + by, 22, 11 + by, O_BLACK)
    c.rect(20, 11 + by, 21, 13 + by, O_TUSK)               # colmillo saliente
    c.rect(20, 13 + by, 21, 13 + by, O_SKIN_L)
    if not right:
        out = Cell()
        for y in range(CELL):
            for x in range(CELL):
                out.px[y][x] = c.px[y][CELL - 1 - x]
        return out
    return c


def draw_orc_front(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    lift_l = max(0, ph) * (lift + 1)
    lift_r = max(0, -ph) * (lift + 1)
    # piernas robustas
    for x0, lifted, col_s, col_b in ((11, lift_l, O_SKIN_D, O_ARMOR_D), (18, lift_r, O_SKIN, O_ARMOR)):
        c.rect(x0, 22, x0 + 3, 27 - lifted, col_s)
        c.rect(x0, 28 - lifted, x0 + 4, 30 - lifted, col_b)
        c.rect(x0, 28 - lifted, x0 + 4, 28 - lifted, O_ARMOR_L)
    # falda de cuero
    c.rect(10, 21 + by, 22, 24 + by, O_CLOTH)
    c.rect(10, 24 + by, 22, 24 + by, O_CLOTH_D)
    c.rect(15, 21 + by, 17, 25 + by, O_LEATHER)
    c.rect(15, 24 + by, 17, 24 + by, O_LEATHER_D)
    # brazos
    ady_l = -swing * ph
    ady_r = swing * ph
    c.rect(6, 13 + by + ady_l, 9, 21 + by + ady_l, O_SKIN)
    c.rect(6, 21 + by + ady_l, 9, 22 + by + ady_l, O_ARMOR_D)   # brazal
    c.rect(6, 23 + by + ady_l, 9, 24 + by + ady_l, O_SKIN_D)
    c.rect(22, 13 + by + ady_r, 25, 21 + by + ady_r, O_SKIN)
    c.rect(22, 21 + by + ady_r, 25, 22 + by + ady_r, O_ARMOR_D)
    c.rect(22, 23 + by + ady_r, 25, 24 + by + ady_r, O_SKIN_D)
    # torso con coraza
    c.rect(9, 12 + by, 22, 21 + by, O_ARMOR)
    c.rect(10, 13 + by, 12, 17 + by, O_ARMOR_L)
    c.rect(19, 13 + by, 22, 19 + by, O_ARMOR_D)
    c.rect(9, 19 + by, 22, 21 + by, O_LEATHER)                  # cinturon
    c.rect(15, 19 + by, 17, 21 + by, O_STEEL)
    c.rect(14, 11 + by, 17, 12 + by, O_SKIN_D)                  # cuello
    # hombreras con pinchos
    c.rect(6, 10 + by, 11, 13 + by, O_ARMOR_L if not back else O_ARMOR)
    c.rect(6, 13 + by, 11, 13 + by, O_ARMOR_D)
    c.rect(20, 10 + by, 25, 13 + by, O_ARMOR_L if not back else O_ARMOR)
    c.rect(20, 13 + by, 25, 13 + by, O_ARMOR_D)
    c.rect(7, 8 + by, 8, 9 + by, O_STEEL)
    c.rect(10, 8 + by, 11, 9 + by, O_STEEL_D)
    c.rect(21, 9 + by, 22, 9 + by, O_STEEL)
    c.rect(24, 8 + by, 25, 9 + by, O_STEEL)
    # brazo del hacha (lado derecho del que mira al frente)
    if back:
        orc_axe(c, 25, 24 + by + ady_r, 0)
        orc_head_back(c, by)
    else:
        orc_axe(c, 25, 24 + by + ady_r, 0)
        orc_head_front(c, by)


def draw_orc_side(c, action, frame):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing * (2 if action == "run" else 1)
    # pierna lejana
    lx = 13 - s
    c.rect(lx, 22, lx + 3, 27, O_SKIN_D)
    c.rect(lx, 28, lx + 4, 30, O_ARMOR_D)
    # pierna cercana
    fx = 15 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 22, fx + 3, 27, O_SKIN)
    c.rect(fx, 28, fx + 4, 30 - lift_f, O_ARMOR)
    c.rect(fx, 28, fx + 4, 28 - lift_f, O_ARMOR_L)
    # falda
    c.rect(11, 21 + by, 21, 24 + by, O_CLOTH)
    c.rect(11, 24 + by, 21, 24 + by, O_CLOTH_D)
    c.rect(20, 21 + by, 21, 24 + by, O_LEATHER_D)
    # brazo lejano
    c.rect(13 - s, 13 + by, 16 - s, 21 + by, O_SKIN_D)
    c.rect(13 - s, 22 + by, 16 - s, 24 + by, O_SKIN_D)
    # torso
    c.rect(11, 12 + by, 21, 21 + by, O_ARMOR)
    c.rect(11, 13 + by, 12, 18 + by, O_ARMOR_D)
    c.rect(16, 13 + by, 20, 18 + by, O_ARMOR_L)
    c.rect(11, 19 + by, 21, 21 + by, O_LEATHER)
    c.rect(14, 10 + by, 19, 13 + by, O_ARMOR_L)                 # hombrera
    c.rect(14, 13 + by, 19, 13 + by, O_ARMOR_D)
    c.rect(15, 8 + by, 16, 9 + by, O_STEEL)
    # brazo cercano con hacha
    ax = 15 - s
    c.rect(ax, 13 + by, ax + 3, 21 + by, O_SKIN)
    c.rect(ax, 21 + by, ax + 3, 22 + by, O_ARMOR_D)
    c.rect(ax, 23 + by, ax + 3, 24 + by, O_SKIN_D)
    orc_axe(c, ax + 3, 23 + by, 0)
    orc_head_side(c, by, True)


def draw_orc_diag(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing
    lx = 11 - s
    c.rect(lx, 22, lx + 3, 27, O_SKIN_D)
    c.rect(lx, 28, lx + 4, 30, O_ARMOR_D)
    fx = 15 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 22, fx + 3, 27, O_SKIN)
    c.rect(fx, 28, fx + 4, 30 - lift_f, O_ARMOR)
    c.rect(fx, 28, fx + 4, 28 - lift_f, O_ARMOR_L)
    c.rect(10, 21 + by, 22, 24 + by, O_CLOTH)
    c.rect(10, 24 + by, 22, 24 + by, O_CLOTH_D)
    c.rect(15, 21 + by, 17, 25 + by, O_LEATHER)
    # brazo lejano
    c.rect(6, 13 + by - s, 9, 21 + by - s, O_SKIN_D)
    c.rect(6, 22 + by - s, 9, 24 + by - s, O_SKIN_D)
    # torso
    c.rect(9, 12 + by, 22, 21 + by, O_ARMOR)
    c.rect(10, 13 + by, 12, 17 + by, O_ARMOR_L)
    c.rect(19, 13 + by, 22, 19 + by, O_ARMOR_D)
    c.rect(9, 19 + by, 22, 21 + by, O_LEATHER)
    c.rect(16, 19 + by, 18, 21 + by, O_STEEL)
    c.rect(14, 11 + by, 17, 12 + by, O_SKIN_D)
    # hombreras
    c.rect(7, 10 + by, 11, 13 + by, O_ARMOR_L)
    c.rect(7, 13 + by, 11, 13 + by, O_ARMOR_D)
    c.rect(20, 10 + by, 24, 13 + by, O_ARMOR_L)
    c.rect(20, 13 + by, 24, 13 + by, O_ARMOR_D)
    c.rect(8, 8 + by, 9, 9 + by, O_STEEL)
    c.rect(22, 8 + by, 23, 9 + by, O_STEEL)
    # brazo cercano con hacha
    c.rect(21, 13 + by + s, 24, 21 + by + s, O_SKIN)
    c.rect(21, 21 + by + s, 24, 22 + by + s, O_ARMOR_D)
    c.rect(21, 23 + by + s, 24, 24 + by + s, O_SKIN_D)
    orc_axe(c, 24, 23 + by + s, 0)
    if back:
        orc_head_back(c, by)
    else:
        # frente girado a la derecha: un ojo ancho, otro fino, colmillos
        c.rect(10, 4 + by, 21, 12 + by, O_SKIN)
        c.rect(9, 8 + by, 22, 12 + by, O_SKIN)
        c.rect(9, 12 + by, 22, 12 + by, O_SKIN_D)
        c.rect(9, 3 + by, 21, 5 + by, O_HAIR)
        c.rect(14, 2 + by, 16, 3 + by, O_HAIR)
        c.rect(7, 7 + by, 9, 9 + by, O_SKIN)
        c.rect(6, 6 + by, 7, 7 + by, O_SKIN_D)
        c.rect(13, 8 + by, 14, 9 + by, O_EYE)
        c.rect(13, 8 + by, 13, 8 + by, O_BLACK)
        c.rect(19, 8 + by, 19, 9 + by, O_EYE)
        c.rect(19, 8 + by, 19, 8 + by, O_BLACK)
        c.rect(12, 7 + by, 14, 7 + by, O_SKIN_D)
        c.rect(18, 7 + by, 20, 7 + by, O_SKIN_D)
        c.rect(16, 9 + by, 18, 10 + by, O_SKIN_D)
        c.rect(15, 11 + by, 18, 11 + by, O_BLACK)
        c.rect(12, 11 + by, 13, 13 + by, O_TUSK)
        c.rect(19, 11 + by, 20, 13 + by, O_TUSK)


def render_orc(direction, action, frame):
    if direction == "S":
        c = Cell(); draw_orc_front(c, action, frame, False)
    elif direction == "N":
        c = Cell(); draw_orc_front(c, action, frame, True)
    elif direction == "E":
        c = Cell(); draw_orc_side(c, action, frame)
    elif direction == "W":
        c = Cell(); draw_orc_side(c, action, frame); c = c.mirror()
    elif direction == "SE":
        c = Cell(); draw_orc_diag(c, action, frame, False)
    elif direction == "SW":
        c = Cell(); draw_orc_diag(c, action, frame, False); c = c.mirror()
    elif direction == "NE":
        c = Cell(); draw_orc_diag(c, action, frame, True)
    else:
        c = Cell(); draw_orc_diag(c, action, frame, True); c = c.mirror()
    return c


# ============================ TROL ============================
def troll_club(c, hx, hy, top_dy=0):
    """Garrote grande apoyado en el hombro."""
    c.rect(hx, hy - 10 + top_dy, hx + 1, hy + 6, T_WOOD)
    c.rect(hx - 1, hy - 15 + top_dy, hx + 3, hy - 7 + top_dy, T_WOOD_L)
    c.rect(hx - 1, hy - 15 + top_dy, hx, hy - 7 + top_dy, T_WOOD)
    c.rect(hx + 3, hy - 14 + top_dy, hx + 4, hy - 8 + top_dy, T_WOOD_D)
    c.rect(hx - 1, hy - 15 + top_dy, hx + 3, hy - 15 + top_dy, T_WOOD_D)
    for kx, ky in ((0, -13), (2, -11), (0, -9)):
        c.rect(hx + kx, hy + ky + top_dy, hx + kx + 1, hy + ky + top_dy, T_WOOD_D)
    c.rect(hx, hy - 3, hx + 1, hy - 3, T_MOSS)
    c.rect(hx - 2, hy - 15 + top_dy, hx - 2, hy - 14 + top_dy, T_WOOD_L)


def troll_head_front(c, by):
    c.rect(11, 5 + by, 21, 12 + by, T_SKIN)
    c.rect(10, 9 + by, 22, 12 + by, T_SKIN)       # papada
    c.rect(10, 12 + by, 22, 12 + by, T_SKIN_D)
    c.rect(12, 4 + by, 20, 5 + by, T_SKIN_L)
    c.rect(8, 7 + by, 10, 9 + by, T_SKIN)         # orejas grandes
    c.rect(6, 5 + by, 8, 7 + by, T_SKIN)
    c.rect(6, 5 + by, 7, 5 + by, T_SKIN_D)
    c.rect(22, 7 + by, 24, 9 + by, T_SKIN)
    c.rect(24, 5 + by, 25, 7 + by, T_SKIN)
    c.rect(24, 5 + by, 25, 5 + by, T_SKIN_D)
    c.rect(10, 2 + by, 12, 4 + by, T_HORN)        # cuernos
    c.rect(10, 2 + by, 10, 2 + by, T_HORN_D)
    c.rect(20, 2 + by, 22, 4 + by, T_HORN)
    c.rect(22, 2 + by, 22, 2 + by, T_HORN_D)
    for ex in (12, 19):                            # ojos pequeños
        c.rect(ex, 8 + by, ex + 1, 8 + by, T_BLACK)
        c.rect(ex, 8 + by, ex, 8 + by, T_EYE) if False else None
    c.rect(11, 7 + by, 13, 7 + by, T_SKIN_D)
    c.rect(18, 7 + by, 20, 7 + by, T_SKIN_D)
    c.rect(15, 8 + by, 17, 10 + by, T_SKIN_L)     # nariz bulbosa
    c.rect(15, 10 + by, 17, 10 + by, T_SKIN_D)
    c.rect(13, 11 + by, 19, 11 + by, T_SKIN_D)
    c.rect(12, 11 + by, 12, 12 + by, T_HORN)       # colmillos inferiores
    c.rect(20, 11 + by, 20, 12 + by, T_HORN)
    c.rect(15, 12 + by, 16, 12 + by, T_SKIN_D)
    c.rect(9, 11 + by, 9, 11 + by, T_WART)
    c.rect(23, 10 + by, 23, 10 + by, T_WART)


def troll_head_back(c, by):
    c.rect(11, 5 + by, 21, 12 + by, T_SKIN)
    c.rect(13, 6 + by, 19, 10 + by, T_SKIN_L)
    c.rect(8, 7 + by, 10, 9 + by, T_SKIN)
    c.rect(22, 7 + by, 24, 9 + by, T_SKIN)
    c.rect(10, 2 + by, 12, 4 + by, T_HORN)
    c.rect(20, 2 + by, 22, 4 + by, T_HORN)
    c.rect(11, 12 + by, 21, 12 + by, T_SKIN_D)


def draw_troll_front(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    lift_l = max(0, ph) * (lift + 1)
    lift_r = max(0, -ph) * (lift + 1)
    # piernas cortas y pies grandes
    for x0, lifted, col_s, col_f in ((11, lift_l, T_SKIN_D, T_SKIN_D), (18, lift_r, T_SKIN, T_SKIN)):
        c.rect(x0, 25, x0 + 3, 28 - lifted, col_s)
        c.rect(x0 - 1, 29 - lifted, x0 + 4, 30 - lifted, col_f)
        c.rect(x0 - 1, 30 - lifted, x0 - 1, 30 - lifted, T_SKIN_D)
    # taparrabos
    c.rect(10, 24 + by, 22, 26 + by, T_CLOTH)
    c.rect(10, 26 + by, 22, 26 + by, T_CLOTH_D)
    c.rect(15, 24 + by, 17, 27 + by, T_CLOTH_D)
    # brazos largos
    ady_l = -swing * ph
    ady_r = swing * ph
    c.rect(5, 13 + by + ady_l, 9, 26 + by + ady_l, T_SKIN)
    c.rect(5, 13 + by + ady_l, 6, 20 + by + ady_l, T_SKIN_L)
    c.rect(4, 26 + by + ady_l, 9, 28 + by + ady_l, T_SKIN_D)
    c.rect(22, 13 + by + ady_r, 26, 26 + by + ady_r, T_SKIN)
    c.rect(25, 14 + by + ady_r, 26, 21 + by + ady_r, T_SKIN_D)
    c.rect(22, 26 + by + ady_r, 27, 28 + by + ady_r, T_SKIN_D)
    # torso enorme encorvado
    c.rect(7, 12 + by, 24, 25 + by, T_SKIN)
    c.rect(9, 15 + by, 22, 25 + by, T_BELLY)
    c.rect(8, 13 + by, 11, 19 + by, T_SKIN_L)
    c.rect(21, 13 + by, 24, 21 + by, T_SKIN_D)
    c.rect(12, 19 + by, 13, 20 + by, T_SKIN_D)      # ombligo
    c.rect(7, 25 + by, 24, 25 + by, T_SKIN_D)
    for mx, my in ((10, 14), (20, 13), (8, 21), (19, 22), (22, 17)):
        c.rect(mx, my + by, mx, my + by, T_WART)
    c.rect(13, 11 + by, 18, 12 + by, T_SKIN_D)
    if back:
        c.rect(11, 14 + by, 20, 23 + by, T_SKIN_D)   # espalda jorobada
        c.rect(12, 15 + by, 19, 21 + by, T_SKIN)
        for mx, my in ((13, 16), (17, 19), (15, 20)):
            c.rect(mx, my + by, mx, my + by, T_MOSS)
        troll_head_back(c, by)
        troll_club(c, 27, 26 + by + ady_r, 0)
    else:
        troll_head_front(c, by)
        troll_club(c, 27, 26 + by + ady_r, 0)


def draw_troll_side(c, action, frame):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing * (2 if action == "run" else 1)
    # pierna lejana
    lx = 11 - s
    c.rect(lx, 25, lx + 3, 28, T_SKIN_D)
    c.rect(lx - 1, 29, lx + 4, 30, T_SKIN_D)
    # pierna cercana
    fx = 15 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 25, fx + 3, 28, T_SKIN)
    c.rect(fx - 1, 29, fx + 4, 30 - lift_f, T_SKIN)
    c.rect(fx - 1, 30 - lift_f, fx - 1, 30 - lift_f, T_SKIN_D)
    # taparrabos
    c.rect(10, 24 + by, 20, 26 + by, T_CLOTH)
    c.rect(10, 26 + by, 20, 26 + by, T_CLOTH_D)
    c.rect(18, 24 + by, 20, 27 + by, T_CLOTH_D)
    # brazo lejano
    c.rect(12 - s, 13 + by, 15 - s, 26 + by, T_SKIN_D)
    c.rect(11 - s, 26 + by, 15 - s, 28 + by, T_SKIN_D)
    # torso
    c.rect(8, 12 + by, 22, 25 + by, T_SKIN)
    c.rect(9, 12 + by, 13, 19 + by, T_SKIN_D)
    c.rect(15, 15 + by, 22, 25 + by, T_BELLY)
    c.rect(14, 12 + by, 17, 13 + by, T_SKIN_D)     # joroba
    c.rect(8, 25 + by, 22, 25 + by, T_SKIN_D)
    for mx, my in ((11, 15), (17, 20), (21, 16)):
        c.rect(mx, my + by, mx, my + by, T_WART)
    # brazo cercano con garrote
    ax = 16 - s
    c.rect(ax, 13 + by, ax + 4, 26 + by, T_SKIN)
    c.rect(ax, 14 + by, ax + 1, 21 + by, T_SKIN_L)
    c.rect(ax, 26 + by, ax + 5, 28 + by, T_SKIN_D)
    troll_club(c, ax + 5, 26 + by, 0)
    # cabeza de perfil
    c.rect(12, 5 + by, 21, 12 + by, T_SKIN)
    c.rect(12, 12 + by, 22, 12 + by, T_SKIN_D)
    c.rect(10, 7 + by, 12, 9 + by, T_SKIN)         # oreja
    c.rect(8, 5 + by, 10, 7 + by, T_SKIN)
    c.rect(11, 2 + by, 13, 4 + by, T_HORN)
    c.rect(14, 4 + by, 20, 5 + by, T_SKIN_L)
    c.rect(12, 8 + by, 13, 8 + by, T_BLACK)        # ojo
    c.rect(12, 7 + by, 14, 7 + by, T_SKIN_D)
    c.rect(20, 8 + by, 23, 10 + by, T_SKIN_L)      # nariz
    c.rect(21, 10 + by, 23, 10 + by, T_SKIN_D)
    c.rect(20, 11 + by, 23, 11 + by, T_SKIN_D)
    c.rect(21, 11 + by, 22, 12 + by, T_HORN)       # colmillo
    c.rect(18, 11 + by, 19, 11 + by, T_SKIN_D)     # boca


def draw_troll_diag(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing
    lx = 10 - s
    c.rect(lx, 25, lx + 3, 28, T_SKIN_D)
    c.rect(lx - 1, 29, lx + 4, 30, T_SKIN_D)
    fx = 14 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 25, fx + 3, 28, T_SKIN)
    c.rect(fx - 1, 29, fx + 4, 30 - lift_f, T_SKIN)
    c.rect(9, 24 + by, 21, 26 + by, T_CLOTH)
    c.rect(9, 26 + by, 21, 26 + by, T_CLOTH_D)
    c.rect(16, 24 + by, 18, 27 + by, T_CLOTH_D)
    # brazo lejano
    c.rect(5, 13 + by - s, 9, 26 + by - s, T_SKIN_D)
    c.rect(4, 26 + by - s, 9, 28 + by - s, T_SKIN_D)
    # torso
    c.rect(7, 12 + by, 23, 25 + by, T_SKIN)
    c.rect(9, 15 + by, 20, 25 + by, T_BELLY)
    c.rect(7, 13 + by, 10, 20 + by, T_SKIN_L)
    c.rect(21, 13 + by, 23, 21 + by, T_SKIN_D)
    c.rect(7, 25 + by, 23, 25 + by, T_SKIN_D)
    for mx, my in ((10, 14), (19, 13), (9, 21), (20, 22)):
        c.rect(mx, my + by, mx, my + by, T_WART)
    c.rect(13, 11 + by, 18, 12 + by, T_SKIN_D)
    # brazo cercano con garrote
    c.rect(21, 13 + by + s, 25, 26 + by + s, T_SKIN)
    c.rect(24, 14 + by + s, 25, 21 + by + s, T_SKIN_D)
    c.rect(21, 26 + by + s, 26, 28 + by + s, T_SKIN_D)
    troll_club(c, 27, 26 + by + s, 0)
    if back:
        c.rect(11, 14 + by, 19, 22 + by, T_SKIN_D)
        c.rect(12, 15 + by, 18, 20 + by, T_SKIN_L)
        c.rect(10, 2 + by, 12, 4 + by, T_HORN)
        c.rect(18, 2 + by, 20, 4 + by, T_HORN)
        c.rect(10, 5 + by, 21, 12 + by, T_SKIN)
        c.rect(9, 7 + by, 11, 9 + by, T_SKIN)
        c.rect(11, 12 + by, 21, 12 + by, T_SKIN_D)
    else:
        troll_head_front(c, by)


def render_troll(direction, action, frame):
    if direction == "S":
        c = Cell(); draw_troll_front(c, action, frame, False)
    elif direction == "N":
        c = Cell(); draw_troll_front(c, action, frame, True)
    elif direction == "E":
        c = Cell(); draw_troll_side(c, action, frame)
    elif direction == "W":
        c = Cell(); draw_troll_side(c, action, frame); c = c.mirror()
    elif direction == "SE":
        c = Cell(); draw_troll_diag(c, action, frame, False)
    elif direction == "SW":
        c = Cell(); draw_troll_diag(c, action, frame, False); c = c.mirror()
    elif direction == "NE":
        c = Cell(); draw_troll_diag(c, action, frame, True)
    else:
        c = Cell(); draw_troll_diag(c, action, frame, True); c = c.mirror()
    return c




# ============================ GOBLIN ============================
# Mismo dibujo que el orco con otra paleta; en el juego se dibuja mas pequeno.
GOBLIN_PALETTE = {
    "O_SKIN": (126, 164, 70, 255), "O_SKIN_D": (86, 116, 46, 255), "O_SKIN_L": (164, 198, 104, 255),
    "O_ARMOR": (112, 86, 58, 255), "O_ARMOR_L": (152, 122, 84, 255), "O_ARMOR_D": (72, 52, 34, 255),
    "O_LEATHER": (120, 86, 50, 255), "O_LEATHER_D": (84, 56, 30, 255),
    "O_CLOTH": (142, 62, 112, 255), "O_CLOTH_D": (98, 40, 78, 255),
    "O_TUSK": (246, 236, 198, 255), "O_EYE": (255, 198, 74, 255),
    "O_BLACK": (30, 28, 34, 255), "O_HAIR": (44, 38, 30, 255),
    "O_WOOD": (122, 86, 48, 255), "O_STEEL": (196, 190, 166, 255), "O_STEEL_D": (120, 116, 96, 255),
}


def render_goblin(direction, action, frame):
    g = globals()
    saved = {k: g[k] for k in GOBLIN_PALETTE}
    try:
        for k, v in GOBLIN_PALETTE.items():
            g[k] = v
        return render_orc(direction, action, frame)
    finally:
        for k, v in saved.items():
            g[k] = v


# ============================ LOBO ============================
W_FUR = (104, 110, 126, 255)
W_FUR_D = (70, 74, 92, 255)
W_FUR_L = (146, 152, 172, 255)
W_BELLY = (188, 188, 198, 255)
W_PAW = (54, 56, 70, 255)
W_NOSE = (26, 26, 34, 255)
W_EYE = (255, 188, 66, 255)
W_FANG = (244, 242, 232, 255)
W_EAR = (198, 140, 150, 255)


def _wolf_step(action, frame):
    bob = 1 if (action == "idle" and frame == 1) else 0
    ph = [1, 0, -1, 0][frame % 4] if action != "idle" else 0
    return bob, ph


def draw_wolf_side(action, frame):
    c = Cell()
    bob, ph = _wolf_step(action, frame)
    sw = ph * (2 if action == "run" else 1)
    # cola
    c.rect(4, 11 + bob, 7, 13 + bob, W_FUR_D)
    c.rect(6, 9 + bob, 9, 11 + bob, W_FUR_D)
    c.rect(8, 10 + bob, 10, 12 + bob, W_FUR)
    c.rect(5, 9 + bob, 6, 10 + bob, W_FUR_L)
    # patas lejanas
    for x, s in ((9, -sw), (19, -sw)):
        c.rect(x, 22 + bob, x + 2, 27 + bob, W_FUR_D)
        c.rect(x, 28 + bob, x + 3, 29 + bob, W_PAW)
    # cuerpo
    c.rect(8, 15 + bob, 23, 23 + bob, W_FUR)
    c.rect(8, 15 + bob, 22, 16 + bob, W_FUR_L)
    c.rect(10, 22 + bob, 22, 23 + bob, W_BELLY)
    c.rect(7, 17 + bob, 8, 21 + bob, W_FUR_D)
    # patas cercanas
    for x, s in ((12, sw), (21, sw)):
        lift = 1 if s > 0 else 0
        c.rect(x, 23 + bob, x + 2, 28 + bob - lift, W_FUR)
        c.rect(x, 29 + bob - lift, x + 3, 30 + bob - lift, W_PAW)
    # cuello y cabeza
    c.rect(20, 12 + bob, 26, 19 + bob, W_FUR)
    c.rect(20, 14 + bob, 23, 19 + bob, W_FUR_L)
    c.rect(23, 10 + bob, 29, 16 + bob, W_FUR)
    c.rect(27, 12 + bob, 31, 16 + bob, W_FUR_L)
    c.rect(31, 13 + bob, 31, 14 + bob, W_NOSE)
    # orejas
    c.rect(23, 7 + bob, 24, 9 + bob, W_FUR_D)
    c.rect(23, 7 + bob, 23, 8 + bob, W_FUR)
    c.rect(26, 7 + bob, 27, 9 + bob, W_FUR_D)
    c.rect(26, 7 + bob, 26, 8 + bob, W_FUR)
    # ojo, boca y colmillo
    c.rect(27, 11 + bob, 28, 12 + bob, W_EYE)
    c.rect(27, 11 + bob, 27, 11 + bob, W_NOSE)
    c.rect(29, 16 + bob, 31, 16 + bob, W_FUR_D)
    c.rect(29, 17 + bob, 29, 18 + bob, W_FANG)
    return c


def draw_wolf_front(action, frame, back):
    c = Cell()
    bob, ph = _wolf_step(action, frame)
    lift_l = 1 if ph > 0 else 0
    lift_r = 1 if ph < 0 else 0
    if back:
        c.rect(14, 14 + bob, 17, 24 + bob, W_FUR_D)
        c.rect(13, 12 + bob, 18, 15 + bob, W_FUR_D)
        c.rect(15, 10 + bob, 16, 12 + bob, W_FUR_L)
    else:
        c.rect(23, 12 + bob, 25, 17 + bob, W_FUR_D)
        c.rect(24, 10 + bob, 26, 12 + bob, W_FUR_L)
    # patas
    for x, lifted, col in ((10, lift_l, W_FUR_D), (18, lift_r, W_FUR)):
        c.rect(x, 24 + bob, x + 3, 28 + bob - lifted, col)
        c.rect(x, 29 + bob - lifted, x + 4, 30 + bob - lifted, W_PAW)
    # cuerpo
    c.rect(10, 15 + bob, 22, 25 + bob, W_FUR)
    c.rect(11, 15 + bob, 21, 16 + bob, W_FUR_L)
    c.rect(12, 20 + bob, 20, 25 + bob, W_BELLY if not back else W_FUR)
    if back:
        c.rect(11, 17 + bob, 21, 22 + bob, W_FUR)
        c.rect(12, 16 + bob, 20, 17 + bob, W_FUR_L)
        c.rect(13, 17 + bob, 13, 23 + bob, W_FUR_D)
        c.rect(19, 17 + bob, 19, 23 + bob, W_FUR_D)
        c.rect(11, 9 + bob, 21, 17 + bob, W_FUR)
        c.rect(12, 9 + bob, 20, 10 + bob, W_FUR_L)
        c.rect(10, 5 + bob, 12, 9 + bob, W_FUR_D)
        c.rect(20, 5 + bob, 22, 9 + bob, W_FUR_D)
        c.rect(15, 11 + bob, 17, 16 + bob, W_FUR_D)
        c.rect(14, 13 + bob, 18, 15 + bob, W_FUR_L)
        return c
    # cabeza
    c.rect(11, 8 + bob, 21, 17 + bob, W_FUR)
    c.rect(10, 11 + bob, 22, 16 + bob, W_FUR)
    c.rect(12, 8 + bob, 20, 9 + bob, W_FUR_L)
    c.rect(10, 4 + bob, 12, 9 + bob, W_FUR_D)
    c.rect(20, 4 + bob, 22, 9 + bob, W_FUR_D)
    c.rect(11, 6 + bob, 11, 8 + bob, W_EAR)
    c.rect(21, 6 + bob, 21, 8 + bob, W_EAR)
    c.rect(13, 14 + bob, 19, 19 + bob, W_FUR_L)
    c.rect(15, 14 + bob, 17, 15 + bob, W_NOSE)
    c.rect(15, 18 + bob, 17, 18 + bob, W_FUR_D)
    c.rect(13, 11 + bob, 14, 12 + bob, W_EYE)
    c.rect(18, 11 + bob, 19, 12 + bob, W_EYE)
    c.rect(13, 11 + bob, 13, 11 + bob, W_NOSE)
    c.rect(19, 11 + bob, 19, 11 + bob, W_NOSE)
    c.rect(12, 10 + bob, 14, 10 + bob, W_FUR_D)
    c.rect(18, 10 + bob, 20, 10 + bob, W_FUR_D)
    c.rect(14, 19 + bob, 14, 20 + bob, W_FANG)
    c.rect(18, 19 + bob, 18, 20 + bob, W_FANG)
    c.rect(11, 19 + bob, 13, 22 + bob, W_FUR_L)
    c.rect(19, 19 + bob, 21, 22 + bob, W_FUR_L)
    return c


def draw_wolf_diag(action, frame, back):
    c = Cell()
    bob, ph = _wolf_step(action, frame)
    lift_l = 1 if ph > 0 else 0
    lift_r = 1 if ph < 0 else 0
    # cola al lado contrario a la mirada
    c.rect(5, 12 + bob, 9, 15 + bob, W_FUR_D)
    c.rect(4, 9 + bob, 6, 12 + bob, W_FUR_D)
    c.rect(4, 8 + bob, 5, 9 + bob, W_FUR_L)
    for x, lifted, col in ((8, lift_l, W_FUR_D), (12, lift_r, W_FUR_D), (19, lift_l, W_FUR), (22, lift_r, W_FUR)):
        c.rect(x, 24 + bob, x + 2, 28 + bob - lifted, col)
        c.rect(x, 29 + bob - lifted, x + 3, 30 + bob - lifted, W_PAW)
    c.rect(8, 15 + bob, 23, 24 + bob, W_FUR)
    c.rect(9, 15 + bob, 22, 16 + bob, W_FUR_L)
    c.rect(10, 22 + bob, 20, 24 + bob, W_BELLY if not back else W_FUR)
    c.rect(20, 12 + bob, 25, 20 + bob, W_FUR)
    if back:
        c.rect(13, 9 + bob, 23, 17 + bob, W_FUR)
        c.rect(14, 9 + bob, 22, 10 + bob, W_FUR_L)
        c.rect(12, 5 + bob, 14, 9 + bob, W_FUR_D)
        c.rect(22, 5 + bob, 24, 9 + bob, W_FUR_D)
        c.rect(17, 11 + bob, 19, 16 + bob, W_FUR_D)
    else:
        c.rect(13, 9 + bob, 24, 17 + bob, W_FUR)
        c.rect(14, 9 + bob, 23, 10 + bob, W_FUR_L)
        c.rect(12, 5 + bob, 14, 9 + bob, W_FUR_D)
        c.rect(23, 5 + bob, 25, 9 + bob, W_FUR_D)
        c.rect(22, 13 + bob, 28, 18 + bob, W_FUR_L)
        c.rect(28, 14 + bob, 29, 15 + bob, W_NOSE)
        c.rect(17, 11 + bob, 18, 12 + bob, W_EYE)
        c.rect(23, 11 + bob, 24, 12 + bob, W_EYE)
        c.rect(18, 19 + bob, 18, 20 + bob, W_FANG)
        c.rect(23, 20 + bob, 23, 21 + bob, W_FANG)
    return c


def render_wolf(direction, action, frame):
    if direction == "S":
        c = Cell(); c = draw_wolf_front(action, frame, False)
    elif direction == "N":
        c = Cell(); c = draw_wolf_front(action, frame, True)
    elif direction == "E":
        c = Cell(); c = draw_wolf_side(action, frame)
    elif direction == "W":
        c = Cell(); c = draw_wolf_side(action, frame); c = c.mirror()
    elif direction == "SE":
        c = Cell(); c = draw_wolf_diag(action, frame, False)
    elif direction == "SW":
        c = Cell(); c = draw_wolf_diag(action, frame, False); c = c.mirror()
    elif direction == "NE":
        c = Cell(); c = draw_wolf_diag(action, frame, True)
    else:
        c = Cell(); c = draw_wolf_diag(action, frame, True); c = c.mirror()
    return c


def build_sheet(render):
    sheet = Image.new("RGBA", (CELL * COLS, CELL * len(DIRS)), NONE)
    for row, d in enumerate(DIRS):
        frames = [("idle", 0), ("idle", 1)] + [("walk", f) for f in range(4)] + [("run", f) for f in range(4)]
        for col, (action, f) in enumerate(frames):
            cell = render(d, action, f)
            for y in range(CELL):
                for x in range(CELL):
                    sheet.putpixel((col * CELL + x, row * CELL + y), cell.get(x, y))
    return add_combat_columns(add_death_columns(sheet, CELL), CELL)


def upscale(sheet, scale=4, bg=(52, 66, 58, 255)):
    big = Image.new("RGBA", (sheet.width * scale, sheet.height * scale), bg)
    big.alpha_composite(sheet.resize(big.size, Image.Resampling.NEAREST))
    return big


def main():
    orc = build_sheet(render_orc)
    troll = build_sheet(render_troll)
    goblin = build_sheet(render_goblin)
    wolf = build_sheet(render_wolf)
    orc.save("game/assets/orc_sheet.png")
    troll.save("game/assets/troll_sheet.png")
    goblin.save("game/assets/goblin_sheet.png")
    wolf.save("game/assets/lobo_sheet.png")
    a = upscale(orc)
    b = upscale(troll)
    both = Image.new("RGBA", (a.width, a.height + b.height + 16), (36, 46, 42, 255))
    both.alpha_composite(a, (0, 0))
    both.alpha_composite(b, (0, a.height + 16))
    both.save("docs/monsters_x4.png")
    g = upscale(goblin, 3)
    w = upscale(wolf, 3)
    new = Image.new("RGBA", (g.width, g.height + w.height + 16), (36, 46, 42, 255))
    new.alpha_composite(g, (0, 0))
    new.alpha_composite(w, (0, g.height + 16))
    new.save("docs/creatures_preview.png")
    print("orc", orc.size, "troll", troll.size, "goblin", goblin.size, "lobo", wolf.size, "preview", both.size)


if __name__ == "__main__":
    main()
