"""Genera texturas pixel-art 64x64 para el mapa (suelo, paredes, tejados, madera...)."""
from PIL import Image, ImageDraw
import random, os

OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "tex")
os.makedirs(OUT, exist_ok=True)
S = 64

def img(color):
    return Image.new("RGB", (S, S), color)

def px(d, x, y, color, w=1, h=1):
    for yy in range(h):
        for xx in range(w):
            d.point(((x + xx) % S, (y + yy) % S), fill=color)

def speckle(d, rng, colors, count):
    for _ in range(count):
        px(d, rng.randrange(S), rng.randrange(S), rng.choice(colors))

def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))

def cobble():
    rng = random.Random(11)
    im = img((92, 82, 68))
    d = ImageDraw.Draw(im)
    y = 0
    row = 0
    while y < S:
        h = rng.choice([10, 11, 12, 13])
        x = -rng.randrange(6, 16) if row % 2 else 0
        while x < S:
            w = rng.randrange(13, 21)
            base = rng.choice([(172, 156, 134), (184, 168, 144), (154, 142, 124), (196, 178, 152), (164, 148, 128)])
            for yy in range(1, h - 1):
                for xx in range(1, w - 1):
                    col = base
                    if yy == 1 or xx == 1:
                        col = tuple(min(255, c + 22) for c in base)
                    elif yy == h - 2 or xx == w - 2:
                        col = tuple(max(0, c - 28) for c in base)
                    if rng.random() < 0.08:
                        col = tuple(max(0, c - 14) for c in base)
                    d.point(((x + xx) % S, (y + yy) % S), fill=col)
            x += w
        y += h
        row += 1
    speckle(d, rng, [(110, 100, 80), (210, 196, 170), (86, 112, 70)], 40)
    save(im, "cobble")

def dirt():
    rng = random.Random(23)
    im = img((148, 114, 76))
    d = ImageDraw.Draw(im)
    for _ in range(26):
        cx, cy = rng.randrange(S), rng.randrange(S)
        r = rng.randrange(4, 11)
        col = rng.choice([(134, 102, 68), (160, 126, 86), (142, 110, 72)])
        for yy in range(-r, r):
            for xx in range(-r, r):
                if xx * xx + yy * yy <= r * r and rng.random() < 0.7:
                    px(d, cx + xx, cy + yy, col)
    speckle(d, rng, [(112, 86, 58), (176, 142, 98), (92, 70, 48), (196, 172, 128)], 420)
    for _ in range(14):
        cx, cy = rng.randrange(S), rng.randrange(S)
        w = rng.randrange(2, 5)
        col = rng.choice([(168, 160, 146), (140, 132, 120), (190, 180, 164)])
        for yy in range(w):
            for xx in range(w + rng.randrange(0, 2)):
                px(d, cx + xx, cy + yy, col)
        px(d, cx, cy + w, (98, 80, 58), w, 1)
    save(im, "dirt")

def grass():
    rng = random.Random(37)
    im = img((82, 128, 58))
    d = ImageDraw.Draw(im)
    for _ in range(40):
        cx, cy = rng.randrange(S), rng.randrange(S)
        r = rng.randrange(4, 10)
        col = rng.choice([(72, 116, 52), (94, 140, 64), (76, 122, 54)])
        for yy in range(-r, r):
            for xx in range(-r, r):
                if xx * xx + yy * yy <= r * r and rng.random() < 0.65:
                    px(d, cx + xx, cy + yy, col)
    for _ in range(520):
        x, y = rng.randrange(S), rng.randrange(S)
        col = rng.choice([(112, 160, 74), (60, 100, 46), (126, 172, 84), (48, 88, 40)])
        px(d, x, y, col)
        px(d, x, (y - 1) % S, col)
        if rng.random() < 0.4:
            px(d, (x + 1) % S, (y - 2) % S, col)
    speckle(d, rng, [(228, 210, 120), (240, 236, 210), (214, 148, 170)], 12)
    save(im, "grass")

def plaster():
    rng = random.Random(41)
    im = img((238, 230, 214))
    d = ImageDraw.Draw(im)
    for _ in range(30):
        cx, cy = rng.randrange(S), rng.randrange(S)
        r = rng.randrange(4, 12)
        col = rng.choice([(230, 220, 202), (244, 236, 222), (224, 214, 196)])
        for yy in range(-r, r):
            for xx in range(-r, r):
                if xx * xx + yy * yy <= r * r and rng.random() < 0.6:
                    px(d, cx + xx, cy + yy, col)
    speckle(d, rng, [(216, 204, 184), (248, 242, 230), (204, 192, 172)], 180)
    # grietas y manchas suaves
    for _ in range(3):
        x, y = rng.randrange(S), rng.randrange(S)
        for _ in range(rng.randrange(6, 14)):
            px(d, x, y, (184, 172, 152))
            x += rng.choice([-1, 0, 1, 1])
            y += 1
    for _ in range(5):
        x, y = rng.randrange(S), rng.randrange(S)
        px(d, x, y, (198, 186, 166), rng.randrange(2, 4), rng.randrange(2, 4))
    save(im, "plaster")

