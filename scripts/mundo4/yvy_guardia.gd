class_name YvyGuardia
extends RefCounted
## Los Yvy Póra de una tierra que el niño ya pasó: el que se levantó no se esconde nunca más. Si vuelve, están de frente y le
## cierran el paso. Sin la leña lo matan. Sacudirla los echa para atrás, pero la llama se va terminando y atrás no hay viento
## que la reviva: cuando se apaga, lo matan. El camino es para adelante.

const VEL := 285.0
const RETROCEDE := 190.0
const PACIENCIA := 1.5         # s sin sacudir la leña hasta que se le van encima
const LLAMA := 9.0             # s que le dura la leña entre ellos
const FILA := 105.0            # lugar entre uno y otro mientras esperan
const BORDE := 240.0           # el primero, a esto del borde por el que vuelve

var brasa := 1.0               # lo que queda de la llama
var _nino: Nino
var _calma := 0.0
var _asusta := 0.0
var _adentro := false


func _init(n: Nino) -> void:
	_nino = n


## Sacudió la leña.
func espantar() -> void:
	_calma = 0.0
	_asusta = 0.45


## Una vez por cuadro: la llama se gasta solo estando entre ellos.
func pasar(delta: float) -> void:
	_calma = _calma + delta if _adentro else 0.0       # recién vuelve: tiene un momento para sacudirla
	_asusta = maxf(0.0, _asusta - delta)
	if not _nino.lena.tiene:
		brasa = 1.0
	elif _adentro:
		brasa -= delta / LLAMA
		if brasa <= 0.0:
			_nino.lena.apagar()
			brasa = 1.0
		else:
			_pintar()
	elif brasa < 1.0:
		brasa = minf(1.0, brasa + delta / 5.0)
		_pintar()
	_adentro = false


func _pintar() -> void:
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(0.25, 1.0, brasa)


## Los de una tierra ya pasada (de x0 a x1). aca: el niño volvió a pisarla. Devuelve al que lo alcanzó.
func cuidar(bichos: Array[YvyPora], x0: float, x1: float, aca: bool, alcance: float, delta: float) -> YvyPora:
	_adentro = _adentro or aca
	var x := _nino.global_position.x
	var fila := 0
	for b in bichos:
		var hacia := signf(x - b.position.x + 0.01)
		if b.es_arbusto() and aca:
			b.levantarse(hacia)
		if b.estado != YvyPora.Estado.CORRE:
			continue
		if not aca:
			_formar(b, maxf(x0 + 60.0, x1 - BORDE - FILA * fila), hacia, delta)
			fila += 1
		elif _nino.lena.tiene and _asusta > 0.0:
			b.correr(-hacia, RETROCEDE * lerpf(0.4, 1.0, brasa), x0 + 50.0, x1 - 50.0, delta)
			b.animado.mirando = hacia                 # retrocede sin darle la espalda
		elif _nino.lena.tiene and _calma < PACIENCIA * lerpf(0.5, 1.0, brasa):
			b.esperar(hacia)
		else:
			b.correr(hacia, VEL - 11.0 * (fila % 5), x0 + 50.0, x1 - 50.0, delta)
			fila += 1
			if Alcance.llega(_nino, b.position, alcance * b.scale.x, YvyPora.ALTO):
				return b
	return null


## Se junta con los demás del lado por el que el niño volvería, y se queda mirándolo.
func _formar(b: YvyPora, puesto: float, hacia: float, delta: float) -> void:
	var falta := puesto - b.position.x
	if absf(falta) > 12.0:
		b.correr(signf(falta), minf(120.0, absf(falta) / delta), -INF, INF, delta)
	else:
		b.esperar(hacia)
