extends SceneTree
## Run two processes with --autotest --host / --join and different --name values.
const Roles=preload("res://scripts/crypt_roles.gd")
var seen:={}
var sent:=false
var began:=0
var started:=0
func _initialize():
	assert(OS.get_cmdline_user_args().has("--autotest"))
	started=Time.get_ticks_msec()
	call_deferred("start")
func start():
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_delta):
	if Time.get_ticks_msec()-started>55000:
		push_error("Crypt party timeout "+str(seen))
		quit(1)
		return false
	var g=current_scene
	if not g or g.scene_file_path!="res://scenes/game.tscn" or not g.is_node_ready():return false
	for child in g.get_children():
		if child.get_script() and "debug_autotest" in child.get_script().resource_path:child.set_process(false)
	if began==0 and g.player_views.size()<2:return false
	if began==0:began=Time.get_ticks_msec()
	var counts={"warrior":0,"archer":0,"necromancer":0}
	for v in g.enemy_views.values():
		if v.kind=="undead":counts[v.role]+=1
	if g.is_host and not sent and Time.get_ticks_msec()-began>2000:
		sent=true
		for e in g.host.enemies.values():
			if Roles.ranged(e):
				g.host.shots.enemy_shot(e.id,e.pos,e.pos+Vector2.LEFT*115,1,Roles.SHOTS[e.role])
	for pr in g.client_combat.flying.values():
		if is_instance_valid(pr) and pr.launch_offset.length()>8:seen[pr.kind]=true
	if seen.has("arcane") and seen.has("arrow") and Time.get_ticks_msec()-began>(5500 if g.is_host else 2700):
		assert(counts=={"warrior":2,"archer":2,"necromancer":2})
		print("OK crypt ",g.is_host," ",counts," ",seen)
		quit()
	return false
