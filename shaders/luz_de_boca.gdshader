shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// La claridad de afuera sobre la pared de una cueva: entra inclinada (llega más lejos cerca del piso) y se apaga hacia adentro.
uniform vec2 boca = vec2(0.0);
uniform float dir = 1.0;
uniform float largo = 480.0;
uniform vec4 tono : source_color = vec4(0.2, 0.26, 0.36, 1.0);
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float adentro = (mundo.x - boca.x) * dir;
	float alto = boca.y - mundo.y;
	float bulto = 34.0 * sin(mundo.y * 0.013 + 1.3) + 20.0 * sin(mundo.y * 0.031 + mundo.x * 0.008);
	float luz = 1.0 - smoothstep(0.0, 1.0, (adentro + max(alto, 0.0) * 0.28 + bulto) / largo);
	COLOR = vec4(tramar(tono.rgb, luz * luz, FRAGCOORD.xy), luz * luz);
}
