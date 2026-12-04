extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-hairstyles/"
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
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"hairstyles.json"))
 for folder in ["front","back","heads"]:DirAccess.make_dir_recursive_absolute(OUT+folder)
 var face=read_pixels(ROOT+"human-head-layers/face.png")
 var eyes=read_pixels(ROOT+"human-head-layers/eyes.png")
 # Old reference cutouts include tiny shoulder fragments; they are not part of a new hairstyle.
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  for direction in spec.reference_fringe_exclusions[sex]:
   var row=["down","up","right"].find(direction)
   for span in spec.reference_fringe_exclusions[sex][direction]:
    for x in range(int(span[1]),int(span[2])+1):face.set_pixel(row*64+x,sex_index*64+int(span[0]),Color.TRANSPARENT)
 face.save_png(OUT+"face.png")
 eyes.save_png(OUT+"eyes.png")
 var reviews=[]
 for page in 3:
  var review=Image.create(100,180,false,Image.FORMAT_RGBA8);review.fill(Color("#30473b"));reviews.append(review)
 var total=0
 for style in spec.styles:
  var style_index=spec.styles.keys().find(style)
  var views=JSON.parse_string(FileAccess.get_file_as_string(ROOT+spec.styles[style]))
  for color in spec.palettes:
   var front_atlas=Image.create(192,64,false,Image.FORMAT_RGBA8)
   var back_atlas=Image.create(192,64,false,Image.FORMAT_RGBA8)
   for row in 3:
    var direction=["down","up","right"][row]
    var front=grid(views[direction].front,spec.palettes[color])
    var back=grid(views[direction].back,spec.palettes[color])
    front_atlas.blit_rect(front,Rect2i(0,0,64,64),Vector2i(row*64,0))
    back_atlas.blit_rect(back,Rect2i(0,0,64,64),Vector2i(row*64,0))
   front_atlas.save_png(OUT+"front/"+style+"-"+color+".png")
   back_atlas.save_png(OUT+"back/"+style+"-"+color+".png")
   for sex_index in 2:
    var sex=["male","female"][sex_index]
    var heads=Image.create(192,64,false,Image.FORMAT_RGBA8)
    var pieces=[]
    if color=="brown":
     for part in PARTS:pieces.append(read_pixels(ROOT+"human-master/layers/"+sex+"-"+part+".png"))
    var sheet=Image.create(2688,192,false,Image.FORMAT_RGBA8)
    for row in 3:
     var back=back_atlas.get_region(Rect2i(row*64,0,64,64))
     var front=front_atlas.get_region(Rect2i(row*64,0,64,64))
     var face_cell=face.get_region(Rect2i(row*64,sex_index*64,64,64))
     var eye_cell=eyes.get_region(Rect2i(row*64,sex_index*64,64,64))
     var head=blank();stamp(head,face_cell);stamp(head,eye_cell)
     for y in 64:
      for x in 64:
       if eye_cell.get_pixel(x,y).a>0:assert(front.get_pixel(x,y).a==0,"Hair covers original eye/brow: "+style+" "+sex+" row "+str(row))
     stamp(head,front)
     var with_back=blank();stamp(with_back,back);stamp(with_back,head)
     heads.blit_rect(with_back,Rect2i(0,0,64,64),Vector2i(row*64,0));total+=1
     if color=="brown":
      reviews[int(style_index/5)].blend_rect(with_back,Rect2i(22,4,20,30),Vector2i((style_index%5)*20,(sex_index*3+row)*30))
      for f in 42:
       var cell=blank();stamp(cell,back)
       for pixels in pieces:cell.blend_rect(pixels,Rect2i(f*64,row*64,64,64),Vector2i.ZERO)
       stamp(cell,head)
       for y in 64:
        for x in 64:
         var c=eye_cell.get_pixel(x,y)
         if c.a>0:assert(cell.get_pixel(x,y)==c,"Body/hair changed original eye/brow")
       sheet.blit_rect(cell,Rect2i(0,0,64,64),Vector2i(f*64,row*64))
    heads.save_png(OUT+"heads/"+sex+"-"+style+"-"+color+".png")
    if color=="brown":sheet.save_png(OUT+sex+"-"+style+".png")
 for page in 3:
  reviews[page].resize(800,1440,Image.INTERPOLATE_NEAREST);reviews[page].save_png(OUT+"contact-%d.png"%page)
 var color_review=Image.create(100,90,false,Image.FORMAT_RGBA8);color_review.fill(Color("#30473b"))
 for col in spec.palettes.size():
  var color=spec.palettes.keys()[col]
  var heads=read_pixels(OUT+"heads/male-short-"+color+".png")
  for row in 3:color_review.blend_rect(heads,Rect2i(row*64+22,4,20,30),Vector2i(col*20,row*30))
 color_review.resize(800,720,Image.INTERPOLATE_NEAREST);color_review.save_png(OUT+"colors.png")
 print("OK: ",total," native head variants, fifteen styles/five colors/two appearances/three directions; original eyes/brows protected; thirty full brown-hair pose sheets")
 quit()
