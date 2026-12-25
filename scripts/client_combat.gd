extends RefCounted
## Обработчики боя и визуальных эффектов клиента.

const Finish = preload("res://scripts/combo_fx.gd")
const EnemyView := preload("res://scripts/enemy_view.gd")

var game
var flying := {}          # id снаряда хоста -> projectile.gd
var zone_views := {}      # id зоны хоста -> zone_view.gd
var skill_fx := preload("res://scripts/skill_fx.gd").new()


func c_parry(pid: int) -> void:
	var v = game.player_views.get(pid)
	if v:
		v.parry()


func c_parried(pid: int, enemy_pos: Vector2) -> void:
	var v = game.player_views.get(pid)
	if v == null:
		return
	v.parried()
	var mid: Vector2 = v.position.lerp(enemy_pos, 0.45) + Vector2(0, -14)
	game.fx.burst(mid, Color(1.0, 0.9, 0.55), 18, false)
	float_text(v.position + Vector2(0, -62), "Парировано!", Color(1.0, 0.9, 0.55))
	Sfx.play_at("bell", v.position, game.my_pos)
	if pid == game.my_id:
		game.client_input.parry_ready_at = Time.get_ticks_msec() + 600
		game.fx.shake = 0.12


func c_dash(pid: int) -> void:
	var v = game.player_views.get(pid)
	if v:
		v.dash()


## Двойник героя для картинки умения: стоит на своём месте, настоящего героя не трогает.
class Double:
	var position := Vector2.ZERO
	var pid := -1
	var act := {}


## at — место двойника, если умение повторил он, а не сам герой.
func c_skill_fx(pid: int, id: String, dir: Vector2, form := "", at := Vector2.INF) -> void:
	var v = game.player_views.get(pid)
	if v:
		skill_fx.game = game
		if form == "wave":                           # второй удар или волна: dir — точка на земле
			skill_fx.wave(id, dir, pid == game.my_id)
			return
		if at.is_finite():
			v = Double.new()
			v.position = at
			v.pid = pid
		else:
			v.skill(id, dir.normalized() if dir.length() > 0.01 else Vector2.RIGHT)
		skill_fx.skill(v, id, dir, form)                    # dir — вектор прицела от хоста
		Sfx.play_at({"heal": "shimmer", "buff": "bell", "blink": "swing", "bolt": "swing", "multi": "swing"}.get(str(Rules.SKILLS[id].kind), "swing"), v.position, game.my_pos)


func c_res(value: int, max_value: int) -> void:
	if game.me.is_empty():
		return
	game.me.res = value
	game.me.res_max = max_value
	game.ui.hud.set_res(game.me)


func c_shot(from: Vector2, to: Vector2, kind: String, boom: float) -> void:
	var pr = preload("res://scripts/projectile.gd").new()
	pr.from = from
	pr.to = to
	pr.kind = kind
	pr.boom = boom
	pr.game = game
	game.add_child(pr)


## Летящий снаряд хоста: летит сам, пока хост не скажет, где он кончился (c_shot_end).
func c_shot_fly(id: int, from: Vector2, dir: Vector2, speed: float, reach: float, kind: String, shooter := -1) -> void:
	var pr = preload("res://scripts/projectile.gd").new()
	pr.from = from
	var source=game.enemy_views.get(shooter)
	if is_instance_valid(source) and source.kind=="undead" and source.role in source.Crypt.SHOTS:
		pr.launch_offset=source.release_shot(dir)-from-Vector2(0,-12)
	pr.to = from + dir * reach
	pr.kind = kind
	pr.speed = speed
	pr.game = game
	flying[id] = pr
	game.add_child(pr)
	pr.tree_exited.connect(func(): flying.erase(id))


func c_shot_end(id: int, at: Vector2, boom: float) -> void:
	var pr = flying.get(id)
	if pr != null and is_instance_valid(pr):
		pr.finish(at, boom)


