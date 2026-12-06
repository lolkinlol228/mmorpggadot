extends SceneTree
## Проверяет совместимость новых рисунков с игровыми фазами и настройками героя.
const Baker = preload("res://scripts/char_baker.gd")
const Pose = preload("res://scripts/native_pose.gd")
const Motion = preload("res://scripts/enemy_motion.gd")
const Icons = preload("res://scripts/drawn_icons.gd")
const Tools = preload("res://scripts/gather_tools.gd")
const Direction = preload("res://scripts/view_direction.gd")
const Glow = preload("res://scripts/glow.gd")
var checks := 0
func image_at(path: String) -> Image:
	var image:=Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
	return image
func check(value: bool, message: String) -> void:
	checks+=1
	if not value:
		push_error(message)
		quit(1)
		assert(value,message)
func _initialize(): call_deferred("run")
func run():
	var items=root.get_node("Items")
	var config: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://art/redesign/production/enemies.json"))
	for kind in Motion.KINDS:
		var image:=image_at("res://assets/custom/actors/"+kind+".png")
		var cell:=Vector2i(int(config[kind].w),int(config[kind].h))
		check(image.get_size()==Vector2i(cell.x*8,cell.y*int(config[kind].rows)),"Размер врага "+kind)
		for y in int(config[kind].rows):
			for x in 8: check(image.get_region(Rect2i(Vector2i(x,y)*cell,cell)).get_used_rect().has_area(),"Пустая поза "+kind)
		check(Motion.pose(kind,0,false,false,0,0.8,0.8,0,0)==Vector2i(0,1),"Начало замаха")
		check(Motion.pose(kind,0,false,false,0,0,0.8,0.01,0)==Vector2i(7,1),"Завершение удара")
		check(Motion.pose(kind,0,false,true,1.0,0,0,0,0)==Vector2i(7,2),"Последняя фаза смерти")
	for kind in ["ringer","warden"]:
		check(Motion.pose(kind,0,false,false,0,0,0,0,0,"ring",0.3)==Vector2i(3,3),"Звон должен иметь собственную позу")
	check(Motion.pose("shell",0,false,false,0,0,0,0,0,"open",0.3)==Vector2i(2,3),"Открытый панцирь")
	for base: String in items.BASES:
		var item: Dictionary=items.make(base,2,"",false)
		var icon=items.icon(item)
		check(icon!=null and icon.get_size()==Vector2(32,32),"Иконка "+base)
		if not base in items.WEAPON_ROWS and base!="coins":
			check(Icons.get_icon(base)!=null,"Новый рисунок вместо алиаса "+base)
	for tool: String in Tools.TOOLS:
		var distinct: Dictionary={}
		for tier in range(1,Tools.MAX_TIER+1):
			var icon:=Tools.icon(tool,tier)
			check(icon.region.position.y==(tier-1)*20,"Неверный рисунок тира инструмента")
			distinct[hash(icon.get_image().get_data())]=true
		check(distinct.size()==4,"Тиры инструмента должны различаться: "+tool)
	Baker._load_meta()
	for base: String in items.BASES:
		if not items.BASES[base].get("relic",false) or items.BASES[base].slot!="weapon": continue
		var look:=Baker.sanitize_look({})
		var equip: Dictionary={"weapon":items.make(base,2,"",false)}
		check(Baker._layer_source("weapon",equip,look)=="m_"+base+"_weapon_r2","Реликвия подменена обычным оружием: "+base)
	for file in DirAccess.get_files_at(Baker.DIR):
		if not file.ends_with(".png"): continue
		var image:=image_at(Baker.DIR+file)
		check(image.get_size()==Baker.SHEET_SIZE,"Размер слоя "+file)
		if "_head_" in file:
			var face:=image.get_region(Rect2i(0,0,48,48))
			check(face.get_used_rect().size.y==13,"Уши уменьшили голову: "+file)
			for direction in 3:
				var keys:=0
				for y in range(direction*48,(direction+1)*48):
					for x in 48:
						var c:=image.get_pixel(x,y)
						if c.a>0.5 and c.r>0.9 and c.b>0.9 and c.g<0.1: keys+=1
				check(keys==[2,0,1][direction],"Неправильные глаза: "+file+" / "+str(direction))
			var back:=image.get_region(Rect2i(0,48,48,48))
			var iris:=false
			for y in 48:
				for x in 48:
					var color:=back.get_pixel(x,y)
					if color.a>0.5 and color.r>0.9 and color.b>0.9 and color.g<0.1: iris=true
			check(not iris,"Глаза на затылке "+file)
	for race: String in Baker.RACE_NAMES:
		for sex in ["m","f"]:
			var look:=Baker.sanitize_look({"race":race,"sex":sex,"eyes":"blue"})
			var equip: Dictionary={"body":items.make("armor",2,"",false),"weapon":items.make("sword",2,"",false)}
			var sheet:=Baker.bake(equip,look)
			var image:=sheet.get_image()
			var cell:=Pose.cell_size(sheet)
			for d in 3:
				for frame in Baker.FRAMES:
					check(image.get_region(Rect2i(frame*cell,d*cell,cell,cell)).get_used_rect().size.y>=20,"Исчез герой "+race+sex)
	var view=load("res://scripts/player_view.gd").new()
	root.add_child(view)
	view.set_process(false)
	view.is_me=true
	for sx in [-1,1]:
		for sy in [-1,1]:
			var row:=0
			for frame in 120:
				var jitter:=0.003 if frame%2 else -0.003
				var delta:=Vector2(sx*(1.0+jitter),sy*(1.0-jitter)).normalized()*1.8
				row=Direction.row(delta,row)
				check(row==2,"Дребезг диагонального направления")
				view.position+=delta
				view._process(1.0/60.0)
				check(view._dir_index()==2,"Диагональная ходьба переключила строку PlayerView")
	for pair in [[Vector2.UP,1],[Vector2.DOWN,0],[Vector2.LEFT,2],[Vector2.RIGHT,2]]:
		check(Direction.row(pair[0],2)==pair[1],"Поворот к основной оси")
	view.is_me=false
	for sx in [-1,1]:
		for sy in [-1,1]:
			view.target=view.position
			for frame in 60:
				var jitter:=0.003 if frame%2 else -0.003
				view.target+=Vector2(sx*(1.0+jitter),sy*(1.0-jitter)).normalized()*1.8
				view._process(1.0/60.0)
				check(view._dir_index()==2,"Удалённый герой переключил строку по диагонали")
	var glow:=Glow.new()
	root.add_child(glow)
	check(glow.light!=null and glow.material==null,"Свет не должен быть аддитивной картинкой поверх сцены")
	check(glow.light.range_z_max==0,"Свет не должен освещать подписи")
	var world=root.get_node("World")
	var old_night: float=world.night
	world.night=0.0
	glow._process(0.0)
	var day_energy:=glow.light.energy
	world.night=1.0
	glow._process(0.0)
	check(glow.light.energy>day_energy and glow.light.energy<1.0,"Ночной свет слишком яркий")
	world.night=old_night
	glow.queue_free()
	view.swing_t=0.0
	view.dash_t=0.0
	view.hurt_t=0.0
	view.parry_t=0.0
	view.use_t=0.0
	view.moving=true
	view.speed=80.0
	view.anim_t=0.4375
	view.sheet=Baker.bake({},{"race":"orc"})
	check(view._frame_col()==9,"Последний кадр ходьбы")
	view.speed=200.0
	view.anim_t=0.35
	check(view._frame_col()==17,"Последний кадр бега")
	view.swing_len=0.24
	view.swing_t=0.01
	view.style="slash"
	check(view._frame_col()==23,"Шестая фаза удара")
	view.queue_free()
	print("OK: новый арт — ",checks," проверок, 12 врагов, 81 предмет, 7 рас и оба пола")
	quit()
