extends SceneTree
## Decompose existing authored pixels. No recolouring, resizing, rotating or posing.
const ROOT="res://art/native-production/"
const SOURCE=ROOT+"human-master/layers/"
const OUT=ROOT+"human-materials/"
var spec: Dictionary
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func key(c: Color)->String:return c.to_html(false)
func material(part: String,p: Vector2i,c: Color)->String:
 var rgb=key(c)
 if part=="head":return "head"
 if part=="torso":
  # Both native and approved reference torsos share these fixed registration rows.
  if p.y<27 and c.r>c.g*1.16 and c.g>c.b*1.10:return "hands"
  if p.y>=32:return "belt"
  return "body"
 if part in ["near_leg","far_leg"]:
  if rgb in spec.trousers:return "trousers"
  if rgb in spec.boots:return "boots"
  assert(rgb in spec.outlines,"Unclassified leg colour: "+rgb)
  return ""
 if rgb in spec.skin:return "hands"
 if rgb in spec.outlines:return ""
 return "body"
func _initialize():
 spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"materials.json"))
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var total=0;var saved=0
 for sex in ["male","female"]:
  for part in spec.parts:
   var source=read_pixels(SOURCE+sex+"-"+part+".png")
   var layers={}
   for group in spec.groups:layers[group]=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    for f in 42:
     var origin=Vector2i(f*64,row*64)
     var labels={};var queue=[]
     for y in 64:
      for x in 64:
       var p=Vector2i(x,y);var c=source.get_pixelv(origin+p)
       if c.a==0:continue
       var group=material(part,p,c)
       if group!="":labels[p]=group;queue.append(p)
     # Assign outline pixels to the adjacent authored material, never across transparent gaps.
     var cursor=0
     while cursor<queue.size():
      var p: Vector2i=queue[cursor];cursor+=1
      for step in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
       var q=p+step
       if Rect2i(0,0,64,64).has_point(q) and not labels.has(q) and source.get_pixelv(origin+q).a>0:
        labels[q]=labels[p];queue.append(q)
     for y in 64:
      for x in 64:
       var p=Vector2i(x,y);var c=source.get_pixelv(origin+p)
       if c.a==0:continue
       assert(labels.has(p),"Unseeded isolated material outline")
       layers[labels[p]].set_pixelv(origin+p,c);total+=1
   var rebuilt=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for group in spec.groups:
    var pixels: Image=layers[group]
    if pixels.get_used_rect().size==Vector2i.ZERO:continue
    # blit nonzero pixels literally, preserving original alpha (including 253-alpha reference).
    for y in 192:
     for x in 2688:
      var c=pixels.get_pixel(x,y)
      if c.a>0:
       assert(rebuilt.get_pixel(x,y).a==0,"Material masks overlap")
       rebuilt.set_pixel(x,y,c)
    pixels.save_png(OUT+"layers/"+sex+"-"+part+"-"+group+".png");saved+=1
   for y in 192:
    for x in 2688:
     var a=source.get_pixel(x,y);var b=rebuilt.get_pixel(x,y)
     assert(a.a==b.a and (a.a==0 or a==b),"Material decomposition changed original pixels")
 FileAccess.open(OUT+"materials.json",FileAccess.WRITE).store_string(JSON.stringify({"pixel_count":total,"layer_files":saved,"cell":64,"frames":42,"parts":spec.parts,"groups":spec.groups,"runtime_installed":false},"\t")+"\n")
 print("OK: ",total," authored pixels partitioned into ",saved," material layers; no overlaps; exact RGBA reconstruction")
 quit()
