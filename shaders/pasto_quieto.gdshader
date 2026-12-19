shader_type canvas_item;
// Borde de pasto quieto: el mismo dibujo que pasto_viento, sin moverse.
// Lo usa el editor para no redibujar todo el tiempo (no gasta recursos).
#include "res://shaders/pasto_silueta.gdshaderinc"
uniform float fuerza = 0.0;      // sin uso: lo pone Pasto igual que en el juego
