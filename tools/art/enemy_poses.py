"""Боевые позы зверей: замах (2 кадра), удар (2 кадра), получение урона (1 кадр), смерть (2 кадра).

Лист врага: ряд 0 — ходьба (как раньше), ряд 1 — [замах 0, замах 1, удар 0, удар 1],
ряд 2 — [урон, падение, лежит]. Размер клетки тот же, что у кадров ходьбы.
Звери нарисованы теми же примитивами со светом (shade.py), что и бег, — позы задаются
смещениями головы, тела, лап, раскрытием пасти. Все смотрят влево.
"""
from PIL import Image, ImageEnhance
from shade import Canvas
import enemies as E

POSES = ["windup0", "windup1", "attack0", "attack1", "hurt"]


# ---------------- четвероногие ----------------

def _quad_params(pose):
    """Смещения: голова (hx, hy), тело (bx, by), передние/задние лапы (fx, rx), присед, пасть, хвост."""
    return {
        "windup0": dict(hx=1, hy=2, bx=1, by=1, fx=1, rx=0, crouch=1, mouth=0, tail=-1),
        "windup1": dict(hx=2, hy=3, bx=2, by=2, fx=1, rx=1, crouch=2, mouth=1, tail=-2),
        "attack0": dict(hx=-3, hy=-1, bx=-2, by=-1, fx=-3, rx=2, crouch=0, mouth=2, tail=0),
        "attack1": dict(hx=-4, hy=0, bx=-3, by=0, fx=-2, rx=3, crouch=0, mouth=2, tail=1),
        "hurt": dict(hx=2, hy=-1, bx=1, by=0, fx=1, rx=-1, crouch=0, mouth=1, tail=1),
    }[pose]


def _jaw(c, x, y, open_, fur, z=30):
    """Пасть: тёмная щель и зубы; open_ 0 — закрыта, 1 — приоткрыта, 2 — оскал."""
    if open_ <= 0:
        c.px(x, y, z, (0, 0, 1), E.MOUTH)
        return
    for k in range(open_ + 1):
        c.px(x, y + k, z, (0, 0, 1), E.MOUTH)
        c.px(x + 1, y + k, z, (0, 0, 1), E.MOUTH)
    c.px(x, y, z + 1, (0, 0, 1), E.TEETH)
    c.px(x + 1, y + open_, z + 1, (0, 0, 1), E.TEETH)


def wolf(pose):
    q = _quad_params(pose)
    c = Canvas(34, 20)
    for i, lx in enumerate([9, 13, 22, 26]):
        front = i in (0, 1)
        dx = q["fx"] if front else q["rx"]
        far = i in (1, 2)
        top = 11 + q["by"] + (0 if front else 0)
        bot = 17 - (q["crouch"] if front else 0)
        c.cylinder(lx + dx + q["bx"] * 0.5, 1.3, top, bot, E.FUR_DARK if far else E.FUR, cap_ry=0.5, z=-4 if far else 2)
    bx, by = 19 + q["bx"], 10 + q["by"]
    c.sphere(bx, by, 10, 4.8 - 0.4 * q["crouch"], E.FUR)
    c.sphere(bx, by + 2.5, 7, 2.2, E.FUR_DARK, z=1)
    c.sphere(bx + 10.5, by - 2 + q["tail"], 3.2, 2.4, E.FUR, z=-1)
    c.sphere(bx + 13, by - 4 + q["tail"] * 2, 2.0, 1.8, E.FUR_LIGHT, z=-1)
    hx, hy = 7 + q["hx"], 7 + q["hy"]
    c.sphere(hx, hy, 4.6, 4.2, E.FUR, z=3)
    c.sphere(hx - 4, hy + 2, 3.0, 2.0, E.FUR_LIGHT, z=4)
    for ex, tip in ((hx - 1, 0), (hx + 2, 1)):            # уши прижаты на замахе
        c.cone(ex, hy - 6 + tip + (2 if pose.startswith("windup") else 0), hy - 2, 1.8, E.FUR_DARK if tip else E.FUR, z=2)
    c.px(hx - 2, hy - 1, 30, (0, 0, 1), E.MOUTH if pose == "hurt" else E.EYE)
    _jaw(c, hx - 6, hy + 2, q["mouth"], E.FUR)
    return c.render()


