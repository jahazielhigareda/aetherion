"""Genera el cursor pixel-art del juego (flecha dorada con gema y contorno oscuro).

Salida: game/assets/ui/cursor_arrow.png (32x32, punto activo en 2,2) y docs/cursor_preview.png
"""
from PIL import Image, ImageDraw
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "game", "assets", "ui")
DOCS = os.path.join(ROOT, "docs")
os.makedirs(OUT, exist_ok=True)

OUTLINE = (8, 12, 22, 255)
BRONZE_D = (112, 68, 30, 255)
GOLD_D = (170, 116, 52, 255)
GOLD = (218, 166, 82, 255)
GOLD_L = (248, 212, 130, 255)
GOLD_XL = (255, 242, 198, 255)
RUBY_D = (104, 22, 38, 255)
RUBY = (198, 48, 62, 255)
RUBY_L = (252, 118, 104, 255)
RUBY_XL = (255, 198, 178, 255)

S = 32
# Flecha clásica estilizada: punta arriba-izquierda, muesca y cola ancha.
ARROW = [(2, 2), (2, 26), (8, 19), (12, 30), (17, 28), (13, 18), (23, 18)]


def _mask():
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).polygon(ARROW, fill=255)
    return m


def make_arrow():
    mask = _mask()
    m = mask.load()
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # 1) Contorno exterior navy de 1 px alrededor de toda la silueta.
    for y in range(S):
        for x in range(S):
            if m[x, y]:
                continue
            if any(0 <= x + dx < S and 0 <= y + dy < S and m[x + dx, y + dy]
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                im.putpixel((x, y), OUTLINE)

    # 2) Relleno metálico: luz arriba-izquierda, oro medio y bronce abajo-derecha.
    for y in range(S):
        for x in range(S):
            if not m[x, y]:
                continue
            right = x + 1 >= S or not m[x + 1, y]
            down = y + 1 >= S or not m[x, y + 1]
            left = x - 1 < 0 or not m[x - 1, y]
            up = y - 1 < 0 or not m[x, y - 1]
            # Brillo diagonal a lo largo del filo de la hoja.
            diag = x + y
            if right or down:
                c = BRONZE_D
            elif left or up:
                c = GOLD_XL
            elif x + y <= 13:
                c = GOLD_L
            elif (x - y) <= -7:
                c = GOLD_L if diag < 28 else GOLD
            elif (x - y) >= 5:
                c = GOLD_D
            elif x + y >= 36:
                c = GOLD_D
            else:
                c = GOLD
            im.putpixel((x, y), c)

    # 3) Línea de luz interior y sombra de la hoja (bisel).
    for x, y in ((4, 5), (4, 6), (5, 7), (5, 8), (6, 10), (6, 11), (7, 13), (8, 15), (9, 17)):
        if m[x, y]:
            im.putpixel((x, y), GOLD_XL)
    for x, y in ((10, 6), (11, 8), (12, 10), (13, 12), (14, 14), (15, 16)):
        if m[x, y]:
            im.putpixel((x, y), GOLD_D)

    # 4) Gema rubí engarzada en la hoja (diamante de 3x3 con reflejo).
    for x, y, col in (
        (8, 7, RUBY_XL),
        (7, 8, RUBY_L), (8, 8, RUBY_L), (9, 8, RUBY),
        (7, 9, RUBY), (8, 9, RUBY_D), (9, 9, RUBY_D),
        (8, 10, RUBY_D),
    ):
        if m[x, y]:
            im.putpixel((x, y), col)

    # 5) Detalle de la cola: remache claro y surco oscuro.
    for x, y, col in (
        (13, 23, GOLD_D), (14, 24, GOLD_XL), (15, 24, GOLD_L), (14, 25, GOLD),
        (12, 21, BRONZE_D), (11, 22, GOLD),
    ):
        if m[x, y]:
            im.putpixel((x, y), col)

    return im


def main():
    arrow = make_arrow()
    arrow.save(os.path.join(OUT, "cursor_arrow.png"))
    # Vista previa ampliada x6 sobre fondo oscuro y sobre pergamino.
    Z = 6
    big = arrow.resize((S * Z, S * Z), Image.NEAREST)
    preview = Image.new("RGBA", (S * Z * 2 + 36, S * Z + 24), (18, 28, 43, 255))
    d = ImageDraw.Draw(preview)
    d.rectangle((S * Z + 12, 0, S * Z * 2 + 35, S * Z + 23), fill=(74, 58, 38, 255))
    preview.alpha_composite(big, (12, 12))
    preview.alpha_composite(big, (S * Z + 24, 12))
    preview.save(os.path.join(DOCS, "cursor_preview.png"))
    print("cursor_arrow.png", arrow.size)


if __name__ == "__main__":
    main()
