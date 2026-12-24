shader_type canvas_item;
uniform float cut = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(at);
	float lum = dot(c.rgb, vec3(0.35, 0.5, 0.15));
	vec3 k = vec3(0.063, 0.188, 0.235);
	if (lum > 0.62) k = vec3(0.914, 1.0, 0.957);
	else if (lum > 0.46) k = vec3(0.663, 0.918, 0.824);
	else if (lum > 0.32) k = vec3(0.4, 0.749, 0.682);
	else if (lum > 0.19) k = vec3(0.196, 0.49, 0.518);
	float band = mod(p.x + p.y * 0.5 - floor(TIME * 60.0), 46.0);
	if (lum > 0.19 && (band < 4.0 || band > 5.5 && band < 7.0)) k = min(k + vec3(0.32, 0.26, 0.26), vec3(1.0));
	float a = abs(p.x + 3.0 - floor(p.y * 0.4) + 2.0 * sign(sin(p.y * 0.9)));
	float b = abs(p.y + 16.0 + floor(p.x * 0.6) + 2.0 * sign(sin(p.x * 1.3)));
	if (cut > 0.0 && min(a, b) < 1.0) k = vec3(1.0);
	COLOR = vec4(k, step(0.5, c.a));
}
