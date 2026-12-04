extends SceneTree
const OUT="res://art/grounded-animation/native/"
const NAMES=["sword","axe","hammer","dagger","bow","staff","wand","abyss_blade"]
const GRIPS=[Vector2(11,18),Vector2(11,18),Vector2(11,18),Vector2(11,16),Vector2(13,12),Vector2(11,18),Vector2(11,17),Vector2(11,18)]
const SWING={"slash":[-125,-145,0,55,80,75],"chop":[-105,-100,40,85,85,75],"stab":[75,90,0,0,30,75]}
func _initialize():
 var data=JSON.parse_string(FileAccess.get_file_as_string(OUT+"animation.json"))
 var weapons=Image.load_from_file(OUT+"weapons.png")
 for w in 8:
  var atlas=Image.create(2016,288,false,Image.FORMAT_RGBA8)
  for row in 6:
   for frame in 42:
    var hand=Vector2(data.grips[row][frame][0],data.grips[row][frame][1])
    var angle=75.0
    if frame>=18 and frame<36:
     var style=["slash","chop","stab"][(frame-18)/6]
     angle=SWING[style][(frame-18)%6]
    elif frame>=40: angle=-75
    var rad=deg_to_rad(angle+90)
    for y in 48:
     for x in 48:
      var p=(Vector2(x,y)-hand).rotated(-rad)+GRIPS[w]
      var at=Vector2i(roundi(p.x),roundi(p.y))
      if at.x<0 or at.y<0 or at.x>=24 or at.y>=24: continue
      var color=weapons.get_pixel(w*24+at.x,at.y)
      if color.a>0.0: atlas.set_pixel(frame*48+x,row*48+y,color)
  atlas.save_png(OUT+NAMES[w]+"-poses.png")
 var preview=Image.create(192,24,false,Image.FORMAT_RGBA8)
 preview.fill(Color("#30473b"))
 preview.blend_rect(weapons,Rect2i(0,0,192,24),Vector2i.ZERO)
 preview.resize(1152,144,Image.INTERPOLATE_NEAREST)
 preview.save_png(OUT+"weapons-review.png")
 print("[art] Eight weapons exported with 42 matching grip poses in six views")
 quit()
