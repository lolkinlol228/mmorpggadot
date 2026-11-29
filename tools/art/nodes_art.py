"""Точки добычи на карте: жилы, рубимые деревья, ростки — и их выработанный вид.

Каждый вид — пара спрайтов: живой (<имя>) и выработанный (<имя>_done), в assets/custom/props/
рядом с остальными объектами, с тенью (props25d.shadow_of) и записью в shadows.json.
Запуск: python tools/art/nodes_art.py [--preview out.png]"""
import json
import random
import sys
from pathlib import Path

from PIL import Image
from shade import Canvas, Mat, tex_noise
import props25d

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "custom" / "props"

ROCK = Mat((112, 108, 116), tex=tex_noise(0.35, 41))
ROCK_DARK = Mat((70, 66, 74), tex=tex_noise(0.35, 42))
IRON = Mat((186, 112, 60), spec=0.5)                 # рыжие прожилки железа
IRON_HI = Mat((236, 164, 96), emissive=True)
COAL = Mat((34, 32, 38), spec=0.9)
COAL_HI = Mat((110, 110, 126), emissive=True)
CRYSTAL = Mat((90, 170, 220), spec=1.0)
CRYSTAL_HI = Mat((210, 246, 255), emissive=True)
BIRCH = Mat((222, 218, 206), tex=tex_noise(0.25, 43))
BIRCH_MARK = Mat((40, 38, 40))
LEAF = Mat((92, 150, 70), tex=tex_noise(0.4, 44))
LEAF_DARK = Mat((62, 112, 58), tex=tex_noise(0.4, 45))
PINE = Mat((36, 70, 52), tex=tex_noise(0.35, 46))
BARK = Mat((92, 62, 42), tex=tex_noise(0.4, 47))
CUT = Mat((214, 178, 120), tex=tex_noise(0.3, 48))
STEM = Mat((96, 140, 70))
FLAX = Mat((120, 150, 220), emissive=True)
STRAW = Mat((176, 156, 96), tex=tex_noise(0.3, 49))
HERB = Mat((70, 140, 90), tex=tex_noise(0.35, 50))
HERB_FLOWER = Mat((236, 236, 220), emissive=True)
HERB_BERRY = Mat((210, 60, 70), emissive=True)
SILK = Mat((236, 232, 240), spec=0.4, tex=tex_noise(0.2, 51))
WEB = Mat((200, 200, 214))


def vein(ore, hi, seed):
    """Валун с выходом руды: камень и пятна руды с бликами."""
    rnd = random.Random(seed)
    c = Canvas(38, 28)
    c.sphere(19, 15, 16, 10, ROCK)
    c.sphere(28, 18, 8, 7, ROCK_DARK, z=2)
    c.sphere(10, 18, 7, 5.5, ROCK, z=2)
    c.sphere(17, 8, 7, 5, ROCK, z=4)
    for _ in range(9):                                   # выходы руды на верхней грани
        x, y = rnd.uniform(8, 30), rnd.uniform(6, 17)
        c.sphere(x, y, rnd.uniform(2.0, 3.2), rnd.uniform(1.6, 2.4), ore, z=9)
        c.px(int(x) - 1, int(y) - 1, 12, (0, 0, 1), hi)
    return c.render()


def rubble():
    c = Canvas(26, 12)
    for x, y, r in ((6, 8, 3), (11, 9, 3.6), (17, 8, 3), (21, 9, 2.4), (13, 6, 2.2)):
        c.sphere(x, y, r, r * 0.7, ROCK_DARK if x % 2 else ROCK)
    return c.render()


def birch():
    """Берёза: светлый ствол с чёрными чёрточками, лёгкая крона — дерево, которое можно рубить."""
    c = Canvas(34, 54)
    c.cylinder(17, 2.6, 22, 52, BIRCH, cap_ry=1.2)
    for y in (27, 33, 38, 44, 49):
        c.px(16, y, 6, (0, 0, 1), BIRCH_MARK)
        c.px(18, y + 2, 6, (0, 0, 1), BIRCH_MARK)
    for x, y, r in ((17, 14, 11), (9, 20, 7), (25, 20, 7), (17, 7, 8), (12, 10, 6), (23, 12, 6)):
        c.sphere(x, y, r, r * 0.85, LEAF if (x + y) % 3 else LEAF_DARK, z=2)
    return c.render()


