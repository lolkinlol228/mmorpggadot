extends RefCounted
## Стоячий хлеб на полях: ряды колосьев внутри y-сортировки, герой заходит в них по пояс. Только вид, на бой не влияет.
## Грядки — те же, что в art/terrain/farm.py (посев wheat).

const TEX := preload("res://assets/custom/props/wheat.png")
const FRAMES := 6
const BEDS := [["town", Rect2(38, 788, 118, 92)], ["town", Rect2(174, 1000, 118, 92)], ["meadow", Rect2(170, 610, 140, 116)], ["tract", Rect2(1690, 690, 112, 92)], ["tract", Rect2(1832, 690, 112, 92)]]
const EDGE := 7.0


static func populate(parent: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/wheat.gdshader")
	var wind := FastNoiseLite.new()
	wind.seed = 9
	wind.frequency = 0.012
	for bed in BEDS:
		var r := Rect2(World.regions[bed[0]].rect.position + bed[1].position, bed[1].size).grow(-EDGE)
		var y := r.position.y + 12.0
		var row := 0
		while y <= r.end.y:
			var x := r.position.x + 9.0 + (row % 2) * 4.0
			while x <= r.end.x - 7.0:
				var at := Vector2(x, y + rng.randf_range(-1, 1)).round()
				if not World.blocked(at, 5.0):                  # у пугала колосья примяты
					var s := Sprite2D.new()
					s.texture = TEX
					s.hframes = FRAMES
					s.frame = rng.randi() % FRAMES
					s.offset = Vector2(0, -10)
					s.position = at
					s.material = mat
					var k := 0.94 + roundf(wind.get_noise_2d(at.x, at.y) * 4.0) * 0.045
					s.modulate = Color(k, k, k)
					parent.add_child(s)
				x += 16.0
			y += 8.0
			row += 1
