"""Земля комнаты звонаря под колодцем: python art/terrain/ringer.py. Те же точки повторяет scripts/ringer.gd."""
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import noise
from sunken import bricks, pal, pick

ROOM = Path(__file__).resolve().parents[2] / "assets/custom/world/regions/ringer.png"


def room(w=400, h=270):
    """Комната 400×270: круглая шахта колодца над лестницей, сводчатая стена из старой кладки, сухой пол из плит."""
    WALL, FLOOR = pal("1d1b24", "34323d", "484650", "5d5a61", "75706f", "8f897f"), pal("24222b", "3a3740", "4a464c", "5b5555", "6c6561")
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32); rng = np.random.default_rng(5); out = np.zeros((h, w, 3), np.float32) + pal("0d1012")[0]
    left, right, top, face, low = 34, w - 34, 26, 62, h - 30
    n = (noise(rng, h, w, 34) - .5) * 9
    floor = (X > left + n) & (X < right + n) & (Y >= top + face) & (Y < low + n * .7)
    k, seam, lit = bricks(h, w, 22, 34, 9, .5); tone = np.random.default_rng(3).integers(0, 3, k.max() + 1)[k]
    t = 2 + (tone > 1) - (tone < 1) + lit * 1 - seam * 2; f = pick(FLOOR, t); wear = noise(rng, h, w, 26)
    f = np.where((wear > .72)[..., None] & ~seam[..., None], f * .9 + np.array([6, 10, 8]), f)
    out = np.where(floor[..., None], f, out)
    wall = (X > left + n) & (X < right + n) & (Y >= top) & (Y < top + face)
    k, seam, lit = bricks(h, w, 10, 19, 21, .5); tone = np.random.default_rng(8).integers(0, 4, k.max() + 1)[k]
    t = 2 + (tone > 1) - (tone < 1) + lit - seam * 2 - (Y < top + 8) - (Y > top + face - 5); out = np.where(wall[..., None], pick(WALL, t), out)
    copper = wall & (np.abs(Y - top - 45) < 2.5); out = np.where(copper[..., None], pick(pal("33545a", "4a7770", "6fa08c"), 1 + (Y < top + 44) - (X % 23 < 1)), out)     # медная полоса: звон сюда не проходит
    foot = floor & (Y < top + face + 7); out = np.where(foot[..., None], out * (.62 + .055 * (Y - top - face))[..., None], out)
    cx, cy = 200, top + face + 26; d = np.hypot((X - cx) / 44, (Y - cy) / 20)
    out = np.where((floor & (d < 1))[..., None], out * 1.18 + 7, out); out = np.where((floor & (d < .62))[..., None], out * 1.12 + 5, out)                                 # свет из шахты
    shaft = wall & (np.abs(X - cx) < 26); dd = np.abs(X - cx)
    out = np.where(shaft[..., None], pick(pal("16151d", "242532", "39404d", "586673"), (1 + (dd < 15) + (dd < 7) - (dd > 23)).astype(int)), out)
    rim = wall & (dd >= 26) & (dd < 32); out = np.where(rim[..., None], pick(WALL, 3 + (Y.astype(int) // 9) % 2 - (dd > 30) * 2 - (Y.astype(int) % 9 == 0) * 2), out)
    for i in range(8):                                                                                  # зарубки на стене: мальчик рос
        yy = top + face - 12 - i * 4; out[yy, 286:293 - (i % 2) * 2] = WALL[0]; out[yy + 1, 286:293 - (i % 2) * 2] = WALL[5]
    edge = np.minimum.reduce([X - left - n, right + n - X, low + n * .7 - Y]); out = np.where((floor & (edge < 9))[..., None], out * (.5 + .055 * edge.clip(0, 9))[..., None], out)
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(ROOM, optimize=True)


if __name__ == "__main__":
    room()
