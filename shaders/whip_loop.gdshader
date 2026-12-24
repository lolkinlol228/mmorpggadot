shader_type canvas_item;
uniform float mid = -10.0;
uniform float side = 14.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec2 p = floor(at);
	float x = clamp(p.x / side, -1.0, 1.0);
	float y = p.y - mid - floor(3.0 * (1.0 - x * x));
	float row = mod(y + 4.0, 4.0);
	vec3 k = vec3(0.16, 0.094, 0.14);
	if (row > 0.5) k = row < 1.5 ? vec3(0.878, 0.722, 0.502) : vec3(0.753, 0.565, 0.353);
	if (row > 0.5 && mod(p.x + row, 5.0) < 1.0) k = vec3(0.54, 0.36, 0.24);
	COLOR = vec4(k, step(0.5, texture(TEXTURE, UV).a) * step(-4.5, y) * step(y, 4.5));
}
