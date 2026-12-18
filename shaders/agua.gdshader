shader_type canvas_item;
// Agua vista de perfil, llenando el charco o el pozo: refleja lo que está arriba de la
// superficie (la luz de la luna o del sol, las copas) temblando con ondulaciones que se
// mueven, tiene destellos de luz en la superficie y se oscurece con la profundidad.
// Las ondas se abren donde algo la toca.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float sup_y = 0.8;        // altura de la superficie en la pantalla (0 a 1)
uniform float ahora = 0.0;
uniform vec4 ondas[8];            // x (px del charco), inicio, fuerza
uniform vec4 claro : source_color = vec4(0.78, 0.78, 0.8, 1.0);

varying vec2 lugar;               // px dentro del charco: x desde la orilla, y desde la superficie

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	float prof = max(lugar.y, 0.0);
	float x = lugar.x;
	// la superficie se mece: el reflejo tiembla más arriba y con ondas que viajan
	float ola = sin(x * 0.045 + ahora * 1.7) * 0.6 + sin(x * 0.11 - ahora * 2.3) * 0.4;
	vec2 r = SCREEN_UV;
	r.y = 2.0 * sup_y - SCREEN_UV.y - SCREEN_PIXEL_SIZE.y * 2.0;
	r.x += (sin(prof * 0.55 + ahora * 4.0) * 2.5 + ola * 3.0) * SCREEN_PIXEL_SIZE.x;
	r.y += ola * 1.5 * SCREEN_PIXEL_SIZE.y;
	vec3 col = texture(pantalla, r).rgb * mix(0.7, 0.0, clamp(prof / 46.0, 0.0, 1.0));
	// el cuerpo del agua: un azul muy oscuro que se hunde de a poco en lo negro (no una franja)
	col = max(col, claro.rgb * 0.13 * (1.0 - smoothstep(0.0, 260.0, prof)));
	// destellos: la luz quebrada en la superficie, que corre con las ondulaciones
	float banda = smoothstep(0.55, 1.0, sin(x * 0.09 + ahora * 1.3 + sin(x * 0.021 - ahora) * 3.0));
	float luz = (1.0 - smoothstep(0.0, 3.0, prof)) * (0.26 + 0.1 * sin(x * 0.08 + ahora * 3.0));
	luz += banda * (1.0 - smoothstep(0.0, 14.0, prof)) * 0.22;
	for (int i = 0; i < 8; i++) {
		vec4 o = ondas[i];
		float e = ahora - o.y;
		if (o.z > 0.0 && e > 0.0 && e < 1.4) {
			float d = abs(abs(x - o.x) - (12.0 + 110.0 * e * o.z));
			luz += (1.0 - e / 1.4) * 0.55 * (1.0 - smoothstep(0.0, 5.0, d)) * (1.0 - smoothstep(0.0, 4.0, prof));
		}
	}
	COLOR = vec4(mix(col, claro.rgb, clamp(luz, 0.0, 1.0)), 1.0);
}
