shader_type canvas_item;
// Un grabado raspado en la pared: solo se ve donde llega el fuego. El surco es sombra y el borde de enfrente a la llama
// agarra luz, así que el relieve cambia cuando el fuego se mueve. El alfa del dibujo es la hondura.
uniform vec2 fuego = vec2(0.0);
uniform float alcance = 0.0;                       // px que alumbra (0: apagado)
uniform vec3 brillo = vec3(0.72, 0.47, 0.25);       // el filo iluminado
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 hacia = fuego - mundo;
	float d = length(hacia);
	float luz = alcance > 0.0 ? 1.0 - smoothstep(0.15, 0.85, d / alcance) : 0.0;
	float hondo = texture(TEXTURE, UV).a;
	float antes = texture(TEXTURE, UV + hacia / max(d, 1.0) * TEXTURE_PIXEL_SIZE * 2.6).a;
	float filo = clamp(antes - hondo, 0.0, 1.0);
	float sombra = hondo * 0.8;
	COLOR = vec4(brillo * filo, max(sombra, filo * 0.6) * luz);
}
