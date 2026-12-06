extends SceneTree
func _initialize():call_deferred("run")
func run():
 assert(OS.get_cmdline_user_args().has("--autotest"))
 var save=root.get_node("Save")
 for name in ["NativeElfHost","NativeElfGuest"]:
  var path=save._char_path(name)
  assert(FileAccess.file_exists(path),"Missing saved coop hero: "+name)
  var data=JSON.parse_string(FileAccess.get_file_as_string(path))
  assert(data.look.race=="elf","Coop CLI look was not saved as elf")
  var guest=name.ends_with("Guest")
  assert(data.look.sex==("f" if guest else "m"))
  assert(data.look.skin==("pale" if guest else "light"))
  print("[autotest] ",name,": saved elf appearance verified, sex ",data.look.sex,", skin ",data.look.skin)
 quit()
