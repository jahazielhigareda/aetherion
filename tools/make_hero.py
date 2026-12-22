"""Genera la hoja de sprites del heroe (32x32 celdas, 8 direcciones).
Columnas: 0-1 reposo, 2-5 caminar, 6-9 correr. Filas: S, SE, E, NE, N, NW, W, SW.
Salida: game/assets/hero_sheet.png y docs/hero_sheet_x4.png (vista ampliada).
"""
from PIL import Image

CELL = 32
DIRS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
COLS = 10

HAIR = (107, 62, 38, 255)
HAIR_D = (78, 44, 26, 255)
HAIR_L = (143, 86, 52, 255)
SKIN = (241, 192, 143, 255)
SKIN_D = (211, 154, 104, 255)
TUNIC = (63, 143, 90, 255)
TUNIC_D = (45, 107, 66, 255)
TUNIC_L = (88, 173, 114, 255)
SCARF = (201, 79, 61, 255)
SCARF_D = (156, 57, 44, 255)
BELT = (107, 74, 43, 255)
GOLD = (230, 193, 92, 255)
PANTS = (59, 74, 107, 255)
PANTS_D = (42, 53, 80, 255)
BOOT = (90, 58, 34, 255)
BOOT_D = (63, 40, 23, 255)
EYE = (35, 32, 46, 255)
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
    """Devuelve (bob, phase, lift, arm_swing) para la animacion."""
    if action == "idle":
        return (1 if frame == 1 else 0), 0, 0, 0
    ph = [1, 0, -1, 0][frame % 4]
    if action == "walk":
        return (0 if ph != 0 else -1), ph, 1, 1
    return (0 if ph != 0 else -1), ph, 2, 2


# ---------- cabezas ----------
def head_front(c, by, dx=0, winking=False):
    c.rect(10 + dx, 5 + by, 21 + dx, 13 + by, SKIN)
    c.rect(10 + dx, 13 + by, 21 + dx, 13 + by, SKIN_D)
    c.rect(9 + dx, 3 + by, 22 + dx, 6 + by, HAIR)
    c.rect(12 + dx, 4 + by, 17 + dx, 4 + by, HAIR_L)
    for fx in (10, 13, 17, 21):
        c.rect(fx + dx, 7 + by, fx + dx, 7 + by, HAIR)
    c.rect(9 + dx, 7 + by, 10 + dx, 11 + by, HAIR)
    c.rect(21 + dx, 7 + by, 22 + dx, 11 + by, HAIR)
    c.rect(9 + dx, 11 + by, 9 + dx, 12 + by, HAIR_D)
    c.rect(22 + dx, 11 + by, 22 + dx, 12 + by, HAIR_D)
    if winking:
        c.rect(13 + dx, 9 + by, 14 + dx, 10 + by, EYE)
        c.rect(19 + dx, 9 + by, 19 + dx, 10 + by, EYE)
    else:
        c.rect(12 + dx, 9 + by, 13 + dx, 10 + by, EYE)
        c.rect(18 + dx, 9 + by, 19 + dx, 10 + by, EYE)
    c.rect(15 + dx, 12 + by, 16 + dx, 12 + by, SKIN_D)


def head_back(c, by, side=0):
    c.rect(10, 3 + by, 21, 13 + by, HAIR)
    c.rect(11, 4 + by, 16, 4 + by, HAIR_L)
    c.rect(10, 11 + by, 21, 13 + by, HAIR_D)
    c.rect(9, 7 + by, 9, 11 + by, SKIN)
    c.rect(22, 7 + by, 22, 11 + by, SKIN)
    c.rect(9, 12 + by, 9, 12 + by, SKIN_D)
    c.rect(22, 12 + by, 22, 12 + by, SKIN_D)
    if side > 0:
        c.rect(20, 8 + by, 22, 12 + by, SKIN)
        c.rect(21, 13 + by, 22, 13 + by, SKIN)
    elif side < 0:
        c.rect(9, 8 + by, 11, 12 + by, SKIN)
        c.rect(9, 13 + by, 10, 13 + by, SKIN)


