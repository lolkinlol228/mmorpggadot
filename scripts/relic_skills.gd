extends RefCounted
## Условные эффекты реликвий. Удар проверяет состояние до наложения своих даров.
const Gifts := preload("res://scripts/gifts.gd")
const TEXT := {
	"acid_blade": "Умение по отравленной цели переносит яд\nна ближайшего врага в радиусе 70.",
	"moon_bow": "Умение по замедленной цели даёт рикошет раз в секунду.\nБлижайший враг в радиусе 80 получает 35% урона.",
	"mountain_hammer": "Умение по замедленной цели оглушает её на 0,6 с.\nКроме элиты и боссов.",
	"bell_hammer": "Любое попадание умением прерывает звон, даже у Стража.",
	"soul_lantern": "Критический удар умением возвращает 5 маны. Раз в 2 с.",
	"shadow_fang": "Умения по кровоточащим целям дают +12% вампиризма.\nОбщий предел 20%.",
	"dawn_scepter": "Лечение умением даёт цели щит на 25% восстановленного\nздоровья, до 15% её максимума.",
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
	var p: Dictionary = host.players[pid]
	var room := floori(p.max_hp * 0.15) - int(p.get("shield", 0))
	var gain := mini(room, floori(restored * 0.25))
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
	match base:
		"bell_hammer":
			host.mine.interrupt(e, pid, now)
		"mountain_hammer":
			if now < int(e.get("slow_until", 0)) and not e.get("elite", false) and e.kind not in ["warden", "golem"]:
				e.stun_until = maxi(int(e.get("stun_until", 0)), now + 600)
				host.mine.interrupt(e, pid, now)
		"soul_lantern":
			if crit and now >= int(p.get("_lantern_at", 0)):
				p._lantern_at = now + 2000
				host.skills.add_res(p, 5.0)
		"moon_bow":
			if now < int(e.get("slow_until", 0)) and now >= int(p.get("_moon_at", 0)):
				var next := _nearest(host, eid, e.pos, 80)
				if next >= 0:
					p._moon_at = now + 1000
					host.gifts.deal(pid, next, maxi(1, roundi(dealt * 0.35)))
		"shadow_fang":
			if not e.get("wounds", []).is_empty():
				return 0.12
			for dot in e.get("gift_dots", []):
				if dot.key in ["bleed", "bleed_stack"] and dot.expiry > now:
					return 0.12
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
						dots.append({"pid": pid, "key": "poison", "dps": dot.dps, "expiry": dot.expiry})
				break
	return 0.0
