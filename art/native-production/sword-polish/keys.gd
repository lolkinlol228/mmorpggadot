extends SceneTree
const OUT="res://art/native-production/sword-polish/"
func _initialize(): call_deferred("run")
func run():
	var items=root.get_node("Items")
	var pose=load("res://scripts/native_pose.gd")
	var baker=load("res://scripts/char_baker.gd")
	var before=OS.get_cmdline_user_args().has("--before")
	var file="before" if before else "after"
	for race in ["human","elf"]:
		var sheet=baker.bake({"weapon":items.make("sword",0,"",false),"body":items.make("armor",0,"",false)}, {"race":race,"sex":"m","hair":"straight" if race=="elf" else "short"})
		var img=sheet.get_image()
		var out=Image.create(6*74,6*68,false,Image.FORMAT_RGBA8)
		out.fill(Color("#354b41"))
		var j=0
		for row in [2,0,1]:
			var cols=pose.clip_for(sheet,"slash",row).columns
			for i in cols.size():
				out.blend_rect(img,Rect2i(cols[i]*80+5,row*80,74,68),Vector2i((j%6)*74,int(j/6)*68))
				j+=1
			j=ceili(float(j)/6)*6
		out.resize(out.get_width()*3,out.get_height()*3,Image.INTERPOLATE_NEAREST)
		out.save_png(OUT+file+"-"+race+".png")
		if before:
			img.save_png(OUT+race+"-baseline.png")
			FileAccess.open(OUT+race+"-baseline.json",FileAccess.WRITE).store_string(JSON.stringify(sheet.get_meta("native_layout")))
	quit()
