extends SceneTree
func _initialize():
 var im=Image.load_from_file("res://art/redesign/rethink/native/grounded.png")
 for y in range(7,16):
  var row="%d: "%y
  for x in range(120,129): row+="%d=%s "%[x,im.get_pixel(x,y).to_html()]
  print(row)
 quit()