func c_levelup(pid: int, level: int) -> void:
	var v = game.player_views.get(pid)
	if v:
		game.fx.burst(v.position + Vector2(0, -14), Color(1, 0.85, 0.4), 40, true)
		float_text(v.position + Vector2(0, -52), "УРОВЕНЬ %d!" % level, Color(1, 0.85, 0.4))
		game.ui.add_feed("%s достиг %d уровня!" % [v.pname, level], Color(1, 0.85, 0.4))
	if pid == game.my_id:
		Sfx.fanfare(2)
		var news: String = Rules.Feats.news(level, game.me.merged({"level": level}, true))
		if news != "":
			game.ui.add_feed(news, Color.GOLD)
		if level == 4:
			game.ui.add_feed("Пора охотиться на кабанов. За восточными воротами Брода — Волчий лес.", Color.GOLD)
		elif level == 3:
			game.ui.add_feed("Открыт Сгоревший квартал! Он за южными воротами Брода.", Color.GOLD)
		elif level == 8:
			game.ui.add_feed("Открыт Северный перевал! Иди на северо-восток Тихих лугов.", Color.GOLD)


func c_enemy_spawn(d: Array) -> void:
	var v = EnemyView.new() if d[1] != "shade" else load("res://scripts/shade_view.gd").new()
	if d[1] == "shade": v.game = game
	v.setup(d[1], d[2], d[3], d[4],str(d[7]) if d.size()>7 else "warrior")
	if d[1] in preload("res://scripts/boss_kinds.gd").FULL:v.viewer=game.player_views.get(game.my_id)
	v.elite = d.size() > 5 and bool(d[5])
	v.level = int(d[6]) if d.size() > 6 else 1
	v.mini = d.size() > 8
	game.entities.add_child(v)
	game.enemy_views[d[0]] = v


func c_enemy_hit(eid: int, hp: int, dmg: int, crit: bool, attacker:=0) -> void:
	var v = game.enemy_views.get(eid)
	if v:
		v.hp = hp
		if dmg <= 0:
			return
		# Часы позы общие для искры, звука и паузы. Урон уже посчитан.
		var source=game.player_views.get(attacker) if attacker else null
		if hp>0 and is_instance_valid(source) and source.swing_t>0 and source.style in ["slash","chop","stab"]:
			var stop:=0.08 if crit else 0.05
			source.schedule_contact(stop)
			await source.contact_reached
			if not is_instance_valid(game) or not is_instance_valid(v) or v.dying:return
			v.hold(stop)
		v.flash()
		skill_fx.game = game
		skill_fx.enemy_hit(v, crit)
		Sfx.play_at("hit_stone" if v.kind == "golem" else ("crit" if crit else "hit"), v.position, game.my_pos)
		float_text(v.position + Vector2(0, -30), ("%d!" % dmg) if crit else str(dmg),
			Color(1, 0.85, 0.2) if crit else Color.WHITE)


func c_enemy_died(eid: int) -> void:
	var v = game.enemy_views.get(eid)
	if v:
		game.fx.burst(v.position, v.data.color, 24, false)
		Sfx.play_at("enemy_die", v.position, game.my_pos)
		v.die()                                   # анимация смерти; узел удалит себя сам
		game.enemy_views.erase(eid)


func c_finisher(pid:int, kind:String, code:String, point:Vector2) -> void:
	var v=game.player_views.get(pid)
	if not is_instance_valid(v):return
	var wait:=0.0
	# Дальняя серия определяется в момент попадания. К этому времени
	# стрелок уже может начать новую атаку, её нельзя перезапускать.
	if kind in ["sword","dagger","axe","hammer"]:
		wait=v.finish_swing(kind,code)
	Finish.play(game.entities,kind,code,point,point-v.position,wait)


func c_swing(pid: int, dir: Vector2, phase:=0, code:="") -> void:
	var v = game.player_views.get(pid)
	if v:
		v.swing(dir,phase,code)
		skill_fx.game = game
		skill_fx.swing(v, dir)
		Sfx.play_at("swing", v.position, game.my_pos)


func c_hp(pid: int, hp: int, max_hp: int, dealt: int) -> void:
	var v = game.player_views.get(pid)
	if v:
		if dealt == 0 and hp > v.hp and v.hp > 0:     # лечение
			skill_fx.game = game
			skill_fx.healed(v)
		v.hp = hp
		v.max_hp = max_hp
		if dealt > 0:
			v.hurt()
			float_text(v.position + Vector2(0, -44), "-%d" % dealt, Color(1, 0.35, 0.3))
	if pid == game.my_id and not game.me.is_empty():
		game.me.hp = hp
		game.me.max_hp = max_hp
		game.ui.refresh_hp()
		if dealt > 0:
			game.fx.hurt()
			Sfx.play("hurt")


