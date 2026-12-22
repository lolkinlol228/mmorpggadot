"""Краска врагов: у каждого цвет основы заменяется своим, снаружи тёмный контур, на гранях свет сверху."""
import numpy as np
from scipy import ndimage as nd

rgb = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
SIZE = {"wolf": (40, 26), "boar": (42, 28), "bear": (52, 40), "spider": (40, 28), "wasp": (28, 26), "bat": (36, 26), "slime": (30, 26),
        "ringer": (34, 38), "shell": (42, 32), "golem": (58, 58), "warden": (62, 64)}
COAT = {k: [tuple(rgb(c) for c in p.split(":")) for p in v.split()] for k, v in {
    "wolf": "252a2b:262b3d 3b3d43:47506a 585b64:77839c 7b7d86:a3aebd a5a59e:d8d6cc d0c8b7:f4efe0",
    "boar": "222b2b:2f2230 453c2a:553331 624b36:7d4a35 79573b:a5683f a17b50:c98d52 c6bda5:f0dcae e0d4ba:fff3d0",
    "bear": "222b2b:2d2130 453c2a:55333a 624b36:77463a 79573b:9c5f40 a17b50:c98d55 b6a17b:e8c48a",
    "spider": "222b2b:241f36 34343e:3a3154 494752:584a78 7b4f43:963c3c 65557a:8d76b4 9c6250:d8623f c6bda5:ffd98a",
    "wasp": "222b2b:2a2230 453c2a:63402f a17b50:d08a30 87908c:93a9b6 d6ae64:f6c445 c6bda5:c6d6da e0d4ba:eef2ea",
    "bat": "222b2b:261f35 34343e:3f3453 494752:61507a 7b4f43:8c3a4a 62616b:83709c 9c6250:c45a55 a7a396:e6d9c4",
    "slime": "222b2b:173a42 294638:23635a 41685a:3f9a78 66907a:76c98c 99b591:c8f0a8",
    "ringer": "222b2b:29203a 34343e:41335c 453c2a:5a3436 79573b:864a3a a17b50:c08045 c6bda5:cdb492 e0d4ba:f2e4c6",
    "shell": "222b2b:24283a 34343e:3b4360 494752:55617e 62616b:7b8ca2 9c6250:ff8a4a 87908c:b4c6c4 d6ae64:ffdc7a c6bda5:fff2c8",
    "golem": "34343e:3c3a50 494752:5c5a6e 79573b:ff8a3a 62616b:85838e a7a396:c4bda6",
    "warden": "222b2b:23243a 34343e:384159 494752:53617e 79573b:9c4436 62616b:8492aa a17b50:c98b3e bd9a6a:e6b455 d6ae64:f8d67c c6bda5:fff0bc"}.items()}
# какой тон ловит свет сверху и каким становится
SHINE = {"wolf": (2, "a3aebd"), "boar": (3, "c98d52"), "bear": (3, "bd7a4b"), "spider": (2, "7c6aa4"), "bat": (2, "83709c"), "slime": (3, "c8f0a8"),
         "shell": (3, "a0b2be"), "golem": (3, "aaa69f"), "warden": (4, "b6c2cc"), "ringer": (3, "a8603f")}
CALM = ("ringer", "warden", "golem", "boar", "slime")                  # одиночные точки сливаются с соседями


def tones(kind, cell):
    """Номер тона в каждой точке, -1 пусто. Мелкие обрывки соседних кадров убраны."""
    m = cell[..., 3] > 200
    lab, n = nd.label(m, np.ones((3, 3)))
    for i in range(1, n + 1):
        if (lab == i).sum() < 5:
            m &= lab != i
    keys = np.array([a for a, _ in COAT[kind]])
    t = ((cell[..., None, :3].astype(int) - keys) ** 2).sum(-1).argmin(-1)
    t[~m] = -1
    if kind in CALM:
        src = t.copy()
        for y, x in zip(*np.where(m)):
            if 0 < y < t.shape[0] - 1 and 0 < x < t.shape[1] - 1:
                near = np.delete(src[y - 1:y + 2, x - 1:x + 2].ravel(), 4)
                if src[y, x] not in near:
                    v, c = np.unique(near[near >= 0], return_counts=True)
                    if len(v):
                        t[y, x] = v[c.argmax()]
    return t


def ink(out, m, color):
    ring = nd.binary_dilation(m) & (out[..., 3] == 0)
    out[ring] = (*color, 255)


def coat(kind, t):
    colors = np.array([b for _, b in COAT[kind]])
    m = t >= 0
    c = colors[t]
    if kind in SHINE:
        j, light = SHINE[kind]
        lum = np.where(t < 0, -1, (colors @ [0.3, 0.59, 0.11])[t])
        c[(t == j) & (np.roll(lum, 1, 0) < lum - 15) & (np.roll(t, -1, 0) == j)] = rgb(light)
    if kind == "warden":                                               # один тон основы - и фартук, и тень на бронзе
        cloth = np.zeros_like(m)
        lab, n = nd.label(t == 3)
        metal = nd.binary_dilation(t == 6, iterations=3)
        for i in range(1, n + 1):
            q = lab == i
            if q.sum() >= 6 and (q & metal).sum() < q.sum() * 0.4:
                cloth |= q
        c[(t == 3) & ~cloth] = rgb("8c5630")
        c[cloth & ~np.roll(cloth, 1, 1)] = rgb("c4604a")
        c[cloth & ~np.roll(cloth, -1, 1)] = rgb("6e2f33")
    out = np.zeros((*t.shape, 4), np.uint8)
    out[m] = np.dstack([c, np.full(t.shape, 255)])[m]
    # у осы и мыши усики и лапки и так тёмные: контур только вокруг цветного
    ink(out, m if kind not in ("wasp", "bat") else t > 0, tuple(int(v * 0.62) for v in colors[0]))
    return out
