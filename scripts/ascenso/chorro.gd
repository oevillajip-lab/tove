class_name Chorro
extends Node2D
## Una cascada pequeña: agua continua, como de un arroyito que cae por el labio de una roca (Mundo 3:
## el primer alero de la cornisa). Se pasa por debajo sí o sí: al niño no le hace nada (lo
## salpica), pero la leña encendida que lo cruza se apaga al instante, también la tirada por el aire.
## Así nadie llega con fuego a los ka'i: hay que descubrir las piedras.
## Abajo el agua se mete por la rendija del suelo ("rendija": px que se la ve bajar) y sigue
## hacia abajo, fuera de la escena.
## Nace de una naciente que brota de la roca arriba de una grieta entre dos peñascos (el primer
## punto del "cauce": borbotea), se junta en un charquito en la boca de la grieta ("charco": [dx, dy,
## ancho]), rebalsa y baja deslizándose por dentro de la grieta, de lado a lado ("cauce": [[dx, dy], ...],
## el último es [0, 0]: de ahí cae libre). Relativos a x, y.
## cfg: {tipo: "chorro", x, y (de dónde cae), ancho, rendija, charco, cauce}

const GOTAS := 26

var nino: Nino
var _arriba := 0.0
var _abajo := 0.0
var _rendija := 0.0
var _cauce := PackedVector2Array()
var _charco := Vector3.ZERO
var _ancho := 30.0
var _t := 0.0
var _salpica := 0.0
var _moja_nino := 0.0
var _gotas: Array[Vector2] = []      # (x relativa, avance 0..1)


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	z_index = 7                       # delante del niño: el agua le cae encima
	_ancho = float(cfg.get("ancho", 30.0))
	_rendija = float(cfg.get("rendija", 0.0))
	for p in cfg.get("cauce", []):
		_cauce.append(Vector2(float(p[0]), float(p[1])))
	var c: Array = cfg.get("charco", [])
	if c.size() == 3:
		_charco = Vector3(float(c[0]), float(c[1]), float(c[2]))
	_arriba = float(cfg.get("y", 0.0))
	position = Vector2(float(cfg["x"]), _arriba)
	var piso := INF                   # el piso a los costados (en el medio puede estar la rendija)
	for dx in [-_ancho * 0.5, _ancho * 0.5]:
		var y := terreno.altura_en(position.x + dx, _arriba + 10.0)
		if not is_nan(y):
			piso = minf(piso, y)
	piso = NAN if piso == INF else piso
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
		_gotas[i].y += delta * randf_range(2.6, 3.4)
		if _gotas[i].y > 1.0:
			_gotas[i] = Vector2(randf_range(-0.5, 0.5) * _ancho, 0.0)
	_salpica -= delta
	if _salpica <= 0.0:
		_salpica = randf_range(0.04, 0.1)
		var fx: Efectos = get_tree().get_first_node_in_group("efectos")
		if fx:
			fx.gotas(global_position + Vector2(randf_range(-0.4, 0.4) * _ancho, _abajo - 4.0), 1, 0.4)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_salpicar_nino(delta)
	var lena := nino.lena
	if lena == null or not lena.encendida():
		return
	var p := lena.llama() - global_position
	if absf(p.x) < _ancho * 0.5 + 12.0 and p.y > -10.0 and p.y < _abajo:
		lena.mojar(1.0)


## El charquito de arriba (una lente de agua quieta que brilla un poco) y el hilo que baja
## por la grieta, temblando, con destellos que corren hacia abajo.
func _dibujar_cauce() -> void:
	if _charco.z > 0.0:
		var lente := PackedVector2Array()
		for j in 17:
			var a := PI * j / 16.0
			lente.append(Vector2(_charco.x + cos(a) * _charco.z * 0.5, _charco.y + sin(a) * 13.0))
		draw_colored_polygon(lente, Color(0.6, 0.68, 0.8, 0.6))
		draw_line(Vector2(_charco.x - _charco.z * 0.45, _charco.y), Vector2(_charco.x + _charco.z * 0.45, _charco.y),
			Color(0.8, 0.86, 0.94, 0.5 + sin(_t * 2.0) * 0.1), 1.5)
	if _cauce.size() < 2:
		return
	var nace := _cauce[0]          # la naciente: el agua brota de la roca a borbotones
	for k in 4:
		var f := fmod(_t * 1.3 + k * 0.25, 1.0)
		draw_circle(nace + Vector2(-f * 20.0, -sin(f * PI) * 14.0 - 3.0), 3.0 * (1.0 - f * 0.5), Color(0.82, 0.88, 0.96, 0.6 * (1.0 - f)))
	draw_circle(nace, 6.0, Color(0.62, 0.7, 0.8, 0.5))
	var hilo := PackedVector2Array()
	for i in _cauce.size() - 1:
		for k in 6:
			var p := _cauce[i].lerp(_cauce[i + 1], k / 6.0)
			hilo.append(p + Vector2(sin(p.y * 0.08 + _t * 9.0) * 3.0 + sin(p.y * 0.021) * 6.0, 0.0))
	hilo.append(_cauce[_cauce.size() - 1])
	draw_polyline(hilo, Color(0.62, 0.7, 0.8, 0.5), 16.0, true)
	draw_polyline(hilo, Color(0.7, 0.78, 0.88, 0.45), 8.0, true)
	draw_polyline(hilo, Color(0.85, 0.9, 0.97, 0.55), 3.0, true)
	for g in _gotas:             # destellos que bajan por el cauce
		var f := fmod(g.y + _t * 0.4, 1.0) * (_cauce.size() - 1)
		var i := mini(int(f), _cauce.size() - 2)
		var p := _cauce[i].lerp(_cauce[i + 1], f - i)
		draw_circle(p, 1.6, Color(0.88, 0.92, 0.98, 0.6))


