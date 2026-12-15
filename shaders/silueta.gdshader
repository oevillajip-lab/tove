shader_type canvas_item;
// Dibuja cualquier imagen como silueta de un color, usando solo su transparencia.
// Así un PNG negro, blanco o gris sirve igual. "desenfoque" en píxeles de la imagen.

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float desenfoque = 0.0;

void fragment() {
	float a = texture(TEXTURE, UV).a;
	if (desenfoque > 0.0) {
		vec2 paso = TEXTURE_PIXEL_SIZE * desenfoque;
		float suma = a;
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5236;
			vec2 d = vec2(cos(ang), sin(ang));
			suma += texture(TEXTURE, UV + d * paso).a + texture(TEXTURE, UV + d * paso * 0.5).a;
		}
		a = suma / 25.0;
	}
	COLOR = vec4(color.rgb, a * color.a * COLOR.a);
}
