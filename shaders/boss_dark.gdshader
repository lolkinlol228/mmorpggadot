shader_type canvas_item;
// Темнота боя со Стражем: острова света вокруг героев, колоколов и опасных зон. Край света ступенчатый, под пиксели.
uniform vec3 lights[32];
uniform int count = 0;
uniform vec2 screen = vec2(640.0, 360.0);
uniform float amount = 0.0;

void fragment() {
	vec2 p = floor(UV * screen) + 0.5;
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		float d = distance(p, lights[i].xy) / lights[i].z;
		lit = max(lit, 1.0 - smoothstep(0.55, 1.0, d));
	}
	float checker = mod(p.x - 0.5 + p.y - 0.5, 2.0) * 0.5;
	lit = floor(lit * 5.0 + checker) / 5.0;
	COLOR = vec4(0.015, 0.02, 0.05, amount * (1.0 - clamp(lit, 0.0, 1.0)));
}
