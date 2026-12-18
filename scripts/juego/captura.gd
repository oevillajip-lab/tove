class_name Captura
extends Node
## Lo alcanzaron. El niño cae (o queda parado, si los hombres lo encuentran quieto),
## los captores lo rodean y, si son animales, arman un alboroto: agua o hojas volando.
## Después avisa para que el mundo se lave a gris y lo devuelva.
## Cada captor necesita rodear(x: float, mira: float).

signal termino

const DURA := 2.8
const LEJOS := 260.0          # el que viene más atrás que esto no camina hasta rodearlo: se queda

var nino: Nino
var efectos: Efectos
var agua: Agua
var alboroto := false
var _t := 0.0
var _chispa := 0.0


func iniciar(n: Nino, captores: Array, cae: bool, ancho: float, fx: Efectos, a: Agua, con_alboroto: bool) -> void:
	nino = n
	efectos = fx
	agua = a
	alboroto = con_alboroto
	nino.atrapado(cae)
	var x := nino.global_position.x
	var cuantos := {-1.0: 0, 1.0: 0}
	var orden := captores.duplicate()
	orden.sort_custom(func(p, q): return absf(p.global_position.x - x) < absf(q.global_position.x - x))
	for c in orden:   # cada uno se queda de su lado (nadie lo cruza): el más cerca, más cerca
		var lado := -1.0 if c.global_position.x < x else 1.0
		var lugar: float = x + lado * ancho * (1 + cuantos[lado])
		cuantos[lado] += 1
		if absf(c.global_position.x - lugar) > LEJOS:   # venía muy atrás: frena donde está, mirándolo
			lugar = c.global_position.x
		c.rodear(lugar, -lado)


func _process(delta: float) -> void:
	_t += delta
	if alboroto and _t > 0.4 and _t < 1.2:   # el alboroto es corto: muerden y se quedan quietos
		_chispa -= delta
		if _chispa <= 0.0:
			_chispa = 0.09
			var p := nino.global_position + Vector2(randf_range(-60, 60), 0)
			if agua and agua.contiene(p.x):
				efectos.salpicar(Vector2(p.x, agua.superficie), "chica", randf_range(0.6, 1.0))
				efectos.gotas(Vector2(p.x, agua.superficie - 6), 2)
				agua.onda(p.x, 0.8)
			else:
				efectos.hojitas(p, 2, 1.2)
	if _t >= DURA:
		termino.emit()
		queue_free()