def boar(pose):
    q = _quad_params(pose)
    head_down = 2 if pose.startswith("windup") or pose.startswith("attack") else 0   # таранит головой вниз
    c = Canvas(36, 22)
    for i, lx in enumerate([10, 14, 24, 28]):
        front = i in (0, 1)
        dx = q["fx"] if front else q["rx"]
        far = i in (1, 2)
        c.cylinder(lx + dx + q["bx"] * 0.5, 1.5, 13 + q["by"], 19 - (q["crouch"] if front else 0),
			E.BRISTLE_DARK if far else E.BRISTLE, cap_ry=0.5, z=-4 if far else 2)
    bx, by = 20 + q["bx"], 11 + q["by"]
    c.sphere(bx, by, 11, 6.2, E.BRISTLE)
    c.sphere(bx + 1, by + 3, 8, 2.6, E.BRISTLE_DARK, z=1)
    for x in range(bx - 7, bx + 7, 2):
        c.cone(x, by - 8 - (1 if pose.startswith("windup") else 0) + (x % 4 == 1), by - 4, 1.3, E.BRISTLE_DARK, z=2)
    hx, hy = 8 + q["hx"], 11 + q["hy"] + head_down
    c.sphere(hx, hy, 5.4, 4.6, E.BRISTLE, z=3)
    c.sphere(hx - 5, hy + 2, 2.6, 2.2, E.SNOUT, z=4)
    c.px(hx - 7, hy + 2, 30, (0, 0, 1), E.MOUTH)
    c.px(hx - 2, hy - 3, 30, (0, 0, 1), E.MOUTH if pose == "hurt" else E.EYE)
    c.cone(hx + 1, hy - 6, hy - 2, 1.5, E.BRISTLE_DARK, z=4)
    for tx in (hx - 4, hx - 2):                          # клыки вперёд на ударе
        c.px(tx - (1 if pose.startswith("attack") else 0), hy + 4, 31, (0, 0, 1), E.TUSK)
        c.px(tx - (2 if pose.startswith("attack") else 0), hy + 3, 31, (0, 0, 1), E.TUSK)
    c.sphere(bx + 11.5, by - 2 + q["tail"], 1.6, 1.4, E.BRISTLE_DARK, z=-1)
    return c.render()


def bear(pose):
    """Медведь: на замахе встаёт на дыбы и поднимает лапы, на ударе обрушивает их вперёд."""
    c = Canvas(46, 34)
    rise = {"windup0": 4, "windup1": 8}.get(pose, 0)
    slam = {"attack0": 3, "attack1": 4}.get(pose, 0)
    recoil = 2 if pose == "hurt" else 0
    for i, lx in enumerate([31, 36]):                     # задние лапы стоят на земле
        c.cylinder(lx, 2.6, 18, 30, E.BEAR_DARK if i == 0 else E.BEAR, cap_ry=0.8, z=-4 if i == 0 else 2)
    cx, cy = 25 + recoil - slam, 17 - rise * 0.6 + slam * 0.5
    c.sphere(cx + 3, cy + 1, 12, 8.5, E.BEAR)              # зад
    c.sphere(cx - 5, cy - rise * 0.5, 9, 8, E.BEAR, z=1)   # грудь поднимается
    c.sphere(cx - 1, cy + 5, 10, 3, E.BEAR_DARK, z=1)
    hx, hy = 10 + recoil - slam * 1.5, 15 - rise + slam
    if rise:                                               # лапы вверх, когти
        for k, dx in enumerate((0, 4)):
            c.capsule(cx - 8 + dx, cy - rise * 0.5, cx - 12 + dx, cy - rise - 6, 2.4, E.BEAR_DARK if k else E.BEAR, z=4 - k * 6)
            c.px(int(cx - 13 + dx), int(cy - rise - 8), 31, (0, 0, 1), E.TEETH)
    else:
        for i, lx in enumerate([12, 17]):                  # передние лапы: на ударе выброшены вперёд
            c.cylinder(lx - slam * 2 + recoil, 2.6, 18 + slam * 0.5, 30, E.BEAR_DARK if i else E.BEAR, cap_ry=0.8, z=-4 if i else 2)
    c.sphere(hx, hy, 7, 6.4, E.BEAR, z=3)
    c.sphere(hx - 6, hy + 3, 3.6, 2.8, E.BEAR_MUZZLE, z=4)
    _jaw(c, hx - 9, hy + 2, 2 if (rise or slam) else (1 if recoil else 0), E.BEAR)
    c.px(int(hx - 2), int(hy - 2), 30, (0, 0, 1), E.MOUTH if recoil else E.EYE)
    for ex in (hx - 1, hx + 4):
        c.sphere(ex, hy - 7, 2.2, 2, E.BEAR_DARK, z=4)
    return c.render()


