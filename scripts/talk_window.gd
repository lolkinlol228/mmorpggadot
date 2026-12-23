extends RefCounted
## Разговор с жителем: его слова, вопросы к нему, у картографа — карты, у торговок — дорога обратно в лавку.
## Жители дальних мест отвечают с хоста: слова зависят от того, что герой успел сделать.

const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const Questions := preload("res://scripts/town_questions.gd")
const Deeds := preload("res://scripts/deeds.gd")
const TownTalk := preload("res://scripts/town_talk.gd")

var shop                         # ui_shop.gd
var win: PanelContainer
var title: Label
var text: Label
var extra: VBoxContainer          # вопросы и кнопки под словами
var who := ""
var stamp_was := ""
var maps_open := false            # у Лины открыт список карт вместо вопросов


## person — чьи вопросы показать; name — как его назвать в заголовке.
func open(person: String, name: String, words: String) -> void:
	who = person
	title.text = name
	text.text = words
	maps_open = false
	stamp_was = ""
	fill()
	win.show()
	_fit.call_deferred()


## Ответ хоста: герой заговорил с жителем дальнего места.
func folk(data: Array) -> void:
	shop.close_all()
	shop.ui.pages.clear()
	shop.ui.adventure_panel.close()
	shop.mode = "talk"
	open(str(data[0]), str(data[1]), str(data[2]))
	Sfx.play("open")


## Из лавки к разговору с хозяйкой.
func keeper(person: String) -> void:
	var words := TownTalk.keeper(person, shop.game.me.get("firsts", []))
	folk([person, person, "«%s»" % words])


func _to_shop() -> void:
	shop.open("shop", {"kind": "shop", "label": Questions.SHOPS.find_key(who)})


