"""Genera la nube de polvo al caer una criatura: game/assets/fx/poof.png (4 fotogramas de 32 px)."""
from PIL import Image, ImageDraw

CELL = 32
FRAMES = 4


def make_frame(f):
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x = f / float(FRAMES - 1)
    alpha = int(235 * (1.0 - x) ** 0.75) + 20
    r = 4.0 + 5.0 * x
    cx, cy = 16.0, 20.0
    puffs = [
        (cx - 6.0 - 2.0 * x, cy, r * 0.85),
        (cx + 6.0 + 2.0 * x, cy, r * 0.85),
        (cx, cy - 4.0 - 2.0 * x, r * 0.95),
        (cx - 9.0 - 1.0 * x, cy - 5.0 - 2.0 * x, r * 0.55),
        (cx + 9.0 + 1.0 * x, cy - 5.0 - 2.0 * x, r * 0.55),
    ]
    light = (214 - int(26 * x), 204 - int(30 * x), 178 - int(34 * x), min(255, alpha))
    mid = (176 - int(24 * x), 162 - int(28 * x), 136 - int(32 * x), min(255, alpha))
    dark = (126 - int(18 * x), 114 - int(22 * x), 96 - int(24 * x), min(255, alpha))
    # contorno oscuro, cuerpo medio y brillo superior
    for (px, py, rr) in puffs:
        d.ellipse((px - rr - 1, py - rr - 1, px + rr + 1, py + rr + 1), fill=dark)
    for (px, py, rr) in puffs:
        d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=mid)
    for (px, py, rr) in puffs:
        rr2 = max(1.0, rr * 0.55)
        d.ellipse((px - rr2, py - rr2 - 1.0, px + rr2, py + rr2 - 1.0), fill=light)
    return img


def main():
    sheet = Image.new("RGBA", (CELL * FRAMES, CELL), (0, 0, 0, 0))
    for f in range(FRAMES):
        sheet.paste(make_frame(f), (f * CELL, 0))
    sheet.save("game/assets/fx/poof.png")
    print("poof", sheet.size)


if __name__ == "__main__":
    main()
