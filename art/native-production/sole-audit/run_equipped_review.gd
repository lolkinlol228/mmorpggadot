extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
const Pose=preload("res://scripts/native_pose.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 var source=Image.new();source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/native-production/elf-run/equipped-run.png"))
 for sex in ["m","f"]:
  var look=Baker.sanitize_look({"race":"elf","sex":sex,"skin":"light","hair":"straight","hair_color":"brown","eyes":"green"})
  var sheet=Baker.bake({"body":items.make("armor",0,"test",false),"weapon":items.make("sword",0,"test",false)},look).get_image()
  sheet.save_png("res://art/native-production/sole-audit/run-review/elf-"+sex+"-equipped-sheet.png")
  for row in 3:
   for f in 8:
    var expected=Image.create(80,80,false,Image.FORMAT_RGBA8)
    expected.blit_rect(source,Rect2i(f*64,(row+(0 if sex=="m" else 3))*64,64,64),Vector2i(8,8))
    var got=sheet.get_region(Rect2i((f+10)*80,row*80,80,80))
    var u=expected.get_used_rect();var rect=Rect2i(u.position.x,u.end.y-9,u.size.x,9)
    var mismatches=[]
    for y in range(rect.position.y,rect.end.y):
     for x in range(rect.position.x,rect.end.x):
      if expected.get_pixel(x,y)!=got.get_pixel(x,y):mismatches.append([x,y,expected.get_pixel(x,y).to_html(),got.get_pixel(x,y).to_html()])
    if not mismatches.is_empty():print("[run-equipped] ",sex," row=",row," phase=",f," bob=",Pose.bob(f+10)," first differences=",mismatches.slice(0,5)," count=",mismatches.size())
 print("[run-equipped] Actual equipped sheets exported for source/weapon-bob diagnosis")
 quit()
