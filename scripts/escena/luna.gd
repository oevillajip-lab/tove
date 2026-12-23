class_name Luna
extends Node2D
## La luna con su halo, en su propia capa casi quieta (paralaje muy bajo).
## Aparece sola al anochecer según la paleta de la hora.

const SHADER := preload("res://shaders/luna.gdshader")

var radio := 80.0
var _rect: ColorRect


func armar(cfg: Dictionary) -> void:
	radio = float(cfg.get("radio", radio))
	position = Vector2(float(cfg.get("x", 1300)), maxf(radio + 25.0, float(cfg.get("y", 230)) - Camara.SUBIDA))
	_rect = ColorRect.new()
	_rect.size = Vector2.ONE * radio * 10.0
	_rect.position = -_rect.size / 2.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	_rect.material = m
	add_child(_rect)


func mostrar(cuanto: float) -> void:
	(_rect.material as ShaderMaterial).set_shader_parameter("visible", cuanto)
	visible = cuanto > 0.01
