// Tramado para los degradés oscuros: un ruido de menos de un tono que rompe los escalones (las "rayas" donde cambia el color).
// Sin seno: en algunos teléfonos el azar hecho con seno dibuja líneas.
float azar_punto(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// El color con el tramado sumado; "a" es la opacidad con la que se va a pintar.
vec3 tramar(vec3 col, float a, vec2 punto) {
	float n = azar_punto(floor(punto)) + azar_punto(floor(punto) + 71.0) - 1.0;
	return col + n / (255.0 * max(a, 0.03));
}
