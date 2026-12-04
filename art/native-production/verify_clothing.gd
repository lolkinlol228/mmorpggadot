extends SceneTree
var ROOT: String
var gear="jerkin"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--gear="):gear=arg.trim_prefix("--gear=")
 assert(gear in ["jerkin","robe"])
 ROOT="res://art/native-production/human-"+gear+"/"
 var meta=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"animation.json"))
 assert(meta.frames==42 and meta.clips.size()==9)
 var maximum=0.0
 for sex in ["male","female"]:
  var atlas=read_pixels(ROOT+sex+".png")
  var exported=read_pixels(ROOT+sex+"-roundtrip.png")
  var master=read_pixels("res://art/native-production/human-master/"+sex+".png")
  var heads=read_pixels("res://art/native-production/human-master/layers/"+sex+"-head.png")
  var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+sex+"-roundtrip.json"))
  assert(data.frames.size()==42)
  for clip in meta.clips.values():
   for i in int(clip.count):assert(data.frames[int(clip.first)+i].duration==clip.frame_ms[i])
  for f in 42:
   for row in 3:
    for y in 64:
     for x in 64:
      var a=atlas.get_pixel(f*64+x,row*64+y)
      var head=heads.get_pixel(f*64+x,row*64+y)
      if head.a>0:assert(a==head,"Accepted head changed")
      if y>=43:assert(a==master.get_pixel(f*64+x,row*64+y),"Garment altered floor/foot pixels")
      var b=exported.get_pixel(f*192+row*64+x,y)
      assert(absf(a.a-b.a)<=1.0/255.0)
      if a.a>0.5:
       var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
       maximum=maxf(maximum,delta)
       assert(delta<=2.0/255.0,"Master Aseprite pixels changed")
 print("OK: 252 garment cells, 42 frames, 9 clip timings, both Aseprite roundtrips; max RGB delta ",maximum)
 quit()
