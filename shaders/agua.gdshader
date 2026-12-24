shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// Agua vista de perfil, llenando el charco o el pozo. La superficie se mueve de verdad: un vaivén
// manso siempre, y olas que se abren desde donde algo la toca (una pisada, un chapuzón, un yacaré).
// Refleja lo que está arriba (la luz de la luna o del sol, las copas) temblando, brilla en las
// crestas y se oscurece con la profundidad.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float sup_y = 0.8;        // altura de la superficie en la pantalla (0 a 1)
uniform float ahora = 0.0;
uniform float ancho = 1000.0;     // px de orilla a orilla: contra la tierra las olas se achican
uniform float cuerpo = 0.15;      // cuánta luz tiene el agua cerca de la superficie...
uniform float hasta = 320.0;      // ... y a qué hondura ya es negra
uniform vec4 ondas[12];           // x (px del charco), inicio, fuerza
uniform vec4 claro : source_color = vec4(0.78, 0.78, 0.8, 1.0);

varying vec2 lugar;               // px dentro del charco: x desde la orilla, y desde la superficie

void vertex() {
	lugar = VERTEX;
}

// Cuánto sube (+) o baja (-) la superficie en x por las olas que se abren.
float olas(float x) {
	float h = 0.0;
	for (int i = 0; i < 12; i++) {
		vec4 o = ondas[i];
		float e = ahora - o.y;
		float dura = 1.1 + o.z * 0.9;
		if (o.z > 0.0 && e > 0.0 && e < dura) {
			float d = abs(x - o.x) - (10.0 + 165.0 * e);       // distancia al frente de la ola
			float ancha = 34.0 + 40.0 * e;
			float resto = 1.0 - e / dura;
			h += o.z * 15.0 * resto * resto * cos(d * 0.085) * exp(-d * d / (ancha * ancha));
		}
	}
	return h;
}

void fragment() {
	float x = lugar.x;
	float orilla = smoothstep(-4.0, 46.0, x) * (1.0 - smoothstep(ancho - 46.0, ancho + 4.0, x));
	float ola = sin(x * 0.045 + ahora * 1.7) * 0.6 + sin(x * 0.11 - ahora * 2.3) * 0.4;
	float sube = ola * 1.3;
	float golpe = 0.0;
	if (lugar.y < 60.0) {                                       // más abajo la ola ya no se nota
		golpe = olas(x) * orilla;
		sube = ola * 1.3 * orilla + golpe;
	}
	float prof = lugar.y + sube;
	if (prof < 0.0) {
		discard;
	}
	vec2 r = SCREEN_UV;
	r.y = 2.0 * sup_y - SCREEN_UV.y - SCREEN_PIXEL_SIZE.y * 2.0;
	r.x += (sin(prof * 0.55 + ahora * 4.0) * 2.5 + ola * 3.0 + golpe * 1.5) * SCREEN_PIXEL_SIZE.x;
	r.y += (ola * 1.5 + golpe) * SCREEN_PIXEL_SIZE.y;
	vec3 col = texture(pantalla, r).rgb * mix(0.6, 0.0, smoothstep(0.0, 26.0, prof));
	// el cuerpo del agua: un azul muy oscuro que se hunde de a poco en lo negro (no una franja)
	col = max(col, claro.rgb * cuerpo * (1.0 - smoothstep(0.0, hasta, prof)));
	// destellos: la luz quebrada en la superficie, que corre con las ondulaciones
	float banda = smoothstep(0.55, 1.0, sin(x * 0.09 + ahora * 1.3 + sin(x * 0.021 - ahora) * 3.0));
	float luz = (1.0 - smoothstep(0.0, 3.0, prof)) * (0.26 + 0.1 * sin(x * 0.08 + ahora * 3.0));
	luz += banda * (1.0 - smoothstep(0.0, 14.0, prof)) * 0.22;
	// las crestas atrapan la luz; el lomo de la ola la va perdiendo hacia abajo
	float cresta = clamp(golpe / 6.0, 0.0, 1.0);
	luz += cresta * (0.6 * (1.0 - smoothstep(0.0, 4.0, prof)) + 0.28 * (1.0 - smoothstep(0.0, 18.0, prof)));
	COLOR = vec4(tramar(mix(col, claro.rgb, clamp(luz, 0.0, 1.0)), 1.0, FRAGCOORD.xy), 1.0);
}
