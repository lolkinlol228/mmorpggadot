extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-heads/"
func read_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"elf-heads.json"))
 var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 assert(spec.tones==meta.races.elf.tones and spec.hair==meta.races.elf.hair)
 assert(spec.eyes==meta.races.elf.eyes[0])
 var baker=load("res://scripts/char_baker.gd")
 assert(baker.sanitize_look({"race":"elf","beard":"full","skin":"dark"}).beard=="none")
 assert(baker.sanitize_look({"race":"elf","skin":"dark"}).skin=="light")
 var exported=read_pixels(OUT+"ears-roundtrip.png")
 var eyes=read_pixels(ROOT+"human-face-options/eyes/green.png")
 var heads=0;var poses=0
 for tone_index in 3:
  var tone=spec.tones[tone_index]
  var ears=read_pixels(OUT+"ears/"+tone+".png")
  for y in 64:
   for x in 192:assert(ears.get_pixel(x,y)==exported.get_pixel(tone_index*192+x,y),"Aseprite changed native ear pixels")
  for sex_index in 2:
   var sex=["male","female"][sex_index]
   for style in spec.hair:
    var image=read_pixels(OUT+"heads/"+sex+"-"+style+"-"+tone+".png")
    for row in 3:
     for y in 64:
      for x in 64:
       var eye=eyes.get_pixel(row*64+x,sex_index*64+y)
       if eye.a>0:assert(image.get_pixel(row*64+x,y)==eye,"Elf ear/hair fitting changed original eye/brow")
     heads+=1
   var actual=read_pixels(OUT+sex+"-"+tone+".png")
   var control=read_pixels(OUT+sex+"-"+tone+"-no-ears.png")
   for row in 3:
    for f in 42:
     for y in 64:
      for x in 64:
       if ears.get_pixel(row*64+x,y).a==0:assert(actual.get_pixel(f*64+x,row*64+y)==control.get_pixel(f*64+x,row*64+y),"Ear overlay changed unrelated fitting pixels")
     poses+=1
 print("OK: ",heads," elf head templates, ",poses," human-body fitting poses, exact Aseprite ears, existing race restrictions and eyes/brows preserved; elf body pending")
 quit()
