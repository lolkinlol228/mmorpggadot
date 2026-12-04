extends SceneTree
## Assemble authored layers without changing their native pixels or pose geometry.
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-master/"
const PARTS=["off_arm","far_leg","torso","near_leg","main_arm","head"]
const CLIPS=[
 ["idle",0,2,64,"idle.png"], ["walk",2,8,48,"walks.png"],
 ["run",10,8,64,"run.png"], ["slash",18,6,64,"bodies.png"],
 ["chop",24,6,64,"bodies.png"], ["stab",30,6,64,"bodies.png"],
 ["use",36,2,64,"use.png"], ["hurt",38,2,64,"hurt.png"],
 ["block",40,2,64,"bodies.png"]]
func read_pixels(path: String)->Image:
 var img=Image.new()
 assert(img.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return img
func _initialize():
 DirAccess.make_dir_recursive_absolute(OUT+"layers")
 var metadata={"cell":64,"pivot":[32,46],"frames":42,"directions":["down","up","right"],"clips":{},"runtime_installed":false}
 var coverage={}
 var atlases=[]
 var layers=[]
 for sex in 2:
  atlases.append(Image.create(2688,192,false,Image.FORMAT_RGBA8))
  var set={}
  for part in PARTS:set[part]=Image.create(2688,192,false,Image.FORMAT_RGBA8)
  layers.append(set)
 for clip in CLIPS:
  var folder=ROOT+"human-"+clip[0]+"/"
  var meta=JSON.parse_string(FileAccess.get_file_as_string(folder+"animation.json"))
  var timing=meta.frame_ms if meta.frame_ms is Array else []
  if timing.is_empty():
   for f in clip[2]:timing.append(meta.frame_ms)
  metadata.clips[clip[0]]={"first":clip[1],"count":clip[2],"frame_ms":timing}
  var source=read_pixels(folder+clip[4])
  for f in clip[2]:
   var index=clip[1]+f
   assert(not coverage.has(index),"Overlapping clip")
   coverage[index]=true
   for row in 6:
    var sex=int(row/3);var direction=row%3
    var target=Vector2i(index*64,direction*64)
    var cell=Image.create(64,64,false,Image.FORMAT_RGBA8)
    var offset=Vector2i(8,8) if clip[3]==48 else Vector2i.ZERO
    for part in PARTS:
     var name=part
     if clip[0]=="walk":name={"off_arm":"far_arm","main_arm":"near_arm"}.get(part,part)
     var pixels=read_pixels(folder+"layers/r%d-f%d-%s.png"%[row,f,name])
     layers[sex][part].blit_rect(pixels,Rect2i(0,0,clip[3],clip[3]),target+offset)
     if part!="head":cell.blend_rect(pixels,Rect2i(0,0,clip[3],clip[3]),offset)
     else:
      for y in clip[3]:
       for x in clip[3]:
        var c=pixels.get_pixel(x,y)
        if c.a>0:cell.set_pixelv(Vector2i(x,y)+offset,c)
    var expected=Image.create(64,64,false,Image.FORMAT_RGBA8)
    expected.blit_rect(source,Rect2i(f*clip[3],row*clip[3],clip[3],clip[3]),offset)
    assert(cell.get_data()==expected.get_data(),"Layer assembly changed pixels: %s row %d frame %d"%[clip[0],row,f])
    atlases[sex].blit_rect(cell,Rect2i(0,0,64,64),target)
 assert(coverage.size()==42)
 for sex in 2:
  var id="male" if sex==0 else "female"
  atlases[sex].save_png(OUT+id+".png")
  for part in PARTS:layers[sex][part].save_png(OUT+"layers/"+id+"-"+part+".png")
 FileAccess.open(OUT+"animation.json",FileAccess.WRITE).store_string(JSON.stringify(metadata,"\t")+"\n")
 print("OK: 252 master cells assembled from native layers; exact source pixels; 42 frames with no gaps or overlaps")
 quit()
