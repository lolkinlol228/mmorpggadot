shader_type canvas_item;

// Деформация вершин разделённой сетки. Корни и швы закреплены.
uniform int kind = 0;
uniform float strength = 1.0;
uniform float anchor = 0.82;
void vertex() {
	float phase = MODEL_MATRIX[3].x * 0.019 + MODEL_MATRIX[3].y * 0.013;
	float wind = 0.72 * sin(TIME * 0.85 + phase) + 0.23 * sin(TIME * 1.43 + phase * 0.7);
	float height = clamp((anchor - UV.y) / anchor, 0.0, 1.0);
	vec2 movement;
	if (kind == 1) {
		float sleeve = smoothstep(0.08, 0.4, abs(UV.x - 0.5));
		float hem = smoothstep(0.33, 0.77, UV.y);
		movement.x = wind * (0.18 * hem + 0.9 * sleeve);
		movement.y = 0.3 * sleeve * sin(TIME * 1.7 + phase - UV.x * 3.0);
	} else if (kind == 2) {
		float hanging = clamp((UV.y - 0.30) / 0.58, 0.0, 1.0);
		float free_edge = hanging * hanging;
		float wave = sin(TIME * 1.9 + phase - hanging * 2.4 + UV.x * 5.0);
		movement.x = free_edge * (wind * 1.3 + wave * 0.30);
		movement.y = -free_edge * (0.18 + 0.28 * wind * wind) + free_edge * wave * 0.16;
	} else {
		float bend = height * height;
		float tip = sin(TIME * 1.65 + phase - height * 1.8) * 0.1;
		movement.x = bend * (wind + tip);
		movement.y = bend * wind * wind * 0.16;
	}
	VERTEX += movement * strength;
}
