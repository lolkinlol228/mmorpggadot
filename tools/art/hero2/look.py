"""Раса = телосложение (ширина плеч/головы, рост ног, длина корпуса) + своя стартовая одежда (перекраска)
+ накладки (уши, клыки, борода, хвост, длинные волосы). Анимации общие: тело перестраивается из тех же частей."""
import copy
from parts import PAL, FRONT, BACK, SIDE

# одежда: перекраска жилета (V v u), рубахи/рукавов (L l m), штанов (P p q), сапог (K k n), ремня (B b M)
OUTFITS = {
 'vest':    {},
 'ranger':  {'V': '5f8a4a', 'v': '466d37', 'u': '2f4a26', 'L': 'e7dfbf', 'l': 'c2b591', 'm': '978a68',
             'P': '6b5038', 'p': '533c29', 'q': '3a2a1c', 'K': 'b08a5a', 'k': '8a6a42', 'n': '5e472c', 'M': 'c9d2c4'},
 'mail':    {'V': '9aa2a8', 'v': '737b82', 'u': '4e555b', 'L': 'b8473a', 'l': '8c3229', 'm': '62221c',
             'P': '5a4632', 'p': '433423', 'q': '2c2218', 'K': '4f4844', 'k': '3a3431', 'n': '262220', 'M': 'd8b45a'},
 'raider':  {'V': '6e3a2a', 'v': '532a1e', 'u': '381c14', 'L': 'S', 'l': 's', 'm': 'z',
             'P': '5d5a52', 'p': '45433d', 'q': '2f2d29', 'K': '3f3229', 'k': '2e241d', 'n': '1f1813', 'M': 'a9a9a0'},
 'shroud':  {'V': '5a4a6e', 'v': '45375a', 'u': '2e2440', 'L': '9b9a94', 'l': '77766f', 'm': '55544e',
             'P': '2e2b33', 'p': '211f26', 'q': '16141a', 'K': '3d3644', 'k': '2c2632', 'n': '1d1922', 'M': '8fd6c8'},
 'rogue':   {'V': '3c7a82', 'v': '2c5d64', 'u': '1e4046', 'L': 'e9dcbc', 'l': 'c6b48d', 'm': '9a8862',
             'P': 'a3875d', 'p': '806845', 'q': '5a4830', 'K': '5a3d2a', 'k': '432d1f', 'n': '2c1e14'},
 'rags':    {'V': '9a8a3a', 'v': '75682a', 'u': '4f461c', 'L': '8a6a4a', 'l': '6a5038', 'm': '4a3626',
             'P': '6d5a48', 'p': '524336', 'q': '382d24', 'K': '5b4a3a', 'k': '43362a', 'n': '2c231b', 'M': '8a8a80'},
}

RACES = {
 #          кожа/волосы/глаза                                                                 одежда    плечи голова рост корпус
 'human':  ({}, 'vest', 0, 0, 1.00, 0),
 'elf':    ({'S': 'f6d2ad', 's': 'dcab85', 'z': 'b07e5e', 'H': 'ecd27e', 'h': 'c79f4c', 'j': '8a6630', 'E': '2f5e44'}, 'ranger', 0, 0, 1.14, 0),
 'dwarf':  ({'S': 'eca482', 's': 'c67e5d', 'z': '96553f', 'H': 'c75e2e', 'h': '933d1f', 'j': '5e2514'}, 'mail', 2, 2, 0.62, 0),
 'orc':    ({'S': '8fae5a', 's': '6c8c40', 'z': '4c662c', 'H': '2e2a2a', 'h': '211d1d', 'j': '151212', 'E': '7a1d12'}, 'raider', 4, 2, 1.10, 0),
 'undead': ({'S': 'b2bdb6', 's': '8c9893', 'z': '646f6a', 'H': '8a8478', 'h': '66615a', 'j': '46423d', 'E': '74f0dc'}, 'shroud', 0, 0, 1.00, 0),
 'felin':  ({'S': 'efc489', 's': 'd09d63', 'z': 'a67344', 'H': 'e3923f', 'h': 'b5672b', 'j': '7c411b', 'E': '3f7a2a', 'r': 'f0a3a8'}, 'rogue', 0, 0, 0.96, 0),
 'goblin': ({'S': 'b4c15e', 's': '8e9c40', 'z': '64702a', 'H': '4a3a2c', 'h': '352a20', 'j': '231b14', 'E': 'c8432a'}, 'rags', 0, 0, 0.55, 2),
}