def old_pine():
    """Старая сосна: толстый тёмный ствол и тяжёлая крона ярусами."""
    c = Canvas(44, 70)
    c.cylinder(22, 4, 40, 68, BARK, cap_ry=1.8)
    for i, (y, r) in enumerate(((50, 19), (40, 16), (30, 13), (20, 10), (11, 7))):
        c.cone(22, y - r * 1.3, y, r, PINE, z=i)
    return c.render()


def stump(big=False):
    c = Canvas(20 if not big else 24, 14)
    cx = 10 if not big else 12
    r = 5 if not big else 6.5
    c.cylinder(cx, r, 5, 12, BARK, cap_m=CUT, cap_ry=2.2)
    return c.render()


def flax():
    """Лён: пучок тонких стеблей с голубыми цветками."""
    rnd = random.Random(5)
    c = Canvas(18, 20)
    for i in range(7):
        x = 3 + i * 2 + rnd.uniform(-0.5, 0.5)
        top = rnd.uniform(3, 8)
        c.capsule(x, top, 9 + rnd.uniform(-1, 1), 18, 0.6, STEM, z=i % 2)
        c.sphere(x, top, 1.4, 1.2, FLAX, z=3)
    return c.render()


def stubble():
    rnd = random.Random(6)
    c = Canvas(18, 10)
    for i in range(7):
        x = 3 + i * 2
        c.capsule(x, 5 + rnd.random() * 2, x, 9, 0.6, STRAW)
    return c.render()


def herb():
    """Лечебные травы: кустик с белыми цветками и алыми ягодами."""
    rnd = random.Random(7)
    c = Canvas(20, 16)
    for i in range(5):
        c.sphere(4 + i * 3, 9 + rnd.random() * 2, 4, 3.4, HERB, z=rnd.random())
    for _ in range(5):
        c.px(int(rnd.uniform(3, 17)), int(rnd.uniform(5, 10)), 8, (0, 0, 1), HERB_FLOWER)
    for _ in range(3):
        c.px(int(rnd.uniform(4, 16)), int(rnd.uniform(7, 12)), 8, (0, 0, 1), HERB_BERRY)
    return c.render()


def herb_done():
    c = Canvas(20, 10)
    for i in range(4):
        c.sphere(5 + i * 3.4, 7, 2.4, 1.6, HERB, z=0)
    return c.render()


def cocoon():
    """Кокон шёлка в паутине."""
    c = Canvas(22, 22)
    for a in range(8):
        import math
        x1 = 11 + math.cos(a * math.pi / 4) * 10
        y1 = 11 + math.sin(a * math.pi / 4) * 9
        for k in range(10):
            t = k / 10
            c.px(int(11 + (x1 - 11) * t), int(11 + (y1 - 11) * t), 0, (0, 0, 1), WEB)
    c.sphere(11, 12, 4.5, 6, SILK, z=3)
    return c.render()


def web_torn():
    c = Canvas(22, 16)
    for k in range(10):
        c.px(3 + k * 2, 8 + (k % 3), 0, (0, 0, 1), WEB)
    return c.render()


SPRITES = {
    "vein_iron": lambda: vein(IRON, IRON_HI, 1), "vein_coal": lambda: vein(COAL, COAL_HI, 2),
    "vein_rich": lambda: vein(CRYSTAL, CRYSTAL_HI, 3), "vein_done": rubble,
    "birch": birch, "birch_done": stump, "old_pine": old_pine, "old_pine_done": lambda: stump(True),
    "flax": flax, "flax_done": stubble, "herb": herb, "herb_done": herb_done,
    "cocoon": cocoon, "cocoon_done": web_torn,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    meta_path = OUT / "shadows.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    imgs = {}
    for name, f in SPRITES.items():
        img = f()
        imgs[name] = img
        img.save(OUT / f"{name}.png")
        props25d.shadow_of(img).save(OUT / f"{name}_shadow.png")
        meta[name] = True
    meta_path.write_text(json.dumps(meta), encoding="utf-8")
    if "--preview" in sys.argv:
        p = sys.argv[sys.argv.index("--preview") + 1]
        w = sum(i.width for i in imgs.values()) + 6 * len(imgs)
        h = max(i.height for i in imgs.values())
        strip = Image.new("RGBA", (w, h), (58, 82, 54, 255))
        x = 0
        for img in imgs.values():
            strip.alpha_composite(img, (x, h - img.height))
            x += img.width + 6
        strip.resize((w * 4, h * 4), Image.NEAREST).save(p)
    print("nodes", list(imgs))


if __name__ == "__main__":
    main()
