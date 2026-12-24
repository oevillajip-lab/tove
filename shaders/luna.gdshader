shader_type canvas_item;
#include "res://shaders/tramado.gdshaderinc"
// Luna blanquecina con su halo. "visible" de 0 a 1 la hace aparecer al anochecer.
// El rectángulo mide 10 radios de lado: el disco al centro y el halo se apaga
// del todo antes del borde (nunca se ve un corte cuadrado).

uniform float visible = 1.0;
uniform vec4 disco : source_color = vec4(0.94, 0.95, 0.93, 1.0);
uniform vec4 halo : source_color = vec4(0.50, 0.53, 0.57, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// ruido suave (sin cuadraditos): manchas de la luna
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 10.0;                 // en radios del disco
	float d = length(p);
	float manchas = 0.9 + 0.07 * ruido(p * 2.2) + 0.05 * ruido(p * 5.0 + 3.0);
	float a_disco = smoothstep(1.0, 0.985 - fwidth(d), d);
	float a_halo = exp(-pow(d / 2.0, 2.0)) * 0.6 + exp(-d * 0.9) * 0.25;
	a_halo *= smoothstep(5.0, 3.2, d);          // se apaga antes del borde
	vec3 col = mix(halo.rgb, disco.rgb * manchas, a_disco);
	float a = max(a_disco, a_halo) * visible;
	COLOR = vec4(tramar(col, a, FRAGCOORD.xy), a);
}
