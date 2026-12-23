shader_type canvas_item;
// Опасное место на земле. Всё считается по целым точкам мира, поэтому край и трещины такие же крупные, как рисунки вокруг.
// form: 0 круг, 1 кольцо, 2 сектор, 3 полоса. phase: 0 замах, 1 удар, 2 лежит на земле, 3 каменный щит.
// weave: 0 трещины, 1 лужа, 2 паутина и лёд, 3 волны звука, 4 следы когтей, 5 спёкшаяся земля, 6 бегущие молнии.
uniform int form = 0;
uniform int phase = 0;
uniform int weave = 0;
uniform float r = 40.0;
uniform float inner = 0.0;
uniform float half_angle = 3.1416;
uniform float width = 8.0;
uniform vec2 dir = vec2(1.0, 0.0);
uniform float k = 0.0;
uniform float fade = 1.0;
uniform float clock = 0.0;
uniform bool refuge = false;
uniform vec4 ink : source_color = vec4(1.0, 0.56, 0.38, 1.0);

varying vec2 world;
varying flat vec2 centre;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	centre = floor((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy);
}

vec2 hash2(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
}

float soft(vec2 q) {                                       // плавные пятна
	vec2 c = floor(q);
	vec2 f = smoothstep(0.0, 1.0, q - c);
	return mix(mix(hash2(c).x, hash2(c + vec2(1.0, 0.0)).x, f.x), mix(hash2(c + vec2(0.0, 1.0)).x, hash2(c + vec2(1.0, 1.0)).x, f.x), f.y);
}

// Рваные трещины лучами от места удара, у края раздваиваются.
float burst(vec2 p, float len, float u, float seed) {
	float n = floor(clamp(r / 7.0, 5.0, 11.0));
	float bend = (soft(p / 11.0 + seed) - 0.5) * 9.0 + (soft(p / 4.0 + seed) - 0.5) * 3.0;     // общий излом: лучи не ровные
	float turn = atan(p.y, p.x) / TAU + bend / max(len, 9.0) / TAU;
	float best = 0.0;
	for (int j = 0; j < 2; j++) {
		float m = j == 0 ? n : n * 2.0 + 1.0;
		float a = fract(turn + seed * 0.13 + float(j) * 0.37) * m;
		vec2 h = hash2(vec2(floor(a) + 40.0, seed + float(j) * 5.0));
		float off = abs(fract(a) - 0.2 - 0.6 * h.x) / m * TAU * len;
		float start = j == 0 ? 0.02 + 0.16 * h.x : 0.42 + 0.3 * h.x;
		float stop = j == 0 ? 0.5 + 0.5 * h.y : (h.y > 0.4 ? 0.7 + 0.28 * h.y : 0.0);
		if (u > start && u < stop && off < mix(1.7, 0.6, (u - start) / max(0.1, stop - start))) { best = 1.0; }
	}
	return best;
}

// Сеть трещин между плитами спёкшейся земли: 0 в самой щели, дальше растёт.
float slabs(vec2 q) {
	q += (vec2(soft(q * 1.7), soft(q * 1.7 + 17.0)) - 0.5) * 0.9;
	vec2 c0 = floor(q);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			float d = distance(q, c + 0.1 + 0.8 * hash2(c));
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return b - a;
}

