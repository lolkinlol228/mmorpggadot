extends VBoxContainer
## Полоса босса сверху: имя, здоровье с отметками, где бой меняется, и одна строка — в чём суть боя сейчас.

const Kit := preload("res://scripts/ui_kit.gd")
const WIDTH := 244.0
const NEAR := 330.0
const HINTS := {
	"boss_severin": ["Летка открыта: уйди с русла, пока металл не хлынул", "Замани машину под пресс, и Северин оглохнет от удара", "Колокол отметил героя: встаньте вместе, а один беги к наковальне"],
	"boss_stormbird": ["Флаги повернулись: хватайся за мачту", "Мачта трещит: сбей с неё молнии и уйди с треснувшего края", "Глаз бури: встань прямо под птицей"],
	"boss_choir": ["Поют половины: встань напротив среднего, потом уйди", "Красная нота: бей с той стороны, где сбился певец", "Свечи гаснут: успей к последней горящей"],
	"boss_mirror": ["Луч скачет от зеркала к зеркалу: стань там, где он уже прошёл", "Бей того, у кого есть тень", "Зной: спрячься в его тени"],
	"boss_ataman": ["Свист: сойди с меток, стреляют с гряды", "Отойди от кошеля: рядом с ним станешь целью", "Повозка мчится по дороге: шагни вбок"],
	"boss_bog_mother": ["Уйди с линии языка", "Просит еду: брось ей не то, что просит", "Горит «Назло»: удар по ней вылечит её"],
	"boss_pike": ["Шагни в сторону от прыжка", "Уходи из кругов у берега", "Бей после броска на берег"],
	"boss_mushroom": ["Выходи из спор", "Во сне разбуди золотым грибом", "После кольца покинь центр"],
	"golem": ["Замани его таран в валун", "Край круга горит: держись внутри", "Места почти нет: не дай прижать себя к огню"],
	"warden": ["Спереди броня: бей со спины", "Темно: замани его удар в колокол", "Слушай шаги. Колокол оглушает Стража и даёт свет"],
	"arsonist": ["Факел жжёт землю: не стой в огне", "Огонь ползёт по двору: опрокинь бочку", "Огня всё больше. Облей его у бочки и бей"],
	"Король слизней": ["Уводи его на сухую землю"], "Вожак стаи": ["Стая бежит по очереди: уходи между полосами"],
	"Паучиха-ткачиха": ["Нити держат: выходи в просвет"], "Старый Шатун": ["Он идёт напролом: только вбок"],
	"Хозяин склепа": ["Кольцо сжимается: пройди его насквозь"], "Северный Шатун": ["Дышит холодом вперёд: заходи за спину"],
	"Седой клык": ["Пропал из виду — значит, он сзади"]}

var game
var title: Label
var hint: Label
var back: ColorRect
var fill: ColorRect
var ghost: ColorRect


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -WIDTH * 0.5
	offset_right = WIDTH * 0.5
	offset_top = 5.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	title = _line(11, Color(1.0, 0.78, 0.5))
	back = ColorRect.new()
	back.color = Color(0.07, 0.04, 0.06, 0.95)
	back.custom_minimum_size = Vector2(WIDTH, 9)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	ghost = _bar(Color(1.0, 0.86, 0.6))
	fill = _bar(Color(0.8, 0.17, 0.16))
	var shine := _bar(Color(1.0, 0.5, 0.42, 0.75))
	shine.size = Vector2(WIDTH - 2, 2)
	shine.reparent(fill, false)
	shine.position = Vector2.ZERO
	shine.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shine.offset_bottom = 2.0
	hint = _line(9, Color(1, 0.95, 0.8))
	hide()


func _line(size_px: int, color: Color) -> Label:
	var l := Kit.label("", size_px, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_child(l)
	return l


func _bar(color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = color
	c.position = Vector2(1, 1)
	c.size = Vector2(WIDTH - 2, 7)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(c)
	return c


func _process(delta: float) -> void:
	var state := _nearest()
	visible = not state.is_empty()
	if not visible:
		return
	var v = game.enemy_views[int(state.id)]
	var ratio := clampf(float(v.hp) / maxf(1.0, float(v.max_hp)), 0.0, 1.0)
	if title.text.is_empty() or not title.text.begins_with(str(state.name)):
		ghost.size.x = (WIDTH - 2) * ratio
	title.text = "%s · ур. %d" % [state.name, v.level]
	fill.size.x = (WIDTH - 2) * ratio
	ghost.size.x = maxf(fill.size.x, move_toward(ghost.size.x, fill.size.x, delta * 60.0))
	var lines: Array = HINTS.get(str(state.name), HINTS.get(str(state.kind), [""]))
	hint.text = lines[mini(int(state.stage), lines.size() - 1)]
	_notches(state.kind in preload("res://scripts/boss_kinds.gd").STAGED)


## Золотые отметки: здесь бой изменится.
func _notches(on: bool) -> void:
	if back.get_child_count() == 2 and on:
		for part in [0.7, 0.35]:
			var n := _bar(Color(1.0, 0.85, 0.4))
			n.position.x = 1 + roundf((WIDTH - 2) * part)
			n.size.x = 1
	for i in range(2, back.get_child_count()):
		back.get_child(i).visible = on


func _nearest() -> Dictionary:
	var best := {}
	var near := NEAR
	if game == null or game.boss_stage == null:
		return best
	for s in game.boss_stage.fights.values():
		var v = game.enemy_views.get(int(s.id))
		if v == null or v.dying or World.region_at(v.position) != World.region_at(game.my_pos):
			continue
		var d: float = v.position.distance_to(game.my_pos)
		if d < near:
			near = d
			best = s
	return best
