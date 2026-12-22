class_name NinoEmpinado
extends RefCounted
## Lugares empinados (suelo marcado "empinado" en el editor, PiezaSuelo). En sigilo se
## sube despacio; corriendo, o cayendo de un salto sobre la cuesta, se le van los pies y
## resbala agachado hasta abajo, sin control. Lo plano del mismo suelo (arriba de la loma)
## no resbala: solo donde la cuesta pasa de PENDIENTE.
## Con "desliza", el que pisa la cuesta resbala siempre hasta abajo, también en sus bultos;
## solo en sigilo y hacia arriba se puede remontar.

const PENDIENTE := 0.36         # seno del ángulo (~21°) desde el que la cuesta resbala
const SUBIR := 0.55             # en sigilo, cuesta arriba va a esta parte de su paso
const RESBALA := 420.0          # px/s de la resbalada
const AIRE := 0.12              # s en el aire que cuentan como salto (no un bache)

var n: Nino
var resbalando := false
var _en := false                # pisaba la cuesta el cuadro anterior
var _abajo := 0.0               # hacia dónde baja la cuesta (-1 / 1)
var _aire := 0.0
var _fuera := 0.0
var _tobogan := false           # la cuesta que pisa es "desliza"


func _init(nino: Nino) -> void:
	n = nino


## Antes de moverse: resbalando no hay control (golpe lo agacha y no lo deja saltar);
## en sigilo, cuesta arriba, despacio.
func ajustar(delta: float) -> void:
	if resbalando:
		n.golpe = maxf(n.golpe, 0.35)
		n.velocity.x = move_toward(n.velocity.x, _abajo * RESBALA, 1600.0 * delta)
		return
	if _en and n.is_on_floor() and n.sigilo() and signf(n.velocity.x) == -_abajo:
		var tope := Nino.SIGILO * SUBIR
		n.velocity.x = clampf(n.velocity.x, -tope, tope)


## Después de moverse: ¿está parado sobre la parte empinada de un suelo "empinado"?
func revisar(delta: float) -> void:
	var nrm := n.get_floor_normal()
	var pisa := n.is_on_floor() and (resbalando or absf(nrm.x) > PENDIENTE) and _pisa_cuesta()
	_en = pisa and absf(nrm.x) > PENDIENTE
	if resbalando and pisa and _tobogan and not _en:   # un bulto a mitad de la cuesta no lo frena
		_fuera = 0.0
		_aire = 0.0
		return
	if _en:
		_abajo = signf(nrm.x)
		_fuera = 0.0
		var sube := signf(n.velocity.x) == -_abajo or signf(n.eje()) == -_abajo
		var corre_subiendo := sube and absf(n.velocity.x) > Nino.SIGILO * 1.25 and not n.sigilo()
		var cae_subiendo := _aire > AIRE and sube and not n.sigilo()
		var remonta := n.sigilo() and signf(n.eje()) == -_abajo
		if not resbalando and (corre_subiendo or cae_subiendo or (_tobogan and not remonta)):
			resbalando = true
			Ambiente.tocar(n, "aterrizar", -14.0, 0.8)
	elif resbalando and n.is_on_floor():
		_fuera += delta
		if _fuera > 0.12:   # ya abajo, en lo plano: se levanta torpe sin instante muerto
			resbalando = false
			n.golpe = 0.0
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
	_aire = 0.0
