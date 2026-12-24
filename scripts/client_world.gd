extends RefCounted
## Создание клиентского мира и обновление его узлов.

const Sites := preload("res://scripts/adventure_sites.gd")
const Ground := preload("res://scripts/ground.gd")

const Fx := preload("res://scripts/fx.gd")

const GameUI := preload("res://scripts/ui.gd")

const HostLogic := preload("res://scripts/host_logic.gd")

const PropsLayer := preload("res://scripts/props_layer.gd")

const Ambience := preload("res://scripts/ambience.gd")

const Interact := preload("res://scripts/interact.gd")

var game
var _amb_acc := 0.0


func start() -> void:
	randomize()
	game.is_host = game.multiplayer.is_server()
	game.my_id = game.multiplayer.get_unique_id()
	game.WORLD_SIZE = World.size
	game.SPAWN = World.spawn
	game.my_pos = game.SPAWN
	game.add_child(Ground.new())
	var shadows := Node2D.new()      # тени объектов — под всеми, кто стоит на земле
	game.add_child(shadows)
	game.entities = Node2D.new()
	game.entities.y_sort_enabled = true
	game.add_child(game.entities)
	var pl = PropsLayer.new()
	game.add_child(pl)
	pl.populate(game.entities, shadows)
	var buildings = preload("res://scripts/buildings.gd").new()
	game.add_child(buildings)
	buildings.populate(game.entities, shadows, pl)
	var walls = preload("res://scripts/town_walls.gd").new()
	walls.game = game
	game.add_child(walls)
	walls.populate(game.entities, shadows)
	preload("res://scripts/wheat.gd").populate(game.entities)
	game.nodes_layer = preload("res://scripts/nodes_layer.gd").new()
	game.nodes_layer.game = game
	game.add_child(game.nodes_layer)
	game.nodes_layer.populate(game.entities, shadows)
	game.chunks = preload("res://scripts/world_chunks.gd").new()
	game.chunks.process_priority = 100                                # после камеры
	game.add_child(game.chunks)
	game.chunks.take(game.entities)
	game.chunks.take(shadows)
	var amb = Ambience.new()
	amb.game = game
	game.add_child(amb)
	amb.build(game.entities)
	game.interact = Interact.new()
	game.interact.game = game
	game.add_child(game.interact)
	var folk = preload("res://scripts/townsfolk.gd").new()       # жители со своим распорядком дня
	folk.game = game
	game.add_child(folk)
	var aim = preload("res://scripts/aim_overlay.gd").new()      # прицел своего героя
	aim.game = game
	game.add_child(aim)
	game.camera = preload("res://scripts/follow_camera.gd").new()
	game.camera.game = game
	game.camera.position = game.SPAWN
	game.add_child(game.camera)
	game.boss_stage = preload("res://scripts/boss_stage.gd").new()
	game.boss_stage.game = game
	game.add_child(game.boss_stage)
	game.move_child(game.boss_stage, game.entities.get_index())
	game.event_view = preload("res://scripts/event_view.gd").new()
	game.event_view.game = game
	game.add_child(game.event_view)
	game.move_child(game.event_view, game.entities.get_index())
	game.burnt_view = preload("res://scripts/burnt_view.gd").new()
	game.burnt_view.game = game
	game.add_child(game.burnt_view)
	game.move_child(game.burnt_view, game.entities.get_index())
	game.land_view = preload("res://scripts/terrain_view.gd").new()
	game.land_view.game = game
	game.add_child(game.land_view)
	game.move_child(game.land_view, game.entities.get_index())
	var frame = preload("res://scripts/region_frame.gd").new()
	frame.game = game
	game.add_child(frame)
	game.fx = Fx.new()
	game.fx.game = game
	game.add_child(game.fx)
	game.ui = GameUI.new()
	game.ui.game = game
	game.add_child(game.ui)
	game.event_view.build(game.ui.hud)
	game.burnt_view.build(game.ui.root)
	game.multiplayer.server_disconnected.connect(_on_server_disconnected)
	var char_data := Save.load_char(Net.player_name, Net.player_class, Net.player_gifts)
	if not Net.player_look.is_empty():
		char_data.look = Net.player_look
	if game.is_host:
		game.host = HostLogic.new()
		game.host.game = game
		game.add_child(game.host)
		game.multiplayer.peer_disconnected.connect(game.host.on_peer_disconnected)
		game.h_register(char_data)
		game.host.start_world()
		game.ui.add_feed("Мир создан на порту %d. Друзья подключаются по твоему IP." % Net.port, Color(0.7, 0.9, 1.0))
	else:
		game.rpc_id(1, "h_register", char_data)
	game.ui.add_feed("WASD — идти, ЛКМ — удар, E — действие. Все клавиши: Esc → Управление", game.GREY)
	_maybe_autotest()


func _process(delta: float) -> void:
	game.client_input._move_local(delta)
	_amb_acc += delta
	if _amb_acc >= 0.5:                                       # фон: локация, близость воды, ночь
		_amb_acc = 0.0
		var wet := 0
		for i in 8:
			if Sites.water(game.my_pos + Vector2.from_angle(i * TAU / 8.0) * 110.0):
				wet += 1
		Sfx.set_ambience(World.region_at(game.my_pos), wet / 3.0, World.night)
	if game.open_spot >= 0 and game.ui.shop.mode != "":           # отошёл — окно закрывается
		var sp: Dictionary = game.interact.spot(game.open_spot)
		if Vector2(sp.x, sp.y).distance_to(game.my_pos) > 90.0:
			game.ui.shop.close_all()
			game.open_spot = -1
	game.camera.follow(delta)
	game.client_inventory._auto_pickup()


func _maybe_autotest() -> void:
	if not OS.is_debug_build():
		return
	var args := OS.get_cmdline_user_args()
	if args.has("--mine-test"):
		var runner = load("res://scripts/debug_mine_test.gd").new()
		runner.game = game
		game.add_child(runner)
		return
	if not args.has("--autotest"):
		return
	var tester = load("res://scripts/debug_autotest.gd").new()
	tester.game = game
	for a in args:
		if a.begins_with("--shots="):
			tester.shots_dir = a.trim_prefix("--shots=")
	game.add_child(tester)


func leave_game() -> void:
	Net.leave()
	game.get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_server_disconnected() -> void:
	Net.last_error = "Хост закрыл мир или связь потеряна."
	game.leave_game()