float bayer(vec2 p) {
	vec2 a = mod(p, 4.0);
	vec2 h = mod(p, 2.0);
	vec2 l = floor(a / 2.0);
	return (4.0 * mod(2.0 * h.x + 3.0 * h.y, 4.0) + mod(2.0 * l.x + 3.0 * l.y, 4.0) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(world);
	vec2 p = cell + 0.5 - centre;
	float len = length(p);
	float ang = abs(atan(dir.x * p.y - dir.y * p.x, dot(p, dir)));
	float edge = r - len;                                  // сколько точек до края, внутри больше нуля
	float u = len / r;                                     // путь жара: 0 откуда бьют, 1 край
	float span = r;
	if (form == 1) {
		edge = min(edge, len - inner);
		span = max(1.0, r - inner);
		u = (len - inner) / span;
	} else if (form == 2) {
		float side = half_angle - ang;
		edge = min(edge, side > 1.57 ? len : len * sin(side));
	} else if (form == 3) {
		float run = dot(p, dir);
		edge = min(min(run, r - run), width - abs(dir.x * p.y - dir.y * p.x));
		u = run / r;
	}
	if (phase == 3) {                                      // щит: грубая стальная дуга
		float band = abs(len - r);
		if (band > 3.0 || ang > half_angle) { discard; }
		vec3 steel = band > 2.0 ? vec3(0.15, 0.15, 0.2) : (len > r ? vec3(0.79, 0.84, 0.9) : vec3(0.48, 0.53, 0.62));
		if (mod(floor(ang * r / 9.0), 2.0) < 1.0 && band <= 2.0) { steel *= 0.86; }
		COLOR = vec4(steel, step(bayer(cell), fade));
	} else {
		if (edge < 0.0) { discard; }
		float dots = bayer(cell);
		vec3 soot = mix(vec3(0.10, 0.05, 0.08), ink.rgb, 0.10);
		vec3 ember = weave == 1 || weave == 2 ? ink.rgb * vec3(0.52, 0.5, 0.55) : mix(vec3(0.62, 0.16, 0.11), ink.rgb, 0.22);
		vec3 hot = mix(ink.rgb, vec3(1.0, 0.95, 0.78), 0.45);
		float seed = floor(mod(centre.x * 0.7 + centre.y * 1.3, 97.0));
		float along = dot(p, dir);
		float across = dir.x * p.y - dir.y * p.x;
		float blot = soft((p + centre) / 9.0 + vec2(0.0, clock * 0.25)) * 0.65 + soft((p + centre) / 4.0) * 0.35;
		// узор
		float mark = 0.0;
		float slit = 9.0;
		if (weave == 5) {
			slit = slabs((p + centre) / 30.0) * 30.0;
			mark = step(slit, 1.3);
		} else if (weave == 6) {                                  // молнии ветвятся по земле, вспыхивают то тут, то там
			vec2 jag = (vec2(soft((p + centre) / 5.0), soft((p + centre) / 5.0 + 40.0)) - 0.5) * 11.0;
			slit = slabs((p + centre + jag) / 46.0) * 46.0;
			float live = soft((p + centre) / 38.0 + floor(clock * 9.0) * 3.7);
			mark = step(slit, live > 0.62 ? 2.0 : 0.9) * step(0.34, live);
		} else if (form == 3 && weave != 2) {                     // трещина вдоль полосы, отростки смотрят по ходу удара
			float zig = (soft(vec2(along / 13.0, seed)) - 0.5) * width * 0.9 + (soft(vec2(along / 4.0, seed + 7.0)) - 0.5) * 3.0;
			float barb = mod(along - abs(across - zig) * 1.3 + 600.0, 19.0);
			mark = max(step(abs(across - zig), 1.0), step(barb, 1.3) * step(abs(across - zig), width * (0.25 + 0.6 * hash2(vec2(floor((along - abs(across - zig) * 1.3 + 600.0) / 19.0), sign(across - zig) + seed)).x)));
		} else if (weave == 0) {
			mark = burst(p, len, u, seed);
		} else if (weave == 1) {
			vec2 c = floor((p + centre) / 15.0);
			float age = fract(clock * 0.5 + hash2(c).y);
			float bub = distance(p + centre, (c + 0.3 + 0.4 * hash2(c)) * 15.0);
			mark = hash2(c + 3.0).x > 0.45 && age < 0.8 ? step(abs(bub - 0.8 - 2.2 * age), 0.55) : 0.0;
		} else if (weave == 2) {
			float slice = atan(p.y, p.x) / TAU * 8.0;
			float spoke = abs(fract(slice + 0.5) - 0.5) / 8.0 * TAU * len;
			mark = max(step(spoke, 0.6), step(mod(len + 5.0 * abs(fract(slice) - 0.5), 12.0), 1.0));
		} else if (weave == 3) {
			mark = step(mod(len - clock * 24.0, 16.0), 1.5) * step(0.35, soft(p / 5.0));
		} else {
			float row = mod(across + soft(vec2(along / 9.0, seed)) * 5.0 + 400.0, 15.0);
			mark = step(row, 2.2 * sin(clamp(u, 0.0, 1.0) * PI));
		}
		// край рваный: где-то вал земли толще, где-то осыпался
		float turn = atan(p.y, p.x);
		vec2 rim = form == 3 ? (abs(across) > width - 3.0 ? vec2(along, sign(across) * 50.0) : vec2(across, 90.0)) : vec2(turn * (len + 0.5), len < inner + 4.0 ? 50.0 : 0.0);
		float notch = soft(vec2(rim.x / 6.0, rim.y + seed));
		vec3 c = soot;
		float a = 0.0;
		if (phase == 0) {
			float gone = (k - u) * span;                   // сколько точек назад здесь прошёл жар
			bool ripe = k > 0.8;
			a = 0.26 + 0.10 * step(0.55, blot);
			if (mark > 0.5) { c = soot * 0.5; a = 0.5; }
			if (gone > 0.0) {
				c = mix(soot, ember, 0.68);
				a = blot > 0.5 ? 0.42 : 0.31;
				if (gone < 8.0 && dots > gone / 8.0) { c = mix(ember, ink.rgb, 0.45); a = 0.58; }
				if (mark > 0.5) { c = gone < 10.0 ? hot : ink.rgb; a = 0.85; }
			}
			if (edge < 1.0) { c = soot * 0.5; a = 0.55; }
			else if (edge < 2.0 + step(notch, 0.45) && (notch < 0.66 || ripe)) {
				c = ripe && mod(clock * 12.0, 2.0) < 1.0 ? hot : mix(ember, ink.rgb, 0.35 + 0.4 * k);
				a = 0.92;
			}
		} else if (phase == 1) {
			float left = 1.0 - k;                          // вспышка рвётся клочьями и гаснет от середины к краю
			float shred = soft((p + centre) / 6.0 + 31.0) * 0.6 + soft((p + centre) / 2.5) * 0.4;
			float hold = left * 1.15 - (1.0 - u) * 0.35 * k;
			c = mark > 0.5 || k < 0.2 ? hot : mix(ink.rgb, ember, k);
			a = shred < hold ? 0.72 : 0.0;
			if (a > 0.0 && shred > hold - 0.07) { c = hot; a = 0.85; }
			if (mark > 0.5 && shred < left * 1.4) { a = 0.95; }
		} else {
			c = mix(soot, ink.rgb, blot > 0.52 ? 0.42 : 0.26);
			a = 0.5;
			if (mark > 0.5) { c = mix(ink.rgb, soot, 0.12); a = 0.75; }
			float lip = soft((p + centre) / 5.0) * 4.0;    // берег лужи неровный, сама граница честная
			if (edge < 1.0 + lip * 0.6) { c = mix(ink.rgb, soot, notch < 0.6 ? 0.12 : 0.5); a = 0.82; }
			if (edge < 1.0) { c = soot * 0.6; a = 0.6; }
			if (weave == 5) {                              // горящая земля: чёрная корка, жар в щелях дышит волнами
				float heat = soft((p + centre) / 34.0 + vec2(clock * 0.22, -clock * 0.15)) * 0.7 + soft((p + centre) / 11.0 - clock * 0.3) * 0.3;
				float wide = 0.6 + 2.6 * smoothstep(0.35, 0.8, heat);
				if (edge >= 2.0) {
					c = mix(vec3(0.09, 0.05, 0.07), vec3(0.24, 0.10, 0.07), blot > 0.5 ? 0.55 : 0.2);
					a = 0.62;
					if (slit < wide + 4.0 && heat > 0.42 && dots > 0.45) { c = vec3(0.36, 0.11, 0.06); a = 0.7; }
					if (slit < wide + 1.2) { c = heat > 0.4 ? vec3(0.50, 0.13, 0.07) : vec3(0.05, 0.03, 0.05); a = 0.85; }
					if (slit < wide && heat > 0.4) { c = heat > 0.56 ? vec3(0.95, 0.45, 0.15) : vec3(0.72, 0.23, 0.09); a = 0.95; }
					if (slit < wide * 0.45 && heat > 0.62) { c = vec3(1.0, 0.80, 0.38); a = 1.0; }
				}
			}
			a *= step(dots, fade);
		}
		if (refuge && form == 1 && edge < 3.0 && edge >= 1.0 && len < inner + 3.5) { c = vec3(0.5, 1.0, 0.83); a = 0.95; }   // внутри безопасно
		COLOR = vec4(c, a * (phase == 0 ? fade : 1.0));
	}
}
