extends HBoxContainer
## Панель умений класса: 1–4 (открываются на 1, 2, 4 и 6 уровнях).
## Затемнение сверху вниз — перезарядка, замок — ещё не открыто, синеватая иконка — не хватает ресурса.
## Время считается по своим часам, а хост присылает остаток в c_self, так что расхождение не накапливается.

const Kit := preload("res://scripts/ui_kit.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")

var game
var ids: Array = []
var slots := {}             # id -> {slot, shade, timer, lock, icon, cost}
var cd_until := {}          # id -> мс (свои часы)
var cd_total := {}
var buff_until := {}
var cls := ""
var res := 0.0
var blood := false
var hp_available := 0


func build() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = 56
	offset_right = 196
	offset_top = -38
	offset_bottom = -6
	add_theme_constant_override("separation", 4)


func sync(me: Dictionary) -> void:
	var c := Rules.class_id(me)
	if c != cls or ids != Rules.class_skills(me):
		cls = c
		_rebuild(me)
	res = float(me.get("res", 0))
	blood = Rules.pays_hp(me)
	hp_available = maxi(0, int(me.get("hp", 0)) - 1)
	var now := int(me.get("_recv", Time.get_ticks_msec()))     # когда пришли остатки от хоста
	cd_until.clear()
	for id in me.get("cds", {}):
		cd_until[id] = now + int(float(me.cds[id]) * 1000.0)
	buff_until.clear()
	for id in me.get("buffs", {}):
		buff_until[id] = now + int(float(me.buffs[id]) * 1000.0)
	for id in ids:
		cd_total[id] = Rules.skill_cooldown(me, id)
		slots[id].lock.visible = not Rules.skill_unlocked(me, id)
		slots[id].slot.tooltip_text = _tip(id, me)
		slots[id].cost = Rules.skill_cost(me, id)


## Ресурс приходит чаще остального (c_res), чтобы подсветка «не хватает» была живой.
func set_res(value: float) -> void:
	res = value


func _rebuild(me: Dictionary) -> void:
	for ch in get_children():
		ch.queue_free()
	slots.clear()
	ids = Rules.class_skills(me).duplicate()
	for i in ids.size():
		var id: String = ids[i]
		var s = ItemSlot.new()
		s.custom_minimum_size = Vector2(30, 30)
		s.clicked.connect(func(): game.use_skill(id))
		var ic := Kit.icon(Rules.SKILLS[id].icon, 22)
		ic.position = Vector2(4, 3)
		ic.size = Vector2(22, 22)
		s.add_child(ic)
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.62)
		shade.position = Vector2(3, 3)
		shade.size = Vector2(24, 0)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(shade)
		var timer := Kit.label("", 18, Color.WHITE)       # крупная цифра перезарядки по центру ячейки
		timer.position = Vector2(0, 5)
		timer.size = Vector2(30, 20)
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_child(timer)
		var lock := Kit.label("ур.%d" % Rules.skill_level(me, id), 9, Kit.DIM)
		lock.position = Vector2(0, 10)
		lock.size = Vector2(30, 10)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_child(lock)
		var k := Kit.label(Rules.SKILL_KEYS[i] if i < Rules.SKILL_KEYS.size() else "5", 9, Kit.GOLD)
		k.position = Vector2(2, 18)
		s.add_child(k)
		add_child(s)
		slots[id] = {"slot": s, "shade": shade, "timer": timer, "lock": lock, "icon": ic, "cost": Rules.skill_cost(me, id)}


func _tip(id: String, me: Dictionary) -> String:
	var sk: Dictionary = Rules.SKILLS[id]
	var lines := PackedStringArray(["%s  —  перезарядка %.1f с" % [sk.name, Rules.skill_cooldown(me, id)]])
	var cost := Rules.skill_cost(me, id)
	if cost > 0:
		lines.append("%s: %d" % [Rules.cost_name(me), cost])
	var uses := int(me.get("skill_uses", {}).get(id, 0))
	var need: int = preload("res://scripts/skill_book.gd").next_need(uses)
	lines.append("Ранг %d%s · заменить — окно «Умения» (K)" % [Rules.skill_rank(me, id), (" (%d/%d)" % [uses, need]) if need > 0 else ""])
	if not Rules.skill_unlocked(me, id):
		lines.append("Откроется на %d уровне" % Rules.skill_level(me, id))
	if not Rules.has_class_weapon(me):
		lines.append("Нужно оружие своего класса")
	lines.append(str(sk.desc))
	var relic := preload("res://scripts/relic_skills.gd").hint(me, sk.kind)
	if relic != "":
		lines.append(relic)
	if Rules.skill_rank(me, id) >= 2 and Rules.skill_slot(me, id) >= 0:
		match Rules.skill_focus(me, id):
			"power": lines.append("Усиление · " + Rules.focus_label(id))
			"tempo": lines.append("Усиление · Перезарядка −15%")
			_: lines.append("Выбери усиление [K]")
	var form := Rules.skill_form(me, id)
	if form != "":
		lines.append("Действие · " + Rules.SkillForms.INFO[form].label)
	elif Rules.skill_rank(me, id) >= Rules.SkillForms.RANK and Rules.skill_slot(me, id) >= 0:
		lines.append("Выбери новое действие [K]")
	if Rules.skill_rank(me, id) > 1 and sk.kind != "blink":
		var effect := "Лечение" if sk.kind == "heal" else ("Длительность" if sk.kind == "buff" else "Урон")
		lines.append("Итого · %s +%d%%" % [effect, roundi((Rules.rank_power(me, id) - 1.0) * 100)])
	return "\n".join(lines)


func cd_left(id: String) -> float:
	return maxf(0.0, (int(cd_until.get(id, 0)) - Time.get_ticks_msec()) / 1000.0)


func has_buff(id: String) -> bool:
	return int(buff_until.get(id, 0)) > Time.get_ticks_msec()


func start_cd(id: String) -> void:
	cd_until[id] = Time.get_ticks_msec() + int(float(cd_total.get(id, 1.0)) * 1000.0)


func _process(_delta: float) -> void:
	for id in slots:
		var left := cd_left(id)
		var total: float = maxf(0.1, float(cd_total.get(id, 1.0)))
		var s: Dictionary = slots[id]
		s.shade.size.y = 24.0 * clampf(left / total, 0.0, 1.0)
		s.timer.text = ("%d" % ceili(left)) if left > 0.0 and not s.lock.visible else ""
		var buff := str(Rules.SKILLS[id].get("buff", id))
		if s.lock.visible:
			s.icon.modulate = Color(0.45, 0.45, 0.5)
		elif (hp_available if blood else res) < float(s.cost):
			s.icon.modulate = Color(1, 0.38, 0.38) if blood else Color(0.5, 0.6, 1.0)
		else:
			s.icon.modulate = Color(1.4, 1.3, 1.0) if has_buff(buff) else Color.WHITE
