"""Цвета материалов: свет, основной, тень, контур. Те же, что у построек; блики не ярче их."""
INK = [30, 27, 38]


def ramp(text, cap=178, soft=0.55):
    hi, mid, low, line = [[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in text.split()]
    hi = [h * soft + m * (1 - soft) for h, m in zip(hi, mid)]
    k = min(1.0, cap / max(1, hi[0] * 0.3 + hi[1] * 0.59 + hi[2] * 0.11))
    return [[int(v * k) for v in hi], [int(v * min(1, k + 0.04)) for v in mid], low, line]


R = {k: ramp(v) for k, v in {
    "dark": "57606a 3d444f 2b303a 1b1e27", "white": "e8e6de bdbfc2 878c98 4a4e5c", "steel": "c9cdc6 8f979b 5f6874 343a48",
    "iron": "8b8d94 62626e 454452 2a2833", "gold": "e6c37a b98a4a 7f5a36 47301f", "wood": "b98a58 8a6040 5f4330 35261f",
    "leather": "b07a4c 825638 5a3c2e 33231f", "boot": "85603f 5f4433 432f2a 281d1e", "cloth": "b8705a 94503f 693a36 3b2228",
    "linen": "e0d4ba bca98a 8d7a66 4f4340", "slate": "6d8190 4c5d6e 364454 222b39", "moss": "8aa06a 5f7d52 425d46 263a33",
    "violet": "9a80ac 6c5684 4a3c62 2b2440", "fur": "9c8468 6f5a48 4c3e38 2d2427", "bone": "e6dec6 bdb299 877d70 473f42",
    "fire": "ffe08a f29a45 c8552f 6a2b28", "ghost": "a8f0ee 5fc4cc 3a8794 22505e", "acid": "c4dc84 8bb05a 587a44 2f4232",
    "trim": "c0a878 94784e 66503a 3a2c26", "blush": "d08a72 b4705c 8a4a44 5a3036", "stone": "a7a396 76747a 53525e 302f3a",
    "moon": "d4dcec 98a8c8 64749c 343c58"}.items()}
R["trail"] = [[236, 240, 230], [214, 224, 222], [150, 170, 178], [95, 116, 128]]

SKIN = {k: ramp(v, 190) for k, v in {
    "light": "efc7a0 d79f78 a76f58 5e3a38", "mid": "d8a478 b57c56 865546 4a2f30", "dark": "a8745a 7f5342 5b3a34 33221f",
    "pale": "ead8c4 c9b09c 957c72 54444a", "green": "a3b07a 7a8c5c 566a4c 303f36", "olive": "b8b478 928c58 6a6644 3c3a2c",
    "moss": "8fb496 668a72 48665a 2a3e3a", "ash": "cfcabc a59f98 787274 433e46", "bluish": "b4c8d0 86a0ae 5e7484 34424e",
    "lime": "c0c86a 93a04a 67763e 384530", "khaki": "d0b478 a88a52 7a613e 463628", "greygreen": "b0bc9c 86947a 606e5e 363f3a"}.items()}
FUR = {k: ramp(v, 190) for k, v in {                                    # шерсть кошколюдов: песочная, серая, бурая
    "light": "e4bb84 bd8d55 8e6442 4c3429", "mid": "b4b0a8 8a8683 615d60 38343d", "dark": "8c6a56 64493f 463330 291e21"}.items()}
HAIR = {k: ramp(v) for k, v in {
    "brown": "8f6444 684532 4a3129 2a1d1f", "black": "5a5464 3f3b4a 2d2a36 1c1a23", "blond": "e6d08c c0a05c 8e703e 503c2a",
    "red": "c9704a 9c4a35 6d332e 3c2023", "white": "e8e6de bdbfc2 878c98 4a4e5c"}.items()}
EYES = {"brown": "6a4632", "blue": "4f7f9c", "green": "4f8a4e", "grey": "6f7a86", "amber": "c08a34", "violet": "8a5cb4",
        "red": "b8402e", "yellow": "cdb23a", "cyan": "6fd0dc"}
