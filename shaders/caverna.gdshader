shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// El fondo de adentro de la montaña: galerías de roca una detrás de otra (techo con puntas que cuelgan y piso de piedras),
// cada plano a su ritmo y con bruma entre ellos. Aparece de a poco por debajo de la superficie ("sup", y del mundo).
varying vec2 lugar;                      // px desde el centro de la pantalla
uniform vec2 cam;
uniform float sup = 0.0;
uniform vec3 claro : source_color = vec3(0.2, 0.24, 0.32);
uniform vec3 oscuro : source_color = vec3(0.03, 0.04, 0.06);

float azar(float p) {
	return fract(sin(p * 127.1) * 43758.5);
}

float onda(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(azar(i), azar(i + 1.0), f * f * (3.0 - 2.0 * f));
}

// Perfil de roca: lomas anchas, bultos y, de a ratos, puntas.
float perfil(float x, float puntas) {
	float punta = pow(onda(x / 47.0 + 9.0), 5.0) * onda(x / 210.0 + 3.0) * puntas;
	return onda(x / 420.0) * 0.5 + onda(x / 130.0 + 5.0) * 0.22 + onda(x / 38.0 + 2.0) * 0.06 + punta;
}

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	vec3 c = claro;
	for (int k = 0; k < 4; k++) {
		float cerca = float(k);
		vec2 p = lugar + cam * (0.08 + 0.1 * cerca);
		float alto = 760.0 + 90.0 * cerca;
		float y = p.y + 310.0 * cerca;
		float piso = floor(y / alto);
		y = fract(y / alto) * alto;
		float x = p.x + piso * 733.0 + cerca * 391.0;
		float techo = (120.0 + 50.0 * cerca) * perfil(x, 1.5) + 14.0;
		float suelo = alto - (150.0 + 60.0 * cerca) * perfil(x + 5000.0, 0.7) - 14.0;
		float roca = max(1.0 - smoothstep(techo - 1.2, techo + 1.2, y), smoothstep(suelo - 1.2, suelo + 1.2, y));
		vec3 bruma = mix(c, claro, 0.25 * smoothstep(alto * 0.45, alto, y));
		c = mix(bruma, mix(claro, oscuro, 0.2 + 0.17 * cerca), roca);
	}
	COLOR = vec4(tramar(c, 1.0, FRAGCOORD.xy), smoothstep(sup + 30.0, sup + 210.0, cam.y + lugar.y));
}
