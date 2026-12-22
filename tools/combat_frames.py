"""Añade columnas de ataque (14-17) y golpe (18-19) a las hojas de criaturas de 14 columnas.

Las poses se derivan del fotograma de reposo (columna 0) de cada fila: el ataque
anticipa hacia atrás, embiste hacia delante y se recupera; el golpe retrocede encogido.
La dirección "adelante" depende de la fila (S, SE, E, NE, N, NW, W, SW).
Las hojas pasan de 14 a 20 columnas (448 -> 640 px de ancho).

Uso: python tools/combat_frames.py game/assets/lobo_sheet.png ...
También lo usa make_monsters.build_sheet() al regenerar las hojas.
"""
from PIL import Image

COLS_BASE = 14
ATTACK_COLS = 4
HURT_COLS = 2
# adelante (x, y) en pantalla para cada fila: S, SE, E, NE, N, NW, W, SW
FWD = [(0.0, 1.0), (0.707, 0.707), (1.0, 0.0), (0.707, -0.707), (0.0, -1.0), (-0.707, -0.707), (-1.0, 0.0), (-0.707, 0.707)]
# (escala, avance en px, desplazamiento vertical extra en px)
ATTACK_POSES = [(1.0, -1.0, -1.0), (1.02, 1.5, 0.0), (1.05, 3.0, 0.0), (1.01, 1.0, 0.0)]
HURT_POSES = [(0.96, -2.2, 0.5), (0.98, -1.0, 0.0)]


def _pose_cell(src, size, pose, fwd):
    scale, adv, dy = pose
    dx = fwd[0] * adv
    dyy = fwd[1] * adv + dy
    cx = cy = size / 2.0
    a = 1.0 / scale
    c = cx - (cx + dx) / scale
    f = cy - (cy + dyy) / scale
    return src.transform((size, size), Image.Transform.AFFINE, (a, 0.0, c, 0.0, a, f), resample=Image.Resampling.NEAREST)


def add_combat_columns(img, size=32):
    """Devuelve la hoja con 4 columnas de ataque y 2 de golpe al final (20 columnas en total)."""
    if img.width != COLS_BASE * size:
        return img
    rows = img.height // size
    out = Image.new("RGBA", ((COLS_BASE + ATTACK_COLS + HURT_COLS) * size, rows * size), (0, 0, 0, 0))
    out.paste(img, (0, 0))
    for row in range(rows):
        src = img.crop((0, row * size, size, (row + 1) * size))
        fwd = FWD[row % len(FWD)]
        col = COLS_BASE
        for pose in ATTACK_POSES:
            out.paste(_pose_cell(src, size, pose, fwd), (col * size, row * size))
            col += 1
        for pose in HURT_POSES:
            out.paste(_pose_cell(src, size, pose, fwd), (col * size, row * size))
            col += 1
    return out


def main():
    import sys
    for path in sys.argv[1:]:
        img = Image.open(path).convert("RGBA")
        out = add_combat_columns(img, 32)
        if out is not img:
            out.save(path)
            print(path, out.size)
        else:
            print(path, "sin cambios (no tiene 14 columnas o ya se procesó)", img.size)


if __name__ == "__main__":
    main()
