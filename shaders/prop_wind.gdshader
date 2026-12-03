shader_type canvas_item;

// 0 — растение, 1 — одежда пугала, 2 — бельё на верёвке.
uniform int kind = 0;
uniform float strength = 1.0;
uniform float anchor = 0.82;
varying float phase;
varying vec4 tint;

void vertex() {
	phase = MODEL_MATRIX[3].x * 0.019 + MODEL_MATRIX[3].y * 0.013;
	tint = COLOR;
}

bool garment(vec4 c, vec2 uv) {
	if (c.a < 0.1) { return false; }
	if (kind == 1) {
		return uv.y > 0.22 && uv.y < 0.79 && c.r > c.g * 1.13 && c.r > c.b * 1.15;
	}
	return uv.x > 0.23 && uv.x < 0.78 && uv.y > 0.30 && uv.y < 0.90
		&& c.r > c.b * 0.95 && c.g > c.r * 0.77;
}

void fragment() {
	float clock = floor(TIME * 10.0) / 10.0;
	float wind = sin(clock * 1.35 + phase) + 0.26 * sin(clock * 2.1 + phase);
	float bend = pow(clamp((anchor - UV.y) / anchor, 0.0, 1.0), 1.4);
	if (kind == 1) {
		bend = 0.35 + smoothstep(0.05, 0.35, abs(UV.x - 0.5)) * 0.65;
	} else if (kind == 2) {
		bend = smoothstep(0.31, 0.83, UV.y);
		wind += 0.3 * sin(clock * 2.0 + UV.x * 16.0 + phase);
	}
	float offset = round(wind * strength * bend);
	vec2 sample_uv = UV - vec2(offset * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 original = texture(TEXTURE, UV);
	vec4 moving = texture(TEXTURE, sample_uv);
	if (sample_uv.x < 0.0 || sample_uv.x > 1.0) { moving = vec4(0.0); }
	if (kind == 0) {
		COLOR = moving * tint;
	} else {
		// Извлекаем подвижную ткань из исходника и кладём её поверх жёстких опор.
		vec4 fixed_part = garment(original, UV) ? vec4(0.0) : original;
		COLOR = (garment(moving, sample_uv) ? moving : fixed_part) * tint;
	}
}
