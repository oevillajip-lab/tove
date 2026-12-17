class_name BaseCamino
extends Node2D
## La base del camino de cada mundo (escenas/base.json o su escena.json, "matas_camino"):
## matas negras bajas a lo largo de todo el suelo, delante de personajes y animales,
## que tapan patas y buena parte del cuerpo. No se ponen en pozos ni en el agua.

const SHADER := preload("res://shaders/silueta.gdshader")


## tramos: [[x0, x1, cfg], ...], uno por mundo del recorrido.
func armar(tramos: Array, escena: Escena) -> void:
	for t in tramos:
		_tramo(float(t[0]), float(t[1]), t[2], escena)


func _tramo(x0: float, x1: float, cfg: Dictionary, escena: Escena) -> void:
	if cfg.is_empty():
		return
	z_index = 8                         # como el pasto: delante del niño y los animales
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", Color.BLACK)
	m.set_shader_parameter("viento", float(cfg.get("viento", 8.0)))
	m.set_shader_parameter("ondas_x", 1.0)
	var altura := func(x: float) -> float:
		return NAN if escena.agua_en(x) != null else escena.terreno.altura_en(x)
	Matas.sembrar(self, cfg, x0, x1, altura, m, float(cfg.get("hundir", 0.12)))
