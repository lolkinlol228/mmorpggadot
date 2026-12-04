extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-beards/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm"]
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func blank()->Image:return Image.create(64,64,false,Image.FORMAT_RGBA8)
func stamp(dst: Image,src: Image):
 for y in 64:
  for x in 64:
   var c=src.get_pixel(x,y)
   if c.a>0:dst.set_pixel(x,y,c)
func grid(data,palette: Dictionary)->Image:
 var image=blank()
 if data==null:return image
 for y in data.rows.size():
  for x in str(data.rows[y]).length():
   var k=str(data.rows[y]).substr(x,1)
   if k!=".":image.set_pixel(int(data.origin[0])+8+x,int(data.origin[1])+8+y,Color("#"+palette[k]))
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"beards.json"))
 var palettes=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"hairstyles.json")).palettes
 for folder in ["layers","heads"]:DirAccess.make_dir_recursive_absolute(OUT+folder)
 var face=read_pixels(ROOT+"human-skins/face-light.png")
 var eyes=read_pixels(ROOT+"human-head-layers/eyes.png")
 var pieces=[]
 for part in PARTS:pieces.append(read_pixels(ROOT+"human-master/layers/male-"+part+".png"))
 var styles=["none"]+spec.styles.keys();var cases=[]
 var reviews=[]
 for color in palettes:
  var review=Image.create(120,78,false,Image.FORMAT_RGBA8);review.fill(Color("#30473b"))
  var front=read_pixels(ROOT+"human-hairstyles/front/short-"+color+".png")
  var back=read_pixels(ROOT+"human-hairstyles/back/short-"+color+".png")
  for style in styles:
   var source=Image.create(192,64,false,Image.FORMAT_RGBA8)
   var heads=Image.create(192,64,false,Image.FORMAT_RGBA8)
   var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
   for row in 3:
    var direction=["down","up","right"][row]
    var beard=blank() if style=="none" else grid(spec.styles[style][direction],palettes[color])
    source.blit_rect(beard,Rect2i(0,0,64,64),Vector2i(row*64,0))
    var head=blank();stamp(head,face.get_region(Rect2i(row*64,0,64,64)))
    var eye=eyes.get_region(Rect2i(row*64,0,64,64))
    for y in 64:
     for x in 64:
      if eye.get_pixel(x,y).a>0:assert(beard.get_pixel(x,y).a==0,"Beard covers original eye/brow")
    stamp(head,eye);stamp(head,beard);stamp(head,front.get_region(Rect2i(row*64,0,64,64)))
    heads.blit_rect(head,Rect2i(0,0,64,64),Vector2i(row*64,0))
    review.blend_rect(head,Rect2i(22,8,20,26),Vector2i(styles.find(style)*20,row*26))
    for f in 42:
     var origin=Vector2i(f*64,row*64);var cell=blank()
     stamp(cell,back.get_region(Rect2i(row*64,0,64,64)))
     for pixels in pieces:cell.blend_rect(pixels,Rect2i(origin,Vector2i(64,64)),Vector2i.ZERO)
     stamp(cell,head)
     for y in 64:
      for x in 64:
       var c=eye.get_pixel(x,y)
       if c.a>0:assert(cell.get_pixel(x,y)==c,"Beard changed original eye/brow")
     sheet.blit_rect(cell,Rect2i(0,0,64,64),origin)
   source.save_png(OUT+"layers/"+style+"-"+color+".png")
   heads.save_png(OUT+"heads/"+style+"-"+color+".png")
   sheet.save_png(OUT+"male-"+style+"-"+color+".png")
   cases.append({"id":style+"-"+color,"style":style,"color":color})
  review.resize(960,624,Image.INTERPOLATE_NEAREST);review.save_png(OUT+"review-"+color+".png")
 FileAccess.open(OUT+"cases.json",FileAccess.WRITE).store_string(JSON.stringify(cases,"\t")+"\n")
 print("OK: five native beard styles/five matching hair colors, 3780 full pose cells including none; original eyes/brows unchanged")
 quit()
