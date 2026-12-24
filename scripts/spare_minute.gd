extends RefCounted
## «Запасная минута»: раз за бой смертельный удар возвращает героя туда, где он был 3 секунды назад,
## с тем здоровьем. Заводится снова после боя. Счёт живёт на герое, вторая такая вещь второго раза не даст.
const Worn := preload("res://scripts/relic_worn.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const BASE := "spare_minute"
const BACK := 3000
const REST := 60000               # после срабатывания: не раньше чем через минуту
const QUIET := 10000              # и десять секунд без боя
const LEAST := 0.2                # вернуться почти мёртвым нельзя


## Каждый кадр: помнит последние три секунды и говорит, когда вещь снова готова.
static func tick(host, pid: int) -> void:
	var p: Dictionary = host.players[pid]
	var now := Time.get_ticks_msec()
	if p.has("_minute_used") and now - int(p._minute_used) >= REST and now - maxi(int(p.get("hurt_at", 0)), int(p.get("atk_at", 0))) >= QUIET:
		p.erase("_minute_used")
		if not Worn.worn(p, BASE).is_empty():
			host._to(pid, "c_announce", ["Запасная минута снова заведена.", Items.BASES[BASE].glow])
	if int(p.hp) <= 0 or Worn.worn(p, BASE).is_empty():
		p.erase("_past")
		return
	var past: Array = p.get_or_add("_past", [])
	if not past.is_empty() and World.region_at(past[-1][1]) != World.region_at(p.pos):
		past.clear()                                     # в другую местность время не возвращает
	if past.is_empty() or now - int(past[-1][0]) >= 200:
		past.append([now, p.pos, int(p.hp)])
	while past.size() > 1 and int(past[1][0]) <= now - BACK:
		past.pop_front()


static func ready(p: Dictionary) -> bool:
	return not p.has("_minute_used") and not p.get("_past", []).is_empty() and not Worn.worn(p, BASE).is_empty()


## Удар был бы смертельным. true — время отмоталось, урона нет.
static func save(host, pid: int, eid := -1) -> bool:
	var p: Dictionary = host.players[pid]
	if int(p.hp) <= 0 or not ready(p):
		return false
	var now := Time.get_ticks_msec()
	var it := Worn.worn(p, BASE)
	var then: Array = p._past[0]
	var left: Vector2 = p.pos
	p._minute_used = now
	p._past = []
	p.hp = clampi(roundi(int(then[2]) * Memory.part(it)), ceili(p.max_hp * LEAST), int(p.max_hp))
	p.hurt_at = now
	p.invuln_until = maxi(int(p.get("invuln_until", 0)), now + 1200)
	host._all("c_world_pulse", [left, 70.0, Items.BASES[BASE].glow])
	host.talents.travel(pid, then[1])
	host._all("c_hp", [pid, p.hp, p.max_hp, 0])
	host._all("c_announce", ["%s: запасная минута потрачена. Время вернулось на 3 секунды." % p.name, Items.BASES[BASE].glow])
	Worn.Awake.practice(host, pid, it, host.enemies.get(eid, {}), now)
	if it.get("awake", false):
		for id in Worn.near(host, left, 80.0):
			host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(it, 1))))
	return true
