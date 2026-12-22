"""Crea hojas de aldeanos cambiando la paleta de la ropa y el pelo del heroe."""
from PIL import Image
import os

BASE = os.path.join(os.path.dirname(__file__), "..", "game", "assets")
hero = Image.open(os.path.join(BASE, "hero_sheet.png")).convert("RGBA")

# colores de la hoja del heroe: ropa verde y pelo castano
TUNIC = [(63, 143, 90), (45, 107, 66), (88, 173, 114)]
HAIR = [(107, 62, 38), (78, 44, 26), (90, 58, 34), (63, 40, 23)]

VARIANTS = {
    "villager_blue": {"t": [(86, 118, 186), (58, 84, 144), (120, 154, 216)], "h": [(44, 38, 44), (30, 26, 32), (66, 56, 60), (22, 18, 24)]},
    "villager_red": {"t": [(188, 86, 62), (140, 58, 42), (218, 120, 92)], "h": [(206, 166, 88), (158, 122, 58), (228, 194, 118), (120, 92, 44)]},
    "villager_purple": {"t": [(140, 112, 168), (100, 78, 128), (170, 144, 196)], "h": [(196, 198, 204), (146, 148, 160), (222, 224, 230), (110, 112, 126)]},
    "villager_cream": {"t": [(228, 216, 192), (178, 164, 142), (246, 240, 224)], "h": [(178, 104, 58), (130, 74, 42), (204, 130, 80), (100, 56, 32)]},
    "villager_gray": {"t": [(96, 96, 108), (64, 64, 76), (128, 128, 140)], "h": [(56, 48, 42), (38, 32, 28), (78, 66, 56), (28, 24, 20)]},
}

def remap(sheet, t_pal, h_pal):
    out = Image.new("RGBA", sheet.size)
    src = sheet.load()
    dst = out.load()
    tmap = dict(zip(TUNIC, t_pal))
    hmap = dict(zip(HAIR, h_pal))
    for y in range(sheet.size[1]):
        for x in range(sheet.size[0]):
            p = src[x, y]
            rgb = p[:3]
            if p[3] > 0 and rgb in tmap:
                dst[x, y] = tmap[rgb] + (p[3],)
            elif p[3] > 0 and rgb in hmap:
                dst[x, y] = hmap[rgb] + (p[3],)
            else:
                dst[x, y] = p
    return out

for name, pal in VARIANTS.items():
    remap(hero, pal["t"], pal["h"]).save(os.path.join(BASE, name + ".png"))
print("aldeanos:", list(VARIANTS))
