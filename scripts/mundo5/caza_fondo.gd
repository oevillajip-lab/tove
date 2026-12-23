class_name CazaFondo
extends Node2D
## En el fondo de la estampida: un Ao Ao alcanza a un venado que huye, le salta encima, lo tumba y se lo come. Después sigue
## camino. Pasa en un claro entre los troncos, donde se ve bien. Todo del color de su plano (Orilla) y apoyado en su suelo.

const VENADO := 510.0             # px/s a tamaño real
const SALTO := 0.55               # s
const COME := 7.0
const ENVION := 345.0            # lo que avanzan entre el salto y quedar tirados, a tamaño real

var _plano: Orilla
var _escala := 1.0
var _presa: Animado
var _ao: Animado
var _fase := "corre"              # corre, salta, come, sigue
var _t := 0.0
var _de := 0.0
var _vel := 0.0
var _desde := 0.0
var _salta_en := 0.0


func iniciar(plano: Orilla, escala: float) -> void:
	_plano = plano
	_escala = escala
	_vel = VENADO * escala
	_salta_en = _claro() - ENVION * escala
	var x := minf(plano.centro - Vista.medio(self) - 150.0, _salta_en - 600.0)
	_desde = x
	_presa = _crear("res://animales/venado", x, 1.0)
	_ao = _crear("res://mitos/ao_ao", x - 520.0 * escala, 1.05)
	_poner(1.0)


## El lugar más despejado de lo que se va a ver (el niño suele ir corriendo: un poco adelante).
func _claro() -> float:
	var tapan: Array[Vector2] = []
	for i in _plano.primer_matorral:
		var s := _plano.get_child(i) as Sprite2D
		if s and s.visible and s.texture.get_height() * s.scale.y > 50.0:
			var medio := s.texture.get_width() * s.scale.x * 0.5
			tapan.append(Vector2(s.position.x - medio, s.position.x + medio))
	var mejor := _plano.centro + 200.0
	var aire := -INF
	for k in range(-100, 520, 20):
		var x := _plano.centro + k
		var libre := INF
		for t in tapan:
			libre = minf(libre, maxf(t.x - x, x - t.y))
		if libre > aire:
			aire = libre
			mejor = x
	return mejor


func _crear(carpeta: String, x: float, tam: float) -> Animado:
	var a := Animado.new()
	a.cargar(carpeta, _plano.tono, 1.0)
	a.tam = tam * _escala
	add_child(a)
	a.poner("correr")
	a.position.x = x
	return a


func _pasar(f: String) -> void:
	_fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _fase:
		"corre":
			_presa.position.x += _vel * delta
			var f := clampf(inverse_lerp(_desde, _salta_en, _presa.position.x), 0.0, 1.0)
			_ao.position.x = _presa.position.x - lerpf(560.0, 235.0, f * f) * _escala      # le va ganando
			if f >= 1.0:
				_de = _ao.position.x
				_ao.poner("saltar", 0)
				_pasar("salta")
		"salta":
			var f := minf(1.0, _t / SALTO)
			_presa.position.x += _vel * 0.8 * delta
			_ao.position.x = lerpf(_de, _presa.position.x - 115.0 * _escala, f)
			_ao.poner("saltar", int(f * (_ao.cantidad("saltar") - 1)))
			if f >= 1.0:
				_presa.poner("morir")
				_ao.poner("devorar")
				Ambiente.tocar(self, "jaguar_rugido", -25.0, 0.7)
				_pasar("come")
		"come":                                   # los dos patinan un poco con el envión
			var v := _vel * 0.7 * maxf(0.0, 1.0 - _t / 0.7)
			_presa.position.x += v * delta
			_ao.position.x += v * delta
			if _t > COME:
				_pasar("sigue")
		"sigue":
			_ao.poner("correr")
			_ao.position.x += _vel * 0.75 * minf(1.0, _t) * delta
	_poner(minf(1.0, delta * 16.0))
	if minf(absf(_presa.position.x - _plano.centro), absf(_ao.position.x - _plano.centro)) > Vista.medio(self) + 250.0:
		queue_free()


func _poner(k: float) -> void:
	for a: Animado in [_presa, _ao]:
		a.pintar(_plano.tono)
		var y := a.apoyo(_plano.altura, a.position.x)
		if a == _ao and _fase == "salta":
			y -= sin(PI * minf(1.0, _t / SALTO)) * 85.0 * _escala
			a.position.y = y
		else:
			a.position.y = lerpf(a.position.y, y, k)
		_plano.rozar(a.position.x, 1.0)
