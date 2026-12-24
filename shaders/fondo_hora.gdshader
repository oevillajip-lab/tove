shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// Fondo total: la imagen en grises se usa como forma. Lo claro es cielo (degradé
// de arriba hacia abajo de la pantalla) y lo oscuro es monte, con los colores de la hora.

uniform vec4 cielo_arriba : source_color = vec4(0.79, 0.76, 0.69, 1.0);
uniform vec4 cielo_abajo : source_color = vec4(0.9, 0.87, 0.79, 1.0);
uniform vec4 monte : source_color = vec4(0.64, 0.61, 0.56, 1.0);
uniform float vacio = 0.0;    // tierra talada (mundo 5): el monte lejano se pierde en la bruma
global uniform float rafaga;

void fragment() {
	// el monte lejano también se mece apenas: más arriba (copas), nada abajo
	vec2 uv = UV;
	uv.x += (sin(TIME * 0.9 + UV.x * 60.0 + UV.y * 9.0) * (1.0 + rafaga * 0.5) + rafaga * 1.2) * 0.0008 * (1.0 - UV.y);
	float l = dot(texture(TEXTURE, uv).rgb, vec3(0.299, 0.587, 0.114));
	vec3 cielo = mix(cielo_arriba.rgb, cielo_abajo.rgb, clamp(SCREEN_UV.y / 0.65, 0.0, 1.0));
	float forma = clamp((0.8 - l) / 0.36, 0.0, 1.0);
	vec3 col = mix(cielo, monte.rgb, forma * 0.85 * (1.0 - vacio));
	// el borde de arriba de la imagen se funde con el cielo de arriba (el color del vacío): sin corte
	col = mix(cielo_arriba.rgb, col, smoothstep(0.0, 0.18, UV.y));
	COLOR = vec4(tramar(col, 1.0, FRAGCOORD.xy), 1.0);
}
