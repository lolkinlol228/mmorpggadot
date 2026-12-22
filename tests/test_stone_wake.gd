extends SceneTree
## Путевые камни старых мест: стоят на открытом месте, до них можно дойти, каждый будят своим делом,
## дело нельзя обмануть, проснувшийся камень переживает сохранение и засчитывается другу рядом.
var n := 0
var bad := 0
var h
var world: Node
var p: Dictionary
var Stones
var Wake


func check(ok: bool, what: String) -> void:
	n += 1
	if not ok:
		bad += 1
		printerr("FAIL " + what)


func _initialize() -> void:
	run.call_deferred()


func heal() -> void:
	p.max_hp = 100000
	p.hp = 100000
	p.erase("hurt_at")
	p.invuln_until = 0


func run() -> void:
	world = root.get_node("World")
	root.get_node("Net").player_name = "Камни"
	Stones = load("res://scripts/way_stones.gd")
	Wake = load("res://scripts/stone_wake.gd")
	var game = load("res://scripts/game.gd").new()
	root.add_child(game)
	current_scene = game
	for c in game.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.4).timeout
	h = game.host
	p = h.players[1]
	h.set_process(false)
	for id in h.enemies.keys():
		h.host_enemies.despawn(id)
	p.firsts = []
	p.quests.step = 0
	p.erase("wake")
	p.erase("wolf_at")
	heal()
	places()
	meadow()
	highlands()
	forest()
	cave()
	bosses()
	friend()
	travel()
	await window(game)
	saves()
	print("OK stone wake: %d" % n if bad == 0 else "BAD %d of %d" % [bad, n])
	quit(0 if bad == 0 else 1)


## Можно ли дойти шагом 16 px от точки a до точки b внутри одной локации.
func reach(a: Vector2, b: Vector2) -> bool:
	var step := 16.0
	var start := a.snapped(Vector2(step, step))
	var seen := {start: true}
	var q := [start]
	var rect: Rect2 = world.regions[world.region_at(a)].rect.grow(40.0)
	while not q.is_empty():
		var c: Vector2 = q.pop_front()
		if c.distance_to(b) < 26.0:
			return true
		for d in [Vector2(step, 0), Vector2(-step, 0), Vector2(0, step), Vector2(0, -step)]:
			var next: Vector2 = c + d
			if not seen.has(next) and rect.has_point(next) and not world.blocked(next, 8.0):
				seen[next] = true
				q.append(next)
	return false


func places() -> void:
	var entry := {"meadow": Vector2(780, 4990), "forest": Vector2(1760, 2250), "arena": Vector2(400, 3520),
		"cave": Vector2(1110, 3065), "highlands": Vector2(4100, 1270), "mine": Vector2(2680, 800)}
	for id in entry:
		var at: Vector2 = Stones.STONES[id].pos
		check(world.region_at(at) == id and Stones.STONES[id].region == id, id + ": камень в своей локации")
		check(reach(entry[id], at + Vector2(0, 20)), id + ": до камня можно дойти от входа")
		check(world.zones.interact.any(func(s): return s.kind == "burnt" and s.action == "stone" and s.id == id), id + ": камень можно потрогать")
		for e in world.exits:
			check(e.rect.get_center().distance_to(at) > 120.0, id + ": камень не загораживает выход")
	for f in Wake.FLOWERS:
		check(world.region_at(f[2]) == "meadow" and reach(entry.meadow, f[2]), str(f[1]) + ": цветок растёт на лугу, до него можно дойти")
	check(world.region_at(Wake.CAMPFIRE) == "highlands" and reach(entry.highlands, Wake.CAMPFIRE + Vector2(0, 14)), "до костра перевала можно дойти")
	check(reach(Wake.CAMPFIRE + Vector2(0, 14), Stones.STONES.highlands.pos + Vector2(0, 20)), "от костра до камня перевала есть путь")
	var path: float = Wake.CAMPFIRE.distance_to(Stones.STONES.highlands.pos) / 120.0
	check(path * 1.6 < Wake.EMBER / 1000.0 and path * 2.5 > Wake.EMBER / 1000.0 * 0.3, "огня хватает на дорогу, но не на прогулку (%.1f с пути)" % path)


