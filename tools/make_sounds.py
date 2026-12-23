"""Genera los efectos de sonido (WAV mono, 16 bits, 22050 Hz) en game/assets/sfx/.

Sonidos sintetizados con la biblioteca estándar de Python (sin dependencias externas).
Tras ejecutar: importar con tools/Godot_v4.8-stable_win64_console.exe --headless --import --path game
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT_DIR = "game/assets/sfx"


def clamp(v):
    return max(-1.0, min(1.0, v))


class Noise:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.lp = 0.0

    def next(self, cutoff=0.5):
        raw = self.rng.uniform(-1.0, 1.0)
        self.lp += (raw - self.lp) * cutoff
        return self.lp


def sine(cyc):
    return math.sin(2.0 * math.pi * cyc)


def saw(cyc):
    return 2.0 * (cyc % 1.0) - 1.0


def square(cyc):
    return 1.0 if (cyc % 1.0) < 0.5 else -1.0


def tone_sweep(dur, f0, f1, amp=0.6, decay=10.0, attack=0.005, wave_fn=sine, noise_mix=0.0, seed=0, vib=0.0, vib_hz=28.0):
    nz = Noise(seed)
    n = int(RATE * dur)
    dt = 1.0 / RATE
    cyc = 0.0
    out = []
    for i in range(n):
        t = i * dt
        fr = f0 * ((f1 / f0) ** (t / dur)) * (1.0 + vib * math.sin(2.0 * math.pi * vib_hz * t))
        cyc += fr * dt
        env = min(1.0, t / attack) * math.exp(-decay * t)
        rel = min(1.0, max(0.0, (dur - t) / 0.025))
        v = wave_fn(cyc) * (1.0 - noise_mix) + nz.next(0.35) * noise_mix
        out.append(clamp(v * env * rel * amp))
    return out


def noise_burst(dur, amp=0.5, decay=20.0, cutoff=0.35, seed=0, attack=0.004):
    nz = Noise(seed)
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / attack) * math.exp(-decay * t) * min(1.0, max(0.0, (dur - t) / 0.02))
        out.append(clamp(nz.next(cutoff) * env * amp))
    return out


def mix(*tracks):
    out = []
    for tr in tracks:
        for i, v in enumerate(tr):
            if i >= len(out):
                out.append(0.0)
            out[i] += v
    return [clamp(v) for v in out]


def at(track, offset):
    return [0.0] * int(RATE * offset) + list(track)


def write_wav(name, samples):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(clamp(s) * 32767)) for s in samples))
    return path


def make_swing():
    # silbido de tajo: ruido filtrado con envolvente en campana
    nz = Noise(1)
    dur = 0.20
    out = []
    for i in range(int(RATE * dur)):
        t = i / RATE
        x = t / dur
        cut = 0.06 + 0.55 * math.sin(math.pi * x)
        v = nz.next(cut) * (math.sin(math.pi * x) ** 1.4) * 0.6
        out.append(clamp(v))
    return out


def make_hit():
    body = tone_sweep(0.20, 170.0, 65.0, amp=0.75, decay=17.0, wave_fn=sine)
    crunch = noise_burst(0.20, amp=0.65, decay=32.0, cutoff=0.45, seed=3)
    return mix(body, crunch)


def make_creature_hurt():
    return tone_sweep(0.20, 245.0, 135.0, amp=0.5, decay=8.0, wave_fn=saw, noise_mix=0.22, seed=4, vib=0.06)


def make_creature_death():
    growl = tone_sweep(0.52, 195.0, 62.0, amp=0.55, decay=4.2, wave_fn=saw, noise_mix=0.28, seed=5, vib=0.08, vib_hz=22.0)
    thud = noise_burst(0.30, amp=0.35, decay=14.0, cutoff=0.16, seed=7)
    return mix(growl, at(thud, 0.20))


def make_creature_attack():
    return tone_sweep(0.22, 155.0, 98.0, amp=0.5, decay=9.0, wave_fn=saw, noise_mix=0.35, seed=6, vib=0.05)


def make_player_hurt():
    thud = tone_sweep(0.24, 200.0, 95.0, amp=0.7, decay=12.0, wave_fn=sine)
    noise = noise_burst(0.16, amp=0.4, decay=30.0, cutoff=0.3, seed=8)
    return mix(thud, noise)


def make_player_death():
    fall = tone_sweep(0.70, 330.0, 80.0, amp=0.6, decay=3.6, wave_fn=sine)
    thud = noise_burst(0.30, amp=0.45, decay=12.0, cutoff=0.18, seed=9)
    low = tone_sweep(0.45, 110.0, 55.0, amp=0.4, decay=5.0, wave_fn=sine)
    return mix(fall, at(thud, 0.36), at(low, 0.30))


def make_respawn():
    notes = [392.0, 523.25, 659.25, 783.99]
    tracks = []
    for i, f in enumerate(notes):
        tr = tone_sweep(0.34, f, f, amp=0.32, decay=7.5, attack=0.008, wave_fn=sine)
        tracks.append(at(tr, i * 0.09))
    return mix(*tracks)


def make_pickup():
    pop = tone_sweep(0.11, 480.0, 900.0, amp=0.55, decay=17.0, attack=0.003, wave_fn=sine)
    click = noise_burst(0.04, amp=0.25, decay=40.0, cutoff=0.6, seed=10)
    return mix(pop, click)


def make_aureus():
    clink = mix(
        tone_sweep(0.16, 1318.5, 1318.5, amp=0.30, decay=24.0, attack=0.002, wave_fn=sine),
        tone_sweep(0.16, 1760.0, 1760.0, amp=0.22, decay=28.0, attack=0.002, wave_fn=sine),
    )
    clink2 = mix(
        tone_sweep(0.14, 1568.0, 1568.0, amp=0.22, decay=28.0, attack=0.002, wave_fn=sine),
        tone_sweep(0.14, 2093.0, 2093.0, amp=0.14, decay=30.0, attack=0.002, wave_fn=sine),
    )
    return mix(clink, at(clink2, 0.055))


def make_loot_open():
    rustle = noise_burst(0.16, amp=0.35, decay=16.0, cutoff=0.14, seed=11, attack=0.02)
    tap = tone_sweep(0.12, 190.0, 120.0, amp=0.32, decay=18.0, attack=0.003, wave_fn=sine)
    return mix(rustle, tap)


def make_take_all():
    freqs = [523.25, 659.25, 783.99]
    tracks = []
    for i, f in enumerate(freqs):
        tr = tone_sweep(0.12, f, f * 1.12, amp=0.42, decay=15.0, attack=0.003, wave_fn=sine)
        tracks.append(at(tr, i * 0.065))
    return mix(*tracks)


def make_error():
    buzz = tone_sweep(0.09, 150.0, 120.0, amp=0.34, decay=5.0, attack=0.003, wave_fn=square)
    return mix(buzz, at(buzz, 0.11))


def make_click():
    # clic breve de interfaz (Fase B)
    tick = tone_sweep(0.05, 920.0, 760.0, amp=0.30, decay=42.0, attack=0.002, wave_fn=sine)
    tap = noise_burst(0.025, amp=0.16, decay=70.0, cutoff=0.65, seed=21, attack=0.001)
    return mix(tick, tap)


def make_confirm():
    # confirmar: dos notas ascendentes suaves (Fase B)
    a = tone_sweep(0.14, 523.25, 523.25, amp=0.26, decay=10.0, attack=0.004, wave_fn=sine)
    b = tone_sweep(0.22, 783.99, 783.99, amp=0.24, decay=9.0, attack=0.004, wave_fn=sine)
    return mix(a, at(b, 0.09))


def make_back():
    # volver: dos notas descendentes suaves (Fase B)
    a = tone_sweep(0.13, 440.0, 392.0, amp=0.22, decay=12.0, attack=0.004, wave_fn=sine)
    b = tone_sweep(0.18, 329.63, 293.66, amp=0.20, decay=11.0, attack=0.004, wave_fn=sine)
    return mix(a, at(b, 0.07))


def make_audio_test_music():
    # acorde breve de prueba para el deslizador de musica (Fase A)
    notes = [(261.63, 0.0), (329.63, 0.05), (392.0, 0.10)]
    tracks = []
    for f, off in notes:
        tr = tone_sweep(0.85, f, f, amp=0.22, decay=3.2, attack=0.02, wave_fn=sine)
        tracks.append(at(tr, off))
    return mix(*tracks)


def make_audio_test_ambience():
    # brisa suave de prueba para el deslizador de ambiente (Fase A)
    nz = Noise(31)
    dur = 1.2
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = math.sin(math.pi * min(1.0, t / dur)) ** 0.8
        cutoff = 0.06 + 0.05 * math.sin(2.0 * math.pi * 0.7 * t)
        out.append(clamp(nz.next(cutoff) * env * 2.4))
    return out


def _make_step_grass(i):
    # paso en hierba: roce suave de hojas y golpe bajo
    seed = 700 + i * 13
    dur = 0.13 + 0.01 * (i % 3)
    swish = noise_burst(dur, amp=0.34, decay=26.0 + i * 1.3, cutoff=0.11 + 0.015 * i, seed=seed, attack=0.006)
    crunch = noise_burst(0.06, amp=0.20, decay=55.0, cutoff=0.32, seed=seed + 3, attack=0.002)
    thud = tone_sweep(0.09, 118.0 - i * 2.0, 62.0, amp=0.16, decay=32.0, attack=0.004, wave_fn=sine, noise_mix=0.15, seed=seed + 1)
    return mix(swish, at(crunch, 0.006), thud)


def _make_step_dirt(i):
    # paso en tierra: golpe sordo y granos
    seed = 760 + i * 17
    thud = tone_sweep(0.11, 100.0 - i * 2.5, 55.0, amp=0.40, decay=30.0 + i, attack=0.004, wave_fn=sine, noise_mix=0.35, seed=seed)
    grit = noise_burst(0.12, amp=0.34, decay=34.0 + i * 2.0, cutoff=0.16 + 0.012 * i, seed=seed + 2, attack=0.004)
    crunch = noise_burst(0.05, amp=0.18, decay=60.0, cutoff=0.40, seed=seed + 5, attack=0.002)
    return mix(thud, at(grit, 0.008), at(crunch, 0.012))


def _make_step_stone(i):
    # paso en piedra: chasquido seco y toque hueco
    seed = 810 + i * 19
    click = noise_burst(0.045, amp=0.42, decay=75.0, cutoff=0.62 + 0.04 * (i % 3), seed=seed, attack=0.001)
    knock = tone_sweep(0.085, 210.0 - i * 6.0, 120.0, amp=0.36, decay=40.0, attack=0.002, wave_fn=sine, noise_mix=0.10, seed=seed + 1)
    tick = tone_sweep(0.04, 980.0 + i * 35.0, 760.0, amp=0.16, decay=60.0, attack=0.001, wave_fn=sine)
    return mix(click, knock, at(tick, 0.004))


def _make_step_wood(i):
    # paso en madera: golpe hueco de tablón
    seed = 860 + i * 23
    knock = tone_sweep(0.12, 168.0 - i * 4.0, 112.0, amp=0.42, decay=34.0 + i, attack=0.002, wave_fn=sine, noise_mix=0.12, seed=seed)
    hollow = tone_sweep(0.14, 236.0 - i * 5.0, 180.0, amp=0.20, decay=28.0, attack=0.003, wave_fn=sine)
    tap = noise_burst(0.035, amp=0.24, decay=80.0, cutoff=0.50, seed=seed + 4, attack=0.001)
    return mix(knock, hollow, at(tap, 0.002))


def _make_step_mud(i):
    # paso en barro: chapoteo espeso y burbuja
    seed = 920 + i * 29
    squelch = noise_burst(0.17 + 0.012 * (i % 2), amp=0.36, decay=18.0 + i * 0.8, cutoff=0.09 + 0.01 * i, seed=seed, attack=0.008)
    plop = tone_sweep(0.11, 150.0 - i * 4.0, 72.0, amp=0.30, decay=26.0, attack=0.004, wave_fn=sine, noise_mix=0.24, seed=seed + 2)
    bubble = tone_sweep(0.06, 420.0 + i * 25.0, 610.0 + i * 20.0, amp=0.11, decay=45.0, attack=0.003, wave_fn=sine)
    return mix(squelch, at(plop, 0.02), at(bubble, 0.055))


def _make_step_water(i):
    # paso en agua poco profunda: salpicadura y gotas
    seed = 980 + i * 31
    splash = noise_burst(0.20 + 0.015 * (i % 3), amp=0.40, decay=20.0 + i * 0.9, cutoff=0.22 + 0.015 * i, seed=seed, attack=0.004)
    body = tone_sweep(0.12, 190.0 - i * 5.0, 96.0, amp=0.22, decay=28.0, attack=0.004, wave_fn=sine, noise_mix=0.25, seed=seed + 1)
    drops = []
    for k in range(2):
        f0 = 520.0 + i * 20.0 + k * 140.0
        tr = tone_sweep(0.055, f0, f0 * 1.45, amp=0.12, decay=48.0, attack=0.002, wave_fn=sine)
        drops.append(at(tr, 0.055 + k * 0.035))
    return mix(splash, at(body, 0.004), *drops)


def _make_step_wet(i):
    # capa mojada: roce con agua sobre suelo duro
    seed = 1100 + i * 37
    slosh = noise_burst(0.12 + 0.01 * (i % 2), amp=0.32, decay=30.0 + i, cutoff=0.20 + 0.02 * i, seed=seed, attack=0.004)
    plop = tone_sweep(0.08, 190.0 - i * 4.0, 95.0, amp=0.22, decay=36.0, attack=0.003, wave_fn=sine, noise_mix=0.25, seed=seed + 1)
    drip = tone_sweep(0.05, 620.0 + i * 30.0, 780.0 + i * 25.0, amp=0.10, decay=50.0, attack=0.002, wave_fn=sine)
    return mix(slosh, at(plop, 0.006), at(drip, 0.045))


def _make_step_puddle(i):
    # chapoteo de charco: salpicadura amplia y gotas
    seed = 1200 + i * 41
    splash = noise_burst(0.24 + 0.02 * (i % 2), amp=0.44, decay=15.0 + i * 0.7, cutoff=0.26 + 0.02 * i, seed=seed, attack=0.004)
    body = tone_sweep(0.13, 175.0 - i * 5.0, 82.0, amp=0.28, decay=25.0, attack=0.004, wave_fn=sine, noise_mix=0.30, seed=seed + 1)
    drops = []
    for k in range(3):
        f0 = 560.0 + i * 28.0 + k * 130.0
        tr = tone_sweep(0.06, f0, f0 * 1.4, amp=0.12, decay=42.0, attack=0.002, wave_fn=sine)
        drops.append(at(tr, 0.07 + k * 0.035))
    return mix(splash, at(body, 0.004), *drops)


def _make_step_hoof(i):
    # casco: golpe seco de caballo
    seed = 1300 + i * 43
    knock = tone_sweep(0.08, 190.0 - i * 7.0, 92.0, amp=0.46, decay=42.0 + i, attack=0.0015, wave_fn=sine, noise_mix=0.12, seed=seed)
    click = noise_burst(0.035, amp=0.34, decay=85.0, cutoff=0.55 + 0.04 * (i % 2), seed=seed + 2, attack=0.001)
    wood = tone_sweep(0.06, 420.0 - i * 18.0, 260.0, amp=0.16, decay=55.0, attack=0.001, wave_fn=sine)
    return mix(knock, click, at(wood, 0.004))


def _make_step_jingle(i):
    # tintineo metalico suave de equipo pesado
    seed = 1400 + i * 47
    a = tone_sweep(0.16, 2650.0 + i * 140.0, 2600.0 + i * 140.0, amp=0.16, decay=34.0 + i * 2.0, attack=0.002, wave_fn=sine)
    b = tone_sweep(0.13, 3940.0 + i * 170.0, 3900.0 + i * 170.0, amp=0.10, decay=40.0, attack=0.002, wave_fn=sine)
    c = tone_sweep(0.10, 5230.0 + i * 190.0, 5200.0 + i * 190.0, amp=0.06, decay=48.0, attack=0.001, wave_fn=sine)
    tick = noise_burst(0.03, amp=0.10, decay=80.0, cutoff=0.80, seed=seed, attack=0.001)
    return mix(a, at(b, 0.012), at(c, 0.028), tick)


SOUNDS = {
    "swing": make_swing,
    "hit": make_hit,
    "creature_hurt": make_creature_hurt,
    "creature_death": make_creature_death,
    "creature_attack": make_creature_attack,
    "player_hurt": make_player_hurt,
    "player_death": make_player_death,
    "respawn": make_respawn,
    "pickup": make_pickup,
    "aureus": make_aureus,
    "loot_open": make_loot_open,
    "take_all": make_take_all,
    "error": make_error,
    "click": make_click,
    "confirm": make_confirm,
    "back": make_back,
    "audio_test_music": make_audio_test_music,
    "audio_test_ambience": make_audio_test_ambience,
}

# ==================== Fase D: efectos del personaje ====================
# Efectos que no tienen recurso propio: WAV sintetizados en
# game/assets/sfx/<cue>.wav (22050 Hz, mono, 16 bits). game/sfx_cues.gd los
# resuelve por el nombre de la cue; si falta uno admite <cue>_marcador.wav.

def _cue_attack_staff():
    # baston arcano: silbido magico ascendente + brillo
    whoosh = noise_burst(0.24, amp=0.32, decay=16.0, cutoff=0.20, seed=2001, attack=0.02)
    shimmer = mix(
        tone_sweep(0.24, 620.0, 1480.0, amp=0.20, decay=9.0, attack=0.01, wave_fn=sine, vib=0.03, vib_hz=22.0),
        tone_sweep(0.18, 930.0, 2100.0, amp=0.11, decay=12.0, attack=0.01, wave_fn=sine),
    )
    return mix(whoosh, shimmer)


def _cue_attack_maul():
    # mazo: silbido grave y golpe contundente
    whoosh = noise_burst(0.22, amp=0.34, decay=15.0, cutoff=0.07, seed=2002, attack=0.03)
    thump = tone_sweep(0.20, 140.0, 52.0, amp=0.52, decay=14.0, attack=0.004, wave_fn=sine, noise_mix=0.25, seed=2003)
    return mix(whoosh, at(thump, 0.05))


def _cue_impact_magic():
    # impacto magico: chispa aguda y cuerpo grave
    pop = tone_sweep(0.16, 210.0, 70.0, amp=0.42, decay=18.0, attack=0.002, wave_fn=sine, noise_mix=0.20, seed=2010)
    spark = mix(
        tone_sweep(0.18, 1240.0, 1980.0, amp=0.20, decay=16.0, attack=0.002, wave_fn=sine),
        tone_sweep(0.14, 1560.0, 880.0, amp=0.14, decay=20.0, attack=0.002, wave_fn=sine),
    )
    hiss = noise_burst(0.10, amp=0.20, decay=36.0, cutoff=0.50, seed=2011, attack=0.002)
    return mix(pop, spark, at(hiss, 0.01))


def _cue_equip():
    # equipar: roce de cuero y pequeno clic metalico
    rustle = noise_burst(0.10, amp=0.20, decay=30.0, cutoff=0.22, seed=2020, attack=0.01)
    tick = tone_sweep(0.07, 780.0, 560.0, amp=0.18, decay=46.0, attack=0.002, wave_fn=sine)
    clink = tone_sweep(0.10, 1760.0, 1740.0, amp=0.10, decay=38.0, attack=0.002, wave_fn=sine)
    return mix(rustle, at(tick, 0.02), at(clink, 0.035))


def _cue_save():
    # guardar: dos notas suaves ascendentes
    a = tone_sweep(0.16, 659.25, 659.25, amp=0.20, decay=12.0, attack=0.004, wave_fn=sine)
    b = tone_sweep(0.24, 987.77, 987.77, amp=0.18, decay=10.0, attack=0.004, wave_fn=sine)
    return mix(a, at(b, 0.08))


def _cue_coins_spend():
    # pagar: dos tintineos descendentes
    a = mix(
        tone_sweep(0.09, 1760.0, 1720.0, amp=0.22, decay=36.0, attack=0.002, wave_fn=sine),
        tone_sweep(0.09, 2349.0, 2300.0, amp=0.12, decay=40.0, attack=0.002, wave_fn=sine),
    )
    b = mix(
        tone_sweep(0.09, 1480.0, 1450.0, amp=0.20, decay=38.0, attack=0.002, wave_fn=sine),
        tone_sweep(0.09, 1975.0, 1930.0, amp=0.10, decay=42.0, attack=0.002, wave_fn=sine),
    )
    return mix(a, at(b, 0.07))


def _cue_window_open():
    # abrir ventana: soplo suave ascendente
    sw = tone_sweep(0.14, 420.0, 760.0, amp=0.20, decay=14.0, attack=0.006, wave_fn=sine, noise_mix=0.15, seed=2050)
    air = noise_burst(0.12, amp=0.12, decay=24.0, cutoff=0.30, seed=2051, attack=0.02)
    return mix(sw, air)


def _cue_window_close():
    # cerrar ventana: soplo suave descendente
    sw = tone_sweep(0.14, 720.0, 360.0, amp=0.20, decay=16.0, attack=0.005, wave_fn=sine, noise_mix=0.15, seed=2052)
    air = noise_burst(0.12, amp=0.10, decay=28.0, cutoff=0.24, seed=2053, attack=0.015)
    return mix(sw, air)


def _cue_bell_tower():
    # campanario: campanada con armonicos y cola larga (2,4 s)
    partials = [(261.63, 0.22, 1.5), (523.25, 0.30, 1.8), (659.25, 0.20, 2.0), (783.99, 0.16, 2.2), (1046.50, 0.10, 2.5), (1318.51, 0.07, 2.8)]
    tracks = []
    for f, amp, decay in partials:
        tracks.append(tone_sweep(2.4, f, f, amp=amp, decay=decay, attack=0.004, wave_fn=sine))
    strike = noise_burst(0.05, amp=0.18, decay=80.0, cutoff=0.55, seed=2060, attack=0.001)
    return mix(*tracks, strike)


def _cue_growl(dur, f0, f1, amp, seed, noise_mix=0.30, vib=0.07, vib_hz=20.0, decay=3.6, attack=0.05):
    # gruñido generico: cuerpo de sierra grave con vibracion y garganta ruidosa
    body = tone_sweep(dur, f0, f1, amp=amp, decay=decay, attack=attack, wave_fn=saw, noise_mix=noise_mix, seed=seed, vib=vib, vib_hz=vib_hz)
    throat = noise_burst(dur * 0.8, amp=amp * 0.45, decay=decay * 1.8, cutoff=0.10, seed=seed + 3, attack=attack * 0.8)
    return mix(body, throat)


def _cue_growl_wolf():
    return _cue_growl(0.42, 170.0, 95.0, 0.42, 2100, vib_hz=24.0)


def _cue_growl_goblin():
    return _cue_growl(0.30, 320.0, 210.0, 0.32, 2110, vib_hz=30.0, noise_mix=0.38)


def _cue_growl_orc():
    return _cue_growl(0.50, 135.0, 72.0, 0.46, 2120, vib_hz=18.0, decay=3.2)


def _cue_growl_troll():
    return _cue_growl(0.70, 92.0, 48.0, 0.50, 2130, vib_hz=14.0, decay=2.6, attack=0.08)


def _cue_growl_boss():
    return _cue_growl(0.85, 78.0, 38.0, 0.55, 2140, vib_hz=12.0, decay=2.2, attack=0.09, noise_mix=0.38)


def _cue_growl_generic():
    return _cue_growl(0.40, 190.0, 105.0, 0.36, 2150, vib_hz=22.0)


def _cue_amber_fox():
    # Ambar (zorro): gañido corto y suave, dos notas y un soplo
    yip = tone_sweep(0.10, 620.0, 940.0, amp=0.26, decay=18.0, attack=0.006, wave_fn=sine, vib=0.02, vib_hz=30.0)
    yip2 = tone_sweep(0.09, 700.0, 1060.0, amp=0.20, decay=22.0, attack=0.006, wave_fn=sine, vib=0.02, vib_hz=32.0)
    breath = noise_burst(0.12, amp=0.08, decay=26.0, cutoff=0.40, seed=2162, attack=0.02)
    return mix(yip, at(yip2, 0.11), breath)


def _cue_attack_dagger():
    # daga: silbido agudo y corto con filo brillante
    whoosh = noise_burst(0.13, amp=0.30, decay=30.0, cutoff=0.38, seed=2201, attack=0.008)
    swish = tone_sweep(0.16, 900.0, 1900.0, amp=0.14, decay=20.0, attack=0.004, wave_fn=sine, noise_mix=0.20, seed=2202)
    glint = tone_sweep(0.10, 2600.0, 3100.0, amp=0.08, decay=42.0, attack=0.002, wave_fn=sine)
    return mix(whoosh, swish, at(glint, 0.025))


def _cue_attack_sword_iron():
    # espada de hierro: silbido medio y hoja con cuerpo
    whoosh = noise_burst(0.22, amp=0.36, decay=19.0, cutoff=0.24, seed=2210, attack=0.012)
    swish = tone_sweep(0.22, 520.0, 980.0, amp=0.16, decay=13.0, attack=0.006, wave_fn=sine, noise_mix=0.18, seed=2211)
    ring = tone_sweep(0.16, 1450.0, 1380.0, amp=0.07, decay=28.0, attack=0.004, wave_fn=sine)
    return mix(whoosh, swish, at(ring, 0.05))


def _cue_attack_spear():
    # lanza: estocada seca con silbido fino y largo
    whoosh = noise_burst(0.20, amp=0.34, decay=24.0, cutoff=0.18, seed=2220, attack=0.006)
    thrust = tone_sweep(0.20, 340.0, 760.0, amp=0.16, decay=17.0, attack=0.004, wave_fn=sine, noise_mix=0.14, seed=2221)
    tip = tone_sweep(0.10, 1800.0, 2350.0, amp=0.07, decay=40.0, attack=0.002, wave_fn=sine)
    return mix(whoosh, thrust, at(tip, 0.035))


def _cue_attack_sword_steel():
    # espada de acero: silbido limpio y brillante con anillo metalico
    whoosh = noise_burst(0.20, amp=0.32, decay=22.0, cutoff=0.30, seed=2230, attack=0.010)
    swish = tone_sweep(0.20, 660.0, 1240.0, amp=0.15, decay=15.0, attack=0.005, wave_fn=sine, noise_mix=0.14, seed=2231)
    ring = mix(
        tone_sweep(0.18, 1850.0, 1810.0, amp=0.09, decay=26.0, attack=0.003, wave_fn=sine),
        tone_sweep(0.15, 2480.0, 2440.0, amp=0.05, decay=32.0, attack=0.003, wave_fn=sine),
    )
    return mix(whoosh, swish, at(ring, 0.045))


def _cue_attack_axe():
    # hacha de guerra: silbido grave y pesado con roce de madera
    whoosh = noise_burst(0.28, amp=0.40, decay=14.0, cutoff=0.10, seed=2240, attack=0.016)
    heavy = tone_sweep(0.26, 190.0, 360.0, amp=0.20, decay=12.0, attack=0.008, wave_fn=sine, noise_mix=0.22, seed=2241)
    bite = tone_sweep(0.10, 900.0, 620.0, amp=0.08, decay=34.0, attack=0.002, wave_fn=sine)
    return mix(whoosh, heavy, at(bite, 0.10))


def _cue_impact_maul():
    # impacto de mazo: golpe contundente sordo y crujido
    thump = tone_sweep(0.24, 150.0, 48.0, amp=0.60, decay=14.0, attack=0.003, wave_fn=sine, noise_mix=0.20, seed=2250)
    crunch = noise_burst(0.18, amp=0.45, decay=34.0, cutoff=0.30, seed=2251, attack=0.002)
    knock = tone_sweep(0.12, 320.0, 150.0, amp=0.20, decay=40.0, attack=0.002, wave_fn=sine)
    return mix(thump, crunch, at(knock, 0.012))


def _cue_attack_unarmed():
    # ataque sin arma: soplo corto de puñetazo con empuje grave
    whoosh = noise_burst(0.14, amp=0.30, decay=26.0, cutoff=0.26, seed=2260, attack=0.006)
    push = tone_sweep(0.14, 420.0, 240.0, amp=0.16, decay=20.0, attack=0.004, wave_fn=sine, noise_mix=0.18, seed=2261)
    return mix(whoosh, at(push, 0.015))


def _cue_impact_generic():
    # impacto fisico generico: golpe seco de cuerpo con roce
    thump = tone_sweep(0.18, 230.0, 95.0, amp=0.46, decay=20.0, attack=0.002, wave_fn=sine, noise_mix=0.22, seed=2270)
    smack = noise_burst(0.12, amp=0.26, decay=40.0, cutoff=0.34, seed=2271, attack=0.001)
    tick = tone_sweep(0.08, 760.0, 420.0, amp=0.10, decay=48.0, attack=0.001, wave_fn=sine)
    return mix(thump, smack, at(tick, 0.006))


CUE_SOUNDS = {
    "ataque_arma": _cue_attack_unarmed,
    "ataque_daga": _cue_attack_dagger,
    "ataque_espada_hierro": _cue_attack_sword_iron,
    "ataque_lanza": _cue_attack_spear,
    "ataque_espada_acero": _cue_attack_sword_steel,
    "ataque_hacha_guerra": _cue_attack_axe,
    "impacto_mazo": _cue_impact_maul,
    "ataque_baston_arcano": _cue_attack_staff,
    "ataque_mazo": _cue_attack_maul,
    "impacto_arma": _cue_impact_generic,
    "impacto_magico": _cue_impact_magic,
    "equipar": _cue_equip,
    "guardar": _cue_save,
    "monedas_pagar": _cue_coins_spend,
    "ventana_abrir": _cue_window_open,
    "ventana_cerrar": _cue_window_close,
    "campanario": _cue_bell_tower,
    "grunido_lobo": _cue_growl_wolf,
    "grunido_goblin": _cue_growl_goblin,
    "grunido_orco": _cue_growl_orc,
    "grunido_trol": _cue_growl_troll,
    "grunido_jefe": _cue_growl_boss,
    "grunido_criatura": _cue_growl_generic,
    "grunido_ambar": _cue_amber_fox,
}


# Pasos (Fase B): 5 muestras por superficie (4-6 exigidas).
STEP_SURFACES = [
    ("hierba", _make_step_grass),
    ("tierra", _make_step_dirt),
    ("piedra", _make_step_stone),
    ("madera", _make_step_wood),
    ("barro", _make_step_mud),
    ("agua_poco_profunda", _make_step_water),
]
for _sid, _fn in STEP_SURFACES:
    for _i in range(1, 6):
        SOUNDS["step_%s_%d" % (_sid, _i)] = (lambda fn=_fn, idx=_i: fn(idx))

# Fase C: capa mojada, charcos, cascos de montura y tintineo de equipo pesado.
STEP_EXTRA = [
    ("mojado", _make_step_wet, 4),
    ("charco", _make_step_puddle, 4),
    ("casco", _make_step_hoof, 4),
    ("tintineo", _make_step_jingle, 3),
]
for _sid, _fn, _count in STEP_EXTRA:
    for _i in range(1, _count + 1):
        SOUNDS["step_%s_%d" % (_sid, _i)] = (lambda fn=_fn, idx=_i: fn(idx))


# ==================== Fases B-F: marcadores de musica, ambiente y motivos ====================
# Todo lo generado aqui es material de MARCADOR (WAV mono 16 bits 22050 Hz) para probar
# el sistema sin musica final. Los OGG finales (44,1 kHz, 2-4 min) van en las mismas
# carpetas con el nombre sin "_marcador". Ver game/audio/LEEME.md.

AUDIO_DIR = os.path.join("game", "audio")


def write_audio(subdir, name, samples):
    d = os.path.join(AUDIO_DIR, subdir)
    os.makedirs(d, exist_ok=True)
    path = os.path.join(d, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(clamp(s) * 32767)) for s in samples))
    return path


def _fade_edges(samples, ms=6.0):
    n = len(samples)
    k = min(n // 2, int(RATE * ms / 1000.0))
    for i in range(k):
        w = i / float(k)
        samples[i] *= w
        samples[n - 1 - i] *= w
    return samples


def _add(dst, src, offset):
    off = max(0, int(offset))
    end = min(len(dst), off + len(src))
    for i in range(off, end):
        dst[i] += src[i - off]


def _note(freq, dur, amp=0.25, decay=3.0, attack=0.015, wave_fn=sine, vib=0.0, vib_hz=5.0):
    n = int(RATE * dur)
    dt = 1.0 / RATE
    cyc = 0.0
    out = []
    rel0 = max(0.0, dur - 0.05)
    for i in range(n):
        t = i * dt
        fr = freq * (1.0 + vib * math.sin(2.0 * math.pi * vib_hz * t))
        cyc += fr * dt
        env = (min(1.0, t / attack) if attack > 0 else 1.0) * math.exp(-decay * t)
        if t > rel0:
            env *= max(0.0, (dur - t) / 0.05)
        out.append(wave_fn(cyc) * env * amp)
    return out


def _pad(freqs, dur, amp=0.12, attack=0.3, release=0.4):
    n = int(RATE * dur)
    dt = 1.0 / RATE
    out = [0.0] * n
    for f in freqs:
        w = 2.0 * math.pi * f * dt
        ph = 0.0
        for i in range(n):
            t = i * dt
            env = min(1.0, t / attack) if attack > 0 else 1.0
            rel_t = dur - t
            if rel_t < release:
                env *= max(0.0, rel_t / release)
            out[i] += math.sin(ph) * env * amp
            ph += w
    return out


def _kick(dur=0.20, amp=0.5):
    return tone_sweep(dur, 130.0, 42.0, amp=amp, decay=16.0, attack=0.002, wave_fn=sine)


def _snare(seed=1, amp=0.32):
    tone = tone_sweep(0.12, 190.0, 150.0, amp=amp * 0.5, decay=24.0, attack=0.002, wave_fn=sine)
    nz = noise_burst(0.12, amp=amp, decay=22.0, cutoff=0.6, seed=seed)
    return mix(tone, nz)


def _hat(seed=2, amp=0.11):
    return noise_burst(0.05, amp=amp, decay=70.0, cutoff=0.9, seed=seed, attack=0.001)


def _tom(dur=0.26, f0=150.0, f1=68.0, amp=0.42):
    return tone_sweep(dur, f0, f1, amp=amp, decay=10.0, attack=0.003, wave_fn=sine)


def marker_music(root, prog, bpm=96.0, bars=8, lead=None, pad_gain=0.15, bass_gain=0.20, lead_gain=0.16,
                 perc=None, drone=False, seed=1):
    beat = 60.0 / bpm
    bar = beat * 4.0
    lead = lead if lead is not None else [0, 1, 2, 3, 2, 1, 2, 3]
    total = []
    for b in range(bars):
        off, minor = prog[b % len(prog)]
        root_hz = root * (2.0 ** (off / 12.0))
        third = 3 if minor else 4
        if drone:
            seg = _pad([root_hz, root_hz * 0.5, root_hz * 2.0 ** (third / 12.0)], bar, amp=pad_gain, attack=0.4, release=0.5)
        else:
            seg = _pad([root_hz, root_hz * 2.0 ** (third / 12.0), root_hz * 2.0 ** (7.0 / 12.0)], bar, amp=pad_gain, attack=0.22, release=0.32)
        if bass_gain > 0.0:
            bn = _note(root_hz * 0.5, beat * 0.95, amp=bass_gain, decay=2.0, attack=0.008, wave_fn=sine)
            _add(seg, bn, 0)
            _add(seg, bn, int(beat * 2.0 * RATE))
        if lead_gain > 0.0:
            step_dur = beat * 0.5
            semis_map = [0, third, 7, 12]
            for j, deg in enumerate(lead):
                if deg is None or deg < 0:
                    continue
                f = root_hz * 2.0 * (2.0 ** (semis_map[int(deg) % 4] / 12.0))
                nt = _note(f, step_dur * 0.92, amp=lead_gain, decay=3.2, attack=0.01, wave_fn=sine)
                _add(seg, nt, int(j * step_dur * RATE))
        if perc:
            if "kick" in perc:
                for k in range(2):
                    _add(seg, _kick(0.22, 0.42), int(k * 2.0 * beat * RATE))
            if "snare" in perc:
                for k in range(2):
                    _add(seg, _snare(seed + b + k, 0.25), int((k * 2.0 + 1.0) * beat * RATE))
            if "hat" in perc:
                for k in range(8):
                    _add(seg, _hat(seed + k + b, 0.08 if k % 2 else 0.12), int(k * beat * 0.5 * RATE))
            if "tom" in perc and b == bars - 1:
                for k in range(4):
                    _add(seg, _tom(0.22, 150.0 - k * 12.0, 65.0, 0.34), int((2.5 + k * 0.38) * beat * RATE))
        total.extend([clamp(v) for v in seg])
    return _fade_edges(total)


def marker_rain(dur=20.0, seed=5, storm=False):
    n = int(RATE * dur)
    nz = Noise(seed)
    nz2 = Noise(seed + 7)
    out = [0.0] * n
    for i in range(n):
        t = i / RATE
        base = nz.next(0.12) * 0.55 + nz2.next(0.03) * 0.45
        env = 0.75 + 0.25 * math.sin(2.0 * math.pi * (0.07 if storm else 0.11) * t)
        out[i] = base * env * 0.62
    rng2 = random.Random(seed + 11)
    drops = int(dur * (10 if not storm else 15))
    for k in range(drops):
        d = noise_burst(0.035, amp=0.16, decay=75.0, cutoff=0.75, seed=seed + k + 20, attack=0.001)
        _add(out, d, int(rng2.uniform(0.0, dur - 0.1) * RATE))
    if storm:
        for k in range(3):
            start = 2.0 + k * 6.2
            rum = tone_sweep(3.0, 48.0, 34.0, amp=0.34, decay=0.8, attack=0.5, wave_fn=sine, noise_mix=0.55, seed=seed + 50 + k)
            _add(out, rum, int(start * RATE))
        th = noise_burst(1.2, amp=0.4, decay=3.2, cutoff=0.06, seed=seed + 77, attack=0.06)
        _add(out, th, int(9.0 * RATE))
    return _fade_edges([clamp(v) for v in out])


def marker_combat_layer(dur=20.0):
    # capa de percusion de combate: 8 compases a 96 bpm (20 s)
    beat = 60.0 / 96.0
    bar = beat * 4.0
    bars = 8
    total = []
    for b in range(bars):
        seg = [0.0] * int(round(bar * RATE))
        for k in range(4):
            _add(seg, _kick(0.20, 0.42 if k % 2 == 0 else 0.30), int(k * beat * RATE))
        for k in range(2):
            _add(seg, _snare(100 + b + k, 0.26), int((k * 2 + 1) * beat * RATE))
        for k in range(8):
            _add(seg, _hat(200 + k, 0.09 if k % 2 else 0.13), int(k * beat * 0.5 * RATE))
        if b % 4 == 3:
            for k in range(4):
                _add(seg, _tom(0.2, 140.0 - k * 10.0, 60.0, 0.28), int((2.5 + k * 0.36) * beat * RATE))
        total.extend([clamp(v) for v in seg])
    return _fade_edges(total)


def marker_stinger(dur, notes, decay=1.4, amp=0.38, wave_fn=sine):
    out = [0.0] * int(round(RATE * dur))
    step = dur / float(len(notes))
    for i, f in enumerate(notes):
        nt = _note(f, step * 1.5, amp=amp, decay=decay, attack=0.006, wave_fn=wave_fn)
        _add(out, nt, int(i * step * 0.62 * RATE))
    return _fade_edges([clamp(v) for v in out], 12.0)


def _amb_noise(dur, cutoff, amp, mod_hz=0.0, depth=0.0, seed=1):
    n = int(RATE * dur)
    nz = Noise(seed)
    out = []
    for i in range(n):
        t = i / RATE
        env = 1.0
        if mod_hz > 0.0:
            env = 1.0 - depth + depth * (0.5 + 0.5 * math.sin(2.0 * math.pi * mod_hz * t))
        out.append(nz.next(cutoff) * env * amp)
    return out


def amb_fuente(dur=8.0, seed=301):
    out = _amb_noise(dur, 0.22, 1.1, 0.0, 0.0, seed)
    rg = random.Random(seed + 1)
    for k in range(int(dur * 7)):
        f0 = rg.uniform(700.0, 1500.0)
        f1 = f0 * rg.uniform(1.2, 1.8)
        bub = tone_sweep(0.08, f0, f1, amp=0.22, decay=26.0, attack=0.003, wave_fn=sine)
        _add(out, bub, int(rg.uniform(0.0, dur - 0.2) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_herreria(dur=8.0, seed=311):
    out = _amb_noise(dur, 0.05, 0.9, 0.7, 0.5, seed)
    strikes = [0.5, 1.8, 3.0, 4.4, 5.2, 6.7]
    for i, t0 in enumerate(strikes):
        ping = mix(
            tone_sweep(0.35, 1250.0, 1250.0, amp=0.22, decay=14.0, attack=0.002, wave_fn=sine),
            tone_sweep(0.30, 1670.0, 1670.0, amp=0.14, decay=18.0, attack=0.002, wave_fn=sine),
            noise_burst(0.08, amp=0.25, decay=42.0, cutoff=0.6, seed=seed + i + 3, attack=0.001),
        )
        _add(out, ping, int(t0 * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_molino(dur=8.0, seed=321):
    out = _amb_noise(dur, 0.07, 1.0, 0.4, 0.55, seed)
    rg = random.Random(seed + 2)
    for k in range(int(dur / 2)):
        creak = tone_sweep(0.7, 140.0, 105.0, amp=0.10, decay=3.0, attack=0.12, wave_fn=saw)
        _add(out, creak, int((0.6 + k * 2.0) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_voces(dur=8.0, seed=331):
    out = _amb_noise(dur, 0.06, 1.5, 1.7, 0.7, seed)
    rg = random.Random(seed + 4)
    for k in range(int(dur * 1.5)):
        f = rg.uniform(180.0, 260.0)
        v = tone_sweep(0.35, f, f * rg.uniform(0.9, 1.15), amp=0.06, decay=5.0, attack=0.09, wave_fn=sine, vib=0.02, vib_hz=5.5)
        _add(out, v, int(rg.uniform(0.0, dur - 0.4) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_campana(dur=10.0, seed=341):
    out = [0.0] * int(RATE * dur)
    for t0 in [0.3, 5.0]:
        for i, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5]):
            nt = tone_sweep(3.4, f, f, amp=0.13 / (1.0 + i * 0.35), decay=1.25 + i * 0.15, attack=0.004, wave_fn=sine)
            _add(out, nt, int(t0 * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_aves(dur=8.0, seed=351):
    out = [0.0] * int(RATE * dur)
    rg = random.Random(seed)
    for k in range(15):
        t0 = rg.uniform(0.1, dur - 0.3)
        f0 = rg.uniform(1900.0, 2900.0)
        f1 = f0 * rg.uniform(1.12, 1.45)
        if rg.random() < 0.35:
            f0, f1 = f1, f0
        ch = tone_sweep(0.10, f0, f1, amp=0.22, decay=16.0, attack=0.006, wave_fn=sine, vib=0.02, vib_hz=30.0)
        _add(out, ch, int(t0 * RATE))
        if rg.random() < 0.4:
            _add(out, ch, int((t0 + 0.13) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_grillos(dur=8.0, seed=361):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        pulse = 0.5 + 0.5 * math.sin(2.0 * math.pi * 23.0 * t)
        gate = 0.5 + 0.5 * math.sin(2.0 * math.pi * 0.7 * t)
        s1 = math.sin(2.0 * math.pi * 4200.0 * t) * (pulse ** 3) * gate * 0.09
        s2 = math.sin(2.0 * math.pi * 3900.0 * t) * ((0.5 + 0.5 * math.sin(2.0 * math.pi * 19.0 * t + 1.0)) ** 3) * (1.0 - gate * 0.6) * 0.035
        out.append(s1 + s2)
    return _fade_edges(out)


def amb_hojas(dur=8.0, seed=371):
    out = _amb_noise(dur, 0.30, 0.9, 0.6, 0.55, seed)
    rg = random.Random(seed + 1)
    for k in range(24):
        r = noise_burst(0.12, amp=0.14, decay=16.0, cutoff=0.45, seed=seed + k + 5, attack=0.03)
        _add(out, r, int(rg.uniform(0.0, dur - 0.2) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_crujidos(dur=8.0, seed=381):
    out = [0.0] * int(RATE * dur)
    rg = random.Random(seed)
    for k in range(4):
        t0 = rg.uniform(0.3, dur - 1.0)
        f0 = rg.uniform(150.0, 220.0)
        cr = tone_sweep(0.32, f0, f0 * 0.7, amp=0.26, decay=6.0, attack=0.04, wave_fn=saw)
        _add(out, cr, int(t0 * RATE))
        _add(out, cr[::-1][:int(0.12 * RATE)], int((t0 + 0.36) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_buhos(dur=8.0, seed=391):
    out = [0.0] * int(RATE * dur)
    for t0 in [1.4, 4.9]:
        for j, fr in enumerate([392.0, 330.0]):
            nt = tone_sweep(0.34, fr, fr * 0.94, amp=0.30, decay=2.8, attack=0.09, wave_fn=sine, vib=0.008, vib_hz=6.0)
            _add(out, nt, int((t0 + j * 0.42) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_lluvia_gotas(dur=8.0, seed=401):
    return marker_rain(dur, seed, False)


def amb_lluvia_charcos(dur=8.0, seed=411):
    out = _amb_noise(dur, 0.09, 0.8, 0.25, 0.3, seed)
    rg = random.Random(seed + 3)
    for k in range(14):
        f = rg.uniform(260.0, 480.0)
        plop = tone_sweep(0.16, f, f * 0.55, amp=0.20, decay=18.0, attack=0.003, wave_fn=sine)
        _add(out, plop, int(rg.uniform(0.0, dur - 0.3) * RATE))
    return _fade_edges([clamp(v) for v in out])


def amb_bruma_silencio(dur=8.0, seed=421):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = 0.55 + 0.45 * math.sin(2.0 * math.pi * 0.09 * t)
        v = math.sin(2.0 * math.pi * 55.0 * t) * 0.05 + math.sin(2.0 * math.pi * 82.5 * t) * 0.025
        out.append(v * env)
    return _fade_edges(out)


def amb_bruma_susurros(dur=8.0, seed=431):
    n = int(RATE * dur)
    nz = Noise(seed)
    nz2 = Noise(seed + 5)
    out = []
    for i in range(n):
        t = i / RATE
        raw = nz.next(0.35) - nz2.next(0.05)
        env = (0.5 + 0.5 * math.sin(2.0 * math.pi * 0.31 * t)) * (0.6 + 0.4 * math.sin(2.0 * math.pi * 0.11 * t + 1.0))
        out.append(raw * env * 1.3)
    return _fade_edges([clamp(v) for v in out])


def amb_trueno(dur=4.5, seed=441):
    out = [0.0] * int(RATE * dur)
    crack = noise_burst(0.25, amp=0.55, decay=16.0, cutoff=0.5, seed=seed, attack=0.004)
    _add(out, crack, int(0.05 * RATE))
    rumble = tone_sweep(3.8, 52.0, 32.0, amp=0.42, decay=0.7, attack=0.25, wave_fn=sine, noise_mix=0.6, seed=seed + 2)
    _add(out, rumble, int(0.12 * RATE))
    tail = noise_burst(2.2, amp=0.30, decay=1.6, cutoff=0.05, seed=seed + 4, attack=0.3)
    _add(out, tail, int(0.4 * RATE))
    return _fade_edges([clamp(v) for v in out], 20.0)


MOTIF_NOTES = {
    "solkar": [523.25, 659.25, 783.99, 1046.50],
    "sylvara": [587.33, 739.99, 880.00, 1174.66],
    "ignath": [440.00, 554.37, 659.25, 880.00],
    "thalassa": [659.25, 830.61, 987.77, 1318.51],
    "chronar": [392.00, 587.33, 783.99, 987.77],
    "aeralis": [698.46, 880.00, 1046.50, 1396.91],
    "umbros": [493.88, 587.33, 739.99, 987.77],
}


def make_motif(notes):
    out = [0.0] * int(round(RATE * 0.42 * len(notes)))
    for i, f in enumerate(notes):
        nt = _note(f, 0.42, amp=0.42, decay=2.2, attack=0.012, wave_fn=sine)
        _add(out, nt, int(i * 0.42 * RATE))
    return _fade_edges([clamp(v) for v in out], 12.0)


def generate_markers():
    music_markers = {
        "menu_principal_marcador": lambda: marker_music(220.0, [(0, False), (7, False), (9, False), (5, False)], bpm=80, lead=[0, 1, 2, 3, 2, 1, 2, 3]),
        "personajes_marcador": lambda: marker_music(261.63, [(0, False), (5, False), (7, False), (0, False)], bpm=90, lead=[0, 2, 1, 3, 2, 1, 0, 2]),
        "intro_historia_marcador": lambda: marker_music(196.0, [(0, True), (5, True), (8, False), (7, True)], bpm=80, lead=[0, 1, 2, 3, 2, 3, 1, 2], pad_gain=0.18, bass_gain=0.24),
        "tutorial_marcador": lambda: marker_music(261.63, [(0, False), (7, False), (5, False), (9, False)], bpm=80, lead=[0, 1, 2, 1, 2, 3, 2, 1], pad_gain=0.13, bass_gain=0.16, lead_gain=0.18),
        "valdoria_dia_marcador": lambda: marker_music(293.66, [(0, False), (5, False), (7, False), (0, False)], bpm=96, lead=[0, 1, 2, 3, 2, 1, 2, 3]),
        "valdoria_noche_marcador": lambda: marker_music(220.0, [(0, True), (5, True), (3, True), (7, True)], bpm=80, lead=[0, 1, 2, 1, 0, 2, 1, 0], lead_gain=0.13),
        "verdan_dia_marcador": lambda: marker_music(329.63, [(0, False), (7, False), (9, False), (5, False)], bpm=96, lead=[0, 2, 1, 3, 2, 3, 1, 2]),
        "verdan_noche_marcador": lambda: marker_music(246.94, [(0, True), (8, False), (5, True), (7, True)], bpm=80, lead=[0, 1, 2, 1, 3, 2, 1, 0]),
        "pinar_dia_marcador": lambda: marker_music(220.0, [(0, True), (7, True), (5, False), (0, True)], bpm=96, lead=[0, 1, 3, 2, 1, 2, 3, 1], pad_gain=0.14, lead_gain=0.14),
        "pinar_noche_marcador": lambda: marker_music(174.61, [(0, True), (3, True), (5, True), (7, True)], bpm=80, lead=[0, 2, 1, 0, 2, 1, 2, 0], pad_gain=0.14, lead_gain=0.12),
        "bruma_nihkar_marcador": lambda: marker_music(110.0, [(0, True), (1, True), (0, True), (6, True)], bpm=80, drone=True, lead=[0, 2, 1, 3, -1, 1, 2, 0], pad_gain=0.18, bass_gain=0.12, lead_gain=0.07),
        "jefe_korrath_marcador": lambda: marker_music(110.0, [(0, True), (0, True), (8, True), (7, True)], bpm=90, lead=[0, 1, 2, 3, 2, 1, 0, 2], perc=["kick", "snare"], pad_gain=0.17, bass_gain=0.26, lead_gain=0.16),
        "jefe_fase_1_marcador": lambda: marker_music(110.0, [(0, True), (0, True)], bpm=96, drone=True, lead=[-1] * 8, lead_gain=0.0, pad_gain=0.13, bass_gain=0.20, perc=["kick"]),
        "jefe_fase_2_marcador": lambda: marker_music(110.0, [(0, True), (1, True)], bpm=96, drone=True, lead=[-1] * 8, lead_gain=0.0, pad_gain=0.15, bass_gain=0.24, perc=["kick", "snare", "hat"]),
        "jefe_fase_3_marcador": lambda: marker_music(110.0, [(0, True), (6, True)], bpm=96, drone=True, lead=[0, 1, 2, 3, 2, 1, 2, 3], lead_gain=0.10, pad_gain=0.17, bass_gain=0.28, perc=["kick", "snare", "hat", "tom"]),
        "combate_marcador": marker_combat_layer,
        "clima_lluvia_marcador": lambda: marker_rain(20.0, 501, False),
        "clima_tormenta_marcador": lambda: marker_rain(20.0, 511, True),
        "victoria_marcador": lambda: marker_stinger(5.0, [523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98], decay=1.1, amp=0.34),
        "derrota_marcador": lambda: marker_stinger(3.0, [392.00, 349.23, 311.13, 261.63], decay=1.9, amp=0.34, wave_fn=saw),
    }
    for name, fn in music_markers.items():
        path = write_audio("music", name, fn())
        print("marker music", name, os.path.getsize(path), "bytes")
    ambience_markers = {
        "fuente_marcador": amb_fuente,
        "herreria_marcador": amb_herreria,
        "molino_marcador": amb_molino,
        "valdoria_voces_marcador": amb_voces,
        "valdoria_campana_marcador": amb_campana,
        "campos_viento_marcador": lambda: _amb_noise(8.0, 0.08, 1.25, 0.18, 0.6, 601),
        "campos_aves_marcador": amb_aves,
        "campos_grillos_marcador": amb_grillos,
        "pinar_hojas_marcador": amb_hojas,
        "pinar_crujidos_marcador": amb_crujidos,
        "pinar_buhos_marcador": amb_buhos,
        "lluvia_gotas_marcador": amb_lluvia_gotas,
        "lluvia_charcos_marcador": amb_lluvia_charcos,
        "bruma_silencio_marcador": amb_bruma_silencio,
        "bruma_susurros_marcador": amb_bruma_susurros,
        "trueno_marcador": amb_trueno,
    }
    for name, fn in ambience_markers.items():
        path = write_audio("ambience", name, fn())
        print("marker ambience", name, os.path.getsize(path), "bytes")
    for name, notes in MOTIF_NOTES.items():
        path = write_audio("motifs", name, make_motif(notes))
        print("motif", name, os.path.getsize(path), "bytes")


def main():
    # Sin argumentos: todos los efectos y marcadores. Con argumentos: solo los nombres
    # indicados (admite prefijo con *, p. ej. "step_*"), "sfx_cues" para los efectos
    # del personaje y "markers" para música y ambiente.
    import sys
    wanted = sys.argv[1:]

    def _want(name):
        if not wanted:
            return True
        for w in wanted:
            if w.endswith("*") and name.startswith(w[:-1]):
                return True
            if name == w:
                return True
        return False

    for name, fn in SOUNDS.items():
        if not _want(name):
            continue
        path = write_wav(name, fn())
        print(name, os.path.getsize(path), "bytes")
    for name, fn in CUE_SOUNDS.items():
        if not _want(name) and "sfx_cues" not in wanted:
            continue
        path = write_wav(name, fn())
        print("cue sfx", name, os.path.getsize(path), "bytes")
    if not wanted or "markers" in wanted:
        generate_markers()


if __name__ == "__main__":
    main()