# ---------------- остальные ----------------

def slime(pose):
    """Слизень: сжимается перед прыжком, вытягивается в прыжке, расплющивается от удара."""
    c = Canvas(24, 20)
    sq, lift = {"windup0": (1.25, 0), "windup1": (1.4, 0), "attack0": (0.78, 3), "attack1": (0.9, 1), "hurt": (1.3, 0)}[pose]
    rx, ry = 9.0 * sq, 9.0 / sq
    cy = 17 - ry - lift
    c.sphere(12 - lift, cy + 1, rx, ry, E.SLIME, keep=lambda x, y: y <= 17)
    c.sphere(12 - lift, cy + 3, rx * 0.5, ry * 0.45, E.SLIME_CORE, z=-3)
    ey = int(cy) - 1
    for ex in (8 - lift, 14 - lift):
        if pose == "hurt":                               # зажмурился: чёрточки
            c.px(ex, ey + 1, 20, (0, 0, 1), E.MOUTH)
            c.px(ex + 1, ey + 1, 20, (0, 0, 1), E.MOUTH)
            continue
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            c.px(ex + dx, ey + dy, 20, (0, 0, 1), E.EYE)
        c.px(ex, ey, 21, (0, 0, 1), E.EYE_HI)
    mw = 2 if pose.startswith("attack") else 1
    for k in range(mw + 1):
        c.px(11 - lift + k, ey + 3, 20, (0, 0, 1), E.MOUTH)
    c.occlude(0, 16, 23, 17, 0.6)
    return c.render()


