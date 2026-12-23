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
}


def main():
    for name, fn in SOUNDS.items():
        path = write_wav(name, fn())
        print(name, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    main()
