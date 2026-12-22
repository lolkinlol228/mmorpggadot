shader_type canvas_item;
// Отражение в сплавленном песке: видно только там, где лежит лист стекла.
uniform sampler2D sheets : filter_nearest;
uniform vec2 origin;
uniform vec2 area;
uniform float strength = 0.82;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 cell = floor(world);
	float glass = texture(sheets, (cell + 0.5 - origin) / area).r;
	float wave = 0.88 + 0.12 * sin(cell.y * 0.9 + TIME * 1.4);
	c.rgb = mix(c.rgb, vec3(0.42, 0.78, 0.74), 0.2);
	COLOR = vec4(c.rgb, c.a * strength * step(0.5, glass) * wave);
}