# накладки в координатах parts.py (кадр 20 в ширину, земля y=45); 'under' — под головой, 'over' — поверх
OVER = {
 'elf': {
  'front': [('under', (2, 5), ['o...', 'zo..', 'oSo.', '.oSo', '..oo']), ('under', (14, 5), ['...o', '..oz', '.oSo', 'oSo.', 'oo..']),
            ('over', (3, 7), ['oh', 'oh', 'oH', 'oh', 'oh', '.o']), ('over', (15, 7), ['ho', 'ho', 'Ho', 'ho', 'ho', 'o.'])],
  'back':  [('under', (2, 5), ['o...', 'zo..', 'oSo.', '.oSo', '..oo']), ('under', (14, 5), ['...o', '..oz', '.oSo', 'oSo.', 'oo..']),
            ('over', (4, 11), ['ohHHhHHhHHho', 'ohHhHHhHHhho', '.ohhHhhHhho.', '..oojjjjoo..'])],
  'side':  [('over', (6, 5), ['o...', 'zo..', 'oSo.', '.oSo', '..oo']), ('over', (4, 10), ['ohho', 'ohHo', 'ohho', 'ohjo', '.oo.'])],
 },
 'goblin': {
  'front': [('under', (0, 7), ['oo...', 'oSSoo', '.ozSS', '..ooo']), ('under', (15, 7), ['...oo', 'ooSSo', 'SSzo.', 'ooo..'])],
  'back':  [('under', (0, 7), ['oo...', 'oSSoo', '.ozSS', '..ooo']), ('under', (15, 7), ['...oo', 'ooSSo', 'SSzo.', 'ooo..'])],
  'side':  [('over', (4, 7), ['oo...', 'oSSoo', '.ozSs', '..ooo'])],
 },
 'felin': {   # кошачьи уши: треугольник с розовым внутри, хвост
  'front': [('over', (4, -3), ['o....', 'oHo..', 'oHro.', 'oHrHo']), ('over', (11, -3), ['....o', '..oHo', '.orHo', 'oHrHo'])],
  'back':  [('over', (4, -3), ['o....', 'oHo..', 'oHHo.', 'oHHHo']), ('over', (11, -3), ['....o', '..oHo', '.oHHo', 'oHHHo']),
            ('over', (9, 23), ['oHo', 'oHo', 'ohHo', '.ohHo', '.ohHo', '..oHo', '..oHo', '.oHho', 'oHho', 'oHo', '.o'])],
  'side':  [('under', (9, -2), ['o...', 'ojo.', 'ojjo']), ('over', (6, -3), ['o....', 'oHo..', 'oHro.', 'oHrHo']),
            ('back', (0, 17), ['oo....', 'oHo...', 'oHo...', 'oHo...', 'ohHo..', '.ohHoo', '..ohHHo', '...ooo.'])],
 },
 'dwarf': {
  'front': [('over', (4, 9), ['..H......H..', '.oHHHSSHHHo.', '.ohHHhhHHho.', 'ohHHhHHhHHho', '.ohHHHHHHho.', '..ohHHHHho..', '...ohhhho...', '....oooo....'])],
  'side':  [('over', (9, 9), ['...hH.', '..ohHHo', '.ohHHHo', '.ohHHHo', '..ohHHo', '...ohho', '....oo.'])],
 },
}


# орк: бритая голова с гребнем, тяжёлые брови, нижние клыки торчат вверх из тёмного рта
ORC_FRONT = ['....oooo....', '...ohHHho...', '.ooohHHhooo.', 'oSSSohhoSSSo', 'oSSSShhSSSso', 'oSSSSSSSSSso',
             'ozzzSSSSzzzo', 'oSzESSSSEzso', 'osSESSSSESso', 'osSSSssSSSso', 'oswSSSSSSwso', '.owoooooowo.', '..osssssso..']
