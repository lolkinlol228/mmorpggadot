extends HBoxContainer
## Панель умений класса: 1–4 (открываются на 1, 2, 4 и 6 уровнях), с 20 уровня пятое, с 40 — чужой приём.
## Затемнение сверху вниз — перезарядка, замок — ещё не открыто, синеватая иконка — не хватает ресурса.
## Время считается по своим часам, а хост присылает остаток в c_self, так что расхождение не накапливается.

const Kit := preload("res://scripts/ui_kit.gd")
const ItemSlot := preload("res://scripts/item_slot.gd")
const SkillIcons := preload("res://scripts/skill_icons.gd")
const POP := 0.35            # вспышка, когда умение снова готово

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
	add_theme_constant_override("separation", 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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
		s.custom_minimum_size = Vector2(26, 26)
		s.clicked.connect(func(): game.use_skill(id))
		var ic := preload("res://scripts/ui_icons.gd").picture(SkillIcons.of(id), SkillIcons.SIZE)
		ic.position = Vector2(2, 2)
		ic.size = Vector2(22, 22)
		s.add_child(ic)
		var shade := ColorRect.new()
		shade.color = Color(0, 0, 0, 0.62)
		shade.position = Vector2(2, 2)
		shade.size = Vector2(22, 0)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(shade)
		var timer := Kit.label("", 18, Color.WHITE)       # крупная цифра перезарядки по центру ячейки
		Kit.middle(timer, 18, Vector2(26, 26))
		timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_child(timer)
		var lock := Kit.label("ур.%d" % Rules.skill_level(me, id), 9, Kit.DIM)
		Kit.middle(lock, 9, Vector2(26, 26))
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_child(lock)
		var k := Kit.key(Rules.SKILL_KEYS[i])
		k.position = Vector2(-1, -2)
		s.add_child(k)
		var rim := Control.new()
		rim.size = Vector2(26, 26)
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.draw.connect(_rim.bind(id))
		s.add_child(rim)
		add_child(s)
		slots[id] = {"slot": s, "shade": shade, "timer": timer, "lock": lock, "icon": ic, "cost": Rules.skill_cost(me, id),
			"rim": rim, "pop": 0.0, "press": 0.0, "wait": false}


func _tip(id: String, me: Dictionary) -> String:
	var sk: Dictionary = Rules.SKILLS[id]
	var lines := PackedStringArray(["%s  —  перезарядка %.1f с" % [sk.name, Rules.skill_cooldown(me, id)]])
	var cost := Rules.skill_cost(me, id)
	if cost > 0:
		lines.append("%s: %d" % [Rules.cost_name(me), cost])
	var uses := int(me.get("skill_uses", {}).get(id, 0))
	var need: int = preload("res://scripts/skill_book.gd").next_need(uses)
	var own: bool = Rules.common_skill(id)
	lines.append("Ранг %d%s · %s" % [Rules.skill_rank(me, id), (" (%d/%d)" % [uses, need]) if need > 0 else "", "заменить — окно «Умения» (K)" if own else "приём босса, остаётся в обоих наборах"])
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
	elif Rules.skill_rank(me, id) >= Rules.SkillForms.RANK and Rules.skill_slot(me, id) >= 0 and own:
		lines.append("Выбери новое действие [K]")
	if Rules.skill_rank(me, id) > 1 and sk.kind != "blink":
		var effect := "Сила" if not own else "Лечение" if sk.kind == "heal" else ("Длительность" if sk.kind == "buff" else "Урон")
		lines.append("Итого · %s +%d%%" % [effect, roundi((Rules.rank_power(me, id) - 1.0) * 100)])
	return "\n".join(lines)


func cd_left(id: String) -> float:
	return maxf(0.0, (int(cd_until.get(id, 0)) - Time.get_ticks_msec()) / 1000.0)


func has_buff(id: String) -> bool:
	return int(buff_until.get(id, 0)) > Time.get_ticks_msec()


func start_cd(id: String) -> void:
	if slots.has(id):
		slots[id].press = 0.12
	cd_until[id] = Time.get_ticks_msec() + int(float(cd_total.get(id, 1.0)) * 1000.0)


## Рамка поверх значка: вспышка готовности и убывающая полоска, пока действует усиление.
func _rim(id: String) -> void:
	if not slots.has(id):
		return
	var s: Dictionary = slots[id]
	var c: Control = s.rim
	if s.pop > 0.0:
		var k: float = 1.0 - s.pop / POP
		c.draw_rect(Rect2(2, 2, 22, 22), Color(1, 1, 0.85, 0.7 * (1.0 - k)))
		var grow := roundf(k * 4.0)
		c.draw_rect(Rect2(1.5 - grow, 1.5 - grow, 23 + grow * 2, 23 + grow * 2), Color(1, 0.9, 0.5, 1.0 - k), false, 1.0)
	var sk: Dictionary = Rules.SKILLS[id]
	if sk.kind == "sixth" and has_buff(id):                      # сколько ещё платить за приём
		var part := clampf((int(buff_until[id]) - Time.get_ticks_msec()) / 1000.0 / float(sk.get("self_hold", sk.get("hurt_for", sk.get("dur", 1.0)))), 0.0, 1.0)
		c.draw_rect(Rect2(1.5, 1.5, 23, 23), Color("#e0603a"), false, 1.0)
		c.draw_rect(Rect2(2, 22, roundf(22 * part), 2), Color("#e0603a"))
	if sk.kind == "buff" and has_buff(str(sk.buff)) and cd_left(id) > 0.0:
		var left := clampf((int(buff_until[str(sk.buff)]) - Time.get_ticks_msec()) / 1000.0 / float(sk.dur), 0.0, 1.0)
		c.draw_rect(Rect2(1.5, 1.5, 23, 23), Color(1, 0.85, 0.4), false, 1.0)
		c.draw_rect(Rect2(2, 22, roundf(22 * left), 2), Color(1, 0.85, 0.4))


func _process(delta: float) -> void:
	for id in slots:
		var left := cd_left(id)
		var total: float = maxf(0.1, float(cd_total.get(id, 1.0)))
		var s: Dictionary = slots[id]
		s.shade.size.y = 22.0 * clampf(left / total, 0.0, 1.0)
		s.timer.text = ("%d" % ceili(left)) if left > 0.0 and not s.lock.visible else ""
		if s.wait and left <= 0.0:
			s.pop = POP
		s.wait = left > 0.0
		s.pop = maxf(0.0, s.pop - delta)
		s.press = maxf(0.0, s.press - delta)
		s.icon.position.y = 3 if s.press > 0.0 else 2
		s.rim.queue_redraw()
		var buff := str(Rules.SKILLS[id].get("buff", id))
		if s.lock.visible:
			s.icon.modulate = Color(0.45, 0.45, 0.5)
		elif (hp_available if blood else res) < float(s.cost):
			s.icon.modulate = Color(1, 0.38, 0.38) if blood else Color(0.5, 0.6, 1.0)
		else:
			s.icon.modulate = Color(1.4, 1.3, 1.0) if has_buff(buff) else Color.WHITE
