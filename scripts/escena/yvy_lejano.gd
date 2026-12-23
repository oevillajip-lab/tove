class_name YvyLejano
extends Node2D
## La previa del Yvy Póra (Oscar): allá lejos, entre los árboles, un arbusto tiembla, se para,
## camina, se queda mirando y vuelve a ser arbusto. Una vez por mundo, sin decir qué es.
## Vive en la base lejana, donde cruzan los animales del fondo, detrás de su pasto.

const TAM := 1.25
const HUNDE := 34.0          # px dentro del pasto de su base (la niebla le come el borde)
const CAMINA := 7.0           # s caminando
const PASO := 62.0            # px/s que avanza su caminata a tamaño entero
const OSCURO := 0.6          # cuánto más oscuro que su plano: se tiene que distinguir
const ADELANTE := 200.0       # a la derecha del medio de la pantalla cuando el niño llega

var hecho := false
var activo := false
var _base: BaseLejana
var _x := 0.0
var _cuerpo: Animado
var _mata: Sprite2D
var _escala := Vector2.ONE
var _t := 0.0


## x: dónde está, en las coordenadas de la base lejana.
func iniciar(x: float, base: BaseLejana) -> void:
	_base = base
	_x = x + ADELANTE
	_cuerpo = Animado.new()
	_cuerpo.cargar("res://mitos/yvy_pora", _tono(), 1.0)
	_cuerpo.tam = TAM
	_cuerpo.visible = false
	add_child(_cuerpo)
	_mata = Silueta.crear(YvyPora.MATA, YvyPora.MATA_ALTO * TAM, _tono(), 1.0, 3.0, _x)
	_mata.offset = Vector2(-_mata.texture.get_width() * 0.5, -_mata.texture.get_height())
	_escala = _mata.scale
	add_child(_mata)
	_poner(0.0)


## Sigue la hora; empieza cuando el niño lo tiene bien a la vista y el fondo está libre.
func pintar(delta: float, centro: float, libre: bool) -> void:
	(_mata.material as ShaderMaterial).set_shader_parameter("color", _tono())
	_cuerpo.pintar(_tono())
	if hecho:
		return
	if not activo:
		activo = libre and absf(_x - centro) < 620.0
		return
	_t += delta
	var t := _t
	if t < 1.3:                                  # tiembla sin viento
		_mata.rotation = sin(t * 27.0) * 0.07 * sin(t / 1.3 * PI)
	elif t < 2.7:                                # se levanta despacio
		_poner((t - 1.3) / 1.4)
	elif t < 3.6:                                # quieto, de pie
		_poner(1.0)
	elif t < 3.6 + CAMINA:                       # camina
		_cuerpo.poner("caminar", -1, 0.8)
		_cuerpo.position.x += PASO * TAM * delta
		_suelo()
	elif t < 5.0 + CAMINA:                       # se da vuelta: lo miró
		_cuerpo.mirando = -1.0
		_cuerpo.poner("caminar", 0, 0.0)
		_mata.position.x = _cuerpo.position.x
	elif t < 5.9 + CAMINA:
		_poner(1.0 - (t - 5.0 - CAMINA) / 0.9)
	else:
		_poner(0.0)
		hecho = true
		activo = false


func _tono() -> Color:
	return _base.color.darkened(OSCURO)


func _suelo() -> void:
	position = Vector2(_x, 0.0)
	_cuerpo.position.y = _base.altura_en(_x + _cuerpo.position.x) + HUNDE
	_mata.position.y = _base.altura_en(_x + _mata.position.x) + HUNDE


## k: 0 = arbusto, 1 = de pie.
func _poner(k: float) -> void:
	_suelo()
	_mata.rotation = 0.0
	_cuerpo.visible = k > 0.0
	_cuerpo.poner("levantarse", int(round(k * (_cuerpo.cantidad("levantarse") - 1))))
	_cuerpo.position.y += YvyPora.HUNDIDO * TAM * (1.0 - smoothstep(0.0, 0.7, k))
	_mata.visible = k < 0.98
	_mata.scale = _escala * Vector2(lerpf(1.0, 0.75, k), lerpf(1.0, 0.12, smoothstep(0.1, 1.0, k)))
