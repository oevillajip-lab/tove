class_name NinoManos
extends Node
## Agarrar, soltar y lanzar objetos con un gesto de verdad: se agacha a juntarlo,
## lo deja en el suelo o lo tira con el brazo. El objeto cambia de mano justo en el
## cuadro "momento" de la animación (anim.json); mientras, el niño no se mueve.
## "libre" (anim.json): desde ese cuadro, moverse corta el gesto y sale andando.
## También soporta encadenar dos tramos de animación (ej.: agacharse sin palo y levantarse con la leña).

var nino: Nino
var _anim := ""
var _t := 0.0
var _desde := 0
var _hasta := -1
var _hecho := false
var _al_momento: Callable
var _al_fin: Callable


func iniciar(n: Nino) -> void:
	nino = n


func ocupado() -> bool:
	return _anim != ""


## accion: "agarrar", "soltar" o "lanzar". al_momento se llama cuando la mano llega.
func hacer(accion: String, al_momento: Callable) -> void:
	if ocupado() or not nino.is_on_floor():
		return
	if not nino.animado.tiene(accion):
		al_momento.call()
		return
	_anim = accion
	_t = 0.0
	_desde = 0
	_hasta = nino.animado.cantidad(accion) - 1
	_hecho = false
	_al_momento = al_momento
	_al_fin = Callable()
	nino.trepando = true
	nino.velocity = Vector2.ZERO


## Reproduce un tramo [desde..hasta] de una animación y llama a al_fin al llegar a hasta.
func hacer_tramo(accion: String, desde: int, hasta: int, al_fin := Callable()) -> void:
	if not nino.animado.tiene(accion):
		if al_fin.is_valid():
			al_fin.call()
		return
	var total := nino.animado.cantidad(accion)
	_anim = accion
	_t = 0.0
	_desde = clampi(desde, 0, total - 1)
	_hasta = clampi(hasta, _desde, total - 1) if hasta >= 0 else total - 1
	_hecho = true
	_al_momento = Callable()
	_al_fin = al_fin
	nino.trepando = true
	nino.velocity = Vector2.ZERO
	nino.animado.mirando = nino.mirando
	nino.animado.poner(_anim, _desde)


func _process(delta: float) -> void:
	if _anim == "":
		return
	_t += delta
	var n := nino.animado.cantidad(_anim)
	var i := mini(_hasta, _desde + int(_t * nino.animado.fps(_anim)))
	nino.animado.mirando = nino.mirando
	nino.animado.poner(_anim, i)
	var momento := int(nino.animado.datos[_anim].get("momento", n / 2))
	if not _hecho and i >= momento:
		_hecho = true
		if _al_momento.is_valid():
			_al_momento.call()
	if _hecho and i >= int(nino.animado.datos[_anim].get("libre", 999)) and nino.eje() != 0.0:      # ya hizo lo suyo: si quiere salir corriendo, corre
		abortar()
		return
	if i >= _hasta:
		var fin := _al_fin
		_anim = ""
		_al_fin = Callable()
		nino.trepando = false
		if fin.is_valid():
			fin.call()


func abortar() -> void:
	if _anim != "":
		_anim = ""
		_al_fin = Callable()
		nino.trepando = false
