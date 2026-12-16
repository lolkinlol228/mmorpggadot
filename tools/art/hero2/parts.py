# Части героя, нарисованные вручную по образцу SpriteCook (art/spritecook/hero_base.png).
# Каждая часть — ASCII-карта: буква = цвет палитры, '.' = пусто. (x, y) — куда ставится в кадре 20x48.
PAL = {
 'o': '1c1517',
 'H': '8f5a33', 'h': '693b20', 'j': '452514',            # волосы
 'S': 'f2b78c', 's': 'd3906a', 'z': 'a8664a',            # кожа
 'E': '2a1c18', 'w': 'f4ecdc',                            # глаза
 'L': 'ebe2cc', 'l': 'c8b79c', 'm': '9b8870',            # льняная рубаха
 'V': 'a5683d', 'v': '7d4a2a', 'u': '56301b',            # кожаный жилет
 'B': '3a302c', 'b': '271f1c', 'M': 'd2ad5f',            # ремень, пряжка
 'P': '414950', 'p': '2f353b', 'q': '20252a',            # штаны
 'K': '93603a', 'k': '6d4428', 'n': '4a2a18',            # сапоги
}
# Слои, которые раса перекрашивает
SKIN = 'Ssz'
HAIR = 'Hhj'

FRONT = {
 'head': ((4, 0), [
  '...o.oooo...',
  '..oHoHHHHo..',
  '.oHHHHhHHHo.',
  'oHHhHHHhHHHo',
  'oHhHHhHHhHho',
  'ohHhhHhhHhho',
  'ohhSShShhhjo',
  'ojSSSSSSSSjo',
  'ohSESSSSESho',
  'ozSESSSSESzo',
  '.osSSSsSSso.',
  '..osSzzSso..',
  '...oossoo...',
 ]),
 'torso': ((3, 12), [
  '.....oSso.....',
  '...ooLssLoo...',
  '.ooVVvLLvVVoo.',
  'oVVVVvLLvVVVvo',
  'oVVVVVvLvVVVvo',
  'oVVVVVvlvVVvvo',
  '.oVVVVVuVVVvo.',
  '.oVVVVVuVVVvo.',
  '.ovVVVVuVVvvo.',
  '.oBBBBMMBBBbo.',
  '.obbbbMMbbbbo.',
  '.ovVVvuuvVvuo.',
  '.ovVVvuuvVvuo.',
  '.ouvvo..ovuuo.',
  '..ooo....ooo..',
 ]),
 'arm_l': ((1, 14), [
  '..oo','.oLL','oLLl','oLLl','oLlo','oLlo','omlo',
  'oSso','oSso','oSso','oSso','oSzo','osso','.oo.',
 ]),
 'arm_r': ((15, 14), [
  'oo..','lLo.','lLlo','llmo','olmo','olmo','omlo',
  'oSso','oSso','oSzo','oszo','oszo','oszo','.oo.',
 ]),
 'leg_l': ((4, 24), [
  'oPPPpo','oPPPpo','oPPPpo','oPPPpo','oPPppo','oPPppo','oPPPpo','oPPppo','oPPppo','oPpppo',
  'oKKKko','oKKKKo','onnnno','oKKkno','oKKkno','oKKkno','oKKkno','oKKkno','oKKkko','oKKKko','onnnno','.oooo.',
 ]),
 'leg_r': ((10, 24), [
  'opppqo','opppqo','oPppqo','oPppqo','oPppqo','oPpqqo','oPPpqo','oPppqo','oPpqqo','opqqqo',
  'oKKkko','oKKKko','onnnno','oKkkno','oKkkno','oKkkno','oKkkno','oKkkno','oKkkno','oKKkko','onnnno','.oooo.',
 ]),
}

BACK = {
 'head': ((4, 0), [
  '...o.oooo...',
  '..oHoHHHHo..',
  '.oHHHHhHHHo.',
  'oHHhHHHhHHHo',
  'oHhHHhHHhHho',
  'ohHhhHhhHhho',
  'ohhHhhhHhhho',
  'ojhhHhhhhhjo',
  'ojhhhhhhhhjo',
  'ozjhhjhhhjzo',
  '.ojjhjjhjjo.',
  '..ojjjjjjo..',
  '...oossoo...',
 ]),
 'torso': ((3, 12), [
  '.....oSso.....',
  '...oolLLloo...',
  '.ooVVVVVVVVoo.',
  'oVVVVVVVVVVVvo',
  'oVVVVVVVVVVvvo',
  'oVVVVVVuVVVvvo',
  '.oVVVVVuVVVvo.',
  '.oVVVVVuVVVvo.',
  '.ovVVVVuVVvvo.',
  '.oBBBBBBBBBbo.',
  '.obbbbbbbbbbo.',
  '.ovVVvuuvVvuo.',
  '.ovVVvuuvVvuo.',
  '.ouvvo..ovuuo.',
  '..ooo....ooo..',
 ]),
}
for _k in ('arm_l', 'arm_r', 'leg_l', 'leg_r'):
    BACK[_k] = FRONT[_k]

SIDE = {   # лицом вправо
 'head': ((4, 0), [
  '....oooo.....',
  '..ooHHHHoo...',
  '.oHHHhHHHHo..',
  'oHHhHHHHhHHo.',
  'oHhHHhHHHHHo.',
  'ohHhhHhhHhHo.',
  'ohhhhhhhShSo.',
  'ojhhhhhSSSSo.',
  'ojhhhhSSSESo.',
  '.ojhszSSSESSo',
  '.ojhhsSSSSSo.',
  '..ojjosSSzso.',
  '....oosssoo..',
 ]),
 'torso': ((5, 12), [
  '.....osSo..',
  '...oVlLLo..',
  '..oVVVvLLo.',
  '.ovVVVVvLLo',
  '.ovVVVVVvLo',
  'ovVVVVVVVvo',
  'ovVVVVVVVvo',
  '.ovVVVVVVvo',
  '..ovVVVVVvo',
  '..oBBBBBBMo',
  '..obbbbbbMo',
  '..ouvVVVVvo',
  '..ouvVVVVvo',
  '..ouvvvvvvo',
  '...oooooo..',
 ]),
 'arm': ((7, 14), [
  '.ooo.','oLLLo','oLLLo','oLLlo','oLLlo','oLLlo','omllo',
  '.oSso','.oSso','.oSso','.oSso','.oSzo','.osso','..oo.',
 ]),
 'leg': ((7, 24), [
  'oPPPpo','oPPPpo','oPPPpo','oPPPpo','oPPPpo',
  'oPPPpo','oPPPpo','oPPPpo','oPPppo','oPPppo',
  'oKKKKo','oKKKKo','onnnno','oKKKko','oKKKko','oKKKko','oKKKko','oKKKko','oKKKkKo.','oKKKKKKo','onnnnnno','.oooooo.',
 ]),
}
