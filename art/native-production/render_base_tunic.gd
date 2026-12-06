extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-materials/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm","head"]
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func draw_grid(data: Dictionary,palette: Dictionary)->Image:
 var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
 for y in data.rows.size():
  for x in str(data.rows[y]).length():
   var k=str(data.rows[y]).substr(x,1)
   if k!=".":image.set_pixel(x+int(data.origin[0])+8,y+int(data.origin[1])+8,Color("#"+palette[k]))
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"base-tunic.json"))
 var contact=Image.create(512,384,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 for sex in ["male","female"]:
  var master=read_pixels(ROOT+"human-master/"+sex+".png")
  var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
  var pieces={}
  for part in PARTS:
   var source=read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png")
   if part in ["main_arm","off_arm"]:
    for y in 192:
     for x in 2688:
      var c=source.get_pixel(x,y)
      if c.a>0 and spec.sleeve_ramp.has(c.to_html(false)):source.set_pixel(x,y,Color("#"+spec.sleeve_ramp[c.to_html(false)]))
   if part=="torso":
    source.fill(Color.TRANSPARENT)
    var skin=read_pixels(OUT+"layers/"+sex+"-torso-hands.png")
    for row in 3:
     for f in 42:
      # Explicit compressed native torso is used for impact phases, matching existing authored posture.
      var brace=f in [12,13,16,17,20,21,26,27,32,33,38]
      var grid=draw_grid(spec.poses[["down","up","right"][row]][1 if brace else 0],spec.palette)
      source.blit_rect(grid,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    for y in 192:
     for x in 2688:
      var c=skin.get_pixel(x,y)
      if c.a>0:source.set_pixel(x,y,c)
   pieces[part]=source
   source.save_png(OUT+"layers/"+sex+"-base-"+part+".png")
  for row in 3:
   for f in 42:
    var origin=Vector2i(f*64,row*64)
    var cell=Image.create(64,64,false,Image.FORMAT_RGBA8)
    for part in PARTS:
     if part!="head":cell.blend_rect(pieces[part],Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     else:
      for y in 64:
       for x in 64:
        var c=pieces.head.get_pixelv(origin+Vector2i(x,y))
        if c.a>0:
         cell.set_pixel(x,y,c)
         assert(c==master.get_pixelv(origin+Vector2i(x,y)),"Accepted head changed")
    sheet.blit_rect(cell,Rect2i(0,0,64,64),origin)
    if f in [0,20,26,32]:
     var col=[0,20,26,32].find(f)*2
     var review_row=row+(0 if sex=="male" else 3)
     contact.blend_rect(master,Rect2i(origin,Vector2i(64,64)),Vector2i(col*64,review_row*64))
     contact.blend_rect(cell,Rect2i(0,0,64,64),Vector2i((col+1)*64,review_row*64))
  sheet.save_png(OUT+sex+".png")
 contact.resize(1536,1152,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"outfit-contact.png")
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(FileAccess.get_file_as_string(ROOT+"human-master/animation.json"))
 print("OK: native tunic torso and matte sleeve variant across 252 cells; accepted heads preserved")
 quit()