func meadow() -> void:
	var stone: Vector2 = Stones.STONES.meadow.pos
	p.pos = stone + Vector2(0, 20)
	h.burnt.handle(1, "wake:meadow")
	check(not Stones.awake(p, "meadow"), "без цветов камень спит")
	h.burnt.handle(1, "flower:0")
	check(Wake.state(p).get("flowers", []).is_empty(), "издалека цветок не сорвать")
	for i in [0, 0, 1]:
		p.pos = Wake.FLOWERS[i][2] + Vector2(0, 10)
		h.burnt.handle(1, "flower:%d" % i)
	for junk in ["flower:9", "flower:-1", "flower:x", "flower:"]:
		h.burnt.handle(1, junk)
	check(Wake.state(p).flowers.size() == 2, "один цветок дважды не считается, мусор не ломает")
	p.pos = stone + Vector2(0, 20)
	h.burnt.handle(1, "wake:meadow")
	check(not Stones.awake(p, "meadow"), "двух разных цветов мало")
	p.pos = Wake.FLOWERS[2][2] + Vector2(0, 10)
	h.burnt.handle(1, "flower:2")
	check(h.burnt.private(1).flowers.size() == 3, "клиент видит, что цветы собраны")
	var xp := int(p.xp) + int(p.level) * 100000
	p.pos = stone + Vector2(0, 20)
	h.burnt.handle(1, "wake:meadow")
	check(Stones.awake(p, "meadow") and "stone:meadow" in p.firsts, "три цветка будят камень лугов")
	check(int(p.xp) + int(p.level) * 100000 > xp, "пробуждение даёт опыт")
	check(not Wake.state(p).has("flowers"), "цветы отданы камню")
	p.pos = Wake.FLOWERS[0][2] + Vector2(0, 10)
	h.burnt.handle(1, "flower:0")
	check(not Wake.state(p).has("flowers"), "у проснувшегося камня цветы больше не рвутся")


func highlands() -> void:
	var stone: Vector2 = Stones.STONES.highlands.pos
	p.pos = stone + Vector2(0, 20)
	h.burnt.handle(1, "wake:highlands")
	Wake.tick(h)
	check(not Stones.awake(p, "highlands"), "без огня камень перевала спит")
	h.burnt.handle(1, "ember")
	check(not Wake.state(p).has("ember"), "огонь берут только у костра")
	p.pos = Wake.CAMPFIRE + Vector2(0, 14)
	h.burnt.handle(1, "ember")
	check(Wake.state(p).has("ember") and h.burnt.private(1).ember > 20.0, "огонь в руках, клиент видит секунды")
	p.hurt_at = Time.get_ticks_msec() + 1
	Wake.tick(h)
	check(not Wake.state(p).has("ember"), "рана гасит огонь")
	heal()
	h.burnt.handle(1, "ember")
	Wake.state(p).ember = Time.get_ticks_msec() - 1
	Wake.tick(h)
	check(not Wake.state(p).has("ember"), "огонь гаснет, если идти слишком долго")
	h.burnt.handle(1, "ember")
	p.hp = 0
	Wake.tick(h)
	check(not Wake.state(p).has("ember"), "погибший огня не несёт")
	heal()
	h.burnt.handle(1, "ember")
	p.pos = stone + Vector2(0, 20)
	Wake.tick(h)
	check(Stones.awake(p, "highlands") and not Wake.state(p).has("ember"), "донёс огонь: камень перевала проснулся")


