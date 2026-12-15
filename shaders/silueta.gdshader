shader_type canvas_item;
// Dibuja cualquier imagen como silueta de un color, usando solo su transparencia.
// Así un PNG negro, blanco o gris sirve igual. "desenfoque" en píxeles de la imagen.
// "viento" (píxeles de la imagen) mece la planta: la base queda fija y la punta se dobla.
// Si la pieza cuelga desde arriba (lianas), "ancla_arriba" fija el borde de arriba.

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float desenfoque = 0.0;
uniform float viento = 0.0;
uniform bool ancla_arriba = false;
uniform float fase = 0.0;

void fragment() {
	vec2 uv = UV;
	if (viento > 0.0) {
		float lejos_del_ancla = ancla_arriba ? uv.y : 1.0 - uv.y;
		float onda = 0.75 * sin(TIME * 1.1 + fase) + 0.25 * sin(TIME * 2.7 + fase * 1.9);
		uv.x -= onda * lejos_del_ancla * lejos_del_ancla * viento * TEXTURE_PIXEL_SIZE.x;
	}
	float a = texture(TEXTURE, uv).a;
	if (desenfoque > 0.0) {
		vec2 paso = TEXTURE_PIXEL_SIZE * desenfoque;
		float suma = a;
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5236;
			vec2 d = vec2(cos(ang), sin(ang));
			suma += texture(TEXTURE, uv + d * paso).a + texture(TEXTURE, uv + d * paso * 0.5).a;
		}
		a = suma / 25.0;
	}
	COLOR = vec4(color.rgb, a * color.a * COLOR.a);
}
