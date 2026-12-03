extends RefCounted
## Стоимость в медяках. Сбрасываются только очки, вложенные игроком.
static func price(p: Dictionary) -> int:
	return 10 + 2 * int(p.get("level", 1))


static func invested(p: Dictionary) -> int:
	var total := 0
	for value in p.get("stats", {}).values():
		total += maxi(0, int(value))
	return total


static func reset(p: Dictionary) -> bool:
	if invested(p) == 0 or int(p.coins) < price(p):
		return false
	p.coins -= price(p)
	p.points += invested(p)
	p.stats = {}
	return true