def spider(pose):
    """Паук: на замахе поднимает передние лапы, на ударе бьёт ими вперёд-вниз, от удара поджимает."""
    c = Canvas(34, 22)
    raise_ = {"windup0": 3, "windup1": 6}.get(pose, 0)
    stab = {"attack0": 1, "attack1": 2}.get(pose, 0)
    curl = 3 if pose == "hurt" else 0
    for side in (-1, 1):
        for i, (kx, ky, fx, fy) in enumerate(((5, 2, 8, 19), (9, 4, 14, 20), (13, 7, 17, 18))):
            m = E.CHITIN_HI if side > 0 else E.CHITIN
            z = 3 if side > 0 else -3
            if i == 0 and side < 0 and (raise_ or stab):      # передняя пара: подняты или в выпаде
                knee = (16 - 6, 2 - raise_ + stab * 2)
                foot = (16 - 10 - stab * 3, 6 - raise_ + stab * 6)
            else:
                knee = (16 + side * kx, ky + curl)
                foot = (16 + side * (fx - curl), fy - curl * 2)
            E._line(c, 16 + side * 2, 11, knee[0], knee[1], z, m, n=8)
            E._line(c, knee[0], knee[1], foot[0], foot[1], z, m, n=10)
    c.sphere(21 + curl * 0.3, 11, 7, 5.6, E.CHITIN, z=0)
    c.sphere(22, 10, 2.4, 1.8, E.MARK, z=6)
    c.sphere(12 - stab, 12 - raise_ * 0.3, 4.2, 3.4, E.CHITIN_HI, z=2)
    for ex in (10 - stab, 12 - stab):
        c.px(ex, 11 - raise_ // 3, 9, (0, 0, 1), E.SPIDER_EYE)
    if stab:                                             # хелицеры
        c.px(8 - stab, 14, 9, (0, 0, 1), E.TEETH)
        c.px(9 - stab, 15, 9, (0, 0, 1), E.TEETH)
    c.occlude(0, 19, 33, 21, 0.5)
    return c.render()


def wasp(pose):
    """Оса: на замахе подгибает брюшко жалом вперёд, на ударе — бросок жалом."""
    c = Canvas(22, 20)
    curl = {"windup0": 1, "windup1": 2, "attack0": 2, "attack1": 1}.get(pose, 0)
    lunge = {"attack0": 3, "attack1": 2}.get(pose, 0)
    b = 1 if pose == "hurt" else 0
    ax, ay = 14 - lunge - curl, 9 + curl * 1.5 + b
    c.sphere(ax, ay, 5, 3.6, E.WASP_Y, z=0)
    for x in (ax - 2, ax + 1):
        E._line(c, x, ay - 3, x, ay + 3, 5, E.WASP_K, n=6)
    if curl:                                             # жало вперёд под телом
        E._line(c, ax - 3, ay + 3, ax - 6 - lunge, ay + 5, 2, E.STING, n=4)
    else:
        E._line(c, ax + 4, ay, ax + 7, ay + 1, 2, E.STING, n=3)
    c.sphere(8 - lunge, 9 + b, 2.6, 2.4, E.WASP_K, z=1)
    c.sphere(5 - lunge, 9 + b, 2.2, 2.2, E.WASP_Y, z=2)
    c.px(4 - lunge, 8 + b, 6, (0, 0, 1), E.MOUTH)
    wy = 1 if pose in ("windup1", "attack0") else 3
    c.sphere(10 - lunge, wy + b, 3.6, 2, E.WING, z=4)
    c.sphere(13 - lunge, wy + 1 + b, 3, 1.8, E.WING, z=3)
    return c.render()


def bat(pose):
    """Летучая мышь: на замахе крылья вверх и в стороны, в пике — крылья назад, тело вниз-вперёд."""
    c = Canvas(30, 20)
    dive = {"attack0": 3, "attack1": 2}.get(pose, 0)
    wide = pose.startswith("windup")
    for side in (-1, 1):
        if dive:
            tip, elbow = (15 + side * 9, 1), (15 + side * 6, 4)
        else:
            tip = (15 + side * (14 if wide else 11), 1 if wide else 12)
            elbow = (15 + side * 8, 3 if wide else 10)
        for k in range(9):
            t = k / 8
            ex = elbow[0] + (tip[0] - elbow[0]) * t
            ey = elbow[1] + (tip[1] - elbow[1]) * t + 3 * t * (1 - t) * 2
            E._line(c, 15 + side * 2, 10 + dive, ex, ey, 1, E.BAT_WING, n=10)
        E._line(c, 15 + side * 2, 9 + dive, elbow[0], elbow[1], 2, E.BAT, n=6)
        E._line(c, elbow[0], elbow[1], tip[0], tip[1], 2, E.BAT, n=6)
    c.sphere(15 - dive, 10 + dive, 3.4, 4, E.BAT, z=3)
    c.px(14 - dive, 9 + dive, 6, (0, 0, 1), E.MOUTH if pose == "hurt" else E.BAT_EYE)
    c.px(16 - dive, 9 + dive, 6, (0, 0, 1), E.MOUTH if pose == "hurt" else E.BAT_EYE)
    if dive:
        c.px(15 - dive, 12 + dive, 7, (0, 0, 1), E.TEETH)
    return c.render()


def undead(pose):
    """Мертвец: на замахе заносит руки над головой, на ударе обрушивает их вперёд."""
    c = Canvas(26, 32)
    up = {"windup0": 6, "windup1": 10}.get(pose, 0)
    hit = {"attack0": 1, "attack1": 2}.get(pose, 0)
    back = 2 if pose == "hurt" else 0
    c.capsule(12, 22, 10, 30, 1.3, E.BONE_DARK, z=-3)
    c.capsule(16, 22, 17, 30, 1.3, E.BONE, z=-2)
    c.sphere(15 + back, 19, 6.5, 8, E.SHROUD, z=0)
    for x, y in ((10, 27), (13, 28), (17, 27), (20, 26)):
        c.cone(x + back, 23, y, 1.6, E.SHROUD_DARK, z=1)
    c.sphere(14 + back - hit, 13, 4.6, 3.2, E.BONE, z=1)
    if up:                                               # руки над головой
        c.capsule(12, 12, 8, 12 - up, 1.1, E.BONE, z=5)
        c.capsule(15, 12, 12, 11 - up, 1.0, E.BONE_DARK, z=-1)
        c.sphere(8, 11 - up, 1.6, 1.4, E.BONE, z=6)
        c.sphere(12, 10 - up, 1.4, 1.3, E.BONE_DARK, z=-1)
    else:                                                # руки вперёд-вниз (удар) или вперёд
        reach = 3 + hit * 2
        c.capsule(12 - hit, 12, 12 - reach - 6, 16 + hit * 2, 1.1, E.BONE, z=5)
        c.capsule(15 - hit, 13, 12 - reach - 4, 19 + hit, 1.0, E.BONE_DARK, z=-1)
        c.sphere(12 - reach - 7, 17 + hit * 2, 1.6, 1.4, E.BONE, z=6)
    hx = 10 + back - hit * 2
    c.sphere(hx, 7 + hit, 4.2, 4.4, E.BONE, z=3)
    c.sphere(hx + 2, 5 + hit, 4.6, 3.2, E.SHROUD_DARK, z=4, keep=lambda x, y: y <= 5 + hit)
    c.sphere(hx - 2, 10 + hit + (1 if up else 0), 2.6, 1.6, E.BONE_DARK, z=4)
    eye = E.GRAVE_EYE_HI if (up or hit) else E.GRAVE_EYE
    c.px(hx - 2, 7 + hit, 9, (0, 0, 1), eye)
    c.px(hx, 7 + hit, 9, (0, 0, 1), eye)
    c.px(hx - 3, 10 + hit + (1 if up else 0), 9, (0, 0, 1), E.MOUTH)
    c.occlude(0, 29, 25, 31, 0.5)
    return c.render()


DRAW = {"wolf": wolf, "boar": boar, "bear": bear, "slime": slime, "spider": spider, "wasp": wasp, "bat": bat, "undead": undead}
FLAT_DEATH = {"slime", "undead"}       # не переворачиваются, а оседают


def _dead(img, kind, k):
    """Смерть из кадра урона: k=0 — заваливается, k=1 — лежит (на спине, лапами вверх) и темнеет."""
    w, h = img.size
    if kind in FLAT_DEATH:
        sy = 0.6 if k == 0 else 0.35
        body = img.resize((int(w * (1.1 if k else 1.05)), max(1, int(h * sy))), Image.NEAREST)
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        out.alpha_composite(body.crop((0, 0, min(w, body.width), body.height)), (0, h - body.height))
    elif k == 0:
        out = img.rotate(-28, resample=Image.NEAREST, center=(w / 2, h - 3))
    else:
        flipped = img.transpose(Image.FLIP_TOP_BOTTOM)
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        out.alpha_composite(flipped, (0, int(h * 0.3)))     # спиной к земле
        out = out.crop((0, 0, w, h))
    return ImageEnhance.Brightness(out).enhance(0.8 if k == 0 else 0.62)


def rows(kind, walk_frames):
    """Три ряда кадров для листа врага."""
    fn = DRAW[kind]
    poses = {p: fn(p) for p in POSES}
    row1 = [poses["windup0"], poses["windup1"], poses["attack0"], poses["attack1"]]
    row2 = [poses["hurt"], _dead(poses["hurt"], kind, 0), _dead(walk_frames[0], kind, 1)]
    return [walk_frames, row1, row2]


def sheet(kind, walk_frames):
    rs = rows(kind, walk_frames)
    w, h = walk_frames[0].size
    cols = max(len(r) for r in rs)
    out = Image.new("RGBA", (w * cols, h * len(rs)), (0, 0, 0, 0))
    for y, r in enumerate(rs):
        for x, f in enumerate(r):
            assert f.size == (w, h), (kind, f.size, (w, h))
            out.alpha_composite(f, (x * w, y * h))
    return out
