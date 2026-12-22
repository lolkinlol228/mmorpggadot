extends Node2D
## Экран Стеклянных песков: жар над панелью, отражения, арки в стене, два водоноса и зной Зеркального.
## Правила — sands_host.gd.

const Sands := preload("res://scripts/sands.gd")
const Glass := preload("res://scripts/sands_glass.gd")
const FolkView := preload("res://scripts/folk_view.gd")
const Stones := preload("res://scripts/way_stones.gd")
const Kit := preload("res://scripts/ui_kit.gd")
const Icons := preload("res://scripts/ui_icons.gd")
const ARCH := preload("res://assets/custom/props/sand_arch.png")
const HEAT := preload("res://assets/custom/props/sands_heat.png")
const UNSEEN := 105.0                # ближе двойник выходит из стекла
const SKIN_KEY := "secret:waterskin"

var game
var liar := -1
var glass := Glass.new()
var arches: Array = []
var twins: Array = []
var warm := []                       # жар, в тени, есть бурдюк, ночь
var chip: PanelContainer
var value: Label
var fill: ColorRect
var sun: ColorRect
var glare := 0.0                     # сколько ещё идёт зной
var glare_all := 1.0


func _ready() -> void:
	glass.game = game
	var ground: Node = game.entities.get_parent()
	ground.add_child.call_deferred(glass)
	ground.move_child.call_deferred(glass, game.entities.get_index())
	tree_exiting.connect(func():
		if is_instance_valid(glass):
			glass.queue_free())
	for at in Sands.ARCHES:
		var s := Sprite2D.new()
		s.texture = ARCH
		s.hframes = 3
		s.offset = Vector2(0, -28)
		s.position = at
		game.entities.add_child(s)
		arches.append(s)
	for i in 2:
		var v := FolkView.new()
		v.folk = "ilyas"
		v.pname = "Ильяс"
		v.flip = i == 1
		v.position = Sands.TWINS[i]
		game.entities.add_child(v)
		twins.append(v)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	sun = ColorRect.new()
	sun.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sun.color = Color(1.0, 0.82, 0.45, 0.0)
	layer.add_child(sun)


## Значок, подпись и число; подробности при наведении.
func _build_chip() -> void:
	chip = PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Kit.box("chat", 4))
	chip.anchor_left = 0.5
	chip.anchor_right = 0.5
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.offset_left = -52
	chip.offset_right = 52
	chip.offset_top = -76
	chip.offset_bottom = -57
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 3)
	chip.add_child(row)
	row.add_child(Icons.picture(HEAT, 14))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	value = Kit.label("", 9, Kit.TEXT)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(value)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.08, 0.1, 0.9)
	back.custom_minimum_size = Vector2(78, 3)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(back)
	fill = ColorRect.new()
	fill.size = Vector2(0, 3)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	game.ui.hud.add_child(chip)


func c_state(data: Dictionary) -> void:
	liar = int(data.liar)
	glass.door = int(data.door)


func c_warm(data: Array) -> void:
	warm = data
	if warm.is_empty():
		if chip:
			chip.hide()
		return
	if chip == null:
		_build_chip()
	var k := float(warm[0]) / 100.0
	chip.visible = k > 0.0 or not warm[3]
	value.text = "Жар %d%% · %s" % [warm[0], "ночь" if warm[3] and not warm[1] else "тень" if warm[1] else "солнце"]
	fill.color = Color("#6fb7d8") if warm[1] or warm[3] else Color("#f0b24a").lerp(Color("#e0452f"), k)
	fill.size.x = 78.0 * k
	chip.tooltip_text = "Жар\nДнём на солнце растёт. Тень навесов, стен и глыб его снимает, рососборник убирает сразу, ночью он спадает сам.\nНа 100%%: ты медленнее и теряешь здоровье, но не ниже трети.%s" % ("\nБурдюк Ильяса: жар копится вдвое медленнее." if warm[2] else "")


## Зеркальный раскаляет печь: светлеет всё, кроме его тени.
func c_heat(data: Array) -> void:
	glare_all = float(data[0])
	glare = glare_all


func spot_visible(id: String) -> bool:
	var firsts: Array = game.me.get("firsts", [])
	match id.get_slice(":", 1):
		"twin":
			return twins[int(id.get_slice(":", 2))].visible
		"trust":
			return SKIN_KEY not in firsts and liar != -1
		"buried":
			return "secret:buried" not in firsts
	return true


func label(id: String, usual: String) -> String:
	if id.get_slice(":", 1) == "dew" and not warm.is_empty() and int(warm[0]) > 0:
		return "%s · жар %d%%" % [usual, warm[0]]
	return usual


func _process(delta: float) -> void:
	glare = maxf(0.0, glare - delta)
	sun.color.a = 0.0 if glare <= 0.0 else 0.26 * (1.0 - glare / glare_all)
	if not Sands.inside(game.my_pos):
		return
	var firsts: Array = game.me.get("firsts", [])
	var stone = game.burnt_view.stones.get("sands")
	if stone:                                                    # пока спит, наверху его нет
		stone.visible = Stones.awake(game.me, "sands")
	for i in 2:
		twins[i].shadow = i != liar
		twins[i].visible = liar == -1 or i != liar or SKIN_KEY not in firsts
	for i in arches.size():
		arches[i].frame = 2 if "secret:first_master" in firsts and i == glass.door else 0
	for v in game.enemy_views.values():                          # двойник виден сначала только в отражении
		if v.kind == "glass_double" and not v.dying:
			var hidden: bool = v.hp >= v.max_hp and v.windup_t <= 0.0 and v.position.distance_to(game.my_pos) > UNSEEN and Glass.on_glass(v.position)
			v.modulate.a = move_toward(v.modulate.a, 0.0 if hidden else 1.0, delta * 3.0)
