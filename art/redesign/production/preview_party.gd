extends SceneTree
const Baker = preload("res://scripts/char_baker.gd")
const ROOT = "D:/Projects/Actual/Player/qa/redesign-all-enemies/party"
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1792,768)
	root.content_scale_size=Vector2i(896,384)
	var stage:=Control.new()
	root.add_child(stage)
	var bg:=ColorRect.new()
	bg.color=Color("#30473b")
	bg.size=Vector2(896,384)
	stage.add_child(bg)
	var items=root.get_node("Items")
	var sheets: Array[Texture2D]=[]
	var views: Array[TextureRect]=[]
	var races: Array=Baker.RACE_NAMES.keys()
	for i in 14:
		var race: String=races[i%7]
		var look:=Baker.sanitize_look({"race":race,"sex":"m" if i<7 else "f","hair_color":"brown"})
		var weapons: Array=["sword","bow","hammer","axe","staff","dagger","wand"]
		var body: String=["armor","jerkin","armor","jerkin","robe","jerkin","robe"][i%7]
		var equip: Dictionary={"body":items.make(body,2,"",false),"weapon":items.make(weapons[i%7],2,"",false),"feet":items.make("boots",2,"",false)}
		sheets.append(Baker.bake(equip,look))
		var view:=TextureRect.new()
		view.position=Vector2((i%7)*128+16,(i/7)*180+26)
		view.size=Vector2(96,96)
		view.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		stage.add_child(view)
		views.append(view)
		var label:=Label.new()
		label.text=Baker.RACE_NAMES[race]+(" · м" if i<7 else " · ж")
		label.position=view.position+Vector2(-12,98)
		label.size.x=120
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",12)
		stage.add_child(label)
	for tick in 144:
		var d:=tick/48
		var frame:=2+(tick/3)%8 if tick%48<24 else 18+(tick%24)/4
		for i in 14:
			var tex:=AtlasTexture.new()
			tex.atlas=sheets[i]
			tex.region=Rect2(frame*48,d*48,48,48)
			views[i].texture=tex
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ROOT+"/frame%03d.png"%tick)
	print("[art] 7 рас × 2 пола: ходьба и атака в трёх направлениях")
	quit()
