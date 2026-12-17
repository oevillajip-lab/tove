shader_type canvas_item;
global uniform float rafaga;
uniform float sol = 1.0;

// Luz dispersada detrás del camino. El viento desplaza las sombras de las hojas.
// Una mota por celda, visible solamente dentro de los haces.
float polen(vec2 uv) {
	vec2 p = uv * vec2(37.0, 21.0);
	p += vec2(-TIME * 0.19 - rafaga * 0.28, TIME * 0.08);
	vec2 celda = floor(p);
	float fase = fract(sin(dot(celda, vec2(41.3, 87.1))) * 16384.0) * 6.283;
	vec2 centro = 0.5 + 0.32 * vec2(sin(fase + TIME * 0.44), cos(fase * 3.0 + TIME * 0.7));
	return 1.0 - smoothstep(0.004, 0.034, length(fract(p) - centro));
}

void fragment() {
	float x = UV.x + UV.y * 0.29 + 0.003 * sin(TIME * 0.54) + rafaga * 0.002;
	float claros = smoothstep(0.18, 0.92, sin(31.0*x) * 0.68 + 0.32 * sin(68.0*x));
	float hojas = 0.68 + 0.23 * sin(196.0*x + sin(TIME)) + 0.09 * cos(471.0*x);
	float borde = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	float bruma = exp(-52.0 * (UV.y - 0.69) * (UV.y - 0.69));
	float haz = claros * hojas * (1.0 - smoothstep(0.34, 0.80, UV.y));
	COLOR = vec4(1.0, 0.88, 0.60, sol * borde * ((0.26 + 0.75 * polen(UV)) * haz + 0.08 * bruma));
}
