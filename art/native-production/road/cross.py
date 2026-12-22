"""Мелочи Перекрёстка: стакан напёрсточника и три знака мастеров на досках. python art/native-production/road/cross.py"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, PROPS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"coin": "ffe6a0 e0ac50 9a6c34 442c1c", "way": "d8b080 a87c50 74543a 32241c"}.items()})


def cup():
    p = Pic(16, 17)
    p.part("way", ("p", [(5, 2), (10, 2), (13, 14), (2, 14)]), lit=2, dark=2)
    p.part("coin", ("r", [3, 9, 12, 10]), line=False)
    p.dots(WHITE, (5, 4), (5, 5))
    return p


def mark(k):
    p = Pic(26, 22)
    p.part("way", ("p", [(2, 3), (23, 2), (24, 18), (3, 19)]), lit=1, dark=1)
    p.dots(DARK, (4, 5), (21, 4), (5, 17), (22, 16))
    if k == 0:                                                      # ковш
        p.part("iron", ("p", [(5, 10), (13, 10), (12, 15), (7, 15)]), ("l", [(13, 10), (20, 6)], 2))
    elif k == 1:                                                    # клещи
        p.part("iron", ("l", [(8, 17), (13, 10)], 2), ("l", [(18, 17), (13, 10)], 2), ("l", [(13, 10), (9, 7)], 2), ("l", [(9, 7), (11, 4)], 2), ("l", [(13, 10), (17, 7)], 2), ("l", [(17, 7), (15, 4)], 2))
    else:                                                           # молот
        p.part("leather", ("l", [(13, 8), (13, 17)], 2))
        p.part("iron", ("r", [7, 5, 19, 9]))
    return p


if __name__ == "__main__":
    save(PROPS, "cross_cup", [cup()])
    save(PROPS, "cross_marks", [mark(k) for k in range(3)])
