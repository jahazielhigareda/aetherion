"""Genera la hoja de sprites de Ámbar, el zorro compañero (32x32 celdas, 8 direcciones).

Mismo formato que las criaturas: 20 columnas (0-1 reposo, 2-5 caminar, 6-9 correr,
10-13 muerte, 14-17 ataque, 18-19 golpe), filas S, SE, E, NE, N, NW, W, SW.
A diferencia del lobo, Ámbar es naranja con pecho, hocico, mejillas y punta de cola
blancos, patas y puntas de oreja oscuras, orejas grandes y cola tupida.
Salida: game/assets/ambar_sheet.png (y docs/ambar_preview.png de muestra).
"""
from PIL import Image
from make_monsters import Cell, build_sheet, upscale

# Paleta de Ámbar
A_FUR = (234, 126, 42, 255)
A_FUR_D = (178, 82, 24, 255)
A_FUR_L = (252, 172, 86, 255)
A_CREAM = (250, 240, 216, 255)
A_CREAM_D = (224, 200, 162, 255)
A_SOCK = (54, 40, 36, 255)
A_EAR = (126, 74, 50, 255)
A_EYE = (255, 208, 84, 255)
A_NOSE = (28, 24, 26, 255)


def _fox_step(action, frame):
    bob = 1 if (action == "idle" and frame == 1) else 0
    ph = [1, 0, -1, 0][frame % 4] if action != "idle" else 0
    return bob, ph


def draw_fox_side(action, frame):
    c = Cell()
    bob, ph = _fox_step(action, frame)
    sw = ph * (2 if action == "run" else 1)
    # cola grande con punta blanca, curvada hacia arriba
    c.rect(1, 8 + bob, 2, 10 + bob, A_CREAM)
    c.rect(2, 7 + bob, 4, 9 + bob, A_CREAM)
    c.rect(4, 6 + bob, 5, 8 + bob, A_CREAM)
    c.rect(5, 8 + bob, 8, 10 + bob, A_FUR)
    c.rect(4, 10 + bob, 8, 13 + bob, A_FUR)
    c.rect(6, 8 + bob, 8, 9 + bob, A_FUR_L)
    c.rect(5, 10 + bob, 7, 11 + bob, A_FUR_L)
    c.rect(8, 12 + bob, 10, 16 + bob, A_FUR_D)
    # patas lejanas
    for x, s in ((9, -sw), (18, -sw)):
        lift = 1 if s > 0 else 0
        c.rect(x, 23 + bob, x + 2, 26 + bob - lift, A_FUR_D)
        c.rect(x, 27 + bob - lift, x + 2, 30 + bob - lift, A_SOCK)
    # cuerpo esbelto
    c.rect(9, 15 + bob, 22, 23 + bob, A_FUR)
    c.rect(9, 15 + bob, 21, 15 + bob, A_FUR_L)
    c.rect(11, 22 + bob, 21, 23 + bob, A_CREAM)
    c.rect(8, 16 + bob, 9, 21 + bob, A_FUR_D)
    # patas cercanas con calcetines oscuros
    for x, s in ((11, sw), (20, sw)):
        lift = 1 if s > 0 else 0
        c.rect(x, 22 + bob, x + 2, 26 + bob - lift, A_FUR)
        c.rect(x, 27 + bob - lift, x + 2, 30 + bob - lift, A_SOCK)
    # cuello y peto blanco
    c.rect(19, 13 + bob, 25, 18 + bob, A_FUR)
    c.rect(19, 16 + bob, 22, 19 + bob, A_CREAM)
    c.rect(20, 19 + bob, 21, 21 + bob, A_CREAM)
    # cabeza
    c.rect(21, 10 + bob, 28, 15 + bob, A_FUR)
    c.rect(22, 10 + bob, 27, 10 + bob, A_FUR_L)
    c.rect(20, 12 + bob, 21, 15 + bob, A_CREAM)
    # hocico largo y puntiagudo
    c.rect(27, 12 + bob, 30, 14 + bob, A_FUR)
    c.rect(28, 13 + bob, 31, 14 + bob, A_FUR_L)
    c.rect(26, 14 + bob, 29, 16 + bob, A_CREAM)
    c.rect(27, 15 + bob, 31, 16 + bob, A_CREAM)
    c.rect(31, 13 + bob, 31, 13 + bob, A_NOSE)
    c.rect(31, 16 + bob, 31, 16 + bob, A_SOCK)
    # orejas grandes y puntiagudas con punta oscura
    c.rect(21, 5 + bob, 22, 6 + bob, A_SOCK)
    c.rect(21, 7 + bob, 24, 9 + bob, A_FUR_D)
    c.rect(22, 6 + bob, 23, 6 + bob, A_FUR_D)
    c.rect(25, 4 + bob, 26, 5 + bob, A_SOCK)
    c.rect(24, 6 + bob, 28, 9 + bob, A_FUR)
    c.rect(25, 5 + bob, 27, 6 + bob, A_SOCK)
    c.rect(25, 7 + bob, 26, 8 + bob, A_EAR)
    # ojo ámbar con pupila
    c.rect(25, 11 + bob, 26, 12 + bob, A_EYE)
    c.rect(26, 11 + bob, 26, 12 + bob, A_NOSE)
    return c


