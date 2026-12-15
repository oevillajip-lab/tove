shader_type canvas_item;
// Mirada final de todo el juego:
// - pasa la imagen a grises, salvo los colores de acento (dorado, llama)
// - "tono": 0 = negro siniestro, 1 = blanco total (final del juego)
// - grano de película y viñeta

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float tono : hint_range(0.0, 1.0) = 0.0;
uniform float grano = 0.07;
uniform float vineta = 0.6;
uniform float oscuridad = 0.0; // para fundidos a negro

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float sat = max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);

	// las siluetas negras se quedan negras
	float silueta = 1.0 - smoothstep(0.03, 0.14, l);
	// el fondo se aclara con el tono
	float fondo = mix(l * 0.72, 0.82 + 0.18 * l, tono);
	float g = mix(fondo, 0.0, silueta);
	vec3 col = vec3(g);
	// conserva el color de acento
	col = mix(col, c * mix(1.0, 1.15, tono), smoothstep(0.25, 0.5, sat));

	// viñeta (se suaviza hacia el blanco)
	vec2 d = SCREEN_UV - 0.5;
	float v = 1.0 - dot(d, d) * vineta * 2.2 * (1.0 - tono * 0.8);
	col *= clamp(v, 0.0, 1.0);

	// grano
	float n = hash(SCREEN_UV * vec2(1920.0, 1080.0) + fract(TIME * 7.0) * 100.0) - 0.5;
	col += n * grano * (1.0 - tono * 0.6);

	col = mix(col, vec3(0.0), oscuridad);
	COLOR = vec4(col, 1.0);
}
