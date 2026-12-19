// Parte común del borde de pasto: color de silueta y corte del borde de la tira.
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float base_uv = 0.74;    // dónde empieza la parte sólida (0 arriba, 1 abajo)

void fragment() {
	// el borde de arriba de la tira no se repite con el de abajo (evita una línea fina)
	float corte = smoothstep(0.0, 0.03, UV.y) * smoothstep(1.0, 0.97, UV.y);
	COLOR = vec4(color.rgb, texture(TEXTURE, UV).a * color.a * corte);
}