def draw_fox_front(action, frame, back):
    c = Cell()
    bob, ph = _fox_step(action, frame)
    lift_l = 1 if ph > 0 else 0
    lift_r = 1 if ph < 0 else 0
    if not back:
        # cola tupida asomando a la derecha, con punta blanca
        c.rect(25, 7 + bob, 28, 8 + bob, A_CREAM)
        c.rect(26, 9 + bob, 29, 11 + bob, A_CREAM)
        c.rect(23, 10 + bob, 27, 13 + bob, A_FUR)
        c.rect(23, 12 + bob, 28, 18 + bob, A_FUR)
        c.rect(25, 11 + bob, 28, 13 + bob, A_FUR_L)
        c.rect(23, 17 + bob, 27, 21 + bob, A_FUR_D)
        c.rect(22, 19 + bob, 24, 22 + bob, A_FUR_D)
    # patas con calcetines oscuros
    for x, lifted in ((11, lift_l), (18, lift_r)):
        c.rect(x, 24 + bob, x + 2, 27 + bob - lifted, A_FUR)
        c.rect(x, 27 + bob - lifted, x + 2, 30 + bob - lifted, A_SOCK)
    # cuerpo
    c.rect(10, 15 + bob, 21, 24 + bob, A_FUR)
    c.rect(11, 15 + bob, 20, 15 + bob, A_FUR_L)
    c.rect(10, 18 + bob, 10, 23 + bob, A_FUR_D)
    c.rect(21, 18 + bob, 21, 23 + bob, A_FUR_D)
    if not back:
        # peto blanco en V
        c.rect(13, 16 + bob, 18, 21 + bob, A_CREAM)
        c.rect(14, 22 + bob, 17, 23 + bob, A_CREAM)
        c.rect(15, 24 + bob, 16, 24 + bob, A_CREAM_D)
        c.rect(13, 16 + bob, 13, 20 + bob, A_CREAM_D)
        c.rect(18, 16 + bob, 18, 20 + bob, A_CREAM_D)
    else:
        c.rect(15, 16 + bob, 16, 22 + bob, A_FUR_D)
    # orejas
    if not back:
        c.rect(11, 3 + bob, 12, 4 + bob, A_SOCK)
        c.rect(10, 5 + bob, 13, 8 + bob, A_FUR)
        c.rect(11, 5 + bob, 12, 7 + bob, A_EAR)
        c.rect(19, 3 + bob, 20, 4 + bob, A_SOCK)
        c.rect(18, 5 + bob, 21, 8 + bob, A_FUR)
        c.rect(19, 5 + bob, 20, 7 + bob, A_EAR)
    else:
        c.rect(11, 3 + bob, 12, 4 + bob, A_SOCK)
        c.rect(10, 5 + bob, 13, 8 + bob, A_FUR_D)
        c.rect(19, 3 + bob, 20, 4 + bob, A_SOCK)
        c.rect(18, 5 + bob, 21, 8 + bob, A_FUR_D)
    # cabeza
    c.rect(10, 8 + bob, 21, 16 + bob, A_FUR)
    c.rect(11, 8 + bob, 20, 8 + bob, A_FUR_L)
    if back:
        c.rect(12, 10 + bob, 19, 15 + bob, A_FUR_D)
        c.rect(8, 13 + bob, 9, 15 + bob, A_CREAM)
        c.rect(22, 13 + bob, 23, 15 + bob, A_CREAM)
        # cola grande subiendo por el lado derecho de la espalda
        c.rect(22, 8 + bob, 26, 10 + bob, A_CREAM)
        c.rect(24, 7 + bob, 27, 9 + bob, A_CREAM)
        c.rect(23, 11 + bob, 27, 13 + bob, A_CREAM)
        c.rect(20, 12 + bob, 25, 16 + bob, A_FUR)
        c.rect(19, 15 + bob, 25, 21 + bob, A_FUR)
        c.rect(22, 13 + bob, 25, 15 + bob, A_FUR_L)
        c.rect(19, 19 + bob, 24, 23 + bob, A_FUR_D)
        return c
    # mejillas blancas y rufos laterales
    c.rect(8, 13 + bob, 9, 15 + bob, A_CREAM)
    c.rect(22, 13 + bob, 23, 15 + bob, A_CREAM)
    c.rect(10, 12 + bob, 12, 16 + bob, A_CREAM)
    c.rect(19, 12 + bob, 21, 16 + bob, A_CREAM)
    # hocico blanco
    c.rect(13, 13 + bob, 18, 17 + bob, A_CREAM)
    c.rect(14, 18 + bob, 17, 18 + bob, A_CREAM_D)
    # nariz y boca
    c.rect(15, 14 + bob, 16, 15 + bob, A_NOSE)
    c.rect(15, 18 + bob, 16, 18 + bob, A_SOCK)
    # ojos ámbar con pupila
    c.rect(12, 11 + bob, 13, 11 + bob, A_EYE)
    c.rect(13, 11 + bob, 13, 11 + bob, A_NOSE)
    c.rect(18, 11 + bob, 19, 11 + bob, A_EYE)
    c.rect(18, 11 + bob, 18, 11 + bob, A_NOSE)
    # cejas oscuras
    c.rect(11, 10 + bob, 13, 10 + bob, A_FUR_D)
    c.rect(18, 10 + bob, 20, 10 + bob, A_FUR_D)
    return c


