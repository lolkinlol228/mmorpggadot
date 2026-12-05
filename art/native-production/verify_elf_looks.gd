extends SceneTree
const ROOT="res://art/native-production/"
const OUT=ROOT+"elf-looks/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func _initialize():
 var meta=JSON.parse_string(FileAccess.get_file_as_string(OUT+"cases.json"))
 var options=JSON.parse_string(FileAccess.get_file_as_string("res://assets/custom/char_v2/char.json"))
 var seen={"skin":{},"hair":{},"hair_color":{},"eyes":{},"marks":{}}
 for test in meta.cases:
  for field in seen:seen[field][test.look[field]]=true
 for pair in [["skin",options.races.elf.tones],["hair",options.races.elf.hair],["hair_color",options.hair_colors],["eyes",options.races.elf.eyes],["marks",options.races.elf.marks]]:
  assert(seen[pair[0]].keys().size()==pair[1].size())
  for value in pair[1]:assert(seen[pair[0]].has(value),"Existing elf option missing")
 var total=0
 for sex_index in 2:
  var sex=["male","female"][sex_index]
  var reference=pixels(ROOT+"elf-master/"+sex+".png")
  var plain=pixels(OUT+sex+"-body-light.png")
  for tone in ["mid","pale"]:
   var body=pixels(OUT+sex+"-body-"+tone+".png");var changed=0
   for y in 192:
    for x in 2688:
     var a=plain.get_pixel(x,y);var b=body.get_pixel(x,y)
     assert(a.a==b.a,"Skin tone changed body silhouette")
     changed+=int(a!=b)
   assert(changed>0,"Hands/neck did not take skin colour")
  for test in meta.cases:
   var sheet=pixels(OUT+"sheets/"+sex+"-"+test.id+".png")
   var head=pixels(OUT+"heads/"+sex+"-"+test.id+".png")
   for row in 3:
    for f in 42:
     for y in 64:
      for x in 64:
       var c=sheet.get_pixel(f*64+x,row*64+y);var h=head.get_pixel(row*64+x,y)
       if h.a>0:assert(c==h,"Appearance changed between poses")
       if test.id=="reference":assert(c==reference.get_pixel(f*64+x,row*64+y),"Reference elf appearance changed")
     total+=1
 assert(total==int(meta.cells))
 print("OK: ",total," elf look cells; all existing option IDs, unchanged reference, consistent skin alpha, stable heads through all 42 poses")
 quit()
