class_name Chorro
extends Node2D
## Un chorro fino de agua que cae del labio de una roca (Mundo 3: el primer alero de la
## cornisa). Se pasa por debajo sí o sí: la leña encendida que lo cruza se apaga al instante
## y queda humeando (también la que se tira por el aire: se moja y se apaga al caer).
## Así nadie llega con fuego a los ka'i: hay que descubrir las piedras.
## cfg: {tipo: "chorro", x, y (de dónde cae), ancho}

const GOTAS := 14

var nino: Nino
var _arriba := 0.0
var _abajo := 0.0
var _ancho := 30.0
var _t := 0.0
var _salpica := 0.0
var _gotas: Array[Vector2] = []      # (x relativa, avance 0..1)


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	z_index = 7                       # delante del niño: el agua le cae encima
	_ancho = float(cfg.get("ancho", 30.0))
	_arriba = float(cfg.get("y", 0.0))
	position = Vector2(float(cfg["x"]), _arriba)
	var piso := terreno.altura_en(position.x, _arriba + 10.0)
	_abajo = (piso if not is_nan(piso) else _arriba + 300.0) - _arriba
	for i in GOTAS:
		_gotas.append(Vector2(randf_range(-0.5, 0.5) * _ancho, randf()))
	var son := AudioStreamPlayer2D.new()
	son.stream = load("res://sonidos/lluvia.ogg")
	son.volume_db = -10.0
	son.pitch_scale = 1.4
	son.max_distance = 900.0
	son.autoplay = true
	son.finished.connect(son.play)
	add_child(son)


func _process(delta: float) -> void:
	_t += delta
	for i in _gotas.size():
		_gotas[i].y += delta * randf_range(1.6, 2.2)
		if _gotas[i].y > 1.0:
			_gotas[i] = Vector2(randf_range(-0.5, 0.5) * _ancho, 0.0)
	_salpica -= delta
	if _salpica <= 0.0:
		_salpica = randf_range(0.12, 0.3)
		var fx: Efectos = get_tree().get_first_node_in_group("efectos")
		if fx:
			fx.gotas(global_position + Vector2(0, _abajo - 4.0), 1, 0.35)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	var lena := nino.lena
	if lena == null or not lena.encendida():
		return
	var p := lena.llama() - global_position
	if absf(p.x) < _ancho * 0.5 + 12.0 and p.y > -10.0 and p.y < _abajo:
		lena.mojar(1.0)


## Tres hilos de agua que tiemblan un poco y gotas que bajan por ellos; abajo, el charquito.
func _draw() -> void:
	var col := Color(0.62, 0.7, 0.8, 0.32)
	for k in 3:
		var pts := PackedVector2Array()
		var dx := (float(k) - 1.0) * _ancho * 0.28
		var n := 12
		for j in n + 1:
			var y := _abajo * float(j) / n
			pts.append(Vector2(dx + sin(y * 0.05 + _t * 9.0 + k * 2.1) * 2.0 * (float(j) / n), y))
		draw_polyline(pts, col, 2.0 - k * 0.4 if k < 2 else 1.2, true)
	for g in _gotas:
		draw_line(Vector2(g.x, g.y * _abajo), Vector2(g.x, g.y * _abajo + 14.0), Color(0.75, 0.82, 0.9, 0.45), 1.5)
	draw_set_transform(Vector2(0, _abajo - 2.0), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, _ancho * 0.9, Color(0.6, 0.68, 0.78, 0.18))
