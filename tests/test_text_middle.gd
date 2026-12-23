extends SceneTree
## Надпись внутри полоски, плашки, вкладки или кнопки стоит посередине её высоты. Проходит по всем окнам.
var Kit                              # грузится после синглтонов
const OFF := 0.85                    # больше пикселя уже видно глазом
const TALL := 27.0                   # выше — это уже карточка со своей раскладкой
var n := 0
var bad := 0
var seen := {}
var g


func _initialize() -> void:
	run.call_deferred()


## Ближайшая рамка вокруг надписи: кнопка, полоска, плашка.
func frame_of(l: Control) -> Control:
	var at := l.get_parent()
	while at is Control:
		if at is BaseButton or at is Panel or at is PanelContainer:
			return at
		if at is VBoxContainer or at is GridContainer or at is ScrollContainer:
			return null                                  # строк несколько, у каждой своё место
		at = at.get_parent()
	return null


func see(where: String, text: String, mid: float, box: Control) -> void:
	if box.size.y > TALL or box.size.y < 9.0:
		return
	n += 1
	var face := box.size.y
	var sb: StyleBox = box.get_theme_stylebox("panel") if box is PanelContainer else null
	if sb is StyleBoxTexture and sb.texture == Kit.tex("key"):
		face -= 2.0                                      # у клавиши снизу бортик, буква стоит на верхней грани
	var off := mid - (box.global_position.y + face * 0.5)
	if absf(off) > OFF and not seen.has(text):
		seen[text] = true
		bad += 1
		printerr("FAIL %s: «%s» сдвинута на %.1f (высота %d)" % [where, text, off, box.size.y])


func look(where: String) -> void:
	await create_timer(0.12).timeout
	for c in g.ui.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree():
			continue
		if c is Label and c.text != "" and c.get_line_count() == 1:
			var box := frame_of(c)
			if box == null:
				continue
			var size: int = c.get_theme_font_size("font_size")
			var font: Font = c.get_theme_font("font")
			var top: float = c.global_position.y
			if c.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
				top += (c.size.y - font.get_height(size)) * 0.5
			see(where, c.text, top + Kit.caps(font, size), box)
		elif c is Button and c.text != "" and not "\n" in c.text:
			var sb: StyleBox = c.get_theme_stylebox("normal")
			var size: int = c.get_theme_font_size("font_size")
			var font: Font = c.get_theme_font("font")
			var up := sb.get_margin(SIDE_TOP)
			var room: float = c.size.y - up - sb.get_margin(SIDE_BOTTOM)
			see(where, c.text, c.global_position.y + up + (room - font.get_height(size)) * 0.5 + Kit.caps(font, size), c)


func run() -> void:
	Kit = load("res://scripts/ui_kit.gd")
	root.get_node("Net").player_name = "Буква"
	root.get_node("Save").WORLD_PATH = "user://autotest/middle_world.json"
	g = load("res://scripts/game.gd").new()
	root.add_child(g)
	current_scene = g
	for c in g.get_children():
		if c.get_script() and "debug_autotest" in c.get_script().resource_path:
			c.queue_free()
	await create_timer(0.5).timeout
	g.host.set_process(false)
	g.host.players[1].level = 12
	g.host._send_self(1)
	await look("низ экрана")
	for id in g.ui.pages.list:
		g.ui.pages.list[id].toggle.call()
		await look("вкладка " + id)
		g.ui.pages.list[id].toggle.call()
	var kinds := {}
	for s in root.get_node("World").zones.interact:
		if s.kind in ["bank", "shop", "board", "talk", "forge", "market", "smith", "workshop", "alchemy"] and not kinds.has(s.kind):
			kinds[s.kind] = s
	for k in kinds:
		g.my_pos = Vector2(kinds[k].x, kinds[k].y)
		g.ui.shop.open(k, kinds[k])
		await look("окно " + k)
		g.ui.shop.close_all()
	g.ui.toggle_menu()
	await look("меню")
	g.ui.toggle_menu()
	print("%s text middle: %d" % ["OK" if bad == 0 else "BAD", n])
	quit(bad)
