"""Genera el cursor pixel-art del juego (flecha dorada con contorno oscuro).

Salida: game/assets/ui/cursor_arrow.png (32x32, punto activo en 1,1) y docs/cursor_preview.png
"""
from PIL import Image, ImageDraw
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "game", "assets", "ui")
DOCS = os.path.join(ROOT, "docs")
os.makedirs(OUT, exist_ok=True)

OUTLINE = (9, 12, 19, 255)
GOLD_D = (118, 82, 40, 255)
GOLD = (202, 156, 82, 255)
GOLD_L = (244, 214, 150, 255)
GOLD_XL = (255, 242, 206, 255)
RUBY = (198, 52, 62, 255)
RUBY_L = (250, 120, 102, 255)


def make_arrow():
    S = 16
    # Flecha clásica apuntando arriba-izquierda, con muesca y cola.
    poly = [(0, 0), (0, 12), (3, 9), (5, 14), (7, 13), (5, 8), (10, 8)]
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(poly, fill=255)
    m = mask.load()

    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # contorno de 1 px alrededor de la silueta
    for y in range(S):
        for x in range(S):
            if m[x, y]:
                continue
            near = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < S and 0 <= ny < S and m[nx, ny]:
                    near = True
                    break
            if near:
                im.putpixel((x, y), OUTLINE)

    # relleno dorado con luz en el borde superior derecho y sombra en el inferior izquierdo
    for y in range(S):
        for x in range(S):
            if not m[x, y]:
                continue
            edge_r = x + 1 >= S or not m[x + 1, y]
            edge_d = y + 1 >= S or not m[x, y + 1]
            edge_l = x - 1 < 0 or not m[x - 1, y]
            if edge_r or edge_d:
                c = GOLD_D
            elif edge_l:
                c = GOLD_L
            else:
                c = GOLD
            im.putpixel((x, y), c)
    # brillo interior del filo de la punta
    for x, y in ((1, 1), (1, 2), (1, 3), (2, 3), (2, 4), (3, 5)):
        if m[x, y]:
            im.putpixel((x, y), GOLD_XL)
    # pequeña gema rubí en el centro de la punta
    for x, y in ((2, 4), (3, 4)):
        if m[x, y]:
            im.putpixel((x, y), RUBY)
    if m[2, 5]:
        im.putpixel((2, 5), RUBY_L)
    # cola con un punto de luz
    for x, y in ((5, 10), (5, 11)):
        if m[x, y]:
            im.putpixel((x, y), GOLD_L)

    return im.resize((S * 2, S * 2), Image.NEAREST)


def main():
    arrow = make_arrow()
    arrow.save(os.path.join(OUT, "cursor_arrow.png"))
    # vista previa sobre fondo oscuro y sobre pergamino, ampliada x4
    preview = Image.new("RGBA", (32 * 4 * 2 + 24, 32 * 4 + 16), (18, 28, 43, 255))
    d = ImageDraw.Draw(preview)
    d.rectangle((32 * 4 + 8, 0, 32 * 4 * 2 + 23, 32 * 4 + 15), fill=(74, 58, 38, 255))
    big = arrow.resize((32 * 4, 32 * 4), Image.NEAREST)
    preview.alpha_composite(big, (4, 8))
    preview.alpha_composite(big, (32 * 4 + 12, 8))
    preview.save(os.path.join(DOCS, "cursor_preview.png"))
    print("cursor_arrow.png", arrow.size)


if __name__ == "__main__":
    main()
