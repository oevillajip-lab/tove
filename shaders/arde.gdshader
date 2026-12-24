shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Un cuerpo que arde: las llamas salen de su propia silueta (el mismo cuadro que Animado), en la pose que tenga. Prende en
// "origen", chico, y se extiende por todo el cuerpo; donde recién agarró la llama es baja. Lo maneja YvyArde.

uniform float radio = 0.0;            // px de la imagen: hasta dónde llegó el fuego desde el origen
uniform vec2 origen = vec2(0.0);      // px de la imagen
uniform vec2 sube = vec2(0.0, -80.0); // px de la imagen: hacia dónde va la llama y cuánto mide
uniform float fuerza = 1.0;
uniform float semilla = 0.0;
uniform float viento = 0.0;           // el mismo vaivén de la copa que silueta.gdshader (copa, fase, sacudida)
uniform float copa = 1.0;
uniform float fase = 0.0;
uniform float sacudida = 0.0;
global uniform float rafaga;
const float EXTRA = 0.7;              // lugar para las llamas alrededor de la imagen
const int PASOS = 9;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	VERTEX += (UV - 0.5) / TEXTURE_PIXEL_SIZE * EXTRA;
	UV = (UV - 0.5) * (1.0 + EXTRA) + 0.5;
}

float cuerpo(sampler2D t, vec2 uv) {
	float peso = clamp((copa - uv.y) / max(copa, 0.01), 0.0, 1.0);
	float onda = (0.75 * sin(TIME * 1.1 + fase) + 0.25 * sin(TIME * 2.7 + fase * 1.9)) * (1.0 + rafaga * 0.6) + rafaga * 1.8 + sacudida * sin(TIME * 13.0) * 2.5;
	uv.x -= onda * peso * peso * viento * float(viento > 0.0) / float(textureSize(t, 0).x);
	return any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0))) ? 0.0 : textureLod(t, uv, 0.0).a;
}

void fragment() {
	float largo = max(length(sube), 0.001);
	vec2 dir = sube / largo;
	vec2 lado = vec2(-dir.y, dir.x);
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float t = TIME + semilla * 7.0;
	// en el sentido de la llama: a lo largo y a lo ancho, en tamaños de llama
	vec2 q = vec2(dot(p, lado), dot(p, dir)) / 90.0;
	float n = ruido(q * vec2(2.6, 1.3) - vec2(semilla, t * 2.6)) * 0.62 + ruido(q * vec2(6.0, 3.0) - vec2(semilla, t * 4.6)) * 0.38;
	n = smoothstep(0.22, 0.78, n);
	float salto = hash(FRAGCOORD.xy + fract(TIME) * 61.0);     // reparte las muestras: sin escalones
	float mece = (ruido(q * 1.5 - vec2(semilla * 2.0, t * 1.9)) - 0.5) * largo * 0.75;
	float calor = 0.0;
	for (int i = 0; i < PASOS; i++) {
		float s = (float(i) + salto * 0.9) / float(PASOS);
		vec2 desde = p - sube * s + lado * mece * s;
		float agarro = clamp((radio - distance(desde, origen) + 26.0 * n) / 130.0, 0.0, 1.0);     // recién prendido, llama baja
		if (agarro > 0.0) {
			calor = max(calor, cuerpo(TEXTURE, desde * TEXTURE_PIXEL_SIZE) * clamp(agarro * 1.15 - s, 0.0, 1.0));
		}
	}
	calor = clamp(calor * 1.35 - (1.0 - n) * 1.25, 0.0, 1.0) * fuerza;
	vec3 col = mix(vec3(0.55, 0.07, 0.01), vec3(1.0, 0.42, 0.06), smoothstep(0.05, 0.45, calor));
	col = mix(col, vec3(1.0, 0.82, 0.38), smoothstep(0.6, 1.0, calor));
	float a = smoothstep(0.02, 0.3, calor);
	COLOR = vec4(col * a, a * 0.7);
}
