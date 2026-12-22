"""Añade 4 columnas de animación de muerte (10 -> 14 columnas) a las hojas de 8 direcciones.

Las columnas 10..13 se derivan del fotograma de reposo (columna 0) de cada fila:
el personaje se inclina, cae hacia un lado y queda tendido en el suelo.
Se aplica la misma transformación a todas las capas (cuerpo, ropa, pelo, equipo,
montura, jinete) y a las criaturas para que sigan alineadas al apilarlas.
"""
import math
from PIL import Image

COLS_BASE = 10
DEATH_COLS = 4
FADE = (0.95, 0.88, 0.80, 0.74)


def _poses(size):
    # (ángulo en grados, escala, desplazamiento x, desplazamiento y) por fotograma
    if size <= 32:
        return [(16, 0.97, 1.0, 1.5), (40, 0.93, 2.0, 4.0), (70, 0.89, 2.5, 7.0), (86, 0.86, 3.0, 7.5)]
    return [(16, 0.94, 1.5, 1.5), (40, 0.88, 2.5, 3.0), (70, 0.82, 2.0, 4.5), (86, 0.78, 2.0, 5.0)]


def _fall_cell(src, size, pose, ccw):
    angle, scale, tx, ty = pose
    th = math.radians(-angle if ccw else angle)
    cs, sn = math.cos(th), math.sin(th)
    a, b = cs / scale, sn / scale
    d, e = -sn / scale, cs / scale
    ox, oy = size / 2.0 + (-tx if ccw else tx), size / 2.0 + ty
    c = size / 2.0 - a * ox - b * oy
    f = size / 2.0 - d * ox - e * oy
    return src.transform((size, size), Image.Transform.AFFINE, (a, b, c, d, e, f), resample=Image.Resampling.NEAREST)


def _tint(cell, factor):
    out = cell.copy()
    px = out.load()
    w, h = out.size
    for y in range(h):
        for x in range(w):
            r, g, b, al = px[x, y]
            if al:
                gray = int(0.30 * r + 0.59 * g + 0.11 * b)
                r2 = int((0.82 * r + 0.18 * gray) * factor)
                g2 = int((0.82 * g + 0.18 * gray) * factor)
                b2 = int((0.82 * b + 0.18 * gray) * factor)
                px[x, y] = (min(255, r2), min(255, g2), min(255, b2), al)
    return out


def add_death_columns(img, size):
    """Devuelve una hoja nueva de 14 columnas (10 de animaciones + 4 de muerte)."""
    if img.width != COLS_BASE * size:
        return img
    rows = img.height // size
    out = Image.new("RGBA", ((COLS_BASE + DEATH_COLS) * size, rows * size), (0, 0, 0, 0))
    out.paste(img, (0, 0))
    poses = _poses(size)
    for row in range(rows):
        src = img.crop((0, row * size, size, (row + 1) * size))
        ccw = row >= 4  # N, NW, W, SW caen hacia el otro lado
        for f, pose in enumerate(poses):
            cell = _tint(_fall_cell(src, size, pose, ccw), FADE[f])
            out.paste(cell, ((COLS_BASE + f) * size, row * size))
    return out
