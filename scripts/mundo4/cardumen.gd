class_name Cardumen
extends Node2D
## Peces que nadan siempre juntos. Los mansos cruzan de un lado al otro. Las pirañas al principio
## no hacen caso; después se arriman despacito al niño y al final vienen rápido: llegan justo
## cuando él alcanza la orilla. Quietas y juntas, dando vueltas, se ven como una nube.

const CERCA := 30.0           # px: una piraña lo muerde
const MUERDEN := 0.45         # s con varias encima

var nino: Nino
var fiero := false
var _zona := Rect2()
var _peces: Array = []        # {a, fase, radio, ritmo, v}
var _centro := Vector2.ZERO
var _rumbo := 1.0
var _vel := 60.0
var _t := 0.0
var _muerden := 0.0
var _inicio := Vector2.ZERO


func iniciar(especie: String, cuantos: int, zona: Rect2, centro: Vector2, n: Nino, es_fiero := false, tam := 1.0) -> void:
	nino = n
	fiero = es_fiero
	_zona = zona
	_centro = centro
	_inicio = centro
	z_index = 5
	_rumbo = 1.0 if randf() < 0.5 else -1.0
	for i in cuantos:
		var a := Animado.new()
		a.cargar("res://animales/" + especie)
		a.tam = tam * randf_range(0.82, 1.15)
		a.mirando = _rumbo
		a.poner("nadar", -1, randf_range(0.9, 1.4))
		a.frame = randi() % maxi(1, a.cantidad("nadar"))
		add_child(a)
		var f := {"a": a, "fase": randf() * TAU, "radio": Vector2(randf_range(20.0, 130.0), randf_range(8.0, 62.0)), "ritmo": randf_range(0.5, 0.95), "v": Vector2.ZERO}
		a.position = centro + _lugar(f)
		_peces.append(f)


func reiniciar() -> void:
	_centro = _inicio
	_muerden = 0.0
	for f in _peces:
		f.a.position = _centro + _lugar(f)
		f.v = Vector2.ZERO


func _lugar(f: Dictionary) -> Vector2:
	var k: float = f.fase + _t * f.ritmo
	return Vector2(cos(k) * f.radio.x, sin(k * 1.3) * f.radio.y)


## ganas: 0 no le hacen caso, 0..1 se arriman despacio, más de 1 vienen con todo (px/s = 260 * ganas).
func mover(delta: float, ganas: float) -> void:
	_t += delta
	var apretar := 1.0
	if fiero and ganas > 0.0 and nino.activo and nino.nado.activo:
		var meta := nino.nado.cuerpo()
		var vel := 70.0 if ganas <= 1.0 else 275.0 * ganas
		_centro = _centro.move_toward(meta, vel * delta)
		apretar = 0.8 if ganas <= 1.0 else 0.38
	else:
		_centro.x += _rumbo * _vel * delta
		if _centro.x > _zona.end.x - 160.0:
			_rumbo = -1.0
		elif _centro.x < _zona.position.x + 160.0:
			_rumbo = 1.0
	var encima := 0
	for f in _peces:
		var a: Animado = f.a
		var quiere: Vector2 = (_centro + _lugar(f) * apretar - a.position) * 2.6
		f.v = (f.v as Vector2).lerp(quiere.limit_length(330.0), minf(1.0, delta * 3.0))
		a.position += f.v * delta
		a.position.y = clampf(a.position.y, _zona.position.y - (32.0 if fiero else 0.0), _zona.end.y)   # las pirañas suben hasta el que flota
		var rumbo: float = f.v.x if absf(f.v.x) > 26.0 else (_rumbo if ganas <= 0.0 else 0.0)
		if rumbo != 0.0 and absf(rumbo) > 0.5:
			a.mirando = signf(rumbo)
		var muerde := fiero and nino.nado.activo and a.position.distance_to(nino.nado.cuerpo()) < CERCA
		encima += 1 if muerde else 0
		a.poner("morder" if muerde and a.tiene("morder") else "nadar", -1, clampf((f.v as Vector2).length() / 120.0, 0.8, 2.4))
		a.rotation = clampf(f.v.y / 260.0, -0.5, 0.5) * a.mirando
	_muerden = _muerden + delta if encima >= 3 else maxf(0.0, _muerden - delta * 0.5)
	if _muerden > MUERDEN and nino.activo:
		nino.morir()
