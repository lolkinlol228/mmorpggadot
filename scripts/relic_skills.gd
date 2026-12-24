extends RefCounted
## Условные эффекты реликвий. Удар проверяет состояние до наложения своих даров.
const Gifts := preload("res://scripts/gifts.gd")
const Awake := preload("res://scripts/relic_awake.gd")
const Worn := preload("res://scripts/relic_worn.gd")
const Memory := preload("res://scripts/relic_memory.gd")
const TEXT := {
	"master_apron": "Рана накаляет фартук, до трёх раз. Попадание умением выплёскивает\nжар: 45% урона за каждый накал всем в радиусе 60. Раз в 4 с.",
	"storm_feather": "Первое попадание умением за 3 с после рывка зовёт молнию:\n80% урона врагу и ещё двоим рядом. Раз в 4 с.",
	"choir_fork": "Каждое третье попадание умением по одному врагу звенит:\n80% урона всем в радиусе 70 от него. Раз в 2 с.",
	"mirror_visor": "Удар по тебе отражается: половина раны затягивается,\nа враг получает её целиком. Раз в 8 с.",
	"ataman_cloak": "Рывок рядом с врагом поднимает дым: враги в радиусе 60\nвязнут на 1 с, а 3 с ты бьёшь на 20% сильнее. Раз в 8 с.",
	"bog_boots": "Вода, чаща и трясина не вяжут. После рывка 2 с\nбежишь на 20% быстрее. Раз в 6 с.",
	"acid_blade": "Умение по отравленной цели переносит яд\nна ближайшего врага в радиусе 70.",
	"moon_bow": "Умение по замедленной цели даёт рикошет раз в секунду.\nБлижайший враг в радиусе 80 получает 35% урона.",
	"mountain_hammer": "Умение по замедленной цели оглушает её на 0,6 с.\nКроме элиты и боссов.",
	"bell_hammer": "Любое попадание умением прерывает звон, даже у Стража.",
	"soul_lantern": "Критический удар умением возвращает 5 маны. Раз в 2 с.",
	"shadow_fang": "Умения по кровоточащим целям дают +12% вампиризма.\nОбщий предел 20%.",
	"dawn_scepter": "Лечение умением даёт цели щит на 25% восстановленного\nздоровья, до 15% её максимума.",
	"tusk_axe": "После рывка первое попадание умением бьёт\nещё на 60% сильнее. Раз в 4 с.",
	"silent_dagger": "Умение по врагу, который замахнулся, бьёт на 50% сильнее\nи срывает замах. Раз в 5 с. Боссу замах не сорвать.",
	"weaver_cloak": "Рывок оставляет паутину на 3 с: враги в ней\nвдвое медленнее. Раз в 4 с.",
	"backwater_charm": "Если враг в радиусе 70, рывок даёт щит на 6% здоровья.\nПредел 10%. Раз в 8 с.",
	"hive_amulet": "Когда тебя ранят, рой жалит до трёх врагов рядом:\n40% урона и яд. Раз в 6 с.",
	"winter_plate": "Удар на 12% здоровья и больше покрывает тебя льдом: щит 10%,\nа ударивший замедлен на 2 с. Раз в 12 с.",
	"deep_shield": "Удачное парирование звенит: 80% урона всем в радиусе 70,\nчужой звон обрывается. Раз в 4 с.",
	"spare_minute": "Раз за бой смертельный удар возвращает тебя туда,\nгде ты был 3 с назад, с тем здоровьем.",
}


static func weapon(p: Dictionary) -> String:
	var w = p.get("equip", {}).get("weapon")
	return str(w.get("base", "")) if w is Dictionary else ""


static func hint(p: Dictionary, kind: String) -> String:
	var base := weapon(p)
	if kind == "heal" and base == "dawn_scepter":
		return TEXT[base]
	if kind in ["strike", "multi", "bolt"] and base != "dawn_scepter":
		return TEXT.get(base, "")
	return ""


static func on_heal(host, caster: int, pid: int, restored: int) -> void:
	if restored <= 0 or caster < 0 or weapon(host.players[caster]) != "dawn_scepter":
		return
	var staff: Dictionary = host.players[caster].equip.weapon
	var near: Array = Worn.near(host, host.players[pid].pos, 250.0)
	for id in near:
		if Awake.strong(host.enemies[id]):               # испытание скипетра — лечить в бою с сильным врагом
			Awake.practice(host, caster, staff, host.enemies[id], Time.get_ticks_msec())
			break
	if staff.get("awake", false):
		for id in Worn.near(host, host.players[pid].pos, 70.0):
			host.gifts.deal(caster, id, maxi(1, floori(restored * Memory.part(staff, 1))))
	var p: Dictionary = host.players[pid]
	var room := floori(p.max_hp * 0.15 * Memory.force(staff)) - int(p.get("shield", 0))
	var gain := mini(room, floori(restored * Memory.part(staff)))
	if gain > 0:
		host.gifts.shield(pid, gain)


