extends RefCounted
## Хост: летящие снаряды. Снаряд — отдельный объект со скоростью и дальностью: урон засчитывается,
## только когда он долетел и коснулся цели. От снаряда врага можно уйти, снаряд героя может промахнуться.
## Клиенты получают старт (c_shot_fly) и точку, где снаряд кончился (c_shot_end).

const Combo = preload("res://scripts/sword_combo.gd")
const SPEED := {"arrow": 520.0, "arcane": 380.0, "holy": 420.0, "fire": 340.0}
const ENEMY_SPEED := 230.0       # заметно медленнее героя (120 — шаг, рывок быстрее): видно и можно увернуться
const STEP := 8.0                # проверка столкновений каждые 8 px, чтобы быстрые снаряды не проскакивали цель
const PLAYER_R := 9.0

var host                         # host_logic.gd
var shots := {}                  # id -> снаряд
var _next := 0


## Выстрел героя: летит по направлению, бьёт первого врага на пути (с «Пробоем» — двух).
## aoe > 0 — взрыв вокруг точки попадания.
func player_shot(pid: int, dir: Vector2, reach: float, mult: float, aoe: float, crit_bonus: float, look: String, opts: Dictionary = {}) -> void:
	var p: Dictionary = host.players[pid]
	opts = opts.duplicate()
	opts.projectile = true
	var from: Vector2 = opts.get("from", p.pos)                 # двойник стреляет со своего места
	_spawn({"pid": pid, "pos": from, "dir": dir.normalized(), "speed": float(SPEED.get(look, 420.0)), "left": reach,
		"look": look, "mult": mult, "aoe": aoe, "crit": crit_bonus, "opts": opts, "hit": {},
		"pierce": 2 if p.equip.get("weapon", {}).get("forge") == "pierce" else 1,
		"in_mine": host.Sites.MINE.has_point(from)})


## Выстрел врага в точку, где герой стоял в момент выстрела; летит чуть дальше неё.
func enemy_shot(eid: int, from: Vector2, point: Vector2, dmg: int, look: String = "arcane") -> void:
	_spawn({"eid": eid, "pos": from, "dir": from.direction_to(point), "speed": ENEMY_SPEED,
		"left": from.distance_to(point) + 60.0, "look": look, "dmg": dmg, "in_mine": host.Sites.MINE.has_point(from)})


func _spawn(s: Dictionary) -> void:
	_next += 1
	s.id = _next
	shots[_next] = s
	host._all("c_shot_fly", [s.id, s.pos, s.dir, s.speed, s.left, s.look, int(s.get("eid",-1))])


func tick(delta: float) -> void:
	for id in shots.keys():
		var s: Dictionary = shots[id]
		var travel := minf(float(s.speed) * delta, float(s.left))
		var done := false
		while travel > 0.0 and not done:
			var step := minf(STEP, travel)
			travel -= step
			s.left = float(s.left) - step
			var prev: Vector2 = s.pos
			s.pos = prev + s.dir * step
			if _wall(s, prev):
				done = true
			elif s.has("pid"):
				done = _hit_enemy(s)
			else:
				done = _hit_player(s)
		if done or float(s.left) <= 0.01:
			if s.has("pid") and s.opts.has("combo") and Combo.valid(host.players.get(s.pid,{}),s.opts.combo):
				Combo.report(host,s.pid,"",false)
			shots.erase(id)
			host._all("c_shot_end", [id, s.pos, float(s.get("boom", 0.0))])


## Стены шахты и край мира останавливают снаряд.
func _wall(s: Dictionary, prev: Vector2) -> bool:
	if World.region_at(prev) != World.region_at(s.pos):
		return true
	if s.in_mine:
		return not host.Sites.MINE.has_point(s.pos) or host.Sites.mine_wall_between(prev, s.pos)
	return s.pos.x < 0 or s.pos.y < 0 or s.pos.x > World.size.x or s.pos.y > World.size.y


func _hit_enemy(s: Dictionary) -> bool:
	var pid: int = s.pid
	if not host.players.has(pid) or host.land.riddles.cross.arena.shot(s):
		return true
	for eid in host.enemies.keys():
		var e: Dictionary = host.enemies.get(eid, {})
		if e.is_empty() or s.hit.has(eid) or e.pos.distance_to(s.pos) > float(Items.ENEMIES[e.kind].radius) + 4.0:
			continue
		if preload("res://scripts/sands_moves.gd").mirrored(host, s, e):
			return true
		var p: Dictionary = host.players[pid]
		# Серия следует за реальными попаданиями. Пробой и взрыв засчитываются один раз.
		var code := ""
		if s.opts.has("combo"):
			var tag:Dictionary=s.opts.combo
			s.opts.erase("combo")
			if Combo.valid(p,tag):
				code=Combo.next(p,tag.key,Time.get_ticks_msec())
				var kind:=Combo.family(p)
				var finish:Dictionary=Combo.Book.SETS[kind].get(code,{})
				var st:=[0,s.mult,0,s.crit,s.left]
				s.opts.merge(Combo.tune(st,code,kind))
				s.mult=st[1]
				s.crit=st[3]
				s.aoe=finish.get("blast",0)
				s.pierce+=int(finish.get("pierce",0))
		if s.hit.is_empty() and float(s.aoe) <= 0.0 and Rules.res_kind(p) == "rage":
			host.skills.add_res(p, host.skills.RAGE_PER_HIT)
		s.hit[eid] = true
		if float(s.aoe) > 0.0:
			host.skills.strike(pid, s.pos, float(s.aoe), float(s.mult), float(s.crit), s.opts)
			if code!="":Combo.report(host,pid,code,s.opts.has("impact"),s.pos)
			s.boom = float(s.aoe) * (host.gifts.factor(pid, "aoe") if s.opts.get("skill", false) else 1.0)
			return true
		host.skills.hit_enemy(pid, eid, float(s.mult), float(s.crit), s.opts)
		if code!="":Combo.report(host,pid,code,s.opts.has("impact"),s.pos)
		s.opts.pierced = eid
		s.pierce = int(s.pierce) - 1
		return int(s.pierce) <= 0
	return false


func _hit_player(s: Dictionary) -> bool:
	for pid in host.players.keys():
		var p: Dictionary = host.players[pid]
		if p.has("hp") and int(p.hp) > 0 and p.pos.distance_to(s.pos) <= PLAYER_R:
			host._hurt_player(pid, int(s.dmg), int(s.eid), "ranged")
			return true
	return false
