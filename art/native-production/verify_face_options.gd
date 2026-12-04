extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-face-options/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var eye_spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"eye-colors.json"))
 var mark_spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"face-marks.json"))
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 var existing_eyes={}
 for race in meta.races.values():
  for color in race.eyes:existing_eyes[color]=true
 assert(existing_eyes.size()==eye_spec.colors.size())
 for color in eye_spec.colors:assert(existing_eyes.has(color))
 assert(mark_spec.marks.keys()==meta.marks,"Existing mark IDs lost or reordered")
 var originals=read_pixels(ROOT+"human-head-layers/eyes.png")
 for part in ["eyes","marks"]:
  var ids=eye_spec.colors.keys() if part=="eyes" else mark_spec.marks.keys()
  var exported=read_pixels(OUT+part+"-roundtrip.png")
  for f in ids.size():
   var pixels=read_pixels(OUT+part+"/"+ids[f]+".png")
   for y in 128:
    for x in 192:
     var a=pixels.get_pixel(x,y);var b=exported.get_pixel(f*192+x,y)
     assert(a.a==b.a and (a.a==0 or a==b),"Aseprite changed native face option pixels")
     if part=="eyes":
      var sex=["male","female"][int(y/64)];var direction=["down","up","right"][int(x/64)]
      var point=Vector2i(x%64,y%64)
      var iris=false
      for anchor in eye_spec.iris[sex][direction]:
       if point==Vector2i(anchor[0],anchor[1]):iris=true
      var old=originals.get_pixel(x,y)
      assert(a.a==old.a,"Eye option changed eye geometry")
      if not iris or ids[f]=="brown":assert(a==old,"Eye option changed pupil/sclera/brow")
 var cases=JSON.parse_string(FileAccess.get_file_as_string(OUT+"cases.json"))
 var total=0
 for sex in ["male","female"]:
  var baseline=read_pixels(ROOT+"human-skins/"+sex+"-light.png")
  for data in cases:
   var actual=read_pixels(OUT+sex+"-"+data.id+".png")
   for row in 3:
    var allowed={};var direction=["down","up","right"][row]
    if data.eye!="brown":
     for p in eye_spec.iris[sex][direction]:allowed[Vector2i(p[0],p[1])]=true
    if data.mark!="none":
     for p in mark_spec.marks[data.mark][sex].get(direction,[]):allowed[Vector2i(p[0],p[1])]=true
    for f in 42:
     for y in 64:
      for x in 64:
       var a=actual.get_pixel(f*64+x,row*64+y);var b=baseline.get_pixel(f*64+x,row*64+y)
       assert(a.a==b.a,"Face option changed full body silhouette")
       if not allowed.has(Vector2i(x,y)):assert(a==b,"Face option changed unrelated face or body pixels")
     total+=1
 print("OK: ",total," face-option pose cells; all existing eye/mark IDs, exact Aseprite pixels, pupils/sclera/brows and unrelated body pixels unchanged")
 quit()
