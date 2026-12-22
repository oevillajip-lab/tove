shader_type canvas_item;
render_mode blend_add;
// El camino de luz que la luna deja en el río: rayitas que tiemblan, juntas y brillantes en el
// medio y cada vez más sueltas hacia los costados. UV.y = 0 en la superficie.
uniform float cuanto = 0.0;
uniform float luna_u = 0.5;        // dónde está la luna a lo ancho (0..1)
uniform vec2 tam = vec2(2000.0, 180.0);
uniform vec4 color : source_color = vec4(0.80, 0.88, 1.0, 1.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float rayitas(vec2 p, float alto, float largo, float fase) {
	float fila = floor(p.y / alto);
	float corre = p.x / largo + hash(vec2(fila, fase)) * 40.0 + TIME * (0.12 + 0.16 * hash(vec2(fila, fase + 3.0))) * (mod(fila, 2.0) * 2.0 - 1.0);
	float celda = floor(corre);
	float n = hash(vec2(celda, fila + fase * 17.0));
	float titila = 0.55 + 0.45 * sin(TIME * (1.2 + n * 2.4) + n * 40.0);
	float x = abs(fract(corre) - 0.5) * 2.0;
	float y = abs(fract(p.y / alto) - 0.5) * 2.0;
	return step(0.45, n) * titila * smoothstep(1.0, 0.25, x) * smoothstep(1.0, 0.15, y + x * x * 0.5);
}

void fragment() {
	vec2 p = UV * tam;
	float hondo = UV.y;
	float d = abs(p.x - luna_u * tam.x);
	float ancho = mix(120.0, 330.0, hondo);
	float camino = exp(-pow(d / ancho, 2.0));
	float lejos = exp(-pow(d / 900.0, 2.0));
	float r = rayitas(p, 9.0, 74.0, 1.0) + 0.7 * rayitas(p + 5.0, 14.0, 130.0, 2.0);
	float luz = camino * (0.10 + r * 0.95) + lejos * r * 0.22;
	luz += (1.0 - smoothstep(0.0, 5.0, p.y)) * (camino * 0.7 + lejos * 0.25);
	luz *= 1.0 - smoothstep(0.25, 1.0, hondo);
	luz *= smoothstep(0.0, 0.03, UV.x) * smoothstep(1.0, 0.97, UV.x);
	COLOR = vec4(color.rgb, luz * cuanto);
}
