shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// Toque final sobre toda la imagen: viñeta, grano de película y fundidos a negro.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float grano = 0.06;
uniform float vineta = 0.6;
uniform float oscuridad = 0.0;
uniform float lavado = 0.0;     // lo devuelven: todo se lava a gris claro

void fragment() {
	vec3 col = texture(pantalla, SCREEN_UV).rgb;
	vec2 d = SCREEN_UV - 0.5;
	col *= clamp(1.0 - dot(d, d) * vineta * 2.2, 0.0, 1.0);
	col += (azar_punto(floor(FRAGCOORD.xy) + floor(fract(TIME * 7.0) * 100.0) * 17.0) - 0.5) * grano;
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(g * 0.3 + 0.8), lavado);
	COLOR = vec4(mix(col, vec3(0.0), oscuridad), 1.0);
}
