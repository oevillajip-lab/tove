shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// Niebla que se desplaza lentamente. "fuerza" = opacidad máxima.
// Con "banda" > 0 es niebla baja: una franja pegada al suelo, centrada en "centro" (0 a 1).

uniform float fuerza = 0.3;
uniform float velocidad = 0.2;
uniform float desplazamiento = 0.0;
uniform vec3 color_niebla : source_color = vec3(0.82, 0.8, 0.76);
uniform float banda = 0.0;
uniform float centro = 0.5;
uniform float arriba = 0.0;   // 0 a 1: niebla espesa en la parte de arriba de la pantalla (cámara abierta)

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
	// todo en coordenadas de pantalla: cubre siempre la pantalla entera, sin bordes
	vec2 suv = SCREEN_UV;
	vec2 uv = suv * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = uv * 1.6 + vec2(desplazamiento * velocidad * 3.0 + TIME * velocidad * 0.08, TIME * 0.01);
	float altura = smoothstep(0.15, 0.95, suv.y);
	float forma = 0.45 + 0.55 * altura;
	float nubes = smoothstep(0.35, 0.85, fbm(p));
	if (banda > 0.0) {
		forma = exp(-pow((suv.y - centro) / banda, 2.0));
		nubes = 0.35 + 0.65 * fbm(p * vec2(1.0, 3.0));
	}
	float a = fuerza * nubes * forma;
	if (banda <= 0.0) {
		a = max(a, arriba * (0.55 + 0.25 * fbm(p * 0.7)) * smoothstep(0.62, 0.05, suv.y));
	}
	COLOR = vec4(tramar(color_niebla, a, FRAGCOORD.xy), a);
}
