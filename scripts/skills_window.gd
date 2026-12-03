extends Node
## Окно «Умения» (K): 4 слота класса, в каждом — 4 варианта на выбор. У каждого — описание,
## расход, перезарядка и ранг (растёт от применения). Выбор уходит хосту (h_loadout).

const Kit := preload("res://scripts/ui_kit.gd")
const SkillBook := preload("res://scripts/skill_book.gd")

var game
var panel: PanelContainer
var rows: VBoxContainer


func build(parent: Control) -> void:
	var w := Kit.window("Умения (K)", toggle)
	panel = w[0]
	panel.offset_left = 6
	panel.offset_right = 330
	panel.offset_top = 14
	panel.offset_bottom = 352
	panel.visible = false
	parent.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(316, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	w[1].add_child(scroll)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)


func toggle() -> void:
	panel.visible = not panel.visible
	Sfx.play("open" if panel.visible else "close")
	refresh(game.me)


func refresh(me: Dictionary) -> void:
	if panel == null or not panel.visible or me.is_empty():
		return
	for ch in rows.get_children():
		ch.queue_free()
	var intro := Kit.label("В каждом слоте выбери одно из четырёх. За применения растёт ранг. За ранг −5% перезарядки и +10% урона, лечения или длительности усиления.", 9, Kit.DIM)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(300, 0)
	rows.add_child(intro)
	var opts: Array = SkillBook.OPTIONS.get(Rules.class_id(me), [])
	var current: Array = Rules.class_skills(me)
	for slot in opts.size():
		rows.add_child(Kit.divider())
		var lvl: int = Rules.SKILL_LEVELS[slot]
		var head := Kit.label("Клавиша %s · открывается на %d уровне%s" % [Rules.SKILL_KEYS[slot], lvl,
			"" if int(me.get("level", 1)) >= lvl else " (закрыто)"], 9, Kit.GOLD)
		rows.add_child(head)
		for id in opts[slot]:
			_option(me, slot, id, id in current)


func _option(me: Dictionary, slot: int, id: String, active: bool) -> void:
	var sk: Dictionary = Rules.SKILLS[id]
	var uses := int(me.get("skill_uses", {}).get(id, 0))
	var rank := SkillBook.rank(uses)
	var need := SkillBook.next_need(uses)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.add_child(Kit.icon(sk.icon, 18))
	var b := Kit.button(("✓ " if active else "") + str(sk.name), func(): _choose(slot, id))
	b.disabled = active
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(b)
	line.add_child(Kit.label("ранг %d%s" % [rank, (" · %d/%d" % [uses, need]) if need > 0 else " · макс."], 9,
		Kit.GOLD if rank > 1 else Kit.DIM))
	rows.add_child(line)
	var d := Kit.label("   %s · %s %d · перезарядка до бонусов %.1f с" % [sk.desc, Rules.RES_NAMES[Rules.res_kind(me)].to_lower(),
		Rules.skill_cost(me, id), float(sk.cd) * Rules.rank_cd(me, id)], 10, Kit.TEXT if active else Kit.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(300, 0)
	rows.add_child(d)


func _choose(slot: int, id: String) -> void:
	Sfx.play("toggle")
	game._to_host("h_loadout", [slot, id])
