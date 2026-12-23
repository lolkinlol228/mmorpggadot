shader_type canvas_item;
// Вода Утонувшего города. Карта высот говорит, где дно, flow — где поверхность: всё, что ниже, покрыто водой.
// Точки крупные, как у земли: волны и блики считаются по целым клеткам.
uniform sampler2D ground : filter_nearest;
uniform vec2 area;
uniform float flow = 2.85;
uniform float hall = 0.0;
uniform vec4 hall_rect;
uniform float night = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float deep(vec2 at) {
	float d = flow - texture(ground, (at + 0.5) / area).r * 255.0 / 80.0;
	if (hall > 0.0 && at.x >= hall_rect.x && at.y >= hall_rect.y && at.x < hall_rect.x + hall_rect.z && at.y < hall_rect.y + hall_rect.w) {
		d = max(d, hall);
	}
	return d;
}

void fragment() {
	vec2 at = floor(UV * area);
	float d = deep(at);
	if (d <= 0.0) {
		discard;
	}
	float t = TIME;
	// сеть света на дне: два слоя пятен ползут навстречу, светится узкая полоса между ними
	float a = soft(vec2(at.x * 0.045 + t * 0.10, at.y * 0.075 - t * 0.06));
	float b = soft(vec2(at.x * 0.052 - t * 0.08, at.y * 0.082 + t * 0.07) + 17.0);
	float net = 1.0 - smoothstep(0.0, 0.055, abs(a - b));
	vec3 low = vec3(0.09, 0.27, 0.36);
	vec3 top = vec3(0.20, 0.50, 0.55);
	float k = clamp(d / 1.6, 0.0, 1.0);
	vec3 c = mix(top, low, floor(k * 4.0) / 4.0);
	float alpha = mix(0.40, 0.66, k);
	c += vec3(0.24, 0.34, 0.30) * step(0.5, net) * (1.0 - k * 0.75);
	alpha -= 0.07 * step(0.5, net);
	// короткие блики поверхности
	float row = floor(at.y / 3.0);
	float wave = soft(vec2(at.x * 0.06 + t * 0.35 + hash(vec2(row, 3.0)) * 40.0, row * 0.7));
	if (mod(at.y, 3.0) < 1.0 && wave > 0.86) {
		c = vec3(0.66, 0.90, 0.90);
		alpha = 0.55;
	}
	// пена там, где вода касается камня
	float s = floor(1.5 + 1.4 * sin(t * 1.3 + at.x * 0.11 + at.y * 0.07));
	float edge = min(min(deep(at + vec2(0, -1.0 - s)), deep(at + vec2(0, 1.0 + s))), min(deep(at + vec2(-1.0 - s, 0)), deep(at + vec2(1.0 + s, 0))));
	if (edge <= 0.0 && soft(at * 0.3 + t * 0.4) > 0.36) {
		c = vec3(0.86, 0.97, 0.95);
		alpha = 0.78;
	}
	c *= 1.0 - 0.45 * night;
	COLOR = vec4(c, alpha);
}
