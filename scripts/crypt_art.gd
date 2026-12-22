extends RefCounted
## Скелеты склепа: воин в undead.png, лучник и некромант в своих листах. Рисует art/foes/bake.py.
## 32 × 38, подошва на строке 34. Точки выпуска принадлежат кадру 4.
const CreatureArt = preload("res://scripts/creature_art.gd")
const TIPS = {"archer": Vector2(3, 18), "necromancer": Vector2(5, 10)}


func build(role: String, spec: Dictionary) -> Texture2D:
	if not TIPS.has(role):
		return CreatureArt.new().build("undead", spec)
	var kind := "undead_" + role
	return CreatureArt.new().build(kind, {"tex": load("res://assets/custom/actors/%s.png" % kind), "w": spec.w, "h": spec.h})
