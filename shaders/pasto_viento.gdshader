shader_type canvas_item;
// Borde de pasto: silueta de la tira que se mece con el viento.
// La base (abajo de la tira) queda fija; las puntas se mueven más.

#include "res://shaders/pasto_silueta.gdshaderinc"
uniform float fuerza = 7.0;
uniform bool invertir = false;   // por si la línea se dibuja al revés
global uniform float rafaga;     // viento de todo el mundo (Viento)

void vertex() {
	float v = invertir ? 1.0 - UV.y : UV.y;
	float punta = clamp(1.0 - v / base_uv, 0.0, 1.0);
	vec2 mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float ola = 0.6 + 0.4 * sin(mundo.x * 0.004 - TIME * 2.3);
	VERTEX.x += fuerza * punta * ((ola + 0.25 * sin(TIME * 6.0 + mundo.x * 0.06)) * (1.0 + rafaga * 0.5) + rafaga * 1.8 + max(rafaga - 1.0, 0.0) * 1.6);
}

