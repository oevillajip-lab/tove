shader_type canvas_item;
// Cascada nocturna fluida con presión y espuma ahumada (sin líneas duras).

uniform float velocidad = 2.4;
uniform vec4 color_agua : source_color = vec4(0.68, 0.78, 0.90, 0.58);
uniform vec4 color_espuma : source_color = vec4(0.88, 0.94, 1.0, 0.78);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	// Bordes laterales suaves y orgánicos que oscilan un poco con el caudal
	float borde_x = sin(uv.y * 9.0 - TIME * 4.5) * 0.06;
	float dist_centro = abs(uv.x - 0.5 + borde_x) * 2.0;
	float mascara = 1.0 - smoothstep(0.55, 1.0, dist_centro);

	// Doble capa de flujo cayendo con presión
	float n1 = noise(vec2(uv.x * 6.0, uv.y * 5.0 - TIME * velocidad * 2.6));
	float n2 = noise(vec2(uv.x * 13.0 + 3.1, uv.y * 9.0 - TIME * velocidad * 4.2));
	float flujo = n1 * 0.65 + n2 * 0.35;

	// Más espuma y vapor en la base donde golpea
	float base_vapor = smoothstep(0.72, 1.0, uv.y);
	float tope_suave = smoothstep(0.0, 0.08, uv.y);
	vec4 col = mix(color_agua, color_espuma, smoothstep(0.42, 0.85, flujo + base_vapor * 0.35));
	float alpha = mascara * tope_suave * clamp(0.45 + flujo * 0.55 + base_vapor * 0.25, 0.0, 0.92);
	COLOR = vec4(col.rgb, alpha * col.a);
}