## Под словами жителя — о чём его можно спросить; у картографа ещё и заказы карт.
func fill() -> void:
	var stamp := str([who, Questions.of(who, shop.game.me.get("firsts", [])), shop.game.me.get("coins", 0), shop.game.me.get("materials", {}), shop.game.me.get("maps", [])] if who == "Лина" else [who, Questions.of(who, shop.game.me.get("firsts", []))])
	if stamp == stamp_was and win.visible:      # строить заново на каждое обновление нельзя: щелчок не дойдёт до кнопки
		return
	stamp_was = stamp
	for ch in extra.get_children():
		extra.remove_child(ch)
		ch.queue_free()
	if maps_open:
		_fill_cartographer(true)
		return
	var firsts: Array = shop.game.me.get("firsts", [])
	for i in Questions.of(who, firsts):
		var row: Dictionary = Questions.LIST[i]
		var old: bool = Questions.asked(row, firsts)
		var b := Kit.button("— " + str(row.q), _ask.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = "Ты уже спрашивал\nОтвет записан в книге [B], журнал истории." if old else "Спросить\nОтвет останется в журнале истории."
		b.add_theme_color_override("font_color", Kit.DIM if old else Kit.GOLD)
		extra.add_child(b)
	_fill_cartographer(false)
	var deed := Deeds.due(who, firsts)
	if deed >= 0:
		extra.add_child(Kit.primary(Icons.button(Items.icon_at(Vector2i(12, 13)), "Решить: %s" % Deeds.LIST[deed].title, "Решить\nУ каждого пути есть выгода и цена. Выбор делают один раз.", func(): shop.deed.open(deed), true, 14)))
	var feat: String = Rules.Feats.due(who, firsts)
	if feat != "":
		var row: Dictionary = Rules.Feats.row(feat, shop.game.me)
		extra.add_child(Kit.primary(Icons.button(Items.icon_at(Vector2i(12, 13)), "Решить: %s" % row.title, "Решить\nУ каждого пути есть выгода и цена. Выбор нужно подтвердить.", shop.deed.show_row.bind(row, "riddle:%s:" % feat, 0), true, 14)))
	if who in Questions.SHOPS.values():
		extra.add_child(Kit.primary(Icons.button(Items.icon_at(Icons.GIVE), "К товарам", "К товарам\nВернуться в лавку.", _to_shop, true, 14)))
	if who == "Лина":
		extra.add_child(Kit.primary(Icons.button(Items.icon({"base": "map_meadow", "rarity": 0}), "Карты местности", "Карты местности
Лина нарисует карту за монеты и материалы. На ней видны пути и лагеря зверей.", _show_maps.bind(true), true, 16)))


func _show_maps(on: bool) -> void:
	maps_open = on
	stamp_was = ""
	Sfx.play("click")
	fill()
	_fit.call_deferred()


func _ask(i: int) -> void:
	Sfx.play("click")
	text.text = "«%s»" % str(Questions.LIST[i].a)
	_fit.call_deferred()
	shop.game.adventure("land", "riddle:ask:%d" % i)


## Картограф: заказ карт местности. Цена — монеты и материалы для пергамента и красок.
func _fill_cartographer(on: bool) -> void:
	win.offset_left = -270 if on else -180
	win.offset_right = -win.offset_left
	if not on:
		return
	extra.add_child(Kit.label("Прочитай карту в сумке. Наведи на лагерь, чтобы узнать вид врага.", 9, Kit.GOLD))
	var me: Dictionary = shop.game.me
	var Prof := preload("res://scripts/host_professions.gd")
	var grid := GridContainer.new()
	grid.columns = 2
	var roll := ScrollContainer.new()                     # карт больше, чем помещается на экран
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.custom_minimum_size.y = 150
	extra.add_child(roll)
	roll.add_child(grid)
	for region in Prof.MAP_ORDERS:
		var o: Dictionary = Prof.MAP_ORDERS[region]
		var ok: bool = int(me.get("coins", 0)) >= int(o.coins)
		var parts := PackedStringArray([Items.format_coins(int(o.coins))])
		for m in o.mats:
			var have := int(me.get("materials", {}).get(m, 0))
			ok = ok and have >= int(o.mats[m])
			parts.append("%s %d/%d" % [Prof.NAMES[m], have, int(o.mats[m])])
		var known: bool = region in me.get("maps", [])
		var b := Kit.card(Icons.button(Items.icon({"base": "map_" + region, "rarity": 0}), "%s%s\n%s" % [Items.BASES["map_" + region].name, " · уже изучена" if known else "", ", ".join(parts)],
			"Заказать карту" if ok else "Не хватает монет или материалов", func(): shop.game.adventure("map", region), ok, 20))
		b.add_theme_stylebox_override("disabled", Kit.box("card", 3))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 250
		b.clip_text = true
		grid.add_child(b)
	extra.add_child(Kit.button("Назад к разговору", _show_maps.bind(false)))


## Разговор с картографом широкий: заказы карт.
func wide() -> bool:
	return shop.mode == "talk" and win.offset_right > 200


## Высота по тексту: окно растёт вверх от нижней панели.
func _fit() -> void:
	win.offset_bottom = -72
	win.offset_top = -72


func build(owner) -> void:
	shop = owner
	var w := Kit.window("", shop.close_all)
	win = w[0]
	title = w[2]
	var body: VBoxContainer = w[1]
	win.anchor_left = 0.5
	win.anchor_right = 0.5
	win.anchor_top = 1.0
	win.anchor_bottom = 1.0
	win.offset_left = -180
	win.offset_right = 180
	win.offset_top = -72
	win.offset_bottom = -72
	win.grow_vertical = Control.GROW_DIRECTION_BEGIN
	win.visible = false
	shop.add_child(win)
	var sheet := Kit.paper(8)
	body.add_child(sheet)
	text = Kit.ink("", 11)
	text.custom_minimum_size = Vector2(300, 0)
	sheet.add_child(text)
	text.resized.connect(func(): _fit.call_deferred())
	extra = VBoxContainer.new()
	extra.add_theme_constant_override("separation", 2)
	body.add_child(extra)
	body.add_child(Kit.button("До встречи", shop.close_all))
