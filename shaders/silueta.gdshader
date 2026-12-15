shader_type canvas_item;
// Dibuja cualquier imagen como silueta de un color, usando solo su transparencia.
// Así un PNG negro, blanco o gris sirve igual. "desenfoque" en píxeles de la imagen.
// "viento" (píxeles de la imagen) mece la planta: la base queda fija y la punta se dobla.
//   ancla_arriba: la pieza cuelga desde arriba (lianas).
//   copa: fracción de arriba que se mueve (1 = toda; 0.45 = solo la copa, el tronco quieto).
//   ondas_x: cuántas ondas distintas a lo ancho (una tira con muchos árboles se mece desigual).
// "estela" (píxeles de la imagen) desenfoca en la dirección del movimiento.

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float desenfoque = 0.0;
uniform float viento = 0.0;
uniform bool ancla_arriba = false;
uniform float fase = 0.0;
uniform float copa = 1.0;
uniform float ondas_x = 0.0;
uniform vec2 estela = vec2(0.0);

float alfa(sampler2D t, vec2 uv) {
	return texture(t, uv).a;
}

void fragment() {
	vec2 uv = UV;
	if (viento > 0.0) {
		float lejos = ancla_arriba ? uv.y : 1.0 - uv.y;
		float peso = clamp((lejos - (1.0 - copa)) / max(copa, 0.01), 0.0, 1.0);
		float f = fase + uv.x * ondas_x * 6.2832;
		float onda = 0.75 * sin(TIME * 1.1 + f) + 0.25 * sin(TIME * 2.7 + f * 1.9);
		uv.x -= onda * peso * peso * viento * TEXTURE_PIXEL_SIZE.x;
	}
	float a = alfa(TEXTURE, uv);
	if (desenfoque > 0.0) {
		vec2 paso = TEXTURE_PIXEL_SIZE * desenfoque;
		float suma = a;
		for (int i = 0; i < 12; i++) {
			float ang = float(i) * 0.5236;
			vec2 d = vec2(cos(ang), sin(ang));
			suma += alfa(TEXTURE, uv + d * paso) + alfa(TEXTURE, uv + d * paso * 0.5);
		}
		a = suma / 25.0;
	}
	if (length(estela) > 0.3) {
		vec2 paso = estela * TEXTURE_PIXEL_SIZE;
		float suma = a * 2.0;
		for (int i = 1; i <= 4; i++) {
			float k = float(i) / 4.0;
			suma += alfa(TEXTURE, uv - paso * k) * (1.0 - k * 0.5) + alfa(TEXTURE, uv + paso * k * 0.4) * 0.5;
		}
		a = min(a, suma / 5.5) * 0.35 + suma / 5.5 * 0.65;
	}
	COLOR = vec4(color.rgb, a * color.a * COLOR.a);
}
