class_name LluviaGotas
extends Node2D
## La lluvia del camino: gotas que caen inclinadas y terminan donde está el terreno (el
## suelo, una roca, el techo de una gruta), con una salpicadura chiquita. Nunca atraviesan
## nada. Sobre un pozo siguen hasta perderse en lo oscuro. Delante del niño y del pasto.

const CUANTAS := 170
const VELOCIDAD := 1250.0
const LARGO := 24.0
const SALPICA := 0.16           # s que dura una salpicadura

var fuerza := 0.0               # 0 nada, 1 lluvia fuerte (lo pone Lluvia)
var color := Color(0.78, 0.83, 0.93, 0.4)
var inclinacion := 0.16
var _gotas: PackedVector2Array = []
var _salpicas: Array = []       # [pos, t]
var _alturas := {}              # columna -> y del terreno (desde arriba de la vista)
var _terreno: Terreno
var _vista := Rect2()


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 12
	var esc: Escena = get_tree().get_first_node_in_group("escena")
	_terreno = esc.terreno if esc else null


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or _terreno == null:
		return
	var tam := get_viewport_rect().size / cam.zoom
	var vista := Rect2(cam.get_screen_center_position() - tam / 2.0, tam).grow(120.0)
	if absf(vista.position.y - _vista.position.y) > 150.0:
		_alturas.clear()             # cambió de piso: se vuelve a mirar dónde cae
	_vista = vista
	var activas := int(CUANTAS * fuerza)
	while _gotas.size() < activas:
		_gotas.append(Vector2(randf_range(vista.position.x, vista.end.x), randf_range(vista.position.y, vista.end.y)))
	if _gotas.size() > activas:
		_gotas.resize(activas)
	var paso := Vector2(inclinacion + Viento.ahora * 0.4, 1.0) * VELOCIDAD * delta
	for i in _gotas.size():
		var g := _gotas[i] + paso
		var suelo := _suelo(g.x)
		if g.y >= suelo or g.y > vista.end.y or g.x > vista.end.x:
			if g.y >= suelo and suelo < vista.end.y:
				_salpicas.append([Vector2(g.x, suelo), 0.0])
			g = Vector2(randf_range(vista.position.x - 200.0, vista.end.x), vista.position.y - randf_range(0.0, 200.0))
		_gotas[i] = g
	for s in _salpicas:
		s[1] += delta
	_salpicas = _salpicas.filter(func(s): return s[1] < SALPICA)
	queue_redraw()


## Dónde frena una gota en esa x: el primer terreno desde arriba de la vista (INF si es un pozo).
func _suelo(x: float) -> float:
	var col := int(x / 10.0)
	if not _alturas.has(col):
		var y := _terreno.altura_en(col * 10.0 + 5.0, _vista.position.y - 40.0)
		_alturas[col] = INF if is_nan(y) else y + 4.0
	return _alturas[col]


func _draw() -> void:
	var c := Color(color, color.a * fuerza)
	var dir := Vector2(inclinacion + Viento.ahora * 0.4, 1.0).normalized()
	for g in _gotas:
		draw_line(g - dir * LARGO, g, c, 1.4)
	for s in _salpicas:
		var f: float = s[1] / SALPICA
		var p: Vector2 = s[0]
		var a := Color(c, c.a * (1.0 - f))
		draw_line(p, p + Vector2(-5.0, -6.0) * (0.4 + f), a, 1.2)
		draw_line(p, p + Vector2(5.0, -7.0) * (0.4 + f), a, 1.2)
