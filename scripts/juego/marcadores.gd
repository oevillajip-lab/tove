class_name Marcadores
extends Node2D
## TEMPORAL, para encontrar problemas: carteles en el mundo cada TRAMO px (A = mundo 1,
## B = mundo 2, C = mundo 3...; el número es el tramo dentro de ese mundo: A1, A2, B1...)
## y arriba a la izquierda de la pantalla el tramo donde está el niño, con su x dentro del
## mundo. Se sacan poniendo ACTIVOS en false (Juego no los crea).

const ACTIVOS := true
const VERSION := "local"        # la compilación pone acá el número de prueba: se ve qué versión está abierta
const TRAMO := 1000.0
const HONDO := 12000.0          # hasta dónde busca pisos: la grieta del mundo 5 baja hasta casi 11000

var nino: Nino
var _inicios: Array[float] = []
var _hud: Label


func armar(escena: Escena, n: Nino) -> void:
	nino = n
	_inicios = escena.inicios
	z_as_relative = false
	z_index = 50
	for m in _inicios.size():
		var desde := _inicios[m]
		var hasta := _inicios[m + 1] if m + 1 < _inicios.size() else escena.largo
		var k := 0
		var x := desde
		while x < hasta:
			for dx in range(40, 960, 60):            # si justo ahí hay un pozo, en el primer suelo que siga: ningún tramo sin cartel
				var pisos := _pisos(escena.terreno, x + dx)
				if pisos.is_empty() and dx == 940:      # es todo agua: flota en la superficie
					var agua := escena.agua_en(x + 500.0)
					pisos.assign([agua.superficie] if agua else [])
				for y in pisos:
					_cartel(Vector2(x + dx, y), _nombre(m, k))
				if not pisos.is_empty():
					break
			k += 1
			x += TRAMO
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	_hud = Label.new()
	_hud.position = Vector2(14, 8)
	_hud.add_theme_font_size_override("font_size", 34)
	_hud.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 6)
	capa.add_child(_hud)


static func _nombre(mundo: int, tramo: int) -> String:
	return "%s%d" % [char(65 + mundo), tramo + 1]


## Todos los pisos que hay en esa x (en los mundos que suben hay varios, uno arriba de otro).
func _pisos(t: Terreno, x: float) -> Array[float]:
	var res: Array[float] = []
	var desde := -6000.0
	while desde < HONDO:
		var y := t.altura_en(x, desde)
		if is_nan(y) or y > HONDO:
			break
		if not _adentro(t, Vector2(x, y - 12.0)):   # un piso de verdad: arriba hay aire
			res.append(y)
		desde = y + 160.0           # sigue buscando debajo de este piso
	return res


func _adentro(t: Terreno, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	for r in t.get_world_2d().direct_space_state.intersect_point(q, 4):
		if r.collider is StaticBody2D:
			return true
	return false


func _cartel(donde: Vector2, texto: String) -> void:
	var palo := Line2D.new()
	palo.points = PackedVector2Array([donde, donde + Vector2(0, -150)])
	palo.width = 3.0
	palo.default_color = Color(1, 0.85, 0.3, 0.8)
	add_child(palo)
	var l := Label.new()
	l.text = texto
	l.position = donde + Vector2(6, -190)
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)


func _process(_delta: float) -> void:
	if nino == null:
		return
	var x := nino.global_position.x
	var m := 0
	while m + 1 < _inicios.size() and x >= _inicios[m + 1]:
		m += 1
	var local := x - _inicios[m]
	_hud.text = "Prueba %s   %s   x %d   y %d" % [VERSION, _nombre(m, int(local / TRAMO)), int(local), int(nino.global_position.y)]
