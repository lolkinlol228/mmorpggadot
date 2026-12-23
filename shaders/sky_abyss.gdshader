shader_type canvas_item;
// Пустота под Парящими скалами: дымка, а в ней два слоя облаков. Рисуется там, где карта высот говорит «пусто»,
// и на оторванном куске вышки. Точки крупные, как у земли.
uniform sampler2D ground : filter_nearest;
uniform vec2 area;
uniform vec2 cam = vec2(0.0);
uniform vec2 wind = vec2(1.0, 0.0);
uniform vec4 torn = vec4(0.0);
uniform float crack = 0.0;
uniform float night = 0.0;
uniform float storm = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft(p) * 0.55 + soft(p * 2.1 + 7.0) * 0.28 + soft(p * 4.3 + 3.0) * 0.17;
}

void fragment() {
	vec2 at = floor(UV * area);
	bool gone = texture(ground, (at + 0.5) / area).r < 0.08;
	vec4 over = vec4(0.0);
	if (torn.z > 0.0 && !gone) {
		vec2 q = abs(at - torn.xy - torn.zw * 0.5) - torn.zw * 0.5 + 34.0;      // углы сбиты, край рваный
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 34.0 + floor(soft(at * 0.07) * 13.0 + soft(at * 0.21) * 7.0);
		if (crack >= 1.0) {
			gone = d < 8.0;
			if (gone && d > 4.0) {
				over = vec4(0.17, 0.13, 0.18, 1.0);
			}
		} else if (abs(d - 5.0) < 1.0 + crack * 2.0 && soft(at * 0.4) < 0.35 + crack) {
			over = vec4(mix(vec3(0.12, 0.10, 0.15), vec3(1.0, 0.80, 0.36), step(0.72, soft(at * 0.3 + TIME))), 1.0);
		}
	}
	if (!gone && over.a == 0.0) {
		discard;
	}
	vec3 c = over.rgb;
	if (over.a == 0.0) {
		float t = TIME;
		float haze = floor(soft((at - cam * 0.7) * 0.006) * 4.0) / 4.0;
		c = mix(vec3(0.27, 0.42, 0.60), vec3(0.36, 0.52, 0.68), haze);
		float low = cloud((floor((at - cam * 0.55) / 2.0) * 2.0 - wind * t * 5.0) * vec2(0.010, 0.019));
		if (low > 0.50) {
			c = low > 0.62 ? vec3(0.62, 0.74, 0.84) : low > 0.56 ? vec3(0.52, 0.66, 0.79) : vec3(0.44, 0.59, 0.74);
		}
		vec2 high = (at - cam * 0.25 - wind * t * 13.0) * vec2(0.013, 0.025) + 31.0;
		float near = cloud(high);
		if (near > 0.60) {
			c = near > 0.69 ? vec3(0.94, 0.96, 0.95) : near > 0.64 ? vec3(0.82, 0.88, 0.91) : vec3(0.69, 0.79, 0.87);
			if (cloud(high + vec2(0.0, 0.11)) < near - 0.05) {
				c -= 0.07;
			}
		}
		c = mix(c, c * vec3(0.50, 0.52, 0.66), storm);
		c *= 1.0 - 0.60 * night;
	}
	COLOR = vec4(c, 1.0);
}
