shader_type canvas_item;
// El negro de una cueva: tapa todo ("cuanto") menos un redondel alrededor del fuego ("hueco").
uniform float cuanto = 0.0;
uniform float hueco = 0.0;

void fragment() {
	float d = length((UV - vec2(0.5)) * vec2(8000.0, 10000.0));
	COLOR = vec4(0.0, 0.0, 0.0, cuanto * mix(1.0, smoothstep(440.0, 780.0, d), hueco));
}
