class_name NinoManos
extends Node
## Agarrar, soltar y lanzar objetos con un gesto de verdad: se agacha a juntarlo,
## lo deja en el suelo o lo tira con el brazo. El objeto cambia de mano justo en el
## cuadro "momento" de la animación (anim.json); mientras, el niño no se mueve.

var nino: Nino
var _anim := ""
var _t := 0.0
var _hecho := false
var _al_momento: Callable


func iniciar(n: Nino) -> void:
	nino = n


func ocupado() -> bool:
	return _anim != ""


## accion: "agarrar", "soltar" o "lanzar". al_momento se llama cuando la mano llega.
func hacer(accion: String, al_momento: Callable) -> void:
	if ocupado() or not nino.is_on_floor():
		return
	if not nino.animado.tiene(accion):   # sin animación: pasa enseguida
		al_momento.call()
		return
	_anim = accion
	_t = 0.0
	_hecho = false
	_al_momento = al_momento
	nino.trepando = true
	nino.velocity = Vector2.ZERO


func _process(delta: float) -> void:
	if _anim == "":
		return
	_t += delta
	var n := nino.animado.cantidad(_anim)
	var i := mini(n - 1, int(_t * nino.animado.fps(_anim)))
	nino.animado.mirando = nino.mirando
	nino.animado.poner(_anim, i)
	var momento := int(nino.animado.datos[_anim].get("momento", n / 2))
	if not _hecho and i >= momento:
		_hecho = true
		_al_momento.call()
	if i >= n - 1:
		_anim = ""
		nino.trepando = false


func abortar() -> void:
	if _anim != "":
		_anim = ""
		nino.trepando = false
