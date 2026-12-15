shader_type canvas_item;
// Luna con halo cálido. "visible" de 0 a 1 la hace aparecer al anochecer.
// El rectángulo mide 6 radios de lado: el disco ocupa el centro y el halo el resto.

uniform float visible = 1.0;
uniform vec4 disco : source_color = vec4(0.93, 0.89, 0.75, 1.0);
uniform vec4 halo : source_color = vec4(0.47, 0.39, 0.27, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float d = length(UV - 0.5) * 6.0;          // 1.0 = borde del disco
	float manchas = 0.92 + 0.08 * hash(floor(UV * 40.0));
	float a_disco = smoothstep(1.0, 0.97, d);
	float a_halo = exp(-pow(d / 2.1, 2.0)) * 0.7;
	vec3 col = mix(halo.rgb, disco.rgb * manchas, a_disco);
	COLOR = vec4(col, max(a_disco, a_halo) * visible);
}
