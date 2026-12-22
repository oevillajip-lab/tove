class_name Agua
extends Node2D
## Un charco: refleja el mundo y su superficie ondula (AguaNino y los animales abren olas). Tapa las patas de lo que está adentro.
## cfg: {x0, x1, y (superficie), hondo, luz (cuánto se ve abajo)}. Va detrás de la base: las orillas y el lecho la recortan.

const SHADER := preload("res://shaders/agua.gdshader")
const HONDO := 420.0            # lo más hondo que se dibuja (más abajo lo tapa la oscuridad de los pozos)
const CRESTA := 34.0            # lo más alto que puede subir una ola sobre la superficie
const MARGEN := 80.0            # cuánto se mete debajo de cada orilla

var x0 := 0.0
var x1 := 0.0
var superficie := 0.0
var claro := Color(0.78, 0.78, 0.8)   # la luz de la hora sobre el agua
var _rect: Polygon2D
var _mat: ShaderMaterial
var _ondas: Array[Vector4] = []
var _t := 0.0
var _i := 0


func armar(cfg: Dictionary, _terreno: Terreno = null) -> void:
	x0 = float(cfg["x0"])
	x1 = float(cfg["x1"])
	superficie = float(cfg["y"])
	z_index = 3                           # detrás de la base sólida (z 4): las orillas la tapan; el yacaré va detrás del agua
	# más ancha y honda que el pozo: lo que sobra queda detrás de la base, así nunca se ve el borde
	var hondo := float(cfg.get("hondo", HONDO))
	var puntos := PackedVector2Array([Vector2(-MARGEN, -CRESTA), Vector2(x1 - x0 + MARGEN, -CRESTA),
		Vector2(x1 - x0 + MARGEN, hondo), Vector2(-MARGEN, hondo)])
	_rect = Polygon2D.new()
	_rect.polygon = puntos
	_rect.position = Vector2(x0, superficie)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("ancho", x1 - x0)
	if cfg.has("luz"):                    # un lago donde se nada: se ve lo que hay adentro
		_mat.set_shader_parameter("cuerpo", float(cfg["luz"]))
		_mat.set_shader_parameter("hasta", hondo * 0.8)
	_rect.material = _mat
	add_child(_rect)
	_ondas.resize(12)


func contiene(x: float) -> bool:
	return x > x0 and x < x1


## Una ola que se abre desde x (fuerza 0.5 = paso, 1.4 = chapuzón).
func onda(x: float, fuerza := 1.0) -> void:
	_ondas[_i] = Vector4(x - x0, _t, fuerza, 0.0)
	_i = (_i + 1) % _ondas.size()


func _process(delta: float) -> void:
	_t += delta
	var vista := get_viewport_rect().size
	_mat.set_shader_parameter("sup_y", (_rect.get_global_transform_with_canvas().origin.y) / vista.y)
	_mat.set_shader_parameter("ahora", _t)
	_mat.set_shader_parameter("ondas", _ondas)


func pintar(luz: Color) -> void:
	claro = luz
	_mat.set_shader_parameter("claro", claro)
