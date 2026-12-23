class_name AtaqueAoAo
extends RefCounted
## Cuándo un Ao Ao toca al niño (silueta con silueta, no centro con centro) y el cabezazo con que lo mata.

const ADELANTE := 172.0            # lo que ocupa su silueta desde el medio: hasta el hocico...
const ATRAS := 140.0               # ... y hasta la cola
const NINO := 14.0                 # medio cuerpo del niño
const MUERDE := 0.2                # s desde que lo toca hasta que lo mata: lo que tarda el cabezazo

var falta := -1.0                  # s que faltan para el golpe (-1: no lo tocó)
var _a: AoAo


func _init(a: AoAo) -> void:
	_a = a


## Esté corriendo, caminando o parado. Solo se salva abrazado a una palmera o más arriba de donde llega.
func toca() -> bool:
	var n := _a.nino
	if not _a.visible or not n.activo or n.congelado or n.en_palmera() or absf(_a.position.y - n.pies_y()) > AoAo.LEJOS_ALTO:
		return false
	var d := (n.global_position.x - _a.position.x) * _a.animado.mirando
	return d < ADELANTE * _a.animado.tam + NINO and d > -ATRAS * _a.animado.tam - NINO


## Si lo tiene atrás se encabrita y lo aplasta: no se da vuelta de golpe.
func empezar() -> void:
	var atras := (_a.nino.global_position.x - _a.position.x) * _a.animado.mirando < 0.0
	_a.gesto("encabritarse" if atras else "embestir", 1)
	if not atras:
		_a.animado.frame = maxi(0, int(_a.animado.datos["embestir"]["golpe"]) - int(MUERDE * _a.animado.fps("embestir")))
	falta = MUERDE


## Un cuadro del cabezazo. Devuelve si ya lo mató.
func paso(delta: float) -> bool:
	falta -= delta
	if falta >= 0.0:
		return false
	falta = -1.0
	return true
