shader_type canvas_item;
// Верх постройки над водой: ниже строки cut её рисует обычный слой, уже под водой.
uniform float cut = 0.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = floor(UV * size);
	float line = cut + floor(1.2 * sin(TIME * 1.5 + at.x * 0.23) + 0.5);
	vec4 c = texture(TEXTURE, UV);
	if (at.y > line || c.a < 0.5) {
		discard;
	}
	if (at.y > line - 1.0) {
		c.rgb = vec3(0.86, 0.97, 0.95);
	}
	COLOR = c * COLOR;
}