def roof():
    rng = random.Random(53)
    im = img((128, 56, 40))
    d = ImageDraw.Draw(im)
    row_h = 12
    tw = 12
    for ry in range(-row_h, S + row_h, row_h):
        off = (tw // 2) if ((ry // row_h) % 2) else 0
        for tx in range(-tw, S + tw, tw):
            x0 = tx + off
            base = rng.choice([(178, 86, 58), (190, 98, 66), (164, 78, 52), (200, 108, 74), (172, 82, 56)])
            for yy in range(row_h - 1):
                for xx in range(tw - 1):
                    t = yy / (row_h - 1)
                    col = tuple(max(0, min(255, int(c + (1 - t) * 26 - t * 24))) for c in base)
                    if xx == 0 or yy == 0:
                        col = tuple(min(255, c + 30) for c in base)
                    if yy == row_h - 2:
                        col = (92, 42, 32)
                    px(d, x0 + xx, ry + yy, col)
            # brillo de teja
            for xx in range(2, 5):
                px(d, x0 + xx, ry + 2, tuple(min(255, c + 42) for c in base))
                px(d, x0 + xx + 1, ry + 3, tuple(min(255, c + 26) for c in base))
    speckle(d, rng, [(110, 50, 36), (214, 130, 92), (98, 110, 70)], 60)
    save(im, "roof")

def wood():
    rng = random.Random(61)
    im = img((74, 46, 28))
    d = ImageDraw.Draw(im)
    pw = 16
    for p in range(4):
        base = rng.choice([(134, 90, 54), (124, 82, 48), (146, 100, 60), (118, 78, 46)])
        x0 = p * pw
        for yy in range(S):
            for xx in range(1, pw - 1):
                col = base
                if rng.random() < 0.12:
                    col = tuple(max(0, c - 18) for c in base)
                px(d, x0 + xx, yy, col)
        for _ in range(5):
            gx = x0 + rng.randrange(2, pw - 2)
            for yy in range(S):
                if rng.random() < 0.7:
                    px(d, gx, yy, tuple(max(0, c - 32) for c in base))
        for _ in range(8):
            gx = x0 + rng.randrange(2, pw - 2)
            gy = rng.randrange(S)
            px(d, gx, gy, tuple(min(255, c + 24) for c in base), 1, 3)
        # nudos
        if rng.random() < 0.6:
            kx, ky = x0 + rng.randrange(4, pw - 4), rng.randrange(S)
            for xx in range(3):
                for yy in range(4):
                    px(d, kx + xx - 1, ky + yy - 2, tuple(max(0, c - 40) for c in base))
    save(im, "wood")

def bark():
    rng = random.Random(67)
    im = img((92, 62, 40))
    d = ImageDraw.Draw(im)
    for x in range(S):
        col = rng.choice([(84, 56, 36), (100, 68, 44), (76, 50, 32)])
        for y in range(S):
            if rng.random() < 0.55:
                px(d, x, y, col)
    for _ in range(26):
        x = rng.randrange(S)
        y = rng.randrange(S)
        ln = rng.randrange(6, 20)
        col = rng.choice([(58, 38, 24), (120, 84, 54), (52, 34, 22)])
        for i in range(ln):
            px(d, x + (1 if rng.random() < 0.3 else 0), (y + i) % S, col)
    save(im, "bark")

def needles():
    rng = random.Random(71)
    im = img((36, 78, 48))
    d = ImageDraw.Draw(im)
    for _ in range(60):
        cx, cy = rng.randrange(S), rng.randrange(S)
        r = rng.randrange(3, 8)
        col = rng.choice([(30, 68, 42), (44, 90, 56), (52, 104, 64), (26, 60, 38)])
        for yy in range(-r, r):
            for xx in range(-r, r):
                if xx * xx + yy * yy <= r * r and rng.random() < 0.7:
                    px(d, cx + xx, cy + yy, col)
    for _ in range(300):
        x, y = rng.randrange(S), rng.randrange(S)
        col = rng.choice([(70, 126, 76), (54, 104, 64), (28, 62, 38)])
        px(d, x, y, col)
        px(d, (x + 1) % S, (y - 1) % S, col)
    save(im, "needles")

def rock():
    rng = random.Random(83)
    im = img((120, 118, 112))
    d = ImageDraw.Draw(im)
    for _ in range(34):
        cx, cy = rng.randrange(S), rng.randrange(S)
        r = rng.randrange(5, 14)
        col = rng.choice([(108, 106, 100), (134, 130, 122), (102, 100, 96), (146, 142, 132)])
        for yy in range(-r, r):
            for xx in range(-r, r):
                if xx * xx + yy * yy <= r * r and rng.random() < 0.55:
                    px(d, cx + xx, cy + yy, col)
    for _ in range(12):
        x, y = rng.randrange(S), rng.randrange(S)
        for _ in range(rng.randrange(4, 10)):
            px(d, x, y, (74, 72, 68))
            x += rng.choice([-1, 1])
            y += rng.choice([-1, 1])
    speckle(d, rng, [(90, 110, 76), (160, 156, 146)], 40)
    save(im, "rock")

def stone():
    rng = random.Random(97)
    im = img((94, 88, 78))
    d = ImageDraw.Draw(im)
    y = 0
    row = 0
    while y < S:
        h = 14 if row % 2 == 0 else 12
        x = -8 if row % 2 else 0
        while x < S:
            w = rng.choice([18, 20, 22, 24])
            base = rng.choice([(166, 158, 142), (176, 166, 148), (152, 146, 132), (186, 176, 158)])
            for yy in range(1, h - 1):
                for xx in range(1, w - 1):
                    col = base
                    if yy == 1 or xx == 1:
                        col = tuple(min(255, c + 18) for c in base)
                    elif yy == h - 2 or xx == w - 2:
                        col = tuple(max(0, c - 24) for c in base)
                    if rng.random() < 0.1:
                        col = tuple(max(0, c - 12) for c in base)
                    d.point(((x + xx) % S, (y + yy) % S), fill=col)
            x += w
        y += h
        row += 1
    speckle(d, rng, [(104, 98, 84), (198, 188, 170), (94, 108, 72)], 50)
    save(im, "stone")

def slate():
    rng = random.Random(59)
    im = img((66, 74, 86))
    d = ImageDraw.Draw(im)
    row_h = 12
    tw = 12
    for ry in range(-row_h, S + row_h, row_h):
        off = (tw // 2) if ((ry // row_h) % 2) else 0
        for tx in range(-tw, S + tw, tw):
            x0 = tx + off
            base = rng.choice([(104, 116, 130), (116, 128, 142), (94, 104, 118), (124, 134, 146)])
            for yy in range(row_h - 1):
                for xx in range(tw - 1):
                    t = yy / (row_h - 1)
                    col = tuple(max(0, min(255, int(c + (1 - t) * 22 - t * 20))) for c in base)
                    if xx == 0 or yy == 0:
                        col = tuple(min(255, c + 26) for c in base)
                    if yy == row_h - 2:
                        col = (54, 62, 74)
                    px(d, x0 + xx, ry + yy, col)
            for xx in range(2, 5):
                px(d, x0 + xx, ry + 2, tuple(min(255, c + 34) for c in base))
    speckle(d, rng, [(72, 80, 92), (146, 154, 164), (84, 104, 78)], 50)
    save(im, "slate")

def snow_variant(base_name, out_name, coverage, seed):
    rng = random.Random(seed)
    src = Image.open(os.path.join(OUT, base_name + ".png")).convert("RGB")
    out = Image.new("RGB", (S, S))
    sp = src.load()
    op = out.load()
    blobs = []
    for _ in range(26):
        blobs.append((rng.randrange(S), rng.randrange(S), rng.randrange(4, 11), rng.uniform(0.25, 0.85)))
    for y in range(S):
        for x in range(S):
            r, g, b = sp[x, y]
            lum = (r + g + b) / 765.0
            cover = coverage * 0.55
            for (bx, by, br, strength) in blobs:
                dx = min(abs(x - bx), S - abs(x - bx))
                dy = min(abs(y - by), S - abs(y - by))
                if dx * dx + dy * dy < br * br:
                    cover = max(cover, coverage * strength)
            # las juntas y sombras (pixeles oscuros) guardan menos nieve
            k = cover + (lum - 0.5) * 0.45 + rng.uniform(-0.12, 0.12)
            k = max(0.0, min(1.0, k))
            s = 168 + lum * 78
            snow = (min(255, int(s)), min(255, int(s + 5)), min(255, int(s + 14)))
            op[x, y] = (
                int(r + (snow[0] - r) * k),
                int(g + (snow[1] - g) * k),
                int(b + (snow[2] - b) * k),
            )
    for _ in range(70):
        op[rng.randrange(S), rng.randrange(S)] = (250, 252, 255)
    out.save(os.path.join(OUT, out_name + ".png"))

for fn in [cobble, dirt, grass, plaster, roof, slate, wood, bark, needles, rock, stone]:
    fn()
snow_variant("grass", "grass_snow", 0.92, 101)
snow_variant("cobble", "cobble_snow", 0.8, 102)
snow_variant("dirt", "dirt_snow", 0.9, 103)
snow_variant("stone", "stone_snow", 0.82, 104)
print("texturas:", sorted(os.listdir(OUT)))
