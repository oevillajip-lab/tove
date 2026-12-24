shader_type canvas_item;
// Dibuja cualquier imagen como silueta de un color, usando solo su transparencia.
// Así un PNG negro, blanco o gris sirve igual. "desenfoque" en píxeles de la imagen.
// "viento" (píxeles de la imagen) mece la planta: la base queda fija y la punta se dobla.
//   ancla_arriba: la pieza cuelga desde arriba (lianas).
//   copa: fracción de arriba que se mueve (1 = toda; 0.45 = solo la copa, el tronco quieto).
//   ondas_x: cuántas ondas distintas a lo ancho (una tira con muchos árboles se mece desigual).
// "estela" (píxeles de la imagen) desenfoca en la dirección del movimiento.

uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform bool arbol = false;
uniform bool sellar_tronco = false;
uniform float desenfoque = 0.0;
uniform float viento = 0.0;
uniform bool ancla_arriba = false;
uniform float fase = 0.0;
uniform float copa = 1.0;
uniform float ondas_x = 0.0;
uniform vec2 estela = vec2(0.0);
uniform float sacudida = 0.0;     // un golpe (el niño se cuelga de la rama): la copa se sacude y se calma
uniform float mece = 0.0;         // px de la imagen: cuelga firme de arriba y la punta de abajo se corre
uniform float luz = 0.0;           // una linterna lo alumbra: se ilumina el borde del lado de la luz
uniform vec2 luz_dir = vec2(1.0, 0.0);   // hacia dónde está la luz (en la imagen)
uniform vec4 luz_color : source_color = vec4(1.0, 0.93, 0.75, 1.0);
uniform float hunde = 0.0;         // px de la imagen: se hunde de a poco entre hunde_en.x y hunde_en.y (FondoTalado)
uniform float consume = 0.0;       // se quema: 0 entero, 1 no queda nada (YvyArde)
uniform vec2 hunde_en = vec2(0.0, 1.0);
global uniform float rafaga;      // viento de todo el mundo: 0 calma, 1 ráfaga fuerte (Viento)

// En fragment(), COLOR ya incluye la textura sin desplazar. Para los árboles
// conservamos solo la modulación del nodo, también cuando se mueve la copa.
varying float opacidad;
varying float baja;

void vertex() {
	opacidad = COLOR.a;
	VERTEX.x += mece * UV.y;
	// un vendaval (ráfaga por encima de 1) inclina la planta entera desde el pie, a bocanadas
	if (rafaga > 1.0 && viento > 0.0 && !ancla_arriba && (arbol || copa >= 1.0)) {
		VERTEX.x += (1.0 - UV.y) * min((rafaga - 1.0) * viento * 5.0, 0.4 / TEXTURE_PIXEL_SIZE.y) * (0.8 + 0.2 * sin(TIME * 3.4 + fase + MODEL_MATRIX[3].x * 0.01));
	}
	baja = (VERTEX.x - hunde_en.x) / (hunde_en.y - hunde_en.x);
}

float manchas(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float cobertura(float a) {
	return arbol ? smoothstep(0.40, 0.56, a) : a;
}

// Hundida, por encima del borde de la imagen no hay nada (si no, se repite su última fila: una raya vertical en el cielo).
float dentro(float y) {
	return hunde > 0.0 && y < 0.0 ? 0.0 : 1.0;
}

#define alfa(t, uv) (cobertura(texture(t, uv).a) * dentro((uv).y))

void fragment() {
	vec2 uv = UV;
	if (viento > 0.0) {
		float lejos = ancla_arriba ? uv.y : 1.0 - uv.y;
		float peso = clamp((lejos - (1.0 - copa)) / max(copa, 0.01), 0.0, 1.0);
		float f = fase + uv.x * ondas_x * 6.2832;
		float onda = 0.75 * sin(TIME * 1.1 + f) + 0.25 * sin(TIME * 2.7 + f * 1.9);
		float r = ancla_arriba || copa < 1.0 ? rafaga : min(rafaga, 1.0);   // lo que pasa de 1 ya lo inclina vertex()
		onda = onda * (1.0 + r * 0.6) + r * 1.8;      // la ráfaga inclina todo hacia un lado (no vibra)
		onda += sacudida * sin(TIME * 13.0) * 2.5;
		// Reducir el desplazamiento en el margen de copas sin espacio lateral.
		if (arbol) {
			float margen = min(uv.x, 1.0 - uv.x);
			float recorrido = 4.0 * viento * TEXTURE_PIXEL_SIZE.x;
			onda *= smoothstep(0.0, recorrido * 2.0, margen);
		}
		uv.x -= onda * peso * peso * viento * TEXTURE_PIXEL_SIZE.x;
	}
	if (hunde > 0.0) {
		uv.y -= smoothstep(0.0, 1.0, baja) * hunde * TEXTURE_PIXEL_SIZE.y;
	}
	float a = uv.y < 0.0 ? 0.0 : alfa(TEXTURE, uv);
	// Solo en los recortes de Monte, con fuste centrado. Cerrar fisuras
	// delimitadas por madera sin tapar claros de copa ni espacios bajo las raíces.
	if (sellar_tronco && uv.y > 0.61 && uv.y < 0.905 && abs(uv.x - 0.5) < 0.10) {
		vec2 d = vec2(0.024, 0.0);
		float izquierda = alfa(TEXTURE, uv - d);
		float derecha = alfa(TEXTURE, uv + d);
		a = max(a, min(izquierda, derecha));
	}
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
	vec3 col = color.rgb;
	if (luz > 0.01) {   // borde iluminado: donde un poco más hacia la luz ya no hay figura
		float afuera = 0.0;
		for (int i = 1; i <= 3; i++) {
			afuera += 1.0 - alfa(TEXTURE, uv + luz_dir * TEXTURE_PIXEL_SIZE * float(i) * 3.5);
		}
		float borde = clamp(afuera / 3.0, 0.0, 1.0) * a;
		col = mix(col, luz_color.rgb, borde * luz);
	}
	if (consume > 0.0) {   // se come de a pedazos, con el borde en brasa
		vec2 p = uv / TEXTURE_PIXEL_SIZE;
		float queda = manchas(p * 0.035) * 0.6 + manchas(p * 0.11) * 0.4 - consume * 1.1 + 0.08;
		a *= smoothstep(0.0, 0.03, queda);
		col = mix(vec3(1.0, 0.36, 0.05), col, smoothstep(0.0, 0.07, queda));
	}
	COLOR = vec4(col, a * color.a * (arbol ? opacidad : COLOR.a));
}
