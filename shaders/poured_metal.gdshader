shader_type canvas_item;
render_mode unshaded;
uniform vec2 line = vec2(100.0, 0.0);
uniform float wide = 11.0;
uniform float front = 1.0;
uniform float cold = 0.0;
uniform float gone = 0.0;
uniform float clock = 0.0;
uniform float seed = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
vec2 hash2(vec2 c) { return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453); }
float soft(vec2 q) {
	vec2 c = floor(q);
	vec2 f = smoothstep(0.0, 1.0, q - c);
	return mix(mix(hash2(c).x, hash2(c + vec2(1.0, 0.0)).x, f.x), mix(hash2(c + vec2(0.0, 1.0)).x, hash2(c + vec2(1.0, 1.0)).x, f.x), f.y);
}
float edge(vec2 p) {
	float n = length(line);
	vec2 d = line / max(n, 1.0);
	float u = clamp(dot(p, d), 0.0, n * front);
	float bulge = (soft(vec2(u / 13.0 + seed, seed)) - 0.5) * 5.0 + (soft(p / 4.0 + seed) - 0.5) * 3.0;
	return wide + bulge - length(p - d * u);
}
void fragment() {
	vec2 p = floor(at) + 0.5;
	float e = edge(p);
	vec2 q = p / vec2(9.0, 7.0) + seed + vec2(soft(p / 5.0), soft(p / 5.0 + 9.0)) * 0.6;
	vec2 c = floor(q);
	float a = 9.0;
	float b = 9.0;
	vec2 own = c;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = c + vec2(float(x), float(y));
		float l = length(g + hash2(g) - q);
		if (l < a) { b = a; a = l; own = g; } else if (l < b) b = l;
	}
	float seam = b - a;
	float flow = soft(p / vec2(9.0, 6.0) + vec2(clock * 0.5, -clock * 0.35) + seed) * 0.65 + soft(p / 3.5 - clock * 0.8) * 0.35;
	vec3 k = vec3(0.945, 0.478, 0.18);
	if (flow > 0.62) k = vec3(1.0, 0.957, 0.72);
	else if (flow > 0.43) k = vec3(1.0, 0.76, 0.32);
	float when = hash2(own + 3.0).x * 0.62 + clamp(e / wide, 0.0, 1.0) * 0.34;
	if (cold > when && seam > 0.14 + max(0.0, 0.3 - (cold - when) * 2.0)) {
		k = vec3(0.302, 0.204, 0.22);
		if (hash2(own).y > 0.5) k = vec3(0.38, 0.27, 0.25);
		if (edge(p - vec2(0.0, 1.0)) > 0.0 && fract(q.y) < 0.2 && seam > 0.4) k = vec3(0.56, 0.42, 0.33);
	} else if (cold > when) k = cold > 0.86 ? vec3(0.36, 0.13, 0.13) : vec3(0.878, 0.376, 0.173);
	if (e < 3.0) k = cold > 0.75 ? vec3(0.47, 0.35, 0.29) : (cold > 0.45 ? vec3(0.659, 0.24, 0.14) : vec3(0.878, 0.376, 0.173));
	if (e < 1.4) k = vec3(0.16, 0.1, 0.13);
	float keep = step(gone, hash2(own + 7.0).x * 0.9 + 0.05);
	COLOR = vec4(k, step(0.0, e) * keep);
}
