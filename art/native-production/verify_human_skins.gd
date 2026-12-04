extends SceneTree
const ROOT="res://art/native-production/human-skins/"
var tone="light"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--tone="):tone=arg.trim_prefix("--tone=")
 assert(tone in ["light","mid","dark"])
 var meta=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"animation.json"))
 assert(meta.frames==42 and meta.clips.size()==9)
 var face=read_pixels(ROOT+"face-"+tone+".png")
 var face_source=read_pixels("res://art/native-production/human-hairstyles/face.png")
 assert(face.get_pixel(163,19)==face_source.get_pixel(163,19),"Profile eye white must not be tinted as skin")
 for y in 128:
  for x in 192:assert(face.get_pixel(x,y).a==face_source.get_pixel(x,y).a,"Skin changed facial geometry")
 var maximum=0.0
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://art/native-production/human-skin-tones.json"))
 var original_meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 assert(spec.tones.keys()==original_meta.races.human.tones,"Existing human skin tone options lost")
 for sex in ["male","female"]:
  for part in ["off_arm","far_leg","torso","near_leg","main_arm"]:
   var original=read_pixels("res://art/native-production/human-master/layers/"+sex+"-"+part+".png")
   var variant=read_pixels(ROOT+"layers/"+sex+"-"+tone+"-"+part+".png")
   var mask: Image=null
   if part in ["off_arm","main_arm","torso"]:mask=read_pixels("res://art/native-production/human-materials/layers/"+sex+"-"+part+"-hands.png")
   for y in 192:
    for x in 2688:
     var a=original.get_pixel(x,y);var b=variant.get_pixel(x,y)
     assert(a.a==b.a,"Skin changed body part geometry")
     var allowed=mask!=null and mask.get_pixel(x,y).a>0 and (part=="torso" or a.to_html(false) in spec.arm_skin_colors)
     if not allowed or tone=="light":assert(a==b,"Skin tone changed clothing or reference pixels")
  var atlas=read_pixels(ROOT+sex+"-"+tone+".png")
  var exported=read_pixels(ROOT+sex+"-"+tone+"-roundtrip.png")
  var data=JSON.parse_string(FileAccess.get_file_as_string(ROOT+sex+"-"+tone+"-roundtrip.json"))
  assert(data.frames.size()==42)
  for clip in meta.clips.values():
   for i in int(clip.count):assert(data.frames[int(clip.first)+i].duration==clip.frame_ms[i])
  for f in 42:
   for row in 3:
    for y in 64:
     for x in 64:
      var a=atlas.get_pixel(f*64+x,row*64+y)
      var b=exported.get_pixel(f*192+row*64+x,y)
      assert(absf(a.a-b.a)<=1.0/255.0)
      if a.a>0.5:
       var delta=maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))
       maximum=maxf(maximum,delta)
       assert(delta<=2.0/255.0,"Master Aseprite pixels changed")
 print("OK: 252 human skin cells, 42 frames, 9 clip timings, both Aseprite roundtrips; max RGB delta ",maximum)
 quit()
