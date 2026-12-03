shader_type canvas_item;
uniform float strength = 1.0;
uniform float anchor = 0.82;
uniform float gust_age = 0.0;
uniform float gust_origin = 0.0;
uniform float gust_width = 640.0;

void vertex() {
	float delay = clamp((MODEL_MATRIX[3].x-gust_origin)/max(gust_width,1.0),0.0,1.0)*0.65;
	float phase = clamp((gust_age-delay)/2.4,0.0,1.0);
	float envelope = pow(sin(phase*3.14159265),2.0);
	float height = clamp((anchor-UV.y)/anchor,0.0,1.0);
	float bend = height*height;
	float wind = envelope*(0.8+0.2*sin(phase*9.0-height*1.8));
	VERTEX += vec2(bend*wind,bend*wind*wind*0.12)*strength;
}
