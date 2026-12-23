class_name FaunaFondo
extends Node2D
## Una acción de fondo por vez. No consulta ni altera al niño.
## Nada aparece ni desaparece a la vista (Oscar): los que corren o vuelan entran desde afuera de la pantalla y salen por el
## otro lado; los monos ya están sentados en su rama cuando el árbol entra en pantalla, y siguen ahí cuando sale.

const AFUERA := 130.0          # px más allá del borde
const SE_RINDE := 25.0         # s sin llegar a verse (el niño cambió de rumbo): se deja para otra vez
const AGUARA := {"trota": 205.0, "mira": 1.9, "salta": 0.6}

var _plano: Orilla
var _tipo: String
var _grupo: Array[Animado] = []
var _t := 0.0
var _origen := 0.0
var _rumbo := 1.0
var _velocidad := 0.0
var _rama := PackedVector2Array()
var _sono := false
var _visto := false
var _hace := -1.0              # monos: s de su número (-1: sentado, esperando)
var _pausa := 0.0
var _parada := 0.0             # aguará: cuánto camina hasta pararse a mirar


## Devuelve false si ahora no hay cómo (monos: ningún árbol por entrar en pantalla).
func iniciar(tipo: String, plano: Orilla, rumbo: float) -> bool:
	_plano = plano
	_tipo = tipo
	_rumbo = rumbo
	match tipo:
		"caraya", "capuchino":
			if not _en_rama():
				return false
		"garza", "buho":
			_velocidad = 285.0 if tipo == "garza" else 320.0
			for i in (3 if tipo == "garza" else 1):
				_crear(tipo, "volar", 0.32 if tipo == "garza" else 0.34)
		"pecari":
			_velocidad = 144.0
			for i in 4:
				_crear(tipo, "correr", 0.23 + 0.02 * (i % 3))
		"tapir":
			_velocidad = 185.0
			_crear(tipo, "correr", 0.34)
		"aguara_guasu":
			_velocidad = AGUARA["trota"]
			_crear(tipo, "huir", 0.32)
	if _rama.is_empty():
		if _rumbo * plano.corre > _velocidad - 60.0:      # el niño va para el mismo lado, casi igual de rápido: que vengan de frente
			_rumbo = -_rumbo
			for a in _grupo:
				a.mirando = _rumbo
		_origen = plano.centro - _rumbo * (Vista.medio(self) + AFUERA)
		_parada = Vista.medio(self) * randf_range(0.7, 1.0) + AFUERA + _rumbo * plano.corre * 6.0
		if not tipo in ["garza", "buho"]:
			_plano.move_child(self, _plano.primer_matorral)   # detrás de los matorrales de su base: tapan las patas
	_process(0.0)
	return true


func _crear(especie: String, accion: String, tam: float) -> void:
	var a := Animado.new()
	a.cargar("res://animales/" + especie, _plano.tono, 1.1)
	a.tam = tam
	a.mirando = _rumbo
	add_child(a)
	a.poner(accion)
	a.frame = (_grupo.size() * 2) % a.cantidad(accion)
	_grupo.append(a)


## Se sienta en la rama de un árbol que todavía no se ve, para el lado hacia donde va el niño.
func _en_rama() -> bool:
	if absf(_plano.corre) < 15.0:
		return false
	var lado := signf(_plano.corre)
	var borde := _plano.centro + lado * (Vista.medio(self) + 330.0)
	var arbol: Sprite2D
	for s in _plano.posaderos:
		var falta := (s.position.x - borde) * lado
		if s.visible and falta > 0.0 and falta < 1500.0 and (not arbol or falta < (arbol.position.x - borde) * lado):
			arbol = s
	if not arbol:
		return false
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
	return true


## Sentado hasta que se lo ve bien; ahí salta a la punta de la rama, aúlla (el carayá) y vuelve a su lugar.
func _mono(a: Animado, delta: float) -> void:
	_pausa -= delta
	if _hace < 0.0 and _pausa <= 0.0 and absf(_rama[0].x - _plano.centro) < Vista.medio(self) * 0.6:
		_hace = 0.0
		_sono = false
	var duracion := 4.6 if _tipo == "caraya" else 2.4
	var u := 0.0
	var vuelta := _hace > duracion
	if _hace >= 0.0:
		_hace += delta
		u = clampf((_hace - duracion if vuelta else _hace) / 0.68, 0.0, 1.0)
		a.mirando = -_rumbo if vuelta else _rumbo
		if u < 1.0:
			a.poner("saltar")
		elif not vuelta and _tipo == "caraya":
			a.poner("aullar")
			if not _sono:
				Ambiente.tocar(self, "caraya_aullido", -23.0)
				_sono = true
		else:
			a.poner("sentado")
	var f := 1.0 - u if vuelta else u
	a.position = _rama[-1].lerp(_rama[0], f)
	a.position.y -= sin(PI * u) * 95.0 * a.tam + a.pies_en(a.animation, a.frame)
	if vuelta and u >= 1.0:
		_hace = -1.0
		_pausa = randf_range(7.0, 13.0)


## Trota, se para a mirar, pega un salto y sigue. Devuelve cuánto avanzó.
func _aguara(a: Animado) -> float:
	var llega := _parada / _velocidad
	var t := _t - llega
	if t < 0.0:
		return _t * _velocidad
	if t < AGUARA["mira"]:
		a.poner("caminar", 0, 0.0)
		return _parada
	a.poner("huir")
	return _parada + (t - AGUARA["mira"]) * _velocidad * 1.25


func _process(delta: float) -> void:
	_t += delta
	if _grupo.is_empty():
		queue_free()
		return
	var vuelo := _tipo in ["buho", "garza"]
	var afuera := true
	for i in _grupo.size():
		var a := _grupo[i]
		a.pintar(_plano.tono)
		if not _rama.is_empty():
			_mono(a, delta)
		else:
			var avance := _aguara(a) if _tipo == "aguara_guasu" else _t * _velocidad
			a.position.x = _origen + _rumbo * (avance - i * (100 if vuelo else 48))
			if vuelo:
				a.position.y = -220.0 + 34 * sin(_t * 0.9 + i * 0.5) - absf(i - 1) * 48
			else:
				a.position.y = a.apoyo(_plano.altura, a.position.x) - a.pies_en(a.animation, a.frame)
				_plano.rozar(a.position.x, _rumbo)
			if _tipo == "aguara_guasu":
				var s := (_t - _parada / _velocidad - AGUARA["mira"]) / AGUARA["salta"] as float
				a.position.y -= sin(clampf(s, 0.0, 1.0) * PI) * 26.0
			if _tipo == "pecari" and not _sono and absf(a.position.x - _plano.centro) < 540:
				Ambiente.tocar(self, "pecari_grunido_1", -23.0)
				_sono = true
		afuera = afuera and Vista.fuera(_plano, a.position.x, AFUERA - 10.0)
	_visto = _visto or not afuera
	if afuera and (_visto or _t > SE_RINDE):
		queue_free()