def head_side(c, by, right=True):
    c.rect(11, 5 + by, 20, 13 + by, SKIN)
    c.rect(11, 13 + by, 20, 13 + by, SKIN_D)
    c.rect(10, 3 + by, 19, 6 + by, HAIR)
    c.rect(12, 4 + by, 16, 4 + by, HAIR_L)
    c.rect(10, 5 + by, 12, 12 + by, HAIR)
    c.rect(10, 11 + by, 11, 13 + by, HAIR_D)
    c.rect(16, 7 + by, 20, 7 + by, HAIR)
    c.rect(13, 9 + by, 13, 10 + by, SKIN_D)
    c.rect(18, 9 + by, 19, 10 + by, EYE)


# ---------- vista frontal / trasera ----------
def draw_vertical(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    lift_l = max(0, ph) * (lift + 1)
    lift_r = max(0, -ph) * (lift + 1)
    # piernas
    for x0, lifted, col_p, col_b in ((11, lift_l, PANTS_D, BOOT_D), (17, lift_r, PANTS, BOOT)):
        c.rect(x0, 23, x0 + 3, 27 - lifted, col_p)
        c.rect(x0, 28 - lifted, x0 + 3, 30 - lifted, col_b)
        c.rect(x0, 30 - lifted, x0 + 3, 30 - lifted, col_b)
    # brazos
    ady_l = -swing * ph
    ady_r = swing * ph
    c.rect(8, 15 + by + ady_l, 10, 21 + by + ady_l, TUNIC)
    c.rect(8, 22 + by + ady_l, 10, 22 + by + ady_l, SKIN)
    c.rect(21, 15 + by + ady_r, 23, 21 + by + ady_r, TUNIC)
    c.rect(21, 22 + by + ady_r, 23, 22 + by + ady_r, SKIN)
    # torso
    c.rect(10, 14 + by, 21, 22 + by, TUNIC)
    c.rect(11, 15 + by, 12, 19 + by, TUNIC_L)
    c.rect(19, 15 + by, 21, 19 + by, TUNIC_D)
    c.rect(10, 20 + by, 21, 21 + by, BELT)
    if not back:
        c.rect(15, 20 + by, 16, 21 + by, GOLD)
    # bufanda
    c.rect(10, 13 + by, 21, 14 + by, SCARF)
    c.rect(10, 14 + by, 21, 14 + by, SCARF_D)
    c.rect(16, 15 + by, 17, 16 + by, SCARF_D)
    # cabeza
    if back:
        head_back(c, by)
    else:
        head_front(c, by)


# ---------- vista lateral (mira a la derecha) ----------
def draw_side(c, action, frame):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing * (2 if action == "run" else 1)
    # pierna lejana
    lx = 13 - s
    c.rect(lx, 23, lx + 3, 27, PANTS_D)
    c.rect(lx, 28, lx + 3, 30, BOOT_D)
    c.rect(lx + 3, 30, lx + 4, 30, BOOT_D)
    # pierna cercana
    fx = 15 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 23, fx + 3, 27, PANTS)
    c.rect(fx, 28, fx + 3, 30 - lift_f, BOOT)
    c.rect(fx + 3, 28, fx + 4, 30 - lift_f, BOOT)
    # brazo lejano
    c.rect(13 - s, 15 + by, 14 - s, 21 + by, TUNIC_D)
    c.rect(13 - s, 22 + by, 14 - s, 22 + by, SKIN_D)
    # torso
    c.rect(12, 14 + by, 20, 22 + by, TUNIC)
    c.rect(12, 15 + by, 13, 19 + by, TUNIC_D)
    c.rect(17, 15 + by, 19, 19 + by, TUNIC_L)
    c.rect(12, 20 + by, 20, 21 + by, BELT)
    # bufanda
    c.rect(11, 13 + by, 20, 14 + by, SCARF)
    c.rect(11, 14 + by, 20, 14 + by, SCARF_D)
    c.rect(12, 15 + by, 12, 17 + by, SCARF_D)
    # brazo cercano
    ax = 15 - s
    c.rect(ax, 15 + by, ax + 3, 21 + by, TUNIC_L)
    c.rect(ax, 22 + by, ax + 3, 22 + by, SKIN)
    head_side(c, by)


