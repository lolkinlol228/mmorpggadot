extends SceneTree
const OUT="D:/Projects/Actual/Player/qa/redesign-all-enemies/rethink"
func _initialize(): call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--autotest"):
		quit(1)
		return
	var native_pixels:=false
	var output:="res://art/character-study/native/context"
	DirAccess.make_dir_recursive_absolute(output)
	root.get_node("Net").player_name="Проверка рисунка"
	var game=load("res://scripts/game.gd").new()
	root.add_child(game)
	for child in game.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path: child.queue_free()
	game.host.players[1].admin_god=true
	var center:=Vector2(1020,1005)
	game.host.talents.travel(1,center)
	await create_timer(0.5).timeout
	game.ui.root.hide()
	game.interact.hide()
	game.interact.set_process(false)
	for child in game.entities.get_children():
		if child.get("npc")==true or child in game.player_views.values(): child.hide()
	var sprites: Array[Sprite2D]=[]
	var sources: Array[Texture2D]=[]
	var items=root.get_node("Items")
	var baker=load("res://scripts/char_baker.gd")
	for i in 3:
		var sprite:=Sprite2D.new()
		sprite.position=center+Vector2((i-1)*56,0)
		sprite.centered=false
		sprite.offset=Vector2(-24,-38)
		game.entities.add_child(sprite)
		sprites.append(sprite)
		var label:=Label.new()
		label.text=["Current","Previous draft","New draft"][i]
		if native_pixels: label.text=["Текущий","B · прежний","Вручную"][i]
		label.position=sprite.position+Vector2(-50,8)
		label.size.x=100
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",10)
		label.z_index=50
		game.add_child(label)
	for sex in 1:
		var look: Dictionary=baker.sanitize_look({"race":"human","sex":"m" if sex==0 else "f","hair":"short","hair_color":"brown","skin":"light"})
		var equip: Dictionary={"body":items.make("armor",2,"",false)}
		sources.assign([baker.bake(equip,look),load("res://art/redesign/rethink/native/compact.png"),load("res://art/redesign/rethink/native/grounded.png")])
		if native_pixels:
			sources[1]=load("res://art/redesign/rethink/native/grounded.png")
			sources[2]=load("res://art/pixel-native/native/character.png")
		for direction in 1:
			for i in 3:
				var tex:=AtlasTexture.new()
				tex.atlas=sources[i]
				tex.region=Rect2(0,direction*48,48,48) if i==0 else Rect2(direction*48,sex*48,48,48)
				sprites[i].texture=ImageTexture.create_from_image(Image.load_from_file("res://art/character-study/native/hero.png")) if i==2 else tex
			await RenderingServer.frame_post_draw
			var image:=root.get_texture().get_image()
			var size:=image.get_size()
			image.get_region(Rect2i(size/2-Vector2i(320,180),Vector2i(640,360))).save_png(output+"/sex%d-dir%d.png"%[sex,direction])
	print("[art] Static character study captured in town")
	quit()