def draw_fox_diag(action, frame, back):
    c = Cell()
    bob, ph = _fox_step(action, frame)
    lift_l = 1 if ph > 0 else 0
    lift_r = 1 if ph < 0 else 0
    # cola grande con punta blanca al lado contrario a la mirada
    c.rect(1, 8 + bob, 3, 10 + bob, A_CREAM)
    c.rect(3, 7 + bob, 5, 9 + bob, A_CREAM)
    c.rect(5, 8 + bob, 8, 10 + bob, A_FUR)
    c.rect(4, 10 + bob, 9, 13 + bob, A_FUR)
    c.rect(6, 9 + bob, 8, 10 + bob, A_FUR_L)
    c.rect(7, 12 + bob, 10, 15 + bob, A_FUR_D)
    # patas lejanas
    for x, lifted in ((8, lift_l), (18, lift_r)):
        c.rect(x, 24 + bob, x + 2, 27 + bob - lifted, A_FUR_D)
        c.rect(x, 27 + bob - lifted, x + 2, 30 + bob - lifted, A_SOCK)
    # cuerpo
    c.rect(8, 15 + bob, 22, 23 + bob, A_FUR)
    c.rect(9, 15 + bob, 21, 15 + bob, A_FUR_L)
    c.rect(15, 21 + bob, 21, 23 + bob, A_CREAM)
    c.rect(8, 16 + bob, 8, 20 + bob, A_FUR_D)
    # patas cercanas
    for x, lifted in ((12, lift_l), (21, lift_r)):
        c.rect(x, 23 + bob, x + 2, 27 + bob - lifted, A_FUR)
        c.rect(x, 27 + bob - lifted, x + 2, 30 + bob - lifted, A_SOCK)
    # cuello y peto
    c.rect(19, 13 + bob, 24, 19 + bob, A_FUR)
    if not back:
        c.rect(20, 15 + bob, 23, 20 + bob, A_CREAM)
        c.rect(21, 19 + bob, 23, 21 + bob, A_CREAM)
    # orejas
    if not back:
        c.rect(16, 5 + bob, 17, 6 + bob, A_SOCK)
        c.rect(15, 7 + bob, 18, 9 + bob, A_FUR_D)
        c.rect(16, 6 + bob, 17, 6 + bob, A_FUR_D)
        c.rect(22, 4 + bob, 23, 5 + bob, A_SOCK)
        c.rect(21, 6 + bob, 25, 9 + bob, A_FUR)
        c.rect(22, 5 + bob, 24, 6 + bob, A_SOCK)
        c.rect(22, 7 + bob, 23, 8 + bob, A_EAR)
    else:
        c.rect(16, 5 + bob, 17, 6 + bob, A_SOCK)
        c.rect(15, 7 + bob, 18, 9 + bob, A_FUR_D)
        c.rect(22, 4 + bob, 23, 5 + bob, A_SOCK)
        c.rect(21, 6 + bob, 25, 9 + bob, A_FUR_D)
    # cabeza
    c.rect(14, 10 + bob, 26, 16 + bob, A_FUR)
    c.rect(15, 10 + bob, 25, 10 + bob, A_FUR_L)
    if back:
        c.rect(15, 12 + bob, 23, 16 + bob, A_FUR_D)
        c.rect(26, 13 + bob, 27, 15 + bob, A_CREAM)
        return c
    # hocico y mejilla blancos
    c.rect(13, 12 + bob, 15, 16 + bob, A_CREAM)
    c.rect(25, 12 + bob, 29, 14 + bob, A_FUR)
    c.rect(26, 13 + bob, 30, 14 + bob, A_FUR_L)
    c.rect(23, 14 + bob, 28, 16 + bob, A_CREAM)
    c.rect(27, 15 + bob, 30, 16 + bob, A_CREAM)
    c.rect(30, 13 + bob, 30, 14 + bob, A_NOSE)
    c.rect(30, 16 + bob, 30, 16 + bob, A_SOCK)
    # ojos
    c.rect(18, 11 + bob, 19, 12 + bob, A_EYE)
    c.rect(19, 11 + bob, 19, 12 + bob, A_NOSE)
    c.rect(23, 11 + bob, 24, 12 + bob, A_EYE)
    c.rect(24, 11 + bob, 24, 12 + bob, A_NOSE)
    return c


