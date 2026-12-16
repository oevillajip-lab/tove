class_name NinoSuelo
extends RefCounted
## Lo que pasa cuando el niño toca el suelo: de qué altura cayó (suave, fuerte o
## demasiado alto) y los pasos dentro del agua (salpican, hacen ruido).

var n: Nino
var en_aire := false
var _alto_max := 0.0
var _paso := 0.0


func _init(nino: Nino) -> void:
	n = nino


## Mide desde dónde cae: suave, fuerte (trastabilla) o demasiado alto (lo devuelve).
func caidas() -> void:
	if not n.is_on_floor():
		if not en_aire:
			en_aire = true
			_alto_max = n.global_position.y
		_alto_max = minf(_alto_max, n.global_position.y)
		return
	if not en_aire:
		return
	en_aire = false
	var caida := n.global_position.y - _alto_max
	if caida > Nino.CAIDA_ALTA:
		n.morir()
	elif caida > Nino.CAIDA_MEDIA:
		n.golpe = 0.7
		n.lento = Nino.TRASTABILLA
		n.aterrizo.emit(n.global_position, 1.0)
	elif caida > 24.0:   # un saltito de nada no levanta hojas ni suena
		n.aterrizo.emit(n.global_position, 0.0)
	if n.en_agua and caida > 60.0:
		n.ruido_extra = 3.0
		n.piso_agua.emit(n.global_position, true)


func pasos_en_agua(delta: float) -> void:
	if not n.en_agua or absf(n.velocity.x) < 30.0 or not n.is_on_floor():
		return
	_paso += delta
	var cada := 0.42 if n.sigilo() else 0.22
	if _paso > cada:
		_paso = 0.0
		n.piso_agua.emit(n.global_position, not n.sigilo())
