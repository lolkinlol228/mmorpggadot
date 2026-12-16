extends SceneTree
## Находки: класс получателя, добыча вожаков и отметка «лучше надетого».

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("FAIL: " + label)


func _run() -> void:
	var items := root.get_node("Items")
	var rules := root.get_node("Rules")
	seed(7)
	for cls in rules.CLASSES:
		var hero := {"cls": cls, "equip": {}, "gifts": []}
		var slots := {}
		for base in items.class_bases(cls):
			check(rules.fits(hero, {"base": base}), "%s носит %s" % [cls, base])
			slots[items.BASES[base].slot] = true
		for slot in ["weapon", "head", "body", "feet"]:
			check(slots.has(slot), "%s находит %s" % [cls, slot])
		var own := 0
		for i in 1000:
			own += int(rules.fits(hero, items.roll_drop(false, {}, 0, cls)))
		check(own > 600 and own < 900, "Большая часть находок подходит: %s %d" % [cls, own])
	var rare := 0
	for i in 1000:
		var found: Dictionary = items.roll_drop(false, {}, 0, "mage", true)
		check(found.rarity >= 1, "Вожак не роняет обычное")
		rare += int(found.rarity >= 2)
	check(rare > 350 and rare < 550, "Редкая вещь почти с каждого второго вожака")
	check(items.class_bases("") == items.COMMON_BASES, "Без класса — общий список")

	var worn: Dictionary = items.apply_level(items.make("sword", 0, "", false), 1)
	var hero := {"cls": "warrior", "equip": {"weapon": worn}, "gifts": []}
	var strong: Dictionary = items.apply_level(items.make("sword", 2, "", false), 5)
	check(rules.is_upgrade(hero, strong), "Сильный меч отмечен")
	check(not rules.is_upgrade(hero, worn), "Надетая вещь не отмечена")
	check(not rules.is_upgrade(hero, items.apply_level(items.make("staff", 3, "", false), 9)), "Чужое оружие не отмечено")
	check(rules.is_upgrade(hero, items.make("helm", 0, "", false)), "Пустое место — улучшение")
	check(rules.is_upgrade(hero, items.make("shield", 0, "", false)), "Щит к мечу")
	check(not rules.is_upgrade(hero, items.make("potion", 0, "", false)), "Зелье не сравнивается")
	hero.equip.weapon = strong
	check(not rules.is_upgrade(hero, worn), "Слабый меч не отмечен")
	hero.equip.weapon = items.make("axe", 0, "", false)
	check(not rules.is_upgrade(hero, items.make("shield", 0, "", false)), "Двуручному топору щит не нужен")
	hero.equip.weapon = items.make("acid_blade", 4, "", false)
	check(not rules.is_upgrade(hero, items.apply_level(items.make("sword", 5, "", false), 30)), "Реликвию по числам не сравниваем")
	check(rules.fits({"cls": "mage"}, {"base": "hood"}) and rules.fits({"cls": "rogue"}, {"base": "hood"})
		and not rules.fits({"cls": "warrior"}, {"base": "hood"}), "Капюшон — коже и ткани")
	if failures == 0:
		print("OK loot: class drops, leaders, upgrade mark")
	quit(failures)
