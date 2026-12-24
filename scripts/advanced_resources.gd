extends RefCounted
## Немного постоянных источников вдали от входов. Восстанавливаются по обычным таймерам добычи.
const SOURCES := [
	["cobalt_north", "vein_cobalt", "ore", "cobalt_ore", "Кобальтовая жила", 2220, 510, 3],
	["ironwood_north", "old_pine", "wood", "ironwood", "Железное дерево", 1850, 520, 3],
	["frost_north", "herb", "herb", "frostleaf", "Морозник", 2180, 730, 3],
	["star_north", "vein_star", "ore", "star_iron", "Звёздная жила", 2250, 410, 4],
	["wood_north", "old_pine", "wood", "ancient_wood", "Древнее дерево", 1850, 430, 4],
	["silk_forest", "cocoon", "cloth", "moon_silk", "Лунный кокон", 3210, 2080, 4],
	["moon_north", "herb", "herb", "moonflower", "Луноцвет", 2210, 680, 4]
]


static func install(data: Dictionary) -> void:
	for s in SOURCES:
		data.zones.nodes.append({"id":s[0],"sprite":s[1],"res":s[2],"yield_base":s[3],"label":s[4],"tier":s[7],"x":s[5],"y":s[6]})
		if s[1] == "old_pine":
			data.circles.append([s[5],s[6],7])
