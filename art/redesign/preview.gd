extends SceneTree
const OUT := "D:/Projects/Actual/Player/qa/redesign-direction"
var stage: Node2D
func _initialize() -> void: call_deferred("run")
func label(text: String,at: Vector2,size: int = 14) -> Label:
	var node := Label.new()
	node.text = text
	node.position = at
	node.add_theme_font_size_override("font_size",size)
	stage.add_child(node)
	return node
func sprite(path: String, grid: Vector2i, index: int, at: Vector2, scale: float, foot: float) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.hframes = grid.x
	node.vframes = grid.y
	node.frame = index
	node.centered = false
	node.offset = Vector2(-node.texture.get_width()/float(grid.x)*0.5,-foot)
	node.position = at
	node.scale = Vector2.ONE*scale
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(node)
	return node
func run() -> void:
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(OUT)
	stage = Node2D.new()
	root.add_child(stage)
	var bg := ColorRect.new()
	bg.color = Color("#30473b")
	bg.size = Vector2(640,360)
	stage.add_child(bg)
	label("Новый набор · увеличенная проба, ещё не в игре",Vector2(28,12),20)
	label("Персонажи · внешность и направления",Vector2(20,48))
	for row in 2:
		for col in 3:
			sprite("res://art/redesign/native/hero_turnaround.png",Vector2i(3,2),row*3+col,Vector2(75+col*100,137+row*90),2.0,38)
	sprite("res://assets/custom/props/pine.png",Vector2i.ONE,0,Vector2(585,230),2.0,69)
	sprite("res://assets/custom/props/rock.png",Vector2i.ONE,0,Vector2(420,224),0.8,24)
	label("Волк · 24 фазы",Vector2(417,48))
	var wolf := sprite("res://art/redesign/native/wolf_motion.png",Vector2i(8,3),0,Vector2(487,178),2.0,29)
	var state := label("",Vector2(422,199))
	label("Мечи · шесть редкостей",Vector2(20,249))
	for i in 6:
		sprite("res://art/redesign/native/sword_family.png",Vector2i(3,2),i,Vector2(48+i*85,333),1.8,29)
	sprite("res://art/redesign/native/potion.png",Vector2i.ONE,0,Vector2(580,333),2.0,28)
	label("Зелье",Vector2(560,249))
	for tick in 144:
		var t := tick/30.0
		var col := int(t*12.0)%8
		var row := 0
		state.text = "Ходьба"
		if t >= 1.2 and t < 1.8:
			row = 1
			col = clampi(int((t-1.2)/0.6*4.0),0,3)
			state.text = "Замах"
		elif t >= 1.8 and t < 1.97:
			row = 1
			col = 4+clampi(int((t-1.8)/0.17*4.0),0,3)
			state.text = "Укус"
		elif t >= 2.7 and t < 2.9:
			row = 2
			col = int((t-2.7)*10.0)
			state.text = "Попадание"
		elif t >= 2.9:
			row = 2
			col = 2+mini(5,int((t-2.9)/0.11))
			state.text = "Падение"
		wolf.frame_coords = Vector2i(col,row)
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.resize(1280,720,Image.INTERPOLATE_NEAREST)
		shot.save_png(OUT+"/frame%03d.png"%tick)
		if tick == 20:
			shot.save_png(OUT+"/direction-sheet.png")
	print("[redesign] Проба отрисована: персонажи, волк, мечи, зелье")
	quit()
