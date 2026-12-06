extends SceneTree
## The rear-view blade must never pass through the head or torso, even if a later layer hides it.
const ROOT="res://art/native-production/"
func pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK,path)
 return image
func _initialize():
 var spec=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"sword-views.json"))
 var blade=[]
 for key in ["s","S","A","M","H","I"]:blade.append(Color("#"+spec.palette[key]))
 var checked=0
 for race in ["human","elf"]:
  var prefix="elf-" if race=="elf" else ""
  var source=JSON.parse_string(FileAccess.get_file_as_string(ROOT+prefix+"slash-up.json"))
  assert(source.phases[2].weapon=="up_right" and source.phases[3].weapon=="up","Rear cut must point toward the north-facing attack, not sideways")
  for row in [1,4]:
   for f in 6:
    var folder=ROOT+race+"-slash/layers/r%d-f%d-"%[row,f]
    var weapon=pixels(folder+"weapon.png")
    var head=pixels(folder+"head.png");var torso=pixels(folder+"torso.png")
    assert(head.get_used_rect().size.x>=10 and head.get_used_rect().size.y>=10,"Missing head invalidates blade clearance")
    assert(torso.get_used_rect().size.x>=5,"Missing torso invalidates blade clearance")
    var main=pixels(folder+"main_arm.png")
    var grip=Vector2i(int(source.phases[f].grip[0])+8,int(source.phases[f].grip[1])+8)
    assert(grip.x>=38 and main.get_pixelv(grip).a>0,"Rear grip fell inside the torso")
    var count=0
    for y in 64:
     for x in 64:
      if weapon.get_pixel(x,y) in blade:
       count+=1
       assert(head.get_pixel(x,y).a==0 and torso.get_pixel(x,y).a==0,"Sword penetrates head/torso: %s row %d key %d at %d,%d"%[race,row,f,x,y])
    assert(count>20,"Missing metal blade would invalidate clearance test")
    checked+=1
 print("OK: ",checked," rear-view sword poses, human/elf and both appearances; zero blade penetration into head or torso")
 quit()
