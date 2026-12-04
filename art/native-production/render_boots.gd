extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-boots/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm","head"]
const NEAR=["563d2d","7b573b","a37b53"]
const FAR=["3e322c","594633","796248"]
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"boots.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var contact=Image.create(384,384,false,Image.FORMAT_RGBA8);contact.fill(Color("#30473b"))
 var icons=Image.create(192,32,false,Image.FORMAT_RGBA8)
 var total=0
 for rarity in 6:
  var style=spec.rarities[rarity]
  var palette={"o":"29272a","t":"352d28","s":"34363a","S":"555b60","T":style.near[0],"B":style.near[1],"L":style.near[2],"d":style.far[0],"D":style.far[1]}
  var icon=Image.create(32,32,false,Image.FORMAT_RGBA8)
  for y in spec.icon_rows.size():
   for x in str(spec.icon_rows[y]).length():
    var k=str(spec.icon_rows[y]).substr(x,1)
    if k!=".":icon.set_pixel(x+int(spec.icon_origin[0]),y+int(spec.icon_origin[1]),Color("#"+palette[k]))
  if rarity>0:
   for p in [Vector2i(12,13),Vector2i(13,13)]:icon.set_pixelv(p,Color("#"+style.trim[1]))
  icon.save_png(OUT+"icon-r%d.png"%rarity);icons.blit_rect(icon,Rect2i(0,0,32,32),Vector2i(rarity*32,0))
  for sex in ["male","female"]:
   var pieces={}
   var baseline=read_pixels(ROOT+"human-master/"+sex+".png")
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for part in PARTS:
    var pixels=read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png")
    if part in ["near_leg","far_leg"]:
     var ramp=style.near if part=="near_leg" else style.far
     var keys=NEAR if part=="near_leg" else FAR
     var boots=read_pixels(ROOT+"human-materials/layers/"+sex+"-"+part+"-boots.png")
     for row in 3:
      for f in 42:
       var origin=Vector2i(f*64,row*64)
       var leather=[]
       for y in 64:
        for x in 64:
         var p=origin+Vector2i(x,y);var c=pixels.get_pixelv(p)
         var k=keys.find(c.to_html(false))
         if c.a>0 and k>=0:
          pixels.set_pixelv(p,Color("#"+ramp[k]));leather.append(Vector2i(x,y))
       if rarity>0 and part=="near_leg":
        var top=64;var bottom=0
        for p in leather:top=mini(top,p.y);bottom=maxi(bottom,p.y)
        var line=[]
        if bottom-top>=4:
         for p in leather:
          if p.y==top+2:line.append(p)
        if line.size()>=2:
         var center=int(line.size()/2)
         for i in [center-1,center]:pixels.set_pixelv(origin+line[i],Color("#"+style.trim[1 if i==center else 0]))
     # Export only the replacement footwear, retaining the independently drawn boot masks.
     for y in 192:
      for x in 2688:
       if boots.get_pixel(x,y).a>0:boots.set_pixel(x,y,pixels.get_pixel(x,y))
     boots.save_png(OUT+"layers/"+sex+"-"+part+"-r%d.png"%rarity)
    pieces[part]=pixels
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
         if c.a>0:cell.set_pixel(x,y,c)
     for y in 64:
      for x in 64:assert(cell.get_pixel(x,y).a==baseline.get_pixelv(origin+Vector2i(x,y)).a,"Footwear changed accepted silhouette or sole contact")
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin);total+=1
     if f==0:contact.blend_rect(cell,Rect2i(0,0,64,64),Vector2i(rarity*64,(row+(0 if sex=="male" else 3))*64))
   sheet.save_png(OUT+sex+"-r%d.png"%rarity)
 icons.save_png(OUT+"icons.png")
 contact.resize(1152,1152,Image.INTERPOLATE_NEAREST);contact.save_png(OUT+"contact.png")
 print("OK: ",total," footwear cells across six rarities; full accepted silhouette and sole alpha preserved; six native inventory icons")
 quit()
