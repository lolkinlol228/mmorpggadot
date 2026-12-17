extends RefCounted
## Кадры листов в раскладке из книги врагов (docs/BESTIARY_1_50.md), по 8 ячеек в ряду, лицом влево.
##   Обычный враг, 6 рядов: покой 4, шаг 8, три атаки по 6 (3 замах, 1 удар, 2 возврат), урон 1 + падение 4.
##   Босс, 8 рядов: покой 4, шаг 8, четыре атаки по 8 (4 замах, 1 удар, 3 возврат), урон 2 + падение 6, смена этапа 6.
## Раскладка узнаётся по числу рядов, поэтому файл художника можно просто положить вместо временного.

const NORMAL := 6
const BOSS := 8
const AFTER := 0.42              # секунд на удар и возврат
const ROAR := 0.9                # смена этапа


static func rows_of(sheet: Texture2D, h: int) -> int:
	return sheet.get_height() / h if sheet != null else 0


static func known(rows: int) -> bool:
	return rows in [NORMAL, BOSS]


## s: rows, moving, gait, idle, dying, death, windup (осталось), windup_dur, after (прошло с удара), row, hit, roar (осталось).
static func pose(s: Dictionary) -> Vector2i:
	var boss: bool = int(s.rows) == BOSS
	var last := int(s.rows) - (2 if boss else 1)
	if s.dying:
		return Vector2i(2 + mini(5, int(float(s.death) / 0.12)) if boss else 1 + mini(3, int(float(s.death) / 0.15)), last)
	if boss and float(s.roar) > 0.0:
		return Vector2i(mini(5, int((1.0 - float(s.roar) / ROAR) * 6.0)), last + 1)
	var row := 2 + clampi(int(s.row), 0, 3 if boss else 2)
	var ready := 4 if boss else 3
	if float(s.windup) > 0.0:
		return Vector2i(mini(ready - 1, int((1.0 - float(s.windup) / maxf(0.01, float(s.windup_dur))) * ready)), row)
	if float(s.after) < AFTER:
		return Vector2i(ready + mini(3 if boss else 2, int(float(s.after) / AFTER * (4 if boss else 3))), row)
	if float(s.hit) > 0.0:
		return Vector2i(int(float(s.hit) < 0.07) if boss else 0, last)
	if s.moving:
		return Vector2i(int(float(s.gait) * 9.0) % 8, 1)
	return Vector2i(int(float(s.idle) * 3.0) % 4, 0)