static func _nearest(host, eid: int, pos: Vector2, radius: float) -> int:
	var best := -1
	var world = host.get_node("/root/World")
	for other in host.gifts.nearby(pos, radius):
		if other == eid:
			continue
		var at: Vector2 = host.enemies[other].pos
		var d := pos.distance_to(at)
		if d <= radius and world.region_at(pos) == world.region_at(at):
			best = other
			radius = d
	return best


## Возвращает добавку к вампиризму конкретного попадания, не меняя общие opts серии.
static func contact(host, pid: int, eid: int, dealt: int, crit: bool, now: int) -> float:
	var p: Dictionary = host.players[pid]
	var e: Dictionary = host.enemies[eid]
	var base := weapon(p)
	if TEXT.has(base):
		Awake.skill_hit(host, pid, eid, p.equip.weapon, dealt, crit, now)
	Worn.storm(host, pid, eid, now)
	Worn.heat(host, pid, eid, now)
	match base:
		"tusk_axe":
			if now < int(p.get("_tusk_until", 0)) and Worn.ready(p, "_tusk_at", now, 4000):
				p._tusk_until = 0
				host._all("c_world_pulse", [e.pos, 45.0, Items.BASES.tusk_axe.glow])
				if p.equip.weapon.get("awake", false):
					for other in Worn.near(host, e.pos, 55.0):
						if other != eid:
							host.gifts.deal(pid, other, maxi(1, roundi(dealt * Memory.part(p.equip.weapon, 1))))
				host.gifts.deal(pid, eid, maxi(1, roundi(dealt * Memory.part(p.equip.weapon))))
		"silent_dagger":
			if (e.has("windup") or e.has("move")) and Worn.ready(p, "_hush_at", now, 5000):
				if e.kind not in preload("res://scripts/boss_kinds.gd").FULL:
					host.combat.cancel(e)
					if p.equip.weapon.get("awake", false):
						for id in Rules.class_skills(p):
							if int(p.cds.get(id, 0)) > now:
								p.cds[id] = maxi(now, int(p.cds[id]) - roundi(1000.0 * Memory.part(p.equip.weapon, 1)))
						host._send_self(pid)
				host.gifts.deal(pid, eid, maxi(1, roundi(dealt * Memory.part(p.equip.weapon))))
		"choir_fork":
			var heard: Dictionary = e.get_or_add("_fork", {})
			heard[pid] = int(heard.get(pid, 0)) + 1
			if int(heard[pid]) >= 3 and Worn.ready(p, "_fork_at", now, 2000):
				heard[pid] = 0
				var center: Vector2 = e.pos
				host._all("c_world_pulse", [center, 70.0, Items.BASES.choir_fork.glow])
				for id in Worn.near(host, center, 70.0):
					host.gifts.deal(pid, id, maxi(1, roundi(Rules.damage(p) * Memory.part(p.equip.weapon))))
				if p.equip.weapon.get("awake", false):
					for ally in host.skills._allies_near(p.pos, 100.0):
						host.skills._heal(ally, maxi(1, floori(host.players[ally].max_hp * Memory.part(p.equip.weapon, 1))))
		"bell_hammer":
			host.mine.interrupt(e, pid, now)
		"mountain_hammer":
			if now < int(e.get("slow_until", 0)) and not e.get("elite", false) and e.kind not in preload("res://scripts/boss_kinds.gd").FULL:
				e.stun_until = maxi(int(e.get("stun_until", 0)), now + roundi(1000.0 * Memory.part(p.equip.weapon, 1)))
				host.mine.interrupt(e, pid, now)
		"soul_lantern":
			if crit and now >= int(p.get("_lantern_at", 0)):
				p._lantern_at = now + 2000
				host.skills.add_res(p, Memory.part(p.equip.weapon))
		"moon_bow":
			if now < int(e.get("slow_until", 0)) and now >= int(p.get("_moon_at", 0)):
				var next := _nearest(host, eid, e.pos, 80)
				if next >= 0:
					p._moon_at = now + 1000
					host.gifts.deal(pid, next, maxi(1, roundi(dealt * Memory.part(p.equip.weapon))))
		"shadow_fang":
			if not e.get("wounds", []).is_empty():
				return Memory.part(p.equip.weapon)
			for dot in e.get("gift_dots", []):
				if dot.key in ["bleed", "bleed_stack"] and dot.expiry > now:
					return Memory.part(p.equip.weapon)
		"acid_blade":
			for dot in e.get("gift_dots", []):
				if dot.key != "poison" or dot.expiry <= now:
					continue
				var next := _nearest(host, eid, e.pos, 70)
				if next >= 0:
					var dots: Array = host.enemies[next].get_or_add("gift_dots", [])
					for active in dots:
						if active.pid == pid and active.key == "poison":
							active.expiry = maxi(active.expiry, dot.expiry)
							return 0.0
					if dots.size() < Gifts.DOT_MAX_STACKS:
						var raw := float(dot.get("raw", dot.dps))
						dots.append({"pid": pid, "key": "poison", "dps": raw * Memory.part(p.equip.weapon), "raw": raw, "expiry": dot.expiry})
				break
	return 0.0
