class_name Monte
extends Node2D
## Isla de bosque sin física. Toda la vegetación comparte el relieve de esta capa.

const BAJO := 760.0 + Camara.SUBIDA           # la cámara de los mundos 1 a 3 nunca baja más que esto

var _suelo := Polygon2D.new()
var _materiales: Array[ShaderMaterial] = []
var _luz := ShaderMaterial.new()
var _ultima_hora := -1.0
var _base: float
var _ancho: float
var _carpeta: String


func armar(c: Dictionary) -> void:
	_base = c["suelo"]
	_ancho = c["ancho"]
	_carpeta = c["carpeta"]
	var borde := PackedVector2Array()
	for x in range(-500, int(_ancho) + 501, 10):
		borde.append(Vector2(x, _altura(x)))
	borde.append_array([Vector2(_ancho + 500, 1800), Vector2(-500, 1800)])
	_suelo.polygon = borde
	add_child(_suelo)
	for a in c["arboles"]:
		_pieza("arbol", a[0], a[1], a[2], true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 114
	var x := -180.0
	var i := 0
	var plantas: Array = c["plantas"]
	while x < _ancho + 150:
		var alto := rng.randf_range(75, 218) * (0.78 + 0.28 * cos(x * 0.013))
		_pieza("planta", plantas[i % plantas.size()], x, alto, false)
		x += rng.randf_range(33, 95)
		i += 1
	var velo := ColorRect.new()
	velo.size = Vector2(_ancho + 600, 1600)
	velo.position = Vector2(-300, -370)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_luz.shader = preload("res://shaders/claros.gdshader")
	_luz.set_shader_parameter("escala_x", velo.size.x / 3060.0)
	velo.material = _luz
	add_child(velo)


## En los mundos que bajan mucho, el monte baja con la cámara: si no, su suelo taparía la pantalla.
func seguir(cam: Camera2D) -> void:
	if cam:
		var v := (get_parent() as Parallax2D).scroll_scale.y
		position.y = maxf(0.0, cam.get_screen_center_position().y - BAJO) * v - Camara.SUBIDA * (1.0 - v)


func _altura(x: float) -> float:
	return _base + 18 * sin(x * 0.009) + 7 * cos(x * 0.023) + 800 * smoothstep(_ancho, _ancho + 490, x)


func _pieza(tipo: String, id: int, x: float, alto: float, arbol: bool) -> void:
	var ruta := _carpeta.path_join("%s_%02d.png" % [tipo, id])
	var s := Silueta.crear(ruta, alto, Color.BLACK, 0.0 if arbol else 1.3, 3.0 if arbol else 5.0, x)
	var pie := alto * (0.08 if arbol else 0.32)
	var y := maxf(_altura(x), maxf(_altura(x - pie), _altura(x + pie)))
	s.position = Vector2(x, y + alto * (0.17 if arbol else 0.14))
	s.offset = -s.texture.get_size() * Vector2(0.5, 1)
	s.flip_h = sin(x) < 0
	var m: ShaderMaterial = s.material
	m.set_shader_parameter("arbol", arbol)
	m.set_shader_parameter("sellar_tronco", arbol)
	m.set_shader_parameter("copa", 0.37 if arbol else 1.0)
	_materiales.append(m)
	add_child(s)


func pintar(paleta: Dictionary, hora: float) -> void:
	if absf(hora - _ultima_hora) < 0.001:
		return
	_ultima_hora = hora
	var tono: Color = paleta["base"].darkened(0.39)
	_suelo.color = tono
	for m in _materiales:
		m.set_shader_parameter("color", tono)
	_luz.set_shader_parameter("sol", 1.0 - smoothstep(0.0, 0.56, hora))
