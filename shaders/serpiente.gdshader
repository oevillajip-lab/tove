shader_type canvas_item;
render_mode unshaded;
// Una malla 3D que sigue la curva de su columna, vista de costado como silueta (ver preparar_mboi_tui.py).
// CUSTOM0: dónde está en la columna (0 cola, 1 cráneo), cuánto se corre a lo largo, hacia el lomo y al costado.
// CUSTOM1: lugar respecto de la cabeza o del hombro, y cuánto le pertenece a cada uno.

const int N = 40;
uniform vec4 columna[40];        // lugar (px), inclinación y giro (rad) de cada punto, de la cola al cráneo
uniform vec2 cabeza;             // inclinación y giro de la cabeza
uniform float grande = 1.3;     // la cabeza, respecto del cuerpo
uniform float escala = 1700.0;
uniform float hombro = 0.93;
uniform vec2 brazos = vec2(0.0); // cuánto gira cada brazo desde el hombro
uniform vec4 color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

vec2 lugar(vec4 c, vec2 e, float lado) {
	return c.xy + escala * vec2((e.x * cos(c.z) - e.y * sin(c.z)) * cos(c.w) + lado * sin(c.w), -(e.x * sin(c.z) + e.y * cos(c.z)));
}

vec4 en(float s) {
	float f = clamp(s, 0.0, 1.0) * float(N - 1);
	int i = min(int(f), N - 2);
	return mix(columna[i], columna[i + 1], f - float(i));
}

void vertex() {
	float lado = CUSTOM0.w;
	vec2 p = lugar(en(CUSTOM0.x), CUSTOM0.yz, lado);
	p = mix(p, lugar(vec4(columna[N - 1].xy, cabeza), CUSTOM1.xy * grande, lado * grande), CUSTOM1.z);
	float g = lado > 0.0 ? brazos.x : brazos.y;
	p = mix(p, lugar(en(hombro), mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * CUSTOM1.xy, lado), CUSTOM1.w);
	VERTEX = p;
}

void fragment() {
	COLOR = vec4(color.rgb, color.a * COLOR.a);
}
