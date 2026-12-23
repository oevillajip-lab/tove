class_name NinoEmpinado
extends RefCounted
## Lugares empinados (suelo marcado "empinado" en el editor, PiezaSuelo). En sigilo se
## sube despacio; corriendo, o cayendo de un salto sobre la cuesta, se le van los pies y
## resbala agachado hasta abajo, sin control. Lo plano del mismo suelo (arriba de la loma)
## no resbala: solo donde la cuesta pasa de PENDIENTE.
## Con "desliza", el que pisa la cuesta resbala siempre hasta abajo, también en sus bultos;
## solo en sigilo y hacia arriba se puede remontar. Resbalando se puede saltar: si la cuesta
## termina en un abismo, hay que saltar justo antes y agarrarse de la liana.

const PENDIENTE := 0.36         # seno del ángulo (~21°) desde el que la cuesta resbala
const SUBIR := 0.55             # en sigilo, cuesta arriba va a esta parte de su paso
const RESBALA := 420.0          # px/s de la resbalada
const SE_TIRA := 0.38           # s que tarda en tirarse al suelo
const SE_LEVANTA := 0.6         # s de la levantada, ya en lo plano
const TIRARSE := 8              # cuadros de "deslizar": hasta acá se tira...
const SENTADO := 14             # ... hasta acá va sentado, con la cabeza alta (ida y vuelta)
const LEVANTARSE := 21          # ... y desde acá se levanta
const RECOSTADO := 0.9          # se inclina un poco menos que la cuesta: las piernas se ven
const PIQUITO := 0.15           # s pisando al revés que todavía no cambian hacia dónde baja la cuesta
const BULTO := 0.3              # lo mismo, resbalando: si dura más, es que la cuesta terminó
const AIRE := 0.12              # s en el aire que cuentan como salto (no un bache)

var n: Nino
var resbalando := false
var envion := 0.0               # saltó resbalando: en el aire conserva esta velocidad
var _en := false                # pisaba la cuesta el cuadro anterior
var _abajo := 0.0               # hacia dónde baja la cuesta (-1 / 1)
var _al_reves := 0.0            # s pisando algo inclinado para el otro lado
var _aire := 0.0
var _fuera := 0.0
var _t := 0.0                   # s que lleva resbalando
var _levanta := 0.0             # s que le faltan para terminar de levantarse
var _giro := 0.0                # el cuerpo, inclinado como la cuesta
var _polvo := 0.0
var _tobogan := false           # la cuesta que pisa es "desliza"


func _init(nino: Nino) -> void:
	n = nino


## Antes de moverse: resbalando no hay control (golpe lo agacha), salvo saltar en un tobogán;
## en sigilo, cuesta arriba, despacio.
func ajustar(delta: float) -> void:
	_levanta = maxf(0.0, _levanta - delta)
	if n.is_on_floor():
		envion = 0.0
	if resbalando and _tobogan and n.quiere_saltar() and n.puede_saltar():
		resbalando = false
		envion = RESBALA
		n.golpe = 0.0
		n.saltar()
		return
	if resbalando:
		_t += delta
		n.mirando = _abajo
		_levantar_polvo(delta)
		n.golpe = maxf(n.golpe, 0.35)
		n.velocity.x = move_toward(n.velocity.x, _abajo * RESBALA, 1600.0 * delta)
		return
	if _en and n.is_on_floor() and n.sigilo() and signf(n.velocity.x) == -_abajo:
		var tope := Nino.SIGILO * SUBIR
		n.velocity.x = clampf(n.velocity.x, -tope, tope)


