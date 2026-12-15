shader_type canvas_item;
// Charco visto de perfil: refleja lo que está arriba de la superficie (temblando),
// se oscurece con la profundidad hasta el negro, y tiene un brillo en la superficie
// con ondas que se abren donde algo lo toca.

uniform sampler2D pantalla : hint_screen_texture, filter_linear_mipmap;
uniform float sup_y = 0.8;        // altura de la superficie en la pantalla (0 a 1)
uniform vec2 tam = vec2(1000.0, 80.0);
uniform float ahora = 0.0;
uniform vec4 ondas[8];            // x (px del charco), inicio, fuerza
uniform vec4 claro : source_color = vec4(0.78, 0.78, 0.8, 1.0);

void fragment() {
	float prof = UV.y * tam.y;
	float x = UV.x * tam.x;
	vec2 r = SCREEN_UV;
	r.y = 2.0 * sup_y - SCREEN_UV.y - SCREEN_PIXEL_SIZE.y * 2.0;
	r.x += sin(prof * 0.55 + ahora * 4.0) * SCREEN_PIXEL_SIZE.x * 2.5;
	vec3 col = texture(pantalla, r).rgb * mix(0.55, 0.0, clamp(prof / 34.0, 0.0, 1.0));
	float luz = (1.0 - smoothstep(0.0, 2.5, prof)) * (0.22 + 0.08 * sin(x * 0.08 + ahora * 3.0));
	for (int i = 0; i < 8; i++) {
		vec4 o = ondas[i];
		float e = ahora - o.y;
		if (o.z > 0.0 && e > 0.0 && e < 1.4) {
			float d = abs(abs(x - o.x) - (12.0 + 110.0 * e * o.z));
			luz += (1.0 - e / 1.4) * 0.55 * (1.0 - smoothstep(0.0, 5.0, d)) * (1.0 - smoothstep(0.0, 4.0, prof));
		}
	}
	COLOR = vec4(mix(col, claro.rgb, clamp(luz, 0.0, 1.0)), 1.0);
}
