class_name FaunaFondo
extends Node2D
## Una acción de fondo por vez. No consulta ni altera al niño.

var _plano: Orilla
var _tipo: String
var _grupo: Array[Animado] = []
var _t := 0.0
var _origen := 0.0
var _rumbo := 1.0
var _velocidad := 0.0
var _rama := PackedVector2Array()
var _sono := false


func iniciar(tipo: String, plano: Orilla, rumbo: float) -> void:
	_plano = plano
	_tipo = tipo
	_rumbo = rumbo
	_origen = plano.centro - rumbo * 1800.0
	match tipo:
		"caraya", "capuchino":
			_en_rama()
		"garza", "buho":
			_velocidad = 285.0 if tipo == "garza" else 320.0
			for i in (3 if tipo == "garza" else 1):
				_crear(tipo, "volar", 0.32 if tipo == "garza" else 0.34)
		"pecari":
			_velocidad = 144.0
			for i in 4:
				_crear(tipo, "correr", 0.23 + 0.02 * (i % 3))
			_plano.move_child(self, _plano.primer_matorral)   # detrás de los matorrales de su base: tapan las patas
		"tapir":
			_velocidad = 185.0
			_crear(tipo, "correr", 0.34)
			_plano.move_child(self, _plano.primer_matorral)
		"aguara_guasu":
			_crear(tipo, "caminar", 0.32)
			_velocidad = 100.0 * _grupo[0].tam * 1.5
			_origen = plano.centro - rumbo * 355.0
			_plano.move_child(self, _plano.primer_matorral)
	_process(0.0)


func _crear(especie: String, accion: String, tam: float) -> void:
	var a := Animado.new()
	a.cargar("res://animales/" + especie, _plano.tono, 1.1)
	a.tam = tam
	a.mirando = _rumbo
	add_child(a)
	a.poner(accion)
	a.frame = (_grupo.size() * 2) % a.cantidad(accion)
	_grupo.append(a)


func _en_rama() -> void:
	var arbol: Sprite2D
	for s in _plano.posaderos:
		if not arbol or absf(s.position.x - _plano.centro) < absf(arbol.position.x - _plano.centro):
			arbol = s
	if not arbol:
		return
	var ramas: Array = Carga.json(arbol.texture.resource_path.get_basename() + ".json")["ramas"]
	var puntos: Array = []
	var mejor := 0.0
	for rama in ramas:
		var ancho := absf(rama[-1][0] - rama[0][0])
		if ancho > mejor:
			puntos = rama
			mejor = ancho
	for p in puntos:
		var x: float = arbol.texture.get_width() - p[0] if arbol.flip_h else p[0]
		_rama.append(arbol.transform * (Vector2(x, p[1]) + arbol.offset))
	if absf(_rama[0].x - arbol.position.x) < absf(_rama[-1].x - arbol.position.x):
		_rama.reverse()
	_rumbo = signf(_rama[0].x - _rama[-1].x)
	var alto := arbol.texture.get_height() * arbol.scale.y
	_crear("mono" if _tipo == "caraya" else "mono_capuchino", "sentado", alto / 1800.0)


func _mono(a: Animado) -> void:
	var duracion := 4.6 if _tipo == "caraya" else 2.4
	var vuelta := _t > duracion
	var u := clampf((_t - duracion if vuelta else _t) / 0.68, 0, 1)
	a.mirando = -_rumbo if vuelta else _rumbo
	if u < 1:
		a.poner("saltar")
	elif not vuelta and _tipo == "caraya":
		a.poner("aullar")
		if not _sono:
			Ambiente.tocar(self, "caraya_aullido", -23.0)
			_sono = true
	else:
		a.poner("sentado")
	var origen := _rama[-1]
	var destino := _rama[0]
	a.position = origen.lerp(destino, 1.0 - u if vuelta else u)
	a.position.y -= sin(PI * u) * 95.0 * a.tam + a.pies_en(a.animation, a.frame)
	a.modulate.a = smoothstep(0, 0.2, _t) * (1.0 - smoothstep(duracion + 0.5, duracion + 0.68, _t))
	if _t > duracion + 0.7:
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	if _grupo.is_empty():
		queue_free()
		return
	var vuelo := _tipo in ["buho", "garza"]
	var avance := _t * _velocidad
	if _tipo == "aguara_guasu":
		avance -= clampf(_t - 6.8, 0, 1.7) * _velocidad
	var ultimo := 0.0
	for i in _grupo.size():
		var a := _grupo[i]
		a.pintar(_plano.tono)
		if not _rama.is_empty():
			_mono(a)
			return
		a.position.x = _origen + _rumbo * (avance - i * (100 if vuelo else 48))
		ultimo = (a.position.x - _plano.centro) * _rumbo
		if _tipo == "aguara_guasu":
			# El cuadro depende del camino recorrido. En la pausa se detienen ambos.
			var ciclo := 100.0 * a.tam / a.fps("caminar")
			a.poner("caminar", int(avance / ciclo) % a.cantidad("caminar"))
			a.modulate.a = smoothstep(0, 1.2, _t) * (1 - smoothstep(15, 16.5, _t))
			if _t >= 16.5:
				queue_free()
		if vuelo:
			a.position.y = -220.0 + 34 * sin(_t * 0.9 + i * 0.5) - absf(i - 1) * 48
		else:
			a.position.y = a.apoyo(_plano.altura, a.position.x) - a.pies_en(a.animation, a.frame)
			_plano.rozar(a.position.x, _rumbo)
		if _tipo == "pecari" and not _sono and absf(ultimo) < 540:
			Ambiente.tocar(self, "pecari_grunido_1", -23.0)
			_sono = true
	if ultimo > 1900 or _t > 38:
		queue_free()
