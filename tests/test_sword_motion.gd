extends SceneTree
const Pose=preload("res://scripts/native_pose.gd")
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")

func run():
	assert(OS.get_cmdline_user_args().has("--autotest"))
	var items=root.get_node("Items")
	var count=0
	for race in Baker.RACE_NAMES:
		for sex in ["m","f"]:
			for base in ["sword","acid_blade","abyss_blade"]:
				var gear={"weapon":items.make(base,3,"qa",false),"body":items.make("armor",1,"qa",false)}
				var sheet=Baker.bake(gear,{"race":race,"sex":sex})
				var atlas=sheet.get_image()
				for row in 3:
					count+=1
					var clip=Pose.clip_for(sheet,"slash",row)
					if race in ["human","elf"]:
						assert(clip.embedded_sweep and clip.frame_ms.reduce(func(a,b):return a+b)==240)
						var frames=clip.columns
						for i in range(1,frames.size()-1):
							var col=frames[i]
							var grip=sheet.get_meta("native_layout").grips["%s:%d:%d"%["male" if sex=="m" else "female",row,col]]
							assert(atlas.get_pixel(80*col+grip[0],80*row+grip[1]).a==1)
							var rect=atlas.get_region(Rect2i(80*col,80*row,80,80)).get_used_rect()
							assert(rect.position.x>0 and rect.end.x<80 and rect.position.y>0 and rect.end.y<80)
						assert(atlas.get_region(Rect2i(80*frames[-1],row*80,80,80)).get_data()==atlas.get_region(Rect2i(0,row*80,80,80)).get_data(),"Recovery %s %s %s %d"%[race,sex,base,row])
					else:
						assert(Pose.cell_size(sheet)==48)
						var previous=PackedByteArray()
						for col in range(18,24):
							var cell=atlas.get_region(Rect2i(col*48,row*48,48,48))
							assert(not cell.is_invisible() and cell.get_data()!=previous)
							previous=cell.get_data()
	print("OK ",count," sword views, grip/clip bounds, ready pose, compact sheets")
	quit()
