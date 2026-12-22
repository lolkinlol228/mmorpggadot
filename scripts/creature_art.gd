extends RefCounted
## Лист врага для игры: основные позы, под ними строки из <кто>_rest.png (у Стража раскрытый панцирь, у всех стойка из 4 кадров).
## Рисует art/foes/bake.py. У кого листа стойки нет, стоит первым кадром шага.
static var cache := {}


static func picture(tex: Texture2D) -> Image:
	var im := tex.get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	return im


func build(kind: String, s: Dictionary) -> Texture2D:
	if cache.has(kind):
		return cache[kind]
	var main := picture(s.tex)
	var path := "res://assets/custom/actors/%s_rest.png" % kind
	var rest: Image
	if ResourceLoader.exists(path):
		rest = picture(load(path))
	else:
		rest = Image.create(s.w * 8, s.h, false, Image.FORMAT_RGBA8)
		for f in 4:
			rest.blit_rect(main, Rect2i(0, 0, s.w, s.h), Vector2i(f * s.w, 0))
	var top := main.get_height()
	var out := Image.create(s.w * 8, top + rest.get_height(), false, Image.FORMAT_RGBA8)
	out.blit_rect(main, Rect2i(Vector2i.ZERO, main.get_size()), Vector2i.ZERO)
	out.blit_rect(rest, Rect2i(Vector2i.ZERO, rest.get_size()), Vector2i(0, top))
	cache[kind] = ImageTexture.create_from_image(out)
	return cache[kind]
