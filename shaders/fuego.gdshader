shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Llama hecha con ruido que sube: nunca se repite. Se dibuja sobre un rectángulo
// cuya base (abajo) es donde nace el fuego. Se suma en parte a lo que hay detrás (premul:
// "cubre" tapa lo de atrás), así sobre negro brilla y de día no se lava a blanco.
//   intensidad: 0 apagado, 1 normal, >1 avivado (lo mueve Fuego con el titileo).
//   inclinacion: el viento la acuesta hacia un lado (+ derecha).
//   semilla: cada fuego distinto.

uniform float intensidad = 1.0;
uniform float inclinacion = 0.0;
uniform float semilla = 0.0;
uniform float velocidad = 1.0;
uniform float margen = 1.5;    // el rectángulo es así de más alto que la llama: lugar para las lenguas sueltas
uniform float cubre = 0.55;    // 0 = solo suma luz (se lava de día), 1 = tapa del todo lo de atrás
uniform vec4 color_bajo : source_color = vec4(0.55, 0.07, 0.01, 1.0);   // rojo oscuro de los bordes
uniform vec4 color_medio : source_color = vec4(1.0, 0.42, 0.06, 1.0);   // naranja
uniform vec4 color_alto : source_color = vec4(1.0, 0.82, 0.38, 1.0);    // amarillo
uniform vec4 color_nucleo : source_color = vec4(1.0, 0.97, 0.85, 1.0);  // casi blanco, en el centro de abajo

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float y = (1.0 - UV.y) * margen;      // 0 en la base, 1 en el alto de la llama (las lenguas siguen arriba)
	float x = UV.x - 0.5;
	float t = TIME * velocidad + semilla * 13.0;

	// El viento acuesta la punta más que la base; un vaivén lento la mece.
	x -= inclinacion * y * y * 0.32;
	x -= sin(t * 1.3 + y * 2.5) * 0.025 * y;

	// Ruido que sube (con la llama) y se retuerce: el grueso tuerce la forma,
	// el fino (estirado para arriba) la corta en lenguas que se sueltan.
	vec2 p = vec2(x * 3.0, y * 2.2 - t * 1.7);
	float n = fbm(p + vec2(semilla * 3.1, 0.0));
	float lenguas = fbm(vec2(x * 7.0 + semilla, y * 2.6 - t * 2.8));
	float retorcido = (n - 0.5) * 0.45 * (0.2 + y);

	// Forma: ancha abajo y se afina arriba, pero sin punta de cono: las lenguas la terminan.
	float ancho = mix(0.44, 0.16, y);
	float d = abs(x + retorcido) / ancho;
	float forma = (1.0 - smoothstep(0.2, 1.0, d)) * smoothstep(0.0, 0.08, y);
	float calor = forma * 1.35 - y * 1.05 + (lenguas - 0.5) * (0.6 + 1.2 * y);
	calor *= smoothstep(0.0, 0.18, UV.y);   // se desvanece antes del borde de arriba: nunca un corte recto
	calor = clamp(calor * 1.2, 0.0, 1.0) * intensidad;

	// Del rojo de los bordes al blanco del corazón (solo abajo, en el medio).
	vec3 col = color_bajo.rgb;
	col = mix(col, color_medio.rgb, smoothstep(0.05, 0.35, calor));
	col = mix(col, color_alto.rgb, smoothstep(0.45, 0.8, calor));
	col = mix(col, color_nucleo.rgb, smoothstep(0.85, 1.0, calor) * smoothstep(0.55, 0.1, y));
	float alfa = smoothstep(0.02, 0.22, calor);
	COLOR = vec4(col * alfa, alfa * cubre);
}
