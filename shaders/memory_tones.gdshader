shader_type canvas_item;
render_mode unshaded;
// Картинка из памяти: три тона реликвии и тёмный контур. Собирается и рассыпается крошками 2x2, без полупрозрачности.
uniform vec3 light;
uniform vec3 mid;
uniform vec3 dark;
uniform vec3 ink;
uniform float gather = 1.0;            // 0 - пыль, 1 - цело
uniform float ground = 0.0;            // пятно на земле: темнее самих фигур
uniform float calm = 0.0;              // углистый пёс до пожара: жара в шерсти ещё нет

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float lum = dot(c.rgb, vec3(0.34, 0.48, 0.18));
	if (c.r > 0.75 && c.r > c.b * 1.6) lum = max(lum, 0.5);
	if (calm > 0.0 && c.r > c.b * 1.35) lum = 0.3;
	vec3 k = ink;
	if (lum > 0.66) k = light;
	else if (lum > 0.42) k = mid;
	else if (lum > 0.21) k = dark;
	if (ground > 0.0) k = lum > 0.25 ? mix(ink, dark, 0.75) : mix(ink, dark, 0.4);
	float crumb = hash(floor(p * 0.5)) * 0.72 + hash(p) * 0.28;
	COLOR = vec4(k, step(0.5, c.a) * step(crumb, gather * 1.02 - 0.01));
}
