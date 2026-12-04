extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var items=root.get_node("Items")
 var icon=items.icon(items.make("sword",2,"",false))
 assert(icon!=null and icon.region==Rect2(0,0,32,32))
 var loaded=icon.atlas.get_image()
 if loaded.is_compressed(): loaded.decompress()
 loaded.convert(Image.FORMAT_RGBA8)
 var expected=load_pixels("res://art/walk-keyframes/native/sword-icon.png")
 for y in 32:
  for x in 32:
   var a=loaded.get_pixel(x,y)
   var b=expected.get_pixel(x,y)
   assert(a.a==b.a,"Imported icon alpha changed")
   if b.a>0: assert(a==b,"Visible native icon pixel changed")
 var image=load_pixels("res://art/walk-keyframes/native/sword.png")
 assert(image.get_used_rect().end.y<=31)
 assert(image.get_pixel(10,12).get_luminance()>image.get_pixel(11,12).get_luminance())
 assert(image.get_pixel(11,12).get_luminance()>image.get_pixel(12,12).get_luminance())
 assert(image.get_pixel(12,12).get_luminance()>image.get_pixel(13,12).get_luminance())
 for y in image.get_height():
  for x in image.get_width(): assert(image.get_pixel(x,y).a in [0.0,1.0])
 var scope={"items":Array(items.BASES.keys()),"character_config":"res://assets/custom/char_v2/char.json","enemy_config":"res://art/redesign/production/enemies.json"}
 FileAccess.open("res://art/walk-keyframes/runtime-scope.json",FileAccess.WRITE).store_string(JSON.stringify(scope,"\t")+"\n")
 print("OK: production Items.icon returns exact new 32x32 sword; hard alpha and distinct blade planes")
 quit()

func load_pixels(path: String)->Image:
 var image=Image.new()
 assert(image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))==OK)
 return image