func c_teleport(pos: Vector2, blink: bool) -> void:
	if World.region_at(pos) != World.region_at(game.my_pos):   # другая локация — затемнение, а не вспышка
		game.interact.fade_in()
	elif blink:
		game.fx.burst(game.my_pos + Vector2(0, -12), Color(0.6, 0.75, 1.0), 14, false)
		game.fx.burst(pos + Vector2(0, -12), Color(0.8, 0.9, 1.0), 14, false)
	game.my_pos = pos


func float_text(pos: Vector2, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.z_index = 20
	l.position = pos + Vector2(-30, 0)
	l.size = Vector2(60, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color.BLACK)
	game.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", pos.y - 20, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


func c_shield(amount: int) -> void:
	game.me.shield = amount
	game.ui.refresh_hp()


func c_gift_motion(values: Dictionary) -> void:
	game.me.gift_motion = values


func c_parry_reset() -> void:
	game.client_input.parry_ready_at = 0


func c_enemy_level(eid: int, level: int) -> void:
	var view = game.enemy_views.get(eid)
	if view:
		view.level = level


## Враг замахнулся: подсветка и предупреждение на земле — есть время уйти рывком или парировать.
func c_enemy_windup(eid: int, dur: float, point: Vector2, mode := "melee") -> void:
	var view = game.enemy_views.get(eid)
	if view:
		view.windup(dur, point, mode)


## Опасная зона на земле: ниже героев и врагов, выше травы.
func c_zone(z: Dictionary) -> void:
	var v = preload("res://scripts/zone_view.gd").new()
	v.z = z
	v.game = game
	zone_views[int(z.id)] = v
	game.add_child(v)
	game.move_child(v, game.entities.get_index())
	if z.get("hall", false):
		_inside(v)
	v.tree_exited.connect(func(): zone_views.erase(int(z.id)))


## Голос хора не выходит из дома: рисунок обрезан по стенам.
func _inside(v: Node2D) -> void:
	var room: Rect2 = preload("res://scripts/sunken.gd").HALL
	var frame := Control.new()
	frame.position = room.position
	frame.size = room.size
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var place := v.get_index()
	game.add_child(frame)
	game.move_child(frame, place)
	v.reparent(frame)                                    # место на земле остаётся прежним
	v.tree_exited.connect(frame.queue_free)


func c_zone_end(ids: Array) -> void:
	for id in ids:
		var v = zone_views.get(int(id))
		if v != null and is_instance_valid(v):
			v.queue_free()


## Удар врага не только ранит: толкает, тянет, держит, вяжет или лишает умений.
func c_hero_effect(kind: String, seconds: float, shove: Vector2) -> void:
	var input = game.client_input
	var until := Time.get_ticks_msec() + roundi(seconds * 1000.0)
	var word := ""
	match kind:
		"shove":
			input.shove = shove / maxf(0.05, seconds)
			input.shove_left = seconds
		"slow":
			input.slow_local_until = maxi(input.slow_local_until, until)
		"root":
			input.root_until = until
			word = "Схвачен! Рывок"
		"silence":
			input.silence_until = until
			word = "Немота"
		"disarm":
			input.disarm_until = until
			word = "Оружие выбито"
		"blind":
			game.burnt_view.blind(seconds)
			word = "Пепел в глазах"
		"pit":
			input.root_until = until
			word = "Яма! Рывок"
		"hidden", "seen", "ambush":
			game.land_view.say(kind)
	if word != "":
		float_text(game.my_pos + Vector2(0, -52), word, Color(1.0, 0.82, 0.4))


func c_enemy_miss(eid: int) -> void:
	var view = game.enemy_views.get(eid)
	if view:
		view.lunge()
		float_text(view.position + Vector2(0, -30), "мимо", Color(0.75, 0.8, 0.9))


## Зверь увернулся или принял удар на шкуру.
func c_enemy_evade(eid: int, how: String) -> void:
	var view = game.enemy_views.get(eid)
	if view:
		view.evade(how)
		float_text(view.position + Vector2(0, -30), "уклон" if how == "dodge" else "блок",
			Color(0.6, 0.85, 1.0) if how == "dodge" else Color(0.85, 0.85, 0.75))
		Sfx.play_at("swing" if how == "dodge" else "hit_stone", view.position, game.my_pos)


func c_enemy_elite(eid: int, hp: int, maximum: int, elite := true) -> void:
	var view = game.enemy_views.get(eid)
	if view:
		view.hp = hp
		view.max_hp = maximum
		view.elite = view.elite or elite


func c_dash_reset() -> void:
	game.client_input.dash_charges.used.clear()
