extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"human-beards/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"beards.json"))
 var hair=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"hairstyles.json"))
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 assert(spec.styles.keys()==meta.beards and hair.palettes.keys()==meta.hair_colors,"Existing look IDs lost")
 var baker=load("res://scripts/char_baker.gd")
 for style in spec.styles:assert(baker.sanitize_look({"race":"dwarf","sex":"f","beard":style}).beard=="none","Female beard restriction changed")
 assert(baker.sanitize_look({"race":"human","sex":"m","beard":"braided"}).beard=="none","Dwarf beard should not become a new human option")
 var count=0
 for color in hair.palettes:
  var exported=read_pixels(OUT+color+"-roundtrip.png")
  var baseline=read_pixels(OUT+"male-none-"+color+".png")
  var index=0
  for style in spec.styles:
   var overlay=read_pixels(OUT+"layers/"+style+"-"+color+".png")
   var actual=read_pixels(OUT+"male-"+style+"-"+color+".png")
   for y in 64:
    for x in 192:
     var a=overlay.get_pixel(x,y);var b=exported.get_pixel(index*192+x,y)
     assert(a.a==b.a and (a.a==0 or a==b),"Aseprite changed native beard pixels")
   for row in 3:
    for f in 42:
     for y in 64:
      for x in 64:
       var a=actual.get_pixel(f*64+x,row*64+y);var b=baseline.get_pixel(f*64+x,row*64+y)
       if overlay.get_pixel(row*64+x,y).a==0:assert(a==b,"Beard changed unrelated head/body pixels")
     count+=1
   index+=1
 var reference=read_pixels(ROOT+"human-skins/male-light.png")
 assert(read_pixels(OUT+"male-none-brown.png").get_data()==reference.get_data(),"No-beard reference changed")
 print("OK: ",count," bearded pose cells plus unchanged reference; five exact Aseprite sources, existing look restrictions and unrelated pixels preserved")
 quit()
