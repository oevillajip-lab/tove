shader_type canvas_item;
render_mode blend_add;
// Un degradé de textura (GradientTexture2D) sin escalones. Se pone con Tramado.poner().
#include "res://shaders/tramado.gdshaderinc"

void fragment() {
	COLOR.rgb = tramar(COLOR.rgb, COLOR.a, FRAGCOORD.xy);
}
