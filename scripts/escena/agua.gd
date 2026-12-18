class_name Agua
extends Node2D
## Un charco: refleja el mundo y se mueve con ondas. Tapa las patas de lo que está adentro.
## cfg: {x0, x1, y (superficie)}. El fondo del charco lo da el terreno (más bajo que la superficie).

const SHADER := preload("res://shaders/agua.gdshader")
const ALTO := 80.0             # si no se encuentra el lecho
const HONDO := 420.0            # lo más hondo que se dibuja (más abajo lo tapa la oscuridad de los pozos)

var x0 := 0.0
var x1 := 0.0
var superficie := 0.0
var _rect: Polygon2D
var _mat: ShaderMaterial
var _ondas: Array[Vector4] = []
var _t := 0.0
var _i := 0


func armar(cfg: Dictionary, terreno: Terreno = null) -> void:
	x0 = float(cfg["x0"])
	x1 = float(cfg["x1"])
	superficie = float(cfg["y"])
	z_as_relative = false
	z_index = 41                          # delante de todo, también de la oscuridad de los pozos: el charco se ve lleno hasta el lecho
	# el agua llena todo el pozo hasta el fondo (no una caja): arriba la superficie, abajo el
	# lecho que da el terreno; se oscurece con la profundidad
	var puntos := PackedVector2Array([Vector2(0, 0), Vector2(x1 - x0, 0)])
	var x := x1
	while x > x0:
		var y := NAN if terreno == null else terreno.altura_en(x, superficie + 3.0)
		var fondo := HONDO if is_nan(y) else clampf(y - superficie + 6.0, 10.0, HONDO)   # pozo sin lecho: llena hasta lo hondo
		puntos.append(Vector2(x - x0, fondo))
		x -= 12.0
	puntos.append(Vector2(0, puntos[puntos.size() - 1].y))
	_rect = Polygon2D.new()
	_rect.polygon = puntos
	_rect.position = Vector2(x0, superficie)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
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
