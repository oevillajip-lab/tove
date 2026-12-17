extends Node2D
## Prueba de la fogata (abrir herramientas/prueba_fogata.tscn y F6).
## Izquierda: siesta; derecha: noche. Abajo a la derecha, una leña encendida que se mueve.
## Teclas: R = ráfaga de viento, E = apagar/prender, A = avivar.

var _fogatas: Array[Fogata] = []
var _lena: Node2D
var _t := 0.0
var _rafaga := -1.0


func _ready() -> void:
	_fondo(Rect2(0, 0, 960, 1080), Color("#f1e2b8"), Color("#b09d78"))
	_fondo(Rect2(960, 0, 960, 1080), Color("#30405c"), Color("#182236"))
	var suelo := Polygon2D.new()
	suelo.color = Color.BLACK
	suelo.polygon = PackedVector2Array([Vector2(0, 840), Vector2(1920, 840), Vector2(1920, 1080), Vector2(0, 1080)])
	add_child(suelo)
	var v := Viento.new()
	v.process_priority = -2   # primero el viento, después la ráfaga de prueba, después los fuegos
	add_child(v)
	process_priority = -1
	for x in [480.0, 1440.0]:
		var f := Fogata.new()
		f.position = Vector2(x, 842)
		add_child(f)
		_fogatas.append(f)
	# La leña encendida en la mano: un palito con un Fuego chico en la punta.
	_lena = Node2D.new()
	var palo := Polygon2D.new()
	palo.color = Color.BLACK
	palo.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, -70), Vector2(-3, -70)])
	_lena.add_child(palo)
	var llama := Fuego.new()
	llama.alto = 38.0
	llama.con_humo = false
	llama.radio_luz = 0.0
	llama.position = Vector2(0, -68)
	_lena.add_child(llama)
	add_child(_lena)
	var cam := Camera2D.new()
	cam.position = Vector2(960, 540)
	add_child(cam)


func _fondo(r: Rect2, arriba: Color, abajo: Color) -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	p.vertex_colors = PackedColorArray([arriba, arriba, abajo, abajo])
	add_child(p)


func _process(delta: float) -> void:
	_t += delta
	if _t - delta < 2.0 and _t >= 2.0 and "--rafaga" in OS.get_cmdline_user_args():
		_rafaga = 0.0    # para probar sin teclado: godot ... -- --rafaga
	_lena.position = Vector2(1650 + sin(_t * 0.9) * 140.0, 800 + sin(_t * 1.8) * 12.0)
	_lena.rotation = sin(_t * 0.9 + 1.5) * 0.25
	if _rafaga >= 0.0:   # ráfaga de prueba: pisa el viento de verdad por 4 segundos
		_rafaga += delta
		var r := 0.55 * smoothstep(0.0, 0.8, _rafaga) * (1.0 - smoothstep(2.0, 4.0, _rafaga))
		Viento.ahora = maxf(Viento.ahora, r)
		if _rafaga > 4.0:
			_rafaga = -1.0


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.keycode:
		KEY_R:
			_rafaga = 0.0
		KEY_E:
			for f in _fogatas:
				f.encender(not f.encendida)
		KEY_A:
			for f in _fogatas:
				f.avivar()
