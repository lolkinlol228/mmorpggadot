extends RefCounted
## Хост: команды админки (F1). Принимаются только от самого хоста — гость ничего не может выдать.
## a — словарь аргументов; a.t — герой-цель (peer id), по умолчанию тот, кто вызвал.

const Gifts := preload("res://scripts/gifts.gd")
const GatherTools := preload("res://scripts/gather_tools.gd")
const Relics := preload("res://scripts/relics.gd")

var host


func handle(op: String, a: Dictionary) -> void:
	var sender: int = host._sender()
	if sender != host.game.my_id:
		return                                              # только хост
	var pid := int(a.get("t", sender))
	if not host.players.has(pid):
		return
	var p: Dictionary = host.players[pid]
	var msg := ""
	match op:
		"give":
			var base := str(a.get("base", ""))
			if Items.BASES.has(base):
				var it := Items.make(base, clampi(int(a.get("rarity", 0)), 0, 5), "Админ", false)
				if Items.is_stack(it):
					it.count = clampi(int(a.get("count", 1)), 1, 999)
				if not host.eco.add_item(p, it):
					host.drop(it, p.pos)
				msg = "Выдано: %s" % Items.display_name(it)
		"mat":
			var key := str(a.get("key", ""))
			var keys: Array = host.professions.NAMES.keys() if key == "*" else [key]
			for k in keys:
				if host.professions.NAMES.has(k):
					p.materials[k] = int(p.materials.get(k, 0)) + clampi(int(a.get("n", 10)), 1, 999)
			msg = "Материалы выданы"
		"coins":
			p.coins = maxi(0, int(p.coins) + int(a.get("n", 0)))
			msg = "Монеты: %s" % Items.format_coins(int(p.coins))
		"level":
			var n := clampi(int(a.get("n", 1)), -98, 98)
			var old := int(p.level)
			p.level = clampi(old + n, 1, 99)
			p.points = maxi(0, int(p.points) + (int(p.level) - old) * Rules.POINTS_PER_LEVEL)
			p.xp = 0
			_refresh(pid)
			host._all("c_levelup", [pid, int(p.level)])
			msg = "Уровень %d" % int(p.level)
		"points":
			p.points = maxi(0, int(p.points) + int(a.get("n", 10)))
		"heal":
			p.hp = p.max_hp
			p.res = float(p.get("res_max", 100))
			p.cds = {}
			host._all("c_hp", [pid, p.hp, p.max_hp, 0])
			msg = "Здоровье, ресурс и перезарядки восстановлены"
		"god":
			p.admin_god = not p.get("admin_god", false)
			msg = "Бессмертие: " + ("включено" if p.admin_god else "выключено")
		"class":
			var c := str(a.get("cls", ""))
			if Rules.CLASSES.has(c):
				p.cls = c
				p.cds = {}
				_refresh(pid)
				host.skills.init_res(p)
				msg = "Класс: %s" % Rules.CLASSES[c].name
		"gift_add":
			var g := str(a.get("id", ""))
			if Gifts.exists(g) and g not in p.gifts:
				p.gifts.append(g)
				_refresh(pid)
				msg = "Дар: %s" % Gifts.get_gift(g).name
		"gift_clear":
			p.gifts = []
			_refresh(pid)
			msg = "Дары убраны"
		"recipes_all":
			p.recipes = Relics.RELICS.keys().duplicate()
			msg = "Изучены все рецепты реликвий"
		"tools_max":
			for t in GatherTools.TOOLS:
				p.tools[t] = GatherTools.MAX_TIER
				p.tools["wear_" + t] = 0.0
			msg = "Все инструменты серебряные и починены"
		"clear_bag":
			p.inv = []
			msg = "Сумка очищена"
		"strip":
			p.equip = {}
			host._after_equip(pid)
			msg = "Снаряжение снято"
		"teleport":
			var to: Vector2 = a.get("pos", p.pos)
			p.pos = to
			host._to(pid, "c_teleport", [to, true])
		"spawn":
			var kind := str(a.get("kind", "slime"))
			if Items.ENEMIES.has(kind):
				for i in clampi(int(a.get("n", 1)), 1, 20):
					var at: Vector2 = a.get("pos", p.pos) + Vector2.from_angle(randf() * TAU) * randf_range(0, 30)
					host.host_enemies.spawn_at(kind, at)
				msg = "Призваны: %s" % Items.ENEMIES[kind].name
		"kill_near":
			for eid in host.enemies.keys():
				if host.enemies.has(eid) and host.enemies[eid].pos.distance_to(p.pos) <= 400.0:
					host._kill(eid, pid)
			msg = "Враги рядом уничтожены"
	if msg != "":
		host._to(sender, "c_announce", ["[Админ] " + msg, Color(0.6, 1.0, 0.8)])
	host._send_self(pid)


## Пересчитать здоровье и ресурс после смены уровня, класса, даров.
func _refresh(pid: int) -> void:
	var p: Dictionary = host.players[pid]
	p.max_hp = Rules.max_hp(p, host.gifts.factor(pid, "hp"))
	p.hp = p.max_hp
	p.res_max = Rules.res_max(p, host.gifts.factor(pid, "mana"))
	host._all("c_hp", [pid, p.hp, p.max_hp, 0])
