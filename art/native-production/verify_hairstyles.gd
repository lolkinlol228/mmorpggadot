extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-hairstyles/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"hairstyles.json"))
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 assert(spec.styles.keys()==meta.hair_styles,"Existing hairstyle IDs lost or reordered")
 assert(spec.palettes.keys()==meta.hair_colors,"Existing hair colors lost or reordered")
 var eyes=read_pixels(ROOT+"human-head-layers/eyes.png")
 var count=0
 for color in spec.palettes:
  var exported=read_pixels(OUT+color+"-roundtrip.png")
  var index=0
  for style in spec.styles:
   for sex_index in 2:
    var sex=["male","female"][sex_index]
    var expected=read_pixels(OUT+"heads/"+sex+"-"+style+"-"+color+".png")
    for row in 3:
     for y in 64:
      for x in 64:
       var a=expected.get_pixel(row*64+x,y)
       var b=exported.get_pixel(index*192+row*64+x,sex_index*64+y)
       assert(a.a==b.a and (a.a==0 or a==b),"Layered hairstyle Aseprite export differs")
       var eye=eyes.get_pixel(row*64+x,sex_index*64+y)
       if eye.a>0:assert(a==eye,"Original eyes/brows changed")
     count+=1
   index+=1
 print("OK: ",count," native head variants, all 15 existing hair IDs and five colors, exact Aseprite roundtrips, original eyes/brows unchanged")
 quit()
