"""Синтез звуков игры (без внешних паков): удары инструментов, оружие, шаги, вода, фоновые петли локаций.

Каждый звук собран из простых слоёв — низкий «тук» (затухающий синус), щелчок атаки (короткий шум),
резонансы материала (полосовой фильтр или набор негармонических частот для металла), хвост —
и нормирован по громкости. По 2–4 варианта на звук, чтобы повторы не звучали одинаково.
Запуск: python tools/audio/sfx_synth.py → assets/sfx/gen/*.wav"""
import wave
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "sfx" / "gen"
rng = np.random.default_rng(3)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def env(sec, attack=0.002, decay=0.1, curve=1.0):
    t = t_axis(sec)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(t - attack, 0) / decay) ** curve


def noise(sec):
    return rng.standard_normal(int(SR * sec))


def band(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def low(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def high(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def tone(sec, f0, f1=None, decay=0.1):
    t = t_axis(sec)
    f = np.linspace(f0, f1 or f0, len(t))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(sec, 0.001, decay)


def metal(sec, base, ratios, decay):
    """Металл: негармонические парциалы с разным затуханием."""
    t = t_axis(sec)
    out = np.zeros_like(t)
    for i, r in enumerate(ratios):
        out += np.sin(2 * np.pi * base * r * t + rng.uniform(0, 6)) * np.exp(-t / (decay / (1 + i * 0.6))) / (1 + i * 0.5)
    return out


def mix(*layers):
    n = max(len(l) for l in layers)
    out = np.zeros(n)
    for l in layers:
        out[:len(l)] += l
    return out


def norm(x, peak=0.8, fade=0.01, loop=False):
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    if not loop:
        f = int(SR * fade)
        x[-f:] *= np.linspace(1, 0, f)
    return x


def save(name, x, loop=False):
    OUT.mkdir(parents=True, exist_ok=True)
    data = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    if loop:                                             # чанк smpl: Godot сам зациклит петлю при импорте
        import struct
        smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0) + struct.pack("<6I", 0, 0, 0, len(data) - 1, 0, 0)
        raw = bytearray(path.read_bytes())
        raw += b"smpl" + struct.pack("<I", len(smpl)) + smpl
        raw[4:8] = struct.pack("<I", len(raw) - 8)
        path.write_bytes(bytes(raw))


def var(f, n):
    """n вариантов: каждый со своим разбросом высоты и шума."""
    return [f(i, 1.0 + (i - n / 2) * 0.05) for i in range(n)]


# ---------- инструменты ----------
def chop(i, p):          # топор в дерево: глухой тук, сухой щелчок, деревянный резонанс, треск волокон
    thump = tone(0.35, 140 * p, 70 * p, 0.07) * 0.9
    click = high(noise(0.02), 2500) * env(0.02, 0.0005, 0.004)
    wood = band(noise(0.25), 500 * p, 1300 * p, 2) * env(0.25, 0.001, 0.05)
    crack = band(noise(0.12), 2500, 6000) * env(0.12, 0.01, 0.02) * 0.4
    return norm(mix(thump, click * 0.8, wood * 1.4, crack))


def pick(i, p):          # кирка о камень: щелчок, звон металла, осыпь камешков
    click = high(noise(0.015), 3000) * env(0.015, 0.0003, 0.003)
    ring = metal(0.5, 1850 * p, [1.0, 1.52, 2.31, 3.17], 0.09) * 0.5
    thud = tone(0.15, 220 * p, 120, 0.03) * 0.6
    grit = band(noise(0.25), 1500, 7000) * env(0.25, 0.01, 0.035) * 0.2
    grit *= (rng.random(len(grit)) < 0.25)
    return norm(mix(click, ring, thud, grit))


def cut(i, p):           # нож по туше: влажный надрез и шлепок
    slice_ = band(noise(0.16), 2000 * p, 7000) * env(0.16, 0.01, 0.04)
    squish = low(noise(0.18), 900) * env(0.18, 0.004, 0.05) * (1 + 0.6 * np.sin(2 * np.pi * 38 * t_axis(0.18)))
    return norm(mix(slice_ * 0.7, squish), 0.65)


def splash(i, p):        # всплеск: шум воды и пузырьки
    body = low(noise(0.55), 1800 * p) * env(0.55, 0.005, 0.12)
    bubbles = mix(*[np.pad(tone(0.06, f, f * 1.8, 0.02), (int(SR * d), 0))
                    for f, d in ((500 * p, 0.04), (700 * p, 0.11), (420 * p, 0.2), (900 * p, 0.27))])
    return norm(mix(body, bubbles * 0.5), 0.6)


def rustle(i, p):        # серп по траве: шуршание с треском стеблей
    x = band(noise(0.32), 2200 * p, 8000) * env(0.32, 0.03, 0.09)
    grains = (rng.random(len(x)) < 0.08) * high(noise(0.32), 4000) * 0.6
    snap = band(noise(0.03), 1500, 4000) * env(0.03, 0.001, 0.006)
    return norm(mix(x, grains * env(0.32, 0.02, 0.1), np.pad(snap, (int(SR * 0.1), 0))), 0.55)


def anvil(i, p):         # молот по наковальне: удар и долгий звон
    click = high(noise(0.01), 3000) * env(0.01, 0.0003, 0.002)
    ring = metal(1.1, 780 * p, [1.0, 2.76, 5.40, 8.93], 0.35)
    return norm(mix(click, ring * 0.7, tone(0.2, 160, 90, 0.04) * 0.6), 0.7)


# ---------- бой ----------
def swing(i, p):         # взмах: шум, проносящийся сверху вниз по частоте
    sec = 0.24
    x = noise(sec)
    n = len(x)
    out = np.zeros(n)
    hop = 512
    for s in range(0, n, hop):                          # плавающий полосовой фильтр
        k = s / n
        c = (1900 - 1300 * k) * p
        seg = band(x[max(0, s - 2048):s + hop], c * 0.6, c * 1.5)[-min(hop, n - s):]
        out[s:s + len(seg)] = seg
    shape = np.sin(np.pi * np.clip(t_axis(sec) / sec, 0, 1)) ** 2
    return norm(out * shape, 0.5)


def hit(i, p):           # удар оружием по телу: тук + шлепок
    thump = tone(0.25, 110 * p, 55, 0.05)
    slap = band(noise(0.06), 900 * p, 3200) * env(0.06, 0.0005, 0.012)
    return norm(mix(thump, slap * 1.2), 0.8)


def crit(i, p):          # крит: тяжелее, с хрустом и коротким звоном
    thump = tone(0.35, 95 * p, 40, 0.08)
    crunch = band(noise(0.12), 600, 4000) * env(0.12, 0.0005, 0.03) * 1.3
    ring = metal(0.35, 1400 * p, [1, 1.6, 2.4], 0.06) * 0.25
    return norm(mix(thump, crunch, ring), 0.9)


def hurt(i, p):          # герою больно: глухой удар и выдох
    thud = tone(0.3, 80 * p, 45, 0.06)
    breath = band(noise(0.22), 400, 1500) * env(0.22, 0.02, 0.06) * 0.5
    return norm(mix(thud, breath), 0.75)


def die(i, p):           # враг пал: оседающий хлопок
    x = low(noise(0.5), 1200 * p) * env(0.5, 0.004, 0.12)
    return norm(mix(x, tone(0.4, 180 * p, 60, 0.12) * 0.6), 0.6)


def step(i, p):          # шаг по траве: мягкий, тихий
    x = band(noise(0.08), 300 * p, 2500) * env(0.08, 0.004, 0.018)
    crunch = (rng.random(len(x)) < 0.15) * high(noise(0.08), 3000) * env(0.08, 0.005, 0.02) * 0.3
    return norm(x + crunch, 0.5)


# ---------- фоновые петли (бесшовные) ----------
def loop_fade(x, f=0.5):
    """Бесшовность: конец плавно перетекает в начало."""
    n = int(SR * f)
    out = x[n:].copy()                                  # конец перетекает в первые n сэмплов, петля начинается с n-го
    out[-n:] = x[-n:] * np.linspace(1, 0, n) + x[:n] * np.linspace(0, 1, n)
    return out


def wind(sec=12.0):
    x = low(np.cumsum(noise(sec)) * 0.02, 500)
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * t_axis(sec) / sec * 3) * np.sin(2 * np.pi * t_axis(sec) / sec * 1)
    x = high(x, 60) * gust + band(noise(sec), 800, 2200) * 0.03 * gust
    return norm(loop_fade(x), 0.5, loop=True)


def birds(sec=14.0):
    out = np.zeros(int(SR * sec))
    for _ in range(26):                                  # редкие трели разных «птиц»
        at = int(rng.uniform(0, sec - 1.2) * SR)
        base = rng.uniform(2300, 4200)
        notes = rng.integers(2, 6)
        for k in range(notes):
            d = 0.06 + rng.random() * 0.05
            chirp = tone(d, base * rng.uniform(0.9, 1.15), base * rng.uniform(1.1, 1.5), d / 2) * env(d, 0.005, d / 2)
            s = at + int(k * SR * 0.09)
            out[s:s + len(chirp)] += chirp * rng.uniform(0.3, 1.0)
    return norm(loop_fade(out), 0.35, loop=True)


def river(sec=10.0):
    x = band(noise(sec), 250, 1800, 2)
    babble = 0.6 + 0.4 * low(rng.random(int(SR * sec)), 6) * 4
    return norm(loop_fade(x * np.clip(babble, 0.2, 1.4) + band(noise(sec), 2500, 6000) * 0.08), 0.5, loop=True)


def cave(sec=14.0):
    drone = low(np.cumsum(noise(sec)) * 0.01, 120) * 0.6
    out = high(drone, 30)
    for _ in range(9):                                   # капли с эхом
        at = int(rng.uniform(0, sec - 1.5) * SR)
        f = rng.uniform(900, 1600)
        drop = tone(0.12, f, f * 1.6, 0.03)
        for e, g in ((0, 1.0), (0.21, 0.4), (0.43, 0.18)):
            s = at + int(e * SR)
            out[s:s + len(drop)] += drop * g * 0.5
    return norm(loop_fade(out), 0.45, loop=True)


def crickets(sec=8.0):
    out = np.zeros(int(SR * sec))
    for c in range(3):
        f = rng.uniform(4200, 5200)
        period = rng.uniform(0.5, 0.9)
        t = 0.0 + c * 0.2
        while t < sec - 0.2:
            pulse = metal(0.12, f, [1.0], 0.02) * (np.sin(2 * np.pi * 40 * t_axis(0.12)) > 0)
            s = int(t * SR)
            out[s:s + len(pulse)] += pulse * 0.3
            t += period
    return norm(loop_fade(out), 0.25, loop=True)


SETS = {"chop": (chop, 3), "pick": (pick, 3), "cut": (cut, 3), "splash": (splash, 2), "rustle": (rustle, 3),
        "anvil": (anvil, 2), "swing": (swing, 3), "hit": (hit, 3), "crit": (crit, 2), "hurt": (hurt, 2),
        "die": (die, 2), "step": (step, 5)}
LOOPS = {"amb_wind": wind, "amb_birds": birds, "amb_river": river, "amb_cave": cave, "amb_crickets": crickets}


if __name__ == "__main__":
    for name, (f, n) in SETS.items():
        for i, x in enumerate(var(f, n)):
            save(f"{name}_{i}", x)
    for name, f in LOOPS.items():
        save(name, f(), loop=True)
    print("sfx", sorted(p.name for p in OUT.glob("*.wav")))
