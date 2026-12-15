class_name Agua
extends Node2D
## Un charco: refleja el mundo y se mueve con ondas. Tapa las patas de lo que está adentro.
## cfg: {x0, x1, y (superficie)}. El fondo del charco lo da el terreno (más bajo que la superficie).

const SHADER := preload("res://shaders/agua.gdshader")
const ALTO := 80.0

var x0 := 0.0
var x1 := 0.0
var superficie := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _ondas: Array[Vector4] = []
var _t := 0.0
var _i := 0


func armar(cfg: Dictionary) -> void:
	x0 = float(cfg["x0"])
	x1 = float(cfg["x1"])
	superficie = float(cfg["y"])
	z_index = 7                           # delante de los personajes, detrás del pasto
	_rect = ColorRect.new()
	_rect.position = Vector2(x0, superficie)
	_rect.size = Vector2(x1 - x0, ALTO)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("tam", _rect.size)
	_rect.material = _mat
	add_child(_rect)
	_ondas.resize(8)


func contiene(x: float) -> bool:
	return x > x0 and x < x1


## Una onda que se abre desde x (fuerza 0.6 = paso, 1.4 = chapuzón).
func onda(x: float, fuerza := 1.0) -> void:
	_ondas[_i] = Vector4(x - x0, _t, fuerza, 0.0)
	_i = (_i + 1) % _ondas.size()


func _process(delta: float) -> void:
	_t += delta
	var vista := get_viewport_rect().size
	_mat.set_shader_parameter("sup_y", (_rect.get_global_transform_with_canvas().origin.y) / vista.y)
	_mat.set_shader_parameter("ahora", _t)
	_mat.set_shader_parameter("ondas", _ondas)


func pintar(claro: Color) -> void:
	_mat.set_shader_parameter("claro", claro)
