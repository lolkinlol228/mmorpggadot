extends SceneTree
const Finish=preload("res://scripts/sword_finish.gd")
const Pose=preload("res://scripts/native_pose.gd")
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():preload("res://scripts/kin_baker.gd").enabled=false;call_deferred("run")

# Rear slash shifts the hips above two fixed heels. Check the complete
# production clip, including both breaths and the transition back to idle.
func check_support(atlas:Image,frames:Array):
	var rest=atlas.get_region(Rect2i(33,80+50,15,4))
	assert(rest.get_pixel(3,3).a==1 and rest.get_pixel(10,2).a==1)
	for col in [0,1]+frames:
		var tile=atlas.get_region(Rect2i(col*80,80,80,80))
		assert(tile.get_region(Rect2i(33,50,15,4)).get_data()==rest.get_data(),"Heel slipped at %d"%col)
		for y in range(42,48):
			# The upper thigh stays under the belt and joins the boot cuff.
			var edge=-1
			for x in range(40,51):
				if tile.get_pixel(x,y).a>0:edge=x
			assert(edge>=43 and edge<=45,"Rear leg contour at %d, y=%d"%[col,y])

# Check the contact pixels through the transition to and from the original idle.
func check_toes(atlas:Image,row:int,frames:Array):
	var anchors:=[36,43] if row==0 else [41,42,44,48,49]
	for col in [0,1]+frames:
		for x in anchors:
			assert(atlas.get_pixel(80*col+x,80*row+53).a==1,"Foot left ground at %d:%d x=%d"%[row,col,x])

func check_poses():
	var motion=preload("res://scripts/sword_motion.gd").new()
	# Use contrasting inks to reveal a repeated or dropped row on the chest.
	motion.plated=true
	for key in "soFfSAMHcCTBGpPquvtdDEK":
		motion.ink[key]=Color8(key.unicode_at(0),100,130)
	for row in 3:
		for key in motion.ANGLES[row]:
			var arm=key[4]
			assert(arm[2][arm[1]][arm[0]] in "FfLrbl","Wrong hand pivot")
			var pose=key.duplicate()
			var phase=1 if key[11]==1 else (2 if key[11]==3 else 0)
			var plate=motion.PLATE[row][phase]
			assert(plate.size()==7)
			for gap in [8,9,10,11]:
				pose[1]=pose[3]+gap
				motion.tile=Image.create(80,80,false,Image.FORMAT_RGBA8)
				motion._body(row,pose)
				for y in plate.size():
					for x in plate[y].length():
						var ink=plate[y][x]
						if ink==".":continue # Cloth is visible along the lower edge.
						var pixel=motion.tile.get_pixel(pose[2]-int(plate[0].length()/2)+x,pose[3]+y)
						assert(pixel.to_rgba32()==motion.ink[ink].to_rgba32(),"Armor stretched")

func check_profile(atlas:Image,frames:Array,layout:Dictionary,sex:String):
	# Pick an unobscured edge highlight in the idle pose after relic tint.
	var idle=atlas.get_pixel(48,160+48).to_rgba32()
	assert(atlas.get_pixel(48,160+48).a==1)
	for index in range(1,frames.size()-1):
		var col=frames[index]
		var grip=layout.grips["%s:2:%d"%[sex,col]]
		var key=preload("res://scripts/sword_keys.gd").SIDE[index-1]
		var start=Vector2(grip[0],grip[1])
		var axis=start.direction_to(Vector2(key[7],key[8]))
		var hits=0
		var extent=0.0
		for y in range(6,66):
			for x in range(2,79):   # на замахе клинок уходит назад за спину
				var delta=Vector2(x,y)-start
				if absf(delta.cross(axis))>2.5 or delta.dot(axis)<6.0:continue
				var c=atlas.get_pixel(col*80+x,160+y)
				if c.to_rgba32()==idle:hits+=1
				if c.a==1:extent=maxf(extent,delta.dot(axis))
		assert(hits>=5,"Lost the equipped blade colour at %d"%col)
		assert(absf(extent-Vector2(16,11).length())<1.2,"Blade length popped at %d"%col)