## Después de moverse: ¿está parado sobre la parte empinada de un suelo "empinado"?
func revisar(delta: float) -> void:
	if envion > 0.0 and not resbalando and n.is_on_floor() and _pisa_cuesta() and _tobogan:   # cayó de un salto: sigue de largo
		resbalando = true
		_t = SE_TIRA * 0.6
		_fuera = 0.0
	var nrm := n.get_floor_normal()
	var pisa := n.is_on_floor() and (resbalando or absf(nrm.x) > PENDIENTE) and _pisa_cuesta()
	_en = pisa and absf(nrm.x) > PENDIENTE
	var contra := resbalando and _en and signf(nrm.x) != _abajo
	if contra and _al_reves < BULTO:                    # un bulto que mira para el otro lado no lo hace resbalar para atrás
		_al_reves += delta
		_fuera = 0.0
		_aire = 0.0
		return
	if resbalando and pisa and _tobogan and not _en:   # un bulto a mitad de la cuesta no lo frena
		_fuera = 0.0
		_aire = 0.0
		return
	if _en and n.sigilo() and _abajo != 0.0 and signf(nrm.x) != _abajo and _al_reves < PIQUITO:
		_al_reves += delta   # un piquito del borde rugoso mira al revés: la cuesta sigue siendo la misma
		_aire = 0.0
	elif _en and not contra:
		_al_reves = 0.0
		_abajo = signf(nrm.x)
		_fuera = 0.0
		var sube := signf(n.velocity.x) == -_abajo or signf(n.eje()) == -_abajo
		var corre_subiendo := sube and absf(n.velocity.x) > Nino.SIGILO * 1.25 and not n.sigilo()
		var cae_subiendo := _aire > AIRE and sube and not n.sigilo()
		var remonta := n.sigilo() and signf(n.eje()) == -_abajo
		if not resbalando and (corre_subiendo or cae_subiendo or (_tobogan and not remonta)):
			resbalando = true
			_t = 0.0
			_levanta = 0.0
			Ambiente.tocar(n, "aterrizar", -14.0, 0.8)
	elif resbalando and n.is_on_floor():
		_fuera += delta
		if _fuera > 0.12:   # ya abajo, en lo plano: se levanta torpe sin instante muerto
			resbalando = false
			n.golpe = 0.0
			_levanta = SE_LEVANTA
			n.lento = Nino.TRASTABILLA
	_aire = 0.0 if n.is_on_floor() else _aire + delta


## Lo que tiene bajo los pies es un suelo marcado "empinado" (Terreno lo pone en ese grupo).
func _pisa_cuesta() -> bool:
	var p := n.global_position
	var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -10), p + Vector2(0, 30))
	q.collision_mask = Nino.CAPA_SUELO
	q.exclude = [n.get_rid()]
	var hit := n.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not hit.collider is Node:
		return false
	_tobogan = (hit.collider as Node).is_in_group("desliza")
	return (hit.collider as Node).is_in_group("empinado")


func reiniciar() -> void:
	resbalando = false
	envion = 0.0
	_levanta = 0.0
	_giro = 0.0
	_aire = 0.0


## Mientras resbala (y al levantarse) el cuerpo va sentado, con las piernas adelante, inclinado
## como la cuesta. Devuelve si puso la animación.
func animar(delta: float) -> bool:
	var a := n.animado
	if not (resbalando or _levanta > 0.0) or not a.tiene("deslizar"):
		_giro = 0.0
		return false
	var ultimo := a.cantidad("deslizar") - 1
	var cuadro := 0
	if not resbalando:
		cuadro = int(lerpf(LEVANTARSE, ultimo, 1.0 - _levanta / SE_LEVANTA))
	elif _t < SE_TIRA:
		cuadro = int(_t / SE_TIRA * TIRARSE)
	else:
		cuadro = TIRARSE + int(pingpong((_t - SE_TIRA) * 9.0, SENTADO - TIRARSE))
	var meta := 0.0
	if resbalando:
		meta = (n.get_floor_normal().angle() + PI * 0.5) * RECOSTADO if n.is_on_floor() else _giro
	_giro = lerp_angle(_giro, meta, minf(1.0, delta * 9.0))
	a.rotation = _giro
	a.poner("deslizar", cuadro)
	return true


func _levantar_polvo(delta: float) -> void:
	_polvo -= delta
	if _polvo <= 0.0 and n.is_on_floor():
		_polvo = 0.14
		PiedrasQueCaen.polvo(n.get_parent(), n.global_position + Vector2(-_abajo * 14.0, -2.0), 26.0, 3)
