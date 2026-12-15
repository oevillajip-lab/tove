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

var _relleno: Polygon2D
var _mat_matas: ShaderMaterial
var _mat_pasto: Array[ShaderMaterial] = []


## cfg: {y, ondulacion, matas: {carpetas, sin, separacion, alto}, pasto: [altos]}
## pasto_cfg: la tira de pasto del camino ({archivo}).
func armar(cfg: Dictionary, ancho: float, pasto_cfg: Dictionary) -> void:
	y_base = float(cfg.get("y", y_base))
	ondulacion = float(cfg.get("ondulacion", ondulacion))
	_mat_matas = ShaderMaterial.new()
	_mat_matas.shader = SHADER_SILUETA
	_mat_matas.set_shader_parameter("desenfoque", 1.5)
	_mat_matas.set_shader_parameter("viento", 8.0)           # las matas lejanas también se mecen
	_mat_matas.set_shader_parameter("ondas_x", 1.0)
	_matas(cfg.get("matas", {}), ancho)
	animales = Node2D.new()
	add_child(animales)
	var borde := PackedVector2Array()
	var x := -400.0
	while x <= ancho + 400.0:
		borde.append(Vector2(x, altura_en(x)))
		x += 40.0
	var forma := borde.duplicate()
	forma.append_array([Vector2(ancho + 400.0, 1600), Vector2(-400.0, 1600)])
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


## Matas de 1 a 4 plantas, de tamaños distintos y espejadas al azar (semilla fija).
func _matas(cfg: Dictionary, ancho: float) -> void:
	var piezas := PackedStringArray()
	for carpeta in cfg.get("carpetas", ["res://vegetacion/plantas"]):
		for f in Carga.archivos(carpeta, ".png"):
			if not cfg.get("sin", []).any(func(n): return n in f.get_file()):
				piezas.append(f)
	if piezas.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("semilla", 7))
	var sep: Array = cfg.get("separacion", [40, 140])
	var alto: Array = cfg.get("alto", [36, 190])
	var x := -300.0
	while x < ancho + 300.0:
		for k in rng.randi_range(1, 4):
			var s := Sprite2D.new()
			s.texture = Carga.textura(piezas[rng.randi() % piezas.size()])
			var h := rng.randf_range(float(alto[0]), lerpf(float(alto[0]), float(alto[1]), 0.45))
			if rng.randf() < 0.4:
				h = rng.randf_range(lerpf(float(alto[0]), float(alto[1]), 0.45), float(alto[1]))
			s.scale = Vector2.ONE * h / s.texture.get_height()
			s.flip_h = rng.randf() < 0.5
			s.centered = false
			s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
			var px := x + rng.randf_range(-50, 50)
			var w := s.texture.get_width() * s.scale.x * 0.4
			var y := maxf(altura_en(px), maxf(altura_en(px - w), altura_en(px + w)))   # lo más bajo: no flota
			s.position = Vector2(px, y + 10.0 + h * 0.08)
			s.material = _mat_matas
			add_child(s)
		x += rng.randf_range(float(sep[0]), float(sep[1]))


## Un solo color para todo: suelo, matas, pasto y animales lejanos.
func pintar(c: Color) -> void:
	color = c
	if _relleno:
		_relleno.color = c
	_mat_matas.set_shader_parameter("color", c)
	for m in _mat_pasto:
		m.set_shader_parameter("color", c)
	for a in animales.get_children() if animales else []:
		if a is Animal:
			a.animado.pintar(c)


## Altura del suelo lejano en x (coordenadas de la capa).
func altura_en(x: float) -> float:
	return y_base + ondulacion * (sin(x * 0.0021 + 1.0) + 0.5 * sin(x * 0.0057 + 2.3) + 0.25 * sin(x * 0.013))
