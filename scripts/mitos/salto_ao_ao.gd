class_name SaltoAoAo
extends RefCounted
## Si un Ao Ao salta un barranco o espera en el borde. En los chicos salta detrás del niño sin pensarlo; los anchos le cuestan:
## duda, y eso es lo que tiene el niño para llegar a la palmera después de cruzar por un árbol o una liana.

const NO_ENCIMA := 400.0            # no salta un barranco si va a caer a menos de esto del niño...
const ANCHO := 230.0               # px de un barranco que ya les cuesta
const DUDA := 2.2                  # ... salvo que se quede ahí parado estos segundos
const LEJOS_ANCHO := 800.0         # cazando, en uno ancho: recién salta cuando el niño está así de lejos, o después de la duda

var _a: AoAo
var _desde := INF                  # desde cuándo duda en saltar


func _init(a: AoAo) -> void:
	_a = a


## En un pedazo de tierra chico entra uno solo; en los grandes, los que quepan con lugar de sobra.
func puede(b: float) -> bool:
	if _a.nino.en_liana() and (b - _a.nino.global_position.x) * _a.animado.mirando > -60.0:      # cuelga sobre el barranco: no le ganan de mano
		return false
	var chico := _a.caza > 0.0 and absf(b - _a.position.x) < ANCHO
	var huye := chico and _a.nino.velocity.x * _a.animado.mirando > 120.0      # va corriendo: saltan detrás sin dudar. Solo los frena uno ancho
	if not _a.nino.activo or huye or absf(b - _a.nino.global_position.x) > (260.0 if chico else NO_ENCIMA if _a.caza <= 0.0 else LEJOS_ANCHO):
		_desde = INF
	else:                                              # recién cruzó: no le cae encima, le deja arrancar
		_desde = minf(_desde, _a._reloj)
		if _a._reloj - _desde < (0.8 if chico else DUDA):
			return false
	var lados := [b, b]
	for k in 2:
		var dir := -1.0 if k == 0 else 1.0
		while absf(lados[k] - b) < 1500.0 and not is_nan(_a.terreno.altura_en(lados[k] + 60.0 * dir, _a.position.y - 260.0)):
			lados[k] += 60.0 * dir
	var hay := 0
	for a in _a.manada:
		if a == _a or not a.visible:
			continue
		var x: float = a.position.x if a._salto.is_empty() else a._salto["b"].x
		if absf(x - b) < AoAo.LUGAR * 0.9:                     # justo donde caería
			return false
		if x > lados[0] - 30.0 and x < lados[1] + 30.0:
			hay += 1
	return _a.modo == AoAo.Modo.VA or _a._iba or hay < maxi(1, int((lados[1] - lados[0]) / (AoAo.LUGAR * 1.9)))