## Debajo del chorro, el agua le rebota en la cabeza y los hombros (solo salpica).
func _salpicar_nino(delta: float) -> void:
	var p := nino.global_position - global_position
	if absf(p.x) > _ancho * 0.5 + 14.0 or p.y < 0.0 or p.y > _abajo + 20.0:
		return
	_moja_nino -= delta
	if _moja_nino <= 0.0:
		_moja_nino = 0.06
		var fx: Efectos = get_tree().get_first_node_in_group("efectos")
		if fx:
			fx.gotas(nino.global_position + Vector2(randf_range(-12, 12), -135.0), 1, 0.45)


## Una cortina continua de agua (más ancha abajo, donde se abre), con hilos que bajan
## brillando y temblando; arriba asoma el agua del arroyito; abajo, la espuma del charquito.
func _draw() -> void:
	_dibujar_cauce()
	var cuerpo := PackedVector2Array()
	var n := 14
	for j in n + 1:              # borde izquierdo, de arriba abajo
		var f := float(j) / n
		var y := _abajo * f
		cuerpo.append(Vector2(-_ancho * (0.32 + f * 0.2) + sin(y * 0.04 + _t * 7.0) * 1.5, y))
	for j in range(n, -1, -1):   # borde derecho, de abajo arriba
		var f := float(j) / n
		var y := _abajo * f
		cuerpo.append(Vector2(_ancho * (0.32 + f * 0.2) + sin(y * 0.05 + _t * 8.0 + 1.3) * 1.5, y))
	draw_colored_polygon(cuerpo, Color(0.6, 0.68, 0.78, 0.3))
	for k in 5:                  # hilos dentro de la cortina
		var pts := PackedVector2Array()
		var dx := (float(k) - 2.0) * _ancho * 0.17
		for j in n + 1:
			var f := float(j) / n
			var y := _abajo * f
			pts.append(Vector2(dx * (1.0 + f * 0.5) + sin(y * 0.06 + _t * 10.0 + k * 1.9) * 1.6, y))
		draw_polyline(pts, Color(0.72, 0.8, 0.9, 0.3), 1.4, true)
	for g in _gotas:             # destellos que bajan rápido por el chorro
		var y := g.y * _abajo
		draw_line(Vector2(g.x * (1.0 + g.y * 0.5), y), Vector2(g.x * (1.0 + g.y * 0.5), y + 22.0), Color(0.85, 0.9, 0.97, 0.5), 1.5)
	if _rendija > 0.0:           # se cuela por la rendija (oscura, de bordes rotos) y baja temblando, fuera de la escena
		var grieta := PackedVector2Array()
		for j in 13:
			grieta.append(Vector2(-14.0 - sin(j * 2.3) * 3.0, _abajo + 6.0 + _rendija * j / 12.0))
		for j in range(12, -1, -1):
			grieta.append(Vector2(14.0 + sin(j * 1.7 + 1.0) * 3.0, _abajo + 6.0 + _rendija * j / 12.0))
		draw_colored_polygon(grieta, Color(0.02, 0.02, 0.03))
		var hilo := PackedVector2Array()
		for j in 17:
			var y := _abajo + _rendija * j / 16.0
			hilo.append(Vector2(sin(y * 0.07 + _t * 12.0) * 1.2, y))
		draw_polyline(hilo, Color(0.68, 0.76, 0.86, 0.45), 3.0, true)
		for g in _gotas:
			var y := _abajo + g.y * _rendija
			draw_line(Vector2(0, y), Vector2(0, y + 18.0), Color(0.85, 0.9, 0.97, 0.5), 1.5)
	draw_set_transform(Vector2(0, 2.0), 0.0, Vector2(1.0, 0.3))      # el agua que asoma del labio
	draw_circle(Vector2.ZERO, _ancho * 0.45, Color(0.6, 0.68, 0.78, 0.3))
	draw_set_transform(Vector2(0, _abajo - 2.0), 0.0, Vector2(1.0, 0.28))   # espuma abajo
	draw_circle(Vector2.ZERO, _ancho * 1.1, Color(0.7, 0.77, 0.86, 0.22))