# ---------- vista diagonal (SE = mira abajo-derecha; NE = mira arriba-derecha) ----------
def draw_diag(c, action, frame, back):
    by, ph, lift, swing = pose(action, frame)
    s = ph * swing
    # piernas
    lx = 11 - s
    c.rect(lx, 23, lx + 3, 27, PANTS_D)
    c.rect(lx, 28, lx + 3, 30, BOOT_D)
    fx = 15 + s
    lift_f = lift + 1 if s > 0 else 0
    c.rect(fx, 23, fx + 3, 27, PANTS)
    c.rect(fx, 28, fx + 3, 30 - lift_f, BOOT)
    c.rect(fx + 3, 28, fx + 4, 30 - lift_f, BOOT)
    # brazo lejano (izquierda)
    c.rect(8, 15 + by - s, 10, 21 + by - s, TUNIC_D)
    c.rect(8, 22 + by - s, 10, 22 + by - s, SKIN_D)
    # torso
    c.rect(11, 14 + by, 21, 22 + by, TUNIC)
    c.rect(12, 15 + by, 13, 19 + by, TUNIC_L)
    c.rect(19, 15 + by, 21, 19 + by, TUNIC_D)
    c.rect(11, 20 + by, 21, 21 + by, BELT)
    c.rect(16, 20 + by, 17, 21 + by, GOLD)
    # bufanda
    c.rect(11, 13 + by, 21, 14 + by, SCARF)
    c.rect(11, 14 + by, 21, 14 + by, SCARF_D)
    # brazo cercano (derecha)
    c.rect(21, 15 + by + s, 23, 21 + by + s, TUNIC)
    c.rect(21, 22 + by + s, 23, 22 + by + s, SKIN)
    if back:
        head_back(c, by, 1)
    else:
        # frente girado 1 px a la derecha: un ojo ancho, otro fino
        c.rect(10, 5 + by, 21, 13 + by, SKIN)
        c.rect(11, 9 + by, 11, 12 + by, HAIR)
        c.rect(9, 3 + by, 21, 6 + by, HAIR)
        c.rect(12, 4 + by, 17, 4 + by, HAIR_L)
        for fx in (12, 15, 19):
            c.rect(fx, 7 + by, fx, 7 + by, HAIR)
        c.rect(9, 7 + by, 10, 10 + by, HAIR)
        c.rect(21, 6 + by, 21, 9 + by, HAIR_D)
        c.rect(13, 9 + by, 14, 10 + by, EYE)
        c.rect(19, 9 + by, 19, 10 + by, EYE)
        c.rect(16, 12 + by, 17, 12 + by, SKIN_D)


def render(direction, action, frame):
    right = direction in ("E", "SE", "NE")
    left = direction in ("W", "SW", "NW")
    if direction == "S":
        c = Cell(); draw_vertical(c, action, frame, False)
    elif direction == "N":
        c = Cell(); draw_vertical(c, action, frame, True)
    elif direction == "E":
        c = Cell(); draw_side(c, action, frame)
    elif direction == "W":
        c = Cell(); draw_side(c, action, frame); c = c.mirror()
    elif direction == "SE":
        c = Cell(); draw_diag(c, action, frame, False)
    elif direction == "SW":
        c = Cell(); draw_diag(c, action, frame, False); c = c.mirror()
    elif direction == "NE":
        c = Cell(); draw_diag(c, action, frame, True)
    else:  # NW
        c = Cell(); draw_diag(c, action, frame, True); c = c.mirror()
    return c


def main():
    sheet = Image.new("RGBA", (CELL * COLS, CELL * len(DIRS)), NONE)
    for row, d in enumerate(DIRS):
        frames = []
        for f in range(2):
            frames.append(("idle", f))
        for f in range(4):
            frames.append(("walk", f))
        for f in range(4):
            frames.append(("run", f))
        for col, (action, f) in enumerate(frames):
            c = render(d, action, f)
            for y in range(CELL):
                for x in range(CELL):
                    sheet.putpixel((col * CELL + x, row * CELL + y), c.get(x, y))
    sheet.save("game/assets/hero_sheet.png")
    # vista ampliada con fondo para revisar
    scale = 4
    big = Image.new("RGBA", (sheet.width * scale, sheet.height * scale), (52, 66, 58, 255))
    up = sheet.resize(big.size, Image.Resampling.NEAREST)
    big.alpha_composite(up)
    for col in range(COLS):
        for row in range(len(DIRS)):
            for y in range(0, CELL * scale, 8):
                big.putpixel((col * CELL * scale, row * CELL * scale + y), (90, 110, 96, 255))
    big.save("docs/hero_sheet_x4.png")
    print("sheet", sheet.size, "preview", big.size)


if __name__ == "__main__":
    main()