func forest() -> void:
	var stone: Vector2 = Stones.STONES.forest.pos
	p.pos = stone + Vector2(0, 20)
	world.night = 0.0
	h.burnt.handle(1, "wake:forest")
	check(not Wake.state(p).has("howl"), "днём на вой не ответить")
	world.night = 1.0
	p.wolf_at = Time.get_ticks_msec()
	h.burnt.handle(1, "wake:forest")
	check(not Wake.state(p).has("howl"), "убил волка недавно: стая молчит")
	p.wolf_at = Time.get_ticks_msec() - Wake.WOLF_CALM - 1
	h.burnt.handle(1, "wake:forest")
	check(Wake.state(p).has("howl"), "ночью можно ответить на вой")
	p.atk_at = Time.get_ticks_msec() + 1
	Wake.tick(h)
	check(not Wake.state(p).has("howl") and not Stones.awake(p, "forest"), "поднял оружие: стая замолчала")
	p.erase("atk_at")
	h.burnt.handle(1, "wake:forest")
	p.pos = stone + Vector2(0, 200)
	Wake.tick(h)
	check(not Wake.state(p).has("howl"), "ушёл от камня: не считается")
	p.pos = stone + Vector2(0, 20)
	h.burnt.handle(1, "wake:forest")
	Wake.tick(h)
	check(Wake.state(p).has("howl") and not Stones.awake(p, "forest"), "сразу стая не отвечает")
	Wake.state(p).howl = Time.get_ticks_msec() - Wake.HOWL
	Wake.tick(h)
	check(Stones.awake(p, "forest"), "простоял тихо: камень у Круга проснулся")
	# убийство волка помечается само
	var eid: int = h.host_enemies.spawn_at("wolf", p.pos + Vector2(30, 0))
	p.erase("wolf_at")
	load("res://scripts/progress.gd").on_kill(h, 1, h.enemies[eid], 10)
	check(p.has("wolf_at"), "убитый волк запоминается")
	h.host_enemies.despawn(eid)
	world.night = 0.0


func cave() -> void:
	var stone: Vector2 = Stones.STONES.cave.pos
	p.pos = stone + Vector2(0, 20)
	p.moved_at = 0
	p.atk_at = 0
	Wake.tick(h)
	check(not Wake.state(p).has("echo"), "без удара эха нет")
	p.atk_at = Time.get_ticks_msec()
	Wake.tick(h)
	check(Wake.state(p).has("echo"), "удар у камня пошёл эхом")
	p.moved_at = Time.get_ticks_msec() + 500
	Wake.tick(h)
	check(not Wake.state(p).has("echo"), "шагнул: эхо сбилось")
	p.atk_at = Time.get_ticks_msec()
	Wake.tick(h)
	p.atk_at += 1
	Wake.tick(h)
	check(not Wake.state(p).has("echo"), "второй удар сбивает эхо")
	p.atk_at = Time.get_ticks_msec()
	Wake.tick(h)
	Wake.state(p).echo = Time.get_ticks_msec() - Wake.ECHO
	p.atk_at = int(Wake.state(p).echo)
	p.moved_at = int(Wake.state(p).echo) - 1          # часы теста могут быть меньше шести секунд
	Wake.tick(h)
	check(Stones.awake(p, "cave"), "замер до тишины: камень пещеры проснулся")


func bosses() -> void:
	check(not Stones.awake(p, "arena") and not Stones.awake(p, "mine"), "камни боссов спят")
	p.pos = Stones.STONES.arena.pos + Vector2(0, 20)
	h.burnt.handle(1, "wake:arena")
	check(not Stones.awake(p, "arena"), "просьба не будит камень Голема")
	p.firsts.append("kill:golem")
	check(Stones.awake(p, "arena"), "Голем побеждён: камень Круга проснулся")
	p.quests.step = 2
	check(not Stones.awake(p, "mine"), "пока панцирники живы, камень шахты под водой")
	p.quests.step = 3
	check(Stones.awake(p, "mine"), "панцирники побеждены: камень шахты проснулся")


func friend() -> void:
	var stone: Vector2 = Stones.STONES.cave.pos
	var near: Dictionary = p.duplicate(true)
	near.firsts = []
	near.pos = stone + Vector2(60, 20)
	var far: Dictionary = p.duplicate(true)
	far.firsts = []
	far.pos = stone + Vector2(600, 0)
	h.players[2] = near
	h.players[3] = far
	Wake.wake(h, 1, "cave")
	check(Stones.awake(near, "cave"), "друг рядом тоже разбудил камень")
	check(not Stones.awake(far, "cave"), "друг далеко камня не будил")
	var xp := int(near.xp) + int(near.level) * 100000
	Wake.wake(h, 3, "cave")
	check(Stones.awake(far, "cave") and int(near.xp) + int(near.level) * 100000 == xp, "опыт за камень дают один раз")
	h.players.erase(2)
	h.players.erase(3)