# At full extension the free hand must clear the torso. The same patch
# is empty on the held anticipation, even for the widest armour.
func check_free_hand(atlas:Image,frames:Array,race:String,row:int):
	var native:=atlas.get_height()==240
	var cell:=80 if native else 48
	var base:=Vector2i(0,row*cell)
	var start:int=frames[3 if native else 1]
	var end:int=frames[frames.size()-4 if native else 4]
	if row==1 and native and race!="elf":
		end=frames[7]
	var hand:Vector2i
	if native:
		hand=[Vector2i(26,36),Vector2i(25,38),Vector2i(32,37)][row]
		hand.y-=int(race=="elf")
	else:
		var info:Dictionary=Baker.meta.races[race]
		hand=[Vector2i(9,24),Vector2i(9,27),Vector2i(12,25)][row]
		hand+=Vector2i(-int(info.get("w",0))/2,int(info.get("dy",0)))
	var pixel:=base+hand
	if row!=1:
		# Спереди и в профиль свободная рука прижата к телу, кулак у бедра:
		# на выносе она не отлетает в сторону (бывшее место кисти и дальше пусто).
		for dx in range(1,5):
			assert(atlas.get_pixelv(pixel+Vector2i(end*cell-dx-2,0)).a==0,"Flung free hand %s:%d"%[race,row])
		return
	assert(atlas.get_pixelv(pixel+Vector2i(end*cell,0)).a==1,"Missing free hand %s:%d"%[race,row])
	assert(atlas.get_pixelv(pixel+Vector2i(start*cell,0)).a==0,"Frozen free hand %s:%d"%[race,row])

# Compare the visible edges of both arms to the dressed idle atlas.
func check_sleeves(atlas:Image,sex:String,race:String):
	var y:=32-int(race=="elf")
	var front:=atlas.get_pixel(33,32)
	var sleeve:=atlas.get_pixel(33,36)
	var skin:=atlas.get_pixel(46,39)
	assert(front.a==1 and sleeve.a==1 and skin.a==1)
	assert(atlas.get_pixel(42*80+34,y)==front,"Free shoulder lost its rim")
	assert(atlas.get_pixel(42*80+32,y+4)==sleeve,"Sleeve changed material")
	assert(atlas.get_pixel(47*80+36,y+10)==skin,"Front hand changed skin")  # кулак у бедра
	# Rear contact is foreshortened, but the three knuckles, thumb,
	# dark outline and three-pixel cuff still match the idle sleeve.
	var rear_col:=43 if race=="human" else 47
	var lift:=int(race=="elf")
	var idle_hand:=atlas.get_region(Rect2i(31,80+40-lift,5,3))
	var hand:=atlas.get_region(Rect2i(rear_col*80+25,80+39-lift,5,3))
	assert(hand.get_data()==idle_hand.get_data(),"Rear hand changed at contact")
	var band:=atlas.get_region(Rect2i(31,80+38-lift,3,1))
	var cuff:=atlas.get_region(Rect2i(rear_col*80+26,80+38-lift,3,1))
	assert(cuff.get_data()==band.get_data(),"Rear cuff disappeared")
	if race=="human":
		var ridge:=atlas.get_pixel(39 if sex=="f" else 38,160+32)
		for i in 8:
			var key=preload("res://scripts/sword_keys.gd").SIDE[i]
			var arm=key[4]
			var origin=Vector2i((42+i)*80+key[5]-arm[0],160+key[6]-arm[1])
			var visible:=0
			for line in arm[2].size():
				var col=arm[2][line].find("H")
				if col>=0 and atlas.get_pixelv(origin+Vector2i(col,line))==ridge:
					visible+=1
			assert(visible>0,"Missing shoulder highlight in profile %d"%i)

# Count the sleeve pixels which actually survived compositing. Checking the
# pose alone misses a fist that has been painted over by the chest.
func check_rear_volume(atlas:Image,frames:Array,gear:Dictionary,sex:String,race:String,move:=-1):
	var motion=preload("res://scripts/sword_motion.gd").new()
	var look=Baker.sanitize_look({"race":race,"sex":sex})
	var baker=Baker.NativeElf if race=="elf" else Baker.NativeHuman
	motion._colors(baker,look,gear,baker.layout,"armor",gear.weapon.base)
	# Match the atlas format, including quantization of the rarity tint.
	var swatch=Image.create(1,1,false,Image.FORMAT_RGBA8)
	var palette:={}
	for symbol in motion.ink:
		swatch.set_pixel(0,0,motion.ink[symbol])
		palette[symbol]=swatch.get_pixel(0,0)
	var keys=motion.Keys.rear_poses(motion.elf)
	keys.push_front(motion.Keys.ready())
	keys.append(motion.Keys.ready())
	if move>=0:keys=Finish.POSES[move][1]
	var rest:=0
	for i in frames.size():
		var k=keys[i]
		var corner=Vector2i(frames[i]*80+k[10][0],80+k[10][1]-int(motion.elf))
		var area:=0
		var skin:=0
		for y in k[9].size():
			var line:String=k[9][y]
			for x in line.length():
				var symbol:=line[x]
				if symbol==".":continue
				var pixel=atlas.get_pixelv(corner+Vector2i(x,y))
				if pixel!=palette[symbol]:continue
				area+=1
				if symbol in "rbl":skin+=1
		if i==0:rest=area
		assert(skin==5,"Hidden rear hand at %s:%d"%[race,frames[i]])
		assert(abs(area-rest)<=rest*0.1,"Rear sleeve changed volume at %s:%d"%[race,frames[i]])

