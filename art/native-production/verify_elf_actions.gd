extends SceneTree
const ROOT="res://art/native-production/"
const CLIPS=[["idle",0,2],["walk",2,8],["run",10,8],["slash",18,6],["chop",24,6],["stab",30,6],["use",36,2],["hurt",38,2],["block",40,2]]
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func _initialize():
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var master=pixels(ROOT+"elf-master/"+sex+".png")
  var exported=pixels(ROOT+"elf-master/"+sex+"-roundtrip.png")
  var metadata=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-master/"+sex+"-roundtrip.json"))
  assert(metadata.frames.size()==42)
  assert(metadata.meta.frameTags.size()==9)
  for direction in 3:
   var row=sex_index*3+direction
   var view=["down","up","right"][direction]
   var head=pixels(ROOT+"elf-walk/layers/r%d-f0-head.png"%row)
   for clip in CLIPS:
    var elf=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-"+clip[0]+"-"+view+".json"))
    for f in clip[2]:
     var index=clip[1]+f
     var cell=master.get_region(Rect2i(index*64,direction*64,64,64))
     if clip[0]=="slash":
      var angles={"up_left":-135,"up":-90,"up_right":-45,"right":0,"down_right":45}
      var arc=[]
      for phase in elf.phases:
       assert(angles.has(phase.weapon),"Sword left its authored cut sector")
       arc.append(angles[phase.weapon])
      assert(arc.max()-arc.min()<=90,"Sword makes a windmill arc")
      assert(((arc[1]<arc[2] and arc[2]<arc[3]) or (arc[1]>arc[2] and arc[2]>arc[3])),"Strike must sweep once, then recover")
     var duration=elf.get("frame_ms",elf.get("duration_ms",[]))[f]
     assert(metadata.frames[index].duration==duration)
     for y in 64:
      for x in 64:
       var c=cell.get_pixel(x,y)
       assert(c==exported.get_pixel(index*192+direction*64+x,y),"Aseprite master pixel changed")
       if head.get_pixel(x,y).a>0:assert(c==head.get_pixel(x,y),"Head moved or changed")
     if clip[0] in ["walk","run"]:continue
     var action_export=pixels(ROOT+"elf-"+clip[0]+"/"+sex+"-roundtrip.png")
     var action_sheet=pixels(ROOT+"elf-"+clip[0]+"/equipped.png")
     for y in 64:
      for x in 64:assert(action_sheet.get_pixel(f*64+x,row*64+y)==action_export.get_pixel(f*192+direction*64+x,y),"Layered action export changed pixels")
     var source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+clip[0]+"-"+view+".json"))
     for part in ["near_leg","far_leg"]:
      var leg=pixels(ROOT+"elf-"+clip[0]+"/layers/r%d-f%d-%s.png"%[row,f,part])
      var old=pixels(ROOT+"human-"+clip[0]+"/layers/r%d-f%d-%s.png"%[row,f,part])
      var boot_y=0
      for line in source.phases[f][part].rows:
       if (str(line).contains("T") if part=="near_leg" else str(line).contains("d")):break
       boot_y+=1
      boot_y+=int(source.phases[f][part].origin[1])+8
      for y in range(boot_y,64):
       for x in 64:assert(leg.get_pixel(x,y)==old.get_pixel(x,y),"Authored boot landmark changed")
 print("OK: 156 elf action/state cells; 252 master cells; fixed head, unchanged action boots; 42-frame/nine-tag exact Aseprite roundtrips")
 quit()
