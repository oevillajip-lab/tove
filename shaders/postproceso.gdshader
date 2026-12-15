shader_type canvas_item;
// Toque final sobre toda la imagen: viñeta, grano de película y fundidos a negro.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float grano = 0.06;
uniform float vineta = 0.6;
uniform float oscuridad = 0.0;
uniform float lavado = 0.0;     // lo devuelven: todo se lava a gris claro

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec3 col = texture(pantalla, SCREEN_UV).rgb;
	vec2 d = SCREEN_UV - 0.5;
	col *= clamp(1.0 - dot(d, d) * vineta * 2.2, 0.0, 1.0);
	col += (hash(SCREEN_UV * vec2(1920.0, 1080.0) + fract(TIME * 7.0) * 100.0) - 0.5) * grano;
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(g * 0.3 + 0.8), lavado);
	COLOR = vec4(mix(col, vec3(0.0), oscuridad), 1.0);
}