func check_finish(sheet:Texture2D,gear:Dictionary,sex:String,race:String):
	var atlas:Image=sheet.get_meta("sword_finish").get_image()
	assert(atlas.get_size()==Vector2i(18*80,240))
	for move in Finish.POSES.size():
		assert(Finish.TIMES[move].reduce(func(a,b):return a+b)==240)
		var cols=range(move*6,move*6+6)
		check_rear_volume(atlas,cols,gear,sex,race,move)
		for row in 3:
			if move==Finish.RISE:
				if row==1:check_support(atlas,cols)
				else:check_toes(atlas,row,cols)
			else:
				# One fixed contact remains while the other boot steps.
				var anchor=[Vector2i(43,53),Vector2i(43,52),Vector2i(41,53)][row]
				for col in cols:
					assert(atlas.get_pixelv(Vector2i(col*80,row*80)+anchor).a==1,"Support foot lifted %d %d"%[row,col])
			for i in 6:
				var key=Finish.POSES[move][row][i]
				var arm=key[4]
				assert(arm[2][arm[1]][arm[0]] in "FfLrbl","Wrong grip %d %d %d"%[move,row,i])
				var cell=atlas.get_region(Rect2i(cols[i]*80,row*80,80,80))
				assert(cell.get_pixel(key[5],key[6]).a==1)
				var rect=cell.get_used_rect()
				assert(rect.position.x>0 and rect.end.x<80 and rect.position.y>0 and rect.end.y<80,"Clip %d %d %d"%[move,row,i])

func run():
	assert(OS.get_cmdline_user_args().has("--autotest"))
	check_poses()
	var items=root.get_node("Items")
	var count=0
	for race in Baker.RACE_NAMES:
		for sex in ["m","f"]:
			for base in ["sword","acid_blade","abyss_blade","fallback"]:
				var fallback:bool=base=="fallback"
				if fallback:base="sword"
				var gear={"weapon":items.make(base,3,"qa",false),"body":items.make("armor",1,"qa",false)}
				if fallback:gear.offhand={"base":"test"}
				var sheet=Baker.bake(gear,{"race":race,"sex":sex})
				assert(Pose.cell_size(sheet)==(48 if fallback else 80))
				var atlas=sheet.get_image()
				if not fallback and race in ["human","elf"]:
					check_sleeves(atlas,sex,race)
					check_finish(sheet,gear,sex,race)
				for row in 3:
					count+=1
					var clip=Pose.clip_for(sheet,"slash",row)
					check_free_hand(atlas,clip.get("columns",range(18,24)),race,row)
					if Pose.cell_size(sheet)==80:
						assert(clip.embedded_sweep and clip.frame_ms.reduce(func(a,b):return a+b)==240)
						var frames=clip.columns
						if row==2:check_profile(atlas,frames,sheet.get_meta("native_layout"),"male" if sex=="m" else "female")
						if row==1:
							check_support(atlas,frames)
							check_rear_volume(atlas,frames,gear,sex,race)
						else:check_toes(atlas,row,frames)
						for i in range(1,frames.size()-1):
							var col=frames[i]
							var grip=sheet.get_meta("native_layout").grips["%s:%d:%d"%["male" if sex=="m" else "female",row,col]]
							assert(atlas.get_pixel(80*col+grip[0],80*row+grip[1]).a==1)
							var rect=atlas.get_region(Rect2i(80*col,80*row,80,80)).get_used_rect()
							assert(rect.position.x>0 and rect.end.x<80 and rect.position.y>0 and rect.end.y<80)
						assert(atlas.get_region(Rect2i(80*frames[-1],row*80,80,80)).get_data()==atlas.get_region(Rect2i(0,row*80,80,80)).get_data(),"Recovery %s %s %s %d"%[race,sex,base,row])
					else:
						assert(Pose.cell_size(sheet)==48 and Pose.has_sweep(sheet,"slash",row))
						assert(not Pose.has_sweep(sheet,"chop",row))
						var previous=PackedByteArray()
						for col in range(18,24):
							var cell=atlas.get_region(Rect2i(col*48,row*48,48,48))
							assert(not cell.is_invisible() and cell.get_data()!=previous)
							var bounds=cell.get_used_rect()
							assert(bounds.end.x<48 and bounds.end.y<48,"Compact sweep clipped at %s %d:%d"%[race,row,col])
							previous=cell.get_data()
	print("OK ",count," sword views, three finishers, grip/clip bounds, rear arm volume, ready pose, compact sheets")
	quit()
