extends Control
## Окно «Комбо»: герой показывает серию целиком - два первых удара и третий, особый.

const REST := 0.45

var kin
var code := ""
var t := 0.0


func _init(motion) -> void:
	kin = motion
	custom_minimum_size = Vector2(132, 138)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func play(next: String) -> void:
	if next != code:
		code = next
		t = 0.0


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


## Столбец в момент now; между повторами герой стоит.
func column(now: float) -> int:
	var parts := [kin.plan(code.left(1), 2, Vector2.RIGHT), kin.plan(code.left(2), 2, Vector2.RIGHT), kin.plan(code, 2, Vector2.RIGHT)]
	var total := REST
	for p in parts:
		total += p.len
	now = fmod(now, total)
	for p in parts:
		if now < p.len:
			return p.cols[kin.Pose.key_at(p.ms, now / p.len)]
		now -= p.len
	return 0


func _draw() -> void:
	if code == "":
		return
	var at: int = kin.own(column(t))
	var scroll := get_parent().get_parent().get_parent() as ScrollContainer      # список листают, герой остаётся на виду
	var top := float(scroll.scroll_vertical) if scroll else 0.0
	draw_texture_rect_region(kin.art, Rect2(size.x / 2 - 76, top + 10, 160, 128), Rect2(at * kin.W, 2 * kin.H, kin.W, kin.H))
