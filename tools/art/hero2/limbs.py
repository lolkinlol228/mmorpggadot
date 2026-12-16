"""Конечности сбоку со сгибом в суставах (по гайду Slynyrd): бедро -> колено -> лодыжка, плечо -> локоть -> кисть.
Каждый сегмент — стопка рядов-«срезов» (брючина, голенище, рукав), уложенных вдоль линии сустав-сустав;
если ряд сдвинулся больше чем на пиксель, промежуток заполняется, чтобы контур не рвался."""
import math

THIGH = ['oPPPpo'] * 7
SHIN = ['oPPppo'] * 3 + ['oKKKKo', 'oKKKKo', 'onnnno'] + ['oKKKko'] * 5
FOOT = ['oKKKkKo.', 'oKKKKKKo', 'onnnnnno', '.oooooo.']
FOOT_TOE = ['.oKKKKo.', '.oKKKKKo', '..onnnno', '...oooo.']   # пятка поднята — толчок носком
UPPER = ['.LLL.', 'oLLLo', 'oLLLo', 'oLLlo', 'oLLlo', 'omllo']
FORE = ['.oSso', '.oSso', '.oSso', '.oSso', '.oSzo']
HAND = ['.osso', '..oo.']


def _segment(stamps, x0, y0, x1, y1, rows):
    """Уложить ряды rows от (x0,y0) до (x1,y1). stamps: список (x, y, row)."""
    n = max(1, y1 - y0 + 1)
    prev = None
    for i in range(n):
        t = i / max(1, n - 1) if n > 1 else 0
        x = round(x0 + (x1 - x0) * t)
        r = rows[min(len(rows) - 1, int(t * len(rows) - 1e-9)) if t < 1 else len(rows) - 1]
        y = y0 + i
        if prev is not None and abs(x - prev) > 1:
            step = 1 if x > prev else -1
            for xx in range(prev + step, x, step):
                stamps.append((xx, y, r))
        stamps.append((x, y, r))
        prev = x
    return prev


def leg(hip_x, hip_y, thigh_deg, shin_deg, scale=1.0, toe=False):
    """Возвращает (stamps, низ ступни). Углы — от вертикали, + вперёд (вправо)."""
    L1, L2 = 6.5 * scale, 10.5 * scale
    a, b = math.radians(thigh_deg), math.radians(shin_deg)
    kx, ky = hip_x + L1 * math.sin(a), hip_y + L1 * math.cos(a)
    ax, ay = kx + L2 * math.sin(b), ky + L2 * math.cos(b)
    st = []
    ky_i = round(ky)
    shin = SHIN
    thigh = THIGH
    if scale != 1.0:
        thigh = THIGH[:1] * 0 + ['oPPPpo'] * max(2, round(7 * scale))
        shin = ['oPPppo'] * max(1, round(3 * scale)) + ['oKKKKo', 'oKKKKo', 'onnnno'] + ['oKKKko'] * max(2, round(5 * scale))
    _segment(st, hip_x, hip_y, round(kx), ky_i, thigh)
    last = _segment(st, round(kx), ky_i + 1, round(ax), round(ay), shin)
    foot = FOOT_TOE if toe else FOOT
    for i, r in enumerate(foot):
        st.append((last, round(ay) + 1 + i, r))
    return st, round(ay) + len(foot)


def leg_drop(thigh_deg, shin_deg, scale=1.0):
    """Сколько рядов от бедра до низа ступни."""
    L1, L2 = 6.5 * scale, 10.5 * scale
    return round(L1 * math.cos(math.radians(thigh_deg)) + L2 * math.cos(math.radians(shin_deg))) + 1 + len(FOOT)


def arm(sh_x, sh_y, upper_deg, fore_deg):
    a, b = math.radians(upper_deg), math.radians(fore_deg)
    L1, L2 = 6, 5.5
    ex, ey = sh_x + L1 * math.sin(a), sh_y + L1 * math.cos(a)
    wx, wy = ex + L2 * math.sin(b), ey + L2 * math.cos(b)
    st = []
    _segment(st, sh_x, sh_y, round(ex), round(ey), UPPER)
    last = _segment(st, round(ex), round(ey) + 1, round(wx), round(wy), FORE)
    for i, r in enumerate(HAND):
        st.append((last, round(wy) + 1 + i, r))
    return st
