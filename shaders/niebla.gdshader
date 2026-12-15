shader_type canvas_item;
// Niebla que se desplaza lentamente. "fuerza" = opacidad máxima.

uniform float fuerza = 0.3;
uniform float velocidad = 0.2;
uniform float desplazamiento = 0.0;
uniform vec3 color_niebla : source_color = vec3(0.78);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int k = 0; k < 4; k++) { v += a * ruido(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 uv = UV * vec2(4000.0 / 1080.0, 1.0);
	vec2 p = uv * 1.6 + vec2(desplazamiento * velocidad * 3.0 + TIME * velocidad * 0.08, TIME * 0.01);
	float n = fbm(p);
	// más densa abajo, como niebla de monte
	float altura = smoothstep(0.15, 0.95, UV.y);
	float a = fuerza * smoothstep(0.35, 0.85, n) * (0.45 + 0.55 * altura);
	COLOR = vec4(color_niebla, a);
}
