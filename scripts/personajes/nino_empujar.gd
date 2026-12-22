class_name NinoEmpujar
extends Node
## Empujar algo pesado (un tronco, un árbol a medio caer). Dos maneras, las dos sirven:
## - avanzar contra el objeto y seguir manteniendo hacia adelante: empuja mientras mantenga;
## - doble toque al lado: apoya las manos y empuja solo, hasta terminar (o hasta que salte o retroceda).
## El niño apoya las manos en la cara del objeto y lo acompaña; cuánto se mueve lo decide el objeto.
## Un objeto que se empuja está en el grupo "empujables" y tiene:
##   se_empuja() -> bool          todavía se puede empujar
##   cara_empuje() -> Vector2     dónde se apoyan las manos (x) y el suelo donde se para el niño (y)
##   empujar(delta)               lo empujan este cuadro

const MANOS := 50.0          # de los pies a las palmas, empujando
const ALCANCE := 34.0        # más lejos que esto de las palmas no empuja
const ARRIMA := 190.0        # px/s con que se acomoda contra el objeto

var nino: Nino
var activo := false
var _solo := false           # doble toque: empuja sin mantener el dedo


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


## Doble toque junto al objeto: se pone a empujar.
func tomar() -> bool:
	if not _puede() or _cerca(70.0) == null:
		return false
	_solo = true
	return true


## Antes del movimiento normal del niño. true = está empujando, él lo maneja este cuadro.
func paso(delta: float) -> bool:
	if _solo and (Input.is_action_pressed("izquierda") or Input.is_action_just_pressed("saltar")):
		_solo = false
	var pide := _solo or (Input.is_action_pressed("derecha") and not nino.sigilo())
	var o := _cerca(70.0 if _solo else ALCANCE) if pide and _puede() and not Input.is_action_just_pressed("saltar") else null
	activo = o != null
	if not activo:
		_solo = false
		return false
	nino.mirando = 1.0
	var falta: float = o.cara_empuje().x - MANOS - nino.global_position.x
	if absf(falta) < 6.0:
		o.empujar(delta)
		falta = o.cara_empuje().x - MANOS - nino.global_position.x
	nino.velocity = Vector2(clampf(falta / delta, -ARRIMA, ARRIMA), 60.0)
	nino.move_and_slide()
	return true


func mostrar() -> void:
	var a := nino.animado
	a.mirando = nino.mirando
	a.rotation = 0.0
	a.poner("empujar", -1, 1.0)
	a.position.y = Nino.HUNDIR - a.pies_en("empujar", a.frame)


func abortar() -> void:
	activo = false
	_solo = false
