shader_type canvas_item;
// Живая вода поверх земли. Текстура — маска: 0 — суша, от 140 — вода, каждые 2 единицы — пиксель от берега (art/terrain/finish.py).
// Пена набегает на берег, по глубине ходит короткая рябь и редкие искры. Всё по целым пикселям мира.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Короткий горизонтальный штрих в своей клетке: появляется, тянется и гаснет.
float dash(vec2 px, vec2 cell, float t, float share) {
	vec2 id = floor(px / cell);
	float life = t * 0.28 + hash(id + 3.0) * 7.0;
	vec2 seed = id + floor(life) * 17.0;
	float a = fract(life);
	vec2 at = px - id * cell;
	float size = (2.0 + hash(seed + 5.0) * (cell.x * 0.55)) * sin(a * 3.1416);
	float x0 = hash(seed + 9.0) * (cell.x * 0.4) + a * 3.0;
	return step(hash(seed), share) * step(abs(at.y - floor(hash(seed + 2.0) * cell.y)), 0.1) * step(x0, at.x) * step(at.x, x0 + size);
}

void fragment() {
	ivec2 at = ivec2(UV / TEXTURE_PIXEL_SIZE);
	float m = texelFetch(TEXTURE, at, 0).r * 255.0;
	if (m < 100.0) {
		discard;
	}
	vec2 px = vec2(at);
	float depth = (m - 140.0) * 0.5;
	float t = floor(TIME * 8.0) / 8.0;
	float wob = soft(px / 11.0);
	// волна идёт из глубины к берегу и рвётся на куски
	float wave = fract((depth + wob * 5.0) / 9.0 + t * 0.16);
	float foam = step(wave, 0.12) * step(depth, 8.0) * step(0.40, soft(px / 6.0 + vec2(t * 0.15, 0.0))) * (0.50 - depth * 0.05);
	float lip = step(depth, 1.6) * step(0.45, soft(px / 5.0 + vec2(0.0, t * 0.35))) * 0.42;
	float deep = clamp(depth / 14.0, 0.0, 1.0);
	float gust = smoothstep(0.35, 0.75, soft(px / 70.0 + vec2(t * 0.10, t * 0.04)));      // порывы ветра
	float ripple = dash(px, vec2(19.0, 6.0), t, 0.10 + gust * 0.42) * (0.10 + gust * 0.16) * deep;
	float spark = step(0.9988, hash(px + floor(TIME * 3.0) * vec2(7.0, 3.0))) * gust * deep * 0.7;
	float a = max(max(foam, lip), max(ripple, spark));
	COLOR = vec4(0.80, 0.91, 0.93, a);
}