ORC_BACK = ['....oooo....', '...ohHHho...', '.ooohHHhooo.', 'oSSSohhoSSSo', 'oSSSShhSSSso', 'oSSSShhSSSso', 'osSSShhSSSso',
            'osSSSShSSSso', 'osSSSSSSSSso', 'ozsSSSSSSszo', '.ozsssssszo.', '..ozzzzzzo..', '...oossoo...']
ORC_SIDE = ['...ooooo.....', '..ohHHHho....', '.oShhhhhSo...', 'oSSSSSSSSSo..', 'oSSSSSSSSSSo.', 'osSSSSSSSSSo.',
            'osSSSSzzzzSo.', 'osSSSSSSzESo.', 'ozsSSSSSSESo.', '.ozsSSSSSSSSo', '.ozssSSSSwSo.', '..ozzosSowoo.', '....oosssoo..']


def widen(rows, cols):
    out = []
    for r in rows:
        for c in sorted(cols, reverse=True):
            r = r[:c + 1] + r[c] + r[c + 1:]
        out.append(r)
    return out


def sub_rows(rows, at, repl):
    rows = list(rows); rows[at] = repl; return rows


class Look:
    def __init__(self, race='human', outfit=None):
        skin, default_outfit, shoulders, head, height, short = RACES[race]
        self.race = race
        self.pal = dict(PAL); self.pal['r'] = 'f0a3a8'
        self.pal.update({k: v for k, v in skin.items()})
        for k, v in OUTFITS[outfit or default_outfit].items():
            self.pal[k] = self.pal[v] if v in self.pal and len(v) == 1 else v   # 'S' — голые руки цветом кожи
        self.height = height
        self.over = OVER.get(race, {})
        F, B, S = copy.deepcopy(FRONT), copy.deepcopy(BACK), copy.deepcopy(SIDE)
        if race == 'orc':   # клыки снизу вверх из тёмного рта, тяжёлые брови
            F['head'] = (F['head'][0], ORC_FRONT); B['head'] = (B['head'][0], ORC_BACK); S['head'] = (S['head'][0], ORC_SIDE)
        if race == 'undead':
            F['head'] = (F['head'][0], sub_rows(F['head'][1], 11, '..osSooSso..'))
        self.head_dx = 0
        if head:
            half = head // 2
            for P in (F, B):
                (x, y), rows = P['head']; P['head'] = ((x - half, y), widen(rows, [2, 9] if half == 1 else [2, 3, 8, 9]))
            self.head_dx = half
        self.sh = shoulders // 2
        if shoulders:
            cols = [4, 9] if shoulders == 2 else [3, 4, 9, 10]
            for P in (F, B):
                (x, y), rows = P['torso']; P['torso'] = ((x - self.sh, y), widen(rows, cols))
                P['arm_l'] = ((P['arm_l'][0][0] - self.sh, P['arm_l'][0][1]), P['arm_l'][1])
                P['arm_r'] = ((P['arm_r'][0][0] + self.sh, P['arm_r'][0][1]), P['arm_r'][1])
                lc = [2] * 1 if self.sh == 1 else [2, 3]
                P['leg_l'] = ((P['leg_l'][0][0] - self.sh, P['leg_l'][0][1]), widen(P['leg_l'][1], lc))
                P['leg_r'] = ((P['leg_r'][0][0], P['leg_r'][0][1]), widen(P['leg_r'][1], lc))
            (x, y), rows = S['torso']; S['torso'] = ((x - self.sh, y), widen(rows, [4] * 1 if self.sh == 1 else [4, 5]))
        if short:   # укороченный корпус: убрать ряды жилета под грудью и в рукаве
            for P in (F, B):
                (x, y), rows = P['torso']; P['torso'] = ((x, y), rows[:6] + rows[6 + short:])
                for k in ('arm_l', 'arm_r'):
                    (x, y), rows = P[k]; P[k] = ((x, y), rows[:4] + rows[4 + short:])
            (x, y), rows = S['torso']; S['torso'] = ((x, y), rows[:6] + rows[6 + short:])
        self.short = short
        self.F, self.B, self.S = F, B, S
