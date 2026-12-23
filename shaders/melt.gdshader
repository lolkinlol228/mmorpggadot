shader_type canvas_item;
// Расплав в яме: густой поток с тёмной коркой, края рваные. Всё считается крупными точками, как остальные рисунки.
uniform vec2 size = vec2(256.0, 260.0);
uniform float clock = 0.0;
uniform float front = 1.0;      // докуда дошёл, 0..1
uniform float cold = 0.0;       // 0 — белый жар, 1 — вишнёвая корка
uniform float fade = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * size / 2.0) * 2.0;
	float side = min(p.x, size.x - p.x);
	float rag = 5.0 + 7.0 * noise(vec2(p.y / 15.0, p.x < size.x * 0.5 ? 3.0 : 9.0));
	float tip = front * (size.y + 24.0) - p.y - 24.0 * noise(vec2(p.x / 22.0, 5.0));
	float edge = min(side - rag, tip);
	vec2 q = vec2(p.x / 26.0, p.y / 40.0 - clock * 0.9);
	float bend = noise(q * 0.8 + 4.0);
	float n = noise(q + vec2(bend * 2.4, bend)) * 0.7 + noise(q * 2.7 + bend) * 0.3;
	n -= cold * 0.24;
	vec3 c = vec3(0.945, 0.478, 0.157);
	if (n > 0.68) c = vec3(1.0, 0.965, 0.753);
	else if (n > 0.52) c = vec3(1.0, 0.784, 0.314);
	else if (n > 0.40) c = vec3(0.98, 0.64, 0.22);
	else if (n < 0.24) c = vec3(0.659, 0.22, 0.125);
	if (edge < 3.0) c = vec3(0.42, 0.13, 0.12);
	else if (edge < 6.0) c = vec3(0.86, 0.33, 0.13);
	COLOR = vec4(c, edge > 0.0 ? 0.94 * fade : 0.0);
}
