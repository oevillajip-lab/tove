class_name PlanoHuida
extends Node2D
## Un plano de la estampida que no es el del niño (el fondo entre los troncos, o el primer plano desenfocado): mientras
## "ritmo" > 0 no paran de pasar animales, de izquierda a derecha, en grupitos desparejos y nunca dos iguales seguidos.

var ritmo := 0.0             # cuántos por segundo (0 = ya no sale ninguno; los que están terminan de pasar)
var especies: Array = []
var tamano := 1.0
var desenfoque := 0.0
var asoma := 1.0             # qué parte de cada animal se ve por encima del suelo
var tono := Callable()       # color de su plano (vacío: negro)
var al_pasar := Callable()   # (x, dir): roza las matas de su plano
var _suelo: Callable
var _centro: Callable        # x del medio de la pantalla, en este plano
var _espera := 0.0
var _seguidos := 0
var _ultimo := ""


func iniciar(suelo: Callable, centro: Callable, cuales: Array, tam: float, blur: float) -> void:
	_suelo = suelo
	_centro = centro
	especies = cuales
	tamano = tam
	desenfoque = blur


func cuantos() -> int:
	return get_child_count()


func _soltar() -> void:
	var cual: String = especies[randi() % especies.size()]
	if _seguidos > 0:                        # sigue el mismo grupo
		_seguidos -= 1
		cual = _ultimo
	else:
		while cual == _ultimo:
			cual = especies[randi() % especies.size()]
		_seguidos = randi_range(1, 4) if cual in ["pecari", "coati", "tapiti", "aguti"] else 0
	_ultimo = cual
	var a := AnimalHuye.new()
	add_child(a)
	a.iniciar(cual, _suelo, float(_centro.call()) - Vista.medio(self) - 200.0 - 140.0 * tamano, tamano, tono.call() if tono.is_valid() else Color.BLACK, desenfoque, asoma)
	_espera = (0.28 if _seguidos > 0 else randf_range(0.5, 1.6)) / ritmo


func _process(delta: float) -> void:
	_espera -= delta
	if ritmo > 0.0 and _espera <= 0.0:
		_soltar()
	var fin := float(_centro.call()) + Vista.medio(self) + 200.0 + 140.0 * tamano
	for a: AnimalHuye in get_children():
		a.correr(delta, tamano)
		if tono.is_valid():
			a.pintar(tono.call())
		if al_pasar.is_valid():
			al_pasar.call(a.position.x, 1.0)
		if a.position.x > fin:
			a.queue_free()
