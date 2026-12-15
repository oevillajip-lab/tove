shader_type canvas_item;
// Fondo total: toma la imagen en grises y le da la luz de la hora.
// hora: 0 = siesta cálida, 0.5 = tarde gris, 1 = noche.

uniform float hora : hint_range(0.0, 1.0) = 0.0;

const vec3 LUZ_SIESTA = vec3(1.0, 0.95, 0.86);
const vec3 SOMBRA_SIESTA = vec3(0.42, 0.38, 0.32);
const vec3 LUZ_TARDE = vec3(0.88, 0.88, 0.87);
const vec3 SOMBRA_TARDE = vec3(0.33, 0.34, 0.36);
const vec3 LUZ_NOCHE = vec3(0.30, 0.34, 0.42);
const vec3 SOMBRA_NOCHE = vec3(0.03, 0.04, 0.06);

void fragment() {
	float l = dot(texture(TEXTURE, UV).rgb, vec3(0.299, 0.587, 0.114));
	float t1 = clamp(hora * 2.0, 0.0, 1.0);
	float t2 = clamp(hora * 2.0 - 1.0, 0.0, 1.0);
	vec3 luz = mix(mix(LUZ_SIESTA, LUZ_TARDE, t1), LUZ_NOCHE, t2);
	vec3 sombra = mix(mix(SOMBRA_SIESTA, SOMBRA_TARDE, t1), SOMBRA_NOCHE, t2);
	COLOR = vec4(mix(sombra, luz, l), 1.0);
}
