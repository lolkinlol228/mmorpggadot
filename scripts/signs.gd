extends RefCounted
## Знаки над людьми и местами (рисунки — art/ui/signs.py): что нарисовано на табличке для каждой точки.

const SHEET := preload("res://assets/custom/ui/signs.png")
const SIZE := Vector2(17, 20)
const ORDER := ["talk", "quest", "bank", "shop", "market", "work", "travel", "fish", "enter", "leave", "camp", "water", "luck", "chest", "push",
	"look", "hand", "home", "frame", "barrel", "fire", "flower", "boat", "paw", "mushroom", "dig", "bell", "pick", "cloth"]      # как в signs.json
const KIND := {"talk": "talk", "bank": "bank", "shop": "shop", "market": "market", "board": "quest", "node": "pick"}
const ACTION := {"house": "home", "frame": "frame", "stone": "travel", "well": "water", "barrel": "barrel", "fire": "water", "ember": "fire", "flower": "flower",
	"enter": "enter", "leave": "leave", "fish": "fish", "chest": "chest", "workshop": "work", "smelter": "fire", "loom": "cloth", "cave": "enter", "exit": "leave", "camp": "camp", "spring": "water", "shrine": "luck",
	"boulder": "push", "cache": "chest", "road": "paw", "grove": "mushroom"}
# загадки, тайны и озеро различаются началом имени точки
const POINT := {"recall": "paw", "dig": "dig", "stash": "dig", "boat": "boat", "mirror": "hand", "light": "enter", "chest": "chest", "cocoon": "hand", "hollow": "look", "brazier": "fire", "post": "chest", "pipe": "bell",
	"listen": "look", "pillar": "hand", "lever": "hand", "cash": "chest", "bell": "bell", "crow": "hand", "note": "look", "hatch": "enter", "tower": "look", "severin": "look",
	"peaks": "look", "cairn": "hand", "weight": "hand", "basket": "chest", "niche": "dig",
	"woods": "look", "log": "hand", "wedge": "hand", "crate": "chest", "honey": "hand", "stump": "hand", "den": "look", "lamp": "fire",
	"wisp": "fire", "tim": "talk", "yana": "talk", "tap": "bell", "guild": "bell", "evedoor": "enter", "eveexit": "leave", "evevera": "talk", "evetake": "hand", "evehome": "home", "well": "water", "up": "leave", "diary": "look", "tongue": "bell", "gate": "hand", "til": "talk", "plans": "look", "shift": "look", "fate": "bell", "ivbell": "talk", "mitya": "talk", "master3": "talk", "cloth": "hand", "sail": "hand", "vane": "look", "valve": "hand", "chunk": "hand", "griffnest": "look", "fly": "hand", "mast": "bell", "bogchest": "chest", "plank": "hand", "bank": "hand", "luka": "talk", "lukahome": "talk", "watch": "look", "estate": "look", "gong": "bell", "bout": "hand", "shell": "luck", "ledger": "talk", "tell": "talk", "cup": "hand", "sleeve": "hand", "mark": "hand", "convoy": "talk", "zahra": "talk", "fekla": "talk", "balcony": "hand", "wheel": "hand", "vent": "hand", "store": "hand", "cargo": "chest", "chain": "look", "rise": "bell", "dew": "hand", "twin": "talk", "trust": "hand", "arch": "hand", "buried": "look", "clue": "look", "suspect": "talk", "accuse": "hand", "food": "hand"}


static func icon(s: Dictionary) -> String:
	if KIND.has(s.kind):
		return KIND[s.kind]
	var action := str(s.get("action", ""))
	if ACTION.has(action):
		return ACTION[action]
	return POINT.get(str(s.get("id", "")).get_slice(":", 1), "look")


## Табличка острым хвостиком в точку tip; near — под мышью или рядом с героем.
static func draw(ci: CanvasItem, s: Dictionary, tip: Vector2, near: bool) -> void:
	if str(s.get("id", "")).begins_with("riddle:log"):       # у брёвен вместо таблички стрелка (woods_view.gd)
		return
	var at := (tip - Vector2(SIZE.x / 2.0, SIZE.y)).round()
	var cell := Vector2(ORDER.find(icon(s)) * SIZE.x, SIZE.y if near else 0.0)
	ci.draw_texture_rect_region(SHEET, Rect2(at, SIZE), Rect2(cell, SIZE))
