class_name BaseLejana
extends Node2D
## Base 2: el suelo lejano bajo la capa de árboles. Lomas suaves, matas que se
## arman solas (nunca el mismo patrón), animales que caminan entre ellas y pasto
## cruzado encima. Todo de un solo color, el de la hora. Vive dentro de la capa
## de paralaje de los árboles, así se mueve con ellos.

const SHADER_SILUETA := preload("res://shaders/silueta.gdshader")

var y_base := 745.0
var ondulacion := 14.0
var color := Color("#5b5750")
var animales: Node2D          # acá se agregan los animales lejanos (detrás del pasto)

var ancho := 0.0
var seco := ShaderMaterial.new()   # troncos caídos: no se mecen (FondoTalado)
var _relleno: Polygon2D
var _mat_matas: ShaderMaterial
var _mat_pasto: Array[ShaderMaterial] = []


## cfg: {y, ondulacion, matas: {carpetas, sin, separacion, alto}, pasto: [altos]}
## pasto_cfg: la tira de pasto del camino ({archivo}).
func armar(cfg: Dictionary, hasta: float, pasto_cfg: Dictionary) -> void:
	ancho = hasta
	seco.shader = SHADER_SILUETA
	seco.set_shader_parameter("desenfoque", 1.5)
	y_base = float(cfg.get("y", y_base))
	ondulacion = float(cfg.get("ondulacion", ondulacion))
	_mat_matas = ShaderMaterial.new()
	_mat_matas.shader = SHADER_SILUETA
	_mat_matas.set_shader_parameter("desenfoque", 1.5)
	_mat_matas.set_shader_parameter("viento", 8.0)           # las matas lejanas también se mecen
	_mat_matas.set_shader_parameter("ondas_x", 1.0)
	Matas.sembrar(self, cfg.get("matas", {}), -2300.0, ancho + 300.0, altura_en, _mat_matas)
	animales = Node2D.new()
	add_child(animales)
	var borde := PackedVector2Array()
	var x := -2400.0
	while x <= ancho + 400.0:
		borde.append(Vector2(x, altura_en(x)))
		x += 40.0
	var forma := borde.duplicate()
	forma.append_array([Vector2(ancho + 400.0, 1600), Vector2(-2400.0, 1600)])
	_relleno = Polygon2D.new()
	_relleno.polygon = forma
	add_child(_relleno)
	var i := 0
	for alto in cfg.get("pasto", [128, 96, 72]):   # tiras cruzadas: el borde nunca queda liso
		var tramo := PackedVector2Array()
		for p in borde.slice(i * 9):   # cada tira empieza en otro lugar: los manojos no coinciden
			tramo.append(p + Vector2(0, 10.0 * sin(p.x * 0.0065 + i * 2.1) + 6.0 * sin(p.x * 0.02 + i)))
		var c := pasto_cfg.duplicate()
		c["alto"] = alto
		var l := Pasto.linea(tramo, c, color, 4.0)
		if l:
			add_child(l)
			_mat_pasto.append(l.material)
		i += 1
	pintar(color)


## Un solo color para todo: suelo, matas, pasto y animales lejanos.
func pintar(c: Color) -> void:
	color = c
	if _relleno:
		_relleno.color = c
	_mat_matas.set_shader_parameter("color", c)
	seco.set_shader_parameter("color", c)
	for m in _mat_pasto:
		m.set_shader_parameter("color", c)
	for a in animales.get_children() if animales else []:
		if a is Animal:
			a.animado.pintar(c)


## Altura del suelo lejano en x (coordenadas de la capa).
func altura_en(x: float) -> float:
	return y_base + ondulacion * (sin(x * 0.0021 + 1.0) + 0.5 * sin(x * 0.0057 + 2.3) + 0.25 * sin(x * 0.013))