def render_fox(direction, action, frame):
    if direction == "S":
        c = draw_fox_front(action, frame, False)
    elif direction == "N":
        c = draw_fox_front(action, frame, True)
    elif direction == "E":
        c = draw_fox_side(action, frame)
    elif direction == "W":
        c = draw_fox_side(action, frame).mirror()
    elif direction == "SE":
        c = draw_fox_diag(action, frame, False)
    elif direction == "SW":
        c = draw_fox_diag(action, frame, False).mirror()
    elif direction == "NE":
        c = draw_fox_diag(action, frame, True)
    else:
        c = draw_fox_diag(action, frame, True).mirror()
    return c


def main():
    sheet = build_sheet(render_fox)
    sheet.save("game/assets/ambar_sheet.png")
    # Muestra: primeras 10 columnas (reposo, caminar, correr) de las 8 direcciones.
    base = sheet.crop((0, 0, 10 * 32, 8 * 32))
    upscale(base, 4).save("docs/ambar_preview.png")
    # Vista de depuración de reposo (columna 0) de las 8 direcciones, 8x.
    grid = Image.new("RGBA", (32 * 8, 8 * 32 * 8), (52, 66, 58, 255))
    for row in range(8):
        cell = sheet.crop((0, row * 32, 32, (row + 1) * 32)).resize((256, 256), Image.Resampling.NEAREST)
        grid.alpha_composite(cell, (0, row * 256))
    grid.save("backups/ambar_zorro_20261223/fox_idle_rows.png")
    print("ambar", sheet.size, "preview", (1280, 1024))


if __name__ == "__main__":
    main()
