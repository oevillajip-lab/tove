class_name NinoEmpujar
extends Node
## Empujar algo pesado (un tronco, un árbol a medio caer). Regla de Oscar (22/12): solo con doble toque.
## - doble toque al lado: apoya las manos y queda en posición, quieto;
## - en posición, mantener hacia adelante empuja; si afloja, queda en posición;
## - si el objeto lo echa atrás (un rebote), vuelve solo a su posición;
## - saltar, retroceder u otro doble toque: lo suelta.
## Avanzar contra el objeto sin el doble toque no empuja nada.
## El niño apoya las manos en la cara del objeto y lo acompaña; cuánto se mueve lo decide el objeto.
## Un objeto que se empuja está en el grupo "empujables" y tiene:
##   se_empuja() -> bool          todavía se puede empujar
##   cara_empuje() -> Vector2     dónde se apoyan las manos (x) y el suelo donde se para el niño (y)
##   empujar(delta)               lo empujan este cuadro

const MANOS := 50.0          # de los pies a las palmas, empujando
const ALCANCE := 70.0        # más lejos que esto de las palmas no llega a tomarlo
const ARRIMA := 190.0        # px/s con que se acomoda contra el objeto

var nino: Nino
var activo := false          # lo maneja este módulo ahora (con la pose de empujar)
var _tomado := false         # hizo el doble toque y no lo soltó
var _empuja := false         # en posición y manteniendo hacia adelante


func iniciar(n: Nino) -> void:
	nino = n


func _cerca(margen := ALCANCE) -> Node2D:
	for o in nino.get_tree().get_nodes_in_group("empujables"):
		if not o.se_empuja():
			continue
		var d: Vector2 = o.cara_empuje() - nino.global_position
		if d.x > 8.0 and d.x < MANOS + margen and absf(d.y) < 50.0:
			return o
	return null


func _puede() -> bool:
	return nino.activo and not nino.congelado and nino.golpe <= 0.0 and nino.is_on_floor() and not nino.lena.tiene


## Doble toque junto al objeto: apoya las manos y queda en posición (otro doble toque: lo suelta).
func tomar() -> bool:
	if _tomado:
		abortar()
		return true
	_tomado = _puede() and _cerca() != null
	return _tomado


## Antes del movimiento normal del niño. true = está en posición, él lo maneja este cuadro.
func paso(delta: float) -> bool:
	activo = false
	if not _tomado:
		return false
	if nino.activo and nino.golpe > 0.0:       # lo echó atrás: cuando se repone, vuelve a su lugar
		return false
	var o := _cerca(ALCANCE * 2.0) if _puede() else null
	if o == null or Input.is_action_just_pressed("saltar") or Input.is_action_pressed("izquierda"):
		abortar()
		return false
	activo = true
	nino.mirando = 1.0
	_empuja = Input.is_action_pressed("derecha")
	var falta: float = o.cara_empuje().x - MANOS - nino.global_position.x
	if _empuja and absf(falta) < 6.0:
		o.empujar(delta)
		falta = o.cara_empuje().x - MANOS - nino.global_position.x
	nino.velocity = Vector2(clampf(falta / delta, -ARRIMA, ARRIMA), 60.0)
	nino.move_and_slide()
	return true


func mostrar() -> void:
	var a := nino.animado
	a.mirando = nino.mirando
	a.rotation = 0.0
	if _empuja:
		a.poner("empujar", -1, 1.0)
	else:
		a.poner("empujar", 0, 0.0)            # las manos apoyadas, quieto
	a.position.y = Nino.HUNDIR - a.pies_en("empujar", a.frame)


func abortar() -> void:
	activo = false
	_tomado = false
	_empuja = false
