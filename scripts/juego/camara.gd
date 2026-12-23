class_name Camara
extends Camera2D
## Sigue al niño mirando un poco hacia adelante.
## El suelo queda al 63 % del alto: abajo queda tierra negra para los pulgares, que así no tapan
## la acción (Oscar, 22/12). Los fondos suben lo mismo (SUBIDA). Trepando o colgado, el niño va al 57 %: se ve hacia dónde sigue la subida. Sube tanto como el mundo
## ("arriba", lo calcula Recorrido por lo más alto del suelo).
## Un evento puede pedir otro encuadre mientras dura (encuadrar/soltar): cuánto mira adelante
## y cuánto se acerca. El cambio va y vuelve de a poco; si el evento desaparece, vuelve solo.

const ADELANTE := 220.0
const ALTURA_SUELO := 0.63
const ALTURA_TREPANDO := 0.57
const SUBIDA := (0.75 - ALTURA_SUELO) * 1080.0   # px que subió todo desde el encuadre con que se armó el fondo
const RAPIDEZ_ENCUADRE := 1.2     # 1/s: ~2,5 s para llegar al encuadre pedido (o volver)

var objetivo: Node2D
var a_ras := false                # una escena lo mueve ("trepando") pero está en el suelo: encuadre normal
var _alto := ALTURA_SUELO
var _adelante := ADELANTE
var _zoom := 1.0
var _quien: Object = null         # el evento que pidió el encuadre (null = el normal)
var _pide_adelante := ADELANTE
var _pide_zoom := 1.0
var _subir := 0.0                 # px que sube la vista por un evento (un mito en lo alto)
var _pide_subir := 0.0


func seguir(n: Node2D, largo: float, arriba := -400.0) -> void:
	objetivo = n
	limit_left = 0
	limit_right = int(largo)
	limit_top = int(minf(arriba, -400.0))
	limit_bottom = 1600
	_quien = null
	_adelante = ADELANTE
	_zoom = 1.0
	zoom = Vector2.ONE
	global_position = _destino()
	make_current()


## `quien` pide mirar `adelante` px hacia donde mira el niño (0 = centrado), acercar `acercar`
## veces y subir la vista `subir` px.
func encuadrar(quien: Object, adelante: float, acercar: float, subir := 0.0) -> void:
	_quien = quien
	_pide_adelante = adelante
	_pide_zoom = acercar
	_pide_subir = subir


func soltar(quien: Object) -> void:
	if _quien == quien:
		_quien = null


func _destino() -> Vector2:
	var mirar: float = objetivo.get("mirando") if objetivo.get("mirando") != null else 1.0
	var sube: bool = objetivo.get("trepando") == true or objetivo.get("en_rama") == true
	var alto := ALTURA_TREPANDO if sube and not a_ras else ALTURA_SUELO
	_alto = lerpf(_alto, alto, 0.05)          # el cambio de encuadre, de a poco
	return objetivo.global_position + Vector2(mirar * _adelante, -(_alto - 0.5) * 1080.0 / _zoom - _subir)


## Acerca o aleja de a poco hacia el encuadre pedido (o el normal). Al llegar, queda exacto.
func _encuadre(delta: float) -> void:
	var pedido := is_instance_valid(_quien)
	var meta_a := _pide_adelante if pedido else ADELANTE
	var meta_z := _pide_zoom if pedido else 1.0
	var meta_s := _pide_subir if pedido else 0.0
	var k := 1.0 - exp(-delta * RAPIDEZ_ENCUADRE)
	_adelante = meta_a if absf(_adelante - meta_a) < 0.5 else lerpf(_adelante, meta_a, k)
	_zoom = meta_z if absf(_zoom - meta_z) < 0.0005 else lerpf(_zoom, meta_z, k)
	_subir = meta_s if absf(_subir - meta_s) < 0.5 else lerpf(_subir, meta_s, k)
	zoom = Vector2(_zoom, _zoom)


func _process(delta: float) -> void:
	_encuadre(delta)
	if objetivo:
		global_position = global_position.lerp(_destino(), minf(1.0, delta * 3.0))
	if _temblor > 0.0:   # un temblor corto y chico (un golpe fuerte cerca)
		_temblor = maxf(0.0, _temblor - delta)
		var f := _temblor / _dur * _fuerza
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * f
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO


var _temblor := 0.0
var _dur := 1.0
var _fuerza := 0.0


func temblar(fuerza := 10.0, segundos := 0.5) -> void:
	_fuerza = fuerza
	_dur = segundos
	_temblor = segundos
