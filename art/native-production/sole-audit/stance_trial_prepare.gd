extends SceneTree
const Baker=preload("res://scripts/char_baker.gd")
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var items=root.get_node("Items")
 var sheet=Baker.bake({"body":items.make("armor",0,"trial",false)},{"race":"human","sex":"m","hair":"short","hair_color":"brown","skin":"light"})
 var path="res://art/native-production/sole-audit/stance-trial/"
 DirAccess.make_dir_recursive_absolute(path)
 sheet.get_image().save_png(path+"reference-sheet.png")
 print("[stance-trial] Production a6db294 baker exported for isolated front walk study")
 quit()