func travel() -> void:
	heal()
	p.pos = Stones.STONES.cave.pos + Vector2(0, 20)
	h.burnt.handle(1, "travel:meadow")
	check(p.has("trip"), "переход между старыми камнями начат")
	p.trip.at = 0
	p.trip.from = 0
	Stones.tick(h)
	check(world.region_at(p.pos) == "meadow" and p.pos.distance_to(Stones.STONES.meadow.pos) < 60.0, "пришёл к камню лугов")
	p.firsts.erase("stone:forest")
	h.burnt.handle(1, "travel:forest")
	check(not p.has("trip"), "к спящему камню не перейти")


## Окно камня: восемь других камней списком, у каждого подсказка, нажатие на проснувшийся ведёт туда.
func window(game) -> void:
	heal()
	p.pos = Stones.STONES.cave.pos + Vector2(0, 20)
	game.my_pos = p.pos
	h._send_self(1)
	await create_timer(0.1).timeout
	game.burnt_view.open_stone("cave")
	var Settings = root.get_node("Settings")
	var keep: Array = Settings.data.pins.duplicate()
	Settings.data.pins = []
	game.burnt_view.open_stone("cave")
	var buttons: Array = game.burnt_view.stone_list.find_children("*", "Button", true, false)
	var levels: Array = buttons.map(func(b): return int(Stones.STONES.values().filter(func(s): return b.text.begins_with(s.name))[0].lv))
	var sorted := levels.duplicate()
	sorted.sort()
	check(levels == sorted, "камни идут по нарастанию уровня врагов")
	check(buttons.all(func(b): return "ур." in b.text or "город" in b.text), "у каждого камня уровни")
	var pin: TextureButton = game.burnt_view.stone_list.find_children("*", "TextureButton", true, false)[buttons.find_custom(func(b): return "Затопленная шахта" in b.text)]
	pin.pressed.emit()
	var first: Button = game.burnt_view.stone_list.find_children("*", "Button", true, false)[0]
	check("Затопленная шахта" in first.text and Settings.data.pins == ["mine"], "закреплённый камень встаёт первым")
	game.burnt_view.stone_list.find_children("*", "TextureButton", true, false)[0].pressed.emit()
	check(Settings.data.pins.is_empty() and "Пепельный Брод" in game.burnt_view.stone_list.find_children("*", "Button", true, false)[0].text, "открепил: камень вернулся на место")
	Settings.set_value("pins", keep)
	buttons = game.burnt_view.stone_list.find_children("*", "Button", true, false)
	check(buttons.size() == Stones.STONES.size() - 1, "в списке все камни, кроме этого")
	check(buttons.all(func(b): return b.tooltip_text != "" and b.text != ""), "у каждого камня название и подсказка")
	var meadow: Button = buttons.filter(func(b): return "Тихие луга" in b.text)[0]
	check(not meadow.disabled and "Перейти" in meadow.tooltip_text, "проснувшийся камень можно нажать")
	meadow.pressed.emit()
	await create_timer(0.1).timeout
	check(p.has("trip") and p.trip.to == "meadow", "нажатие на камень начинает переход")
	p.erase("trip")
	var forest: Button = buttons.filter(func(b): return "Волчий" in b.text)[0]
	check("Спит" in forest.tooltip_text and "вой" in forest.tooltip_text, "у спящего камня написано, как разбудить")
	game.burnt_view.open_stone("highlands")
	check(game.burnt_view.stone_list.get_child(2) is HBoxContainer, "у спящего камня значки: что он просит")


func saves() -> void:
	var save = root.get_node("Save")
	var back: Dictionary = save.sanitize_char({"name": "А", "firsts": ["stone:meadow", "stone:cave", "kill:golem"]})
	check(Stones.awake(back, "meadow") and Stones.awake(back, "cave") and Stones.awake(back, "arena"), "проснувшиеся камни переживают сохранение")
	check(not Stones.awake(back, "highlands"), "чужие камни не просыпаются")
	check(not back.has("wake"), "цветы и огонь в руках не сохраняются")
