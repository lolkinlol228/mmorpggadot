shader_type canvas_item;
// Ветер по хлебу: верх колосьев плавно клонится, корни стоят.

void vertex() {
	vec2 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float gust = sin(TIME * 1.3 + at.x * 0.022 + at.y * 0.011) * 0.7 + sin(TIME * 2.7 + at.x * 0.05) * 0.3;
	VERTEX.x += (1.0 - UV.y) * gust * 1.8;
}
