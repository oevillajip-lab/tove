class_name LenaSuelta
extends Line2D
## La raja de leña cuando no la tiene el niño: vuela girando, choca con la roca, cae y queda acostada en el suelo con la punta
## encendida un poco levantada. La llama la lleva NinoLena en punta().

enum Paso { VUELA, QUIETA, AGUA, POZO }

const LARGO := 58.0            # lo mismo que mide en la mano
const TUMBADA := -0.12         # acostada en el suelo, la punta apenas levantada

var vel := Vector2.ZERO
var _lado := 1.0


## Aparece justo donde la tenía la mano: con su punta y su otra punta ahí.
static func crear(padre: Node, la_punta: Vector2, la_cola: Vector2, con_vel := Vector2.ZERO) -> LenaSuelta:
	var p := LenaSuelta.new()
	p.points = PackedVector2Array([Vector2(-LARGO / 2.0, 0), Vector2(LARGO / 2.0, 0)])
	p.width = 6.0
	p.default_color = Color.BLACK
	p.z_index = 9
	padre.add_child(p)
	p.global_position = (la_punta + la_cola) / 2.0
	p.rotation = (la_punta - la_cola).angle()
	p.vel = con_vel
	p._lado = signf(con_vel.x) if absf(con_vel.x) > 1.0 else (1.0 if cos(p.rotation) >= 0.0 else -1.0)
	return p


func punta() -> Vector2:
	return global_position + Vector2(LARGO / 2.0 - 2.0, 0.0).rotated(rotation) - Vector2(0, 2)


func quieta() -> bool:
	return vel == Vector2.ZERO


## Hacia dónde apunta la llama (1 derecha).
func lado() -> float:
	return _lado


func _tumbada() -> float:
	return TUMBADA if _lado > 0.0 else PI - TUMBADA


## La mano llega a tomarla: se acomoda justo adentro del puño.
func a_la_mano(la_punta: Vector2, la_cola: Vector2, en: float) -> void:
	var tw := create_tween()
	tw.tween_interval(en * 0.6)
	tw.tween_property(self, "global_position", (la_punta + la_cola) / 2.0, en * 0.4)
	tw.parallel().tween_property(self, "rotation", rotation + angle_difference(rotation, (la_punta - la_cola).angle()), en * 0.4)


func mover(delta: float, nino: Nino) -> Paso:
	if quieta():
		return Paso.QUIETA
	vel.y += Nino.GRAVEDAD * delta
	var antes := global_position
	var sig := antes + vel * delta
	var q := PhysicsRayQueryParameters2D.create(antes, sig)      # nunca atraviesa roca
	q.collision_mask = Nino.CAPA_SUELO
	q.exclude = [nino.get_rid()]
	var hit := nino.get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		sig = hit.position + hit.normal * 4.0
		if absf(hit.normal.x) > 0.5:
			vel.x = -vel.x * 0.25
		elif hit.normal.y > 0.5:
			vel.y = maxf(vel.y * -0.15, 0.0)
		else:
			return _posarse(sig)
	global_position = sig
	rotation += delta * 9.0 * signf(vel.x + 0.01)
	var esc: Escena = get_tree().get_first_node_in_group("escena")
	var agua: Agua = esc.agua_en(sig.x)
	if agua and sig.y >= agua.superficie - 4.0:
		agua.onda(sig.x, 0.8)
		var fx: Efectos = get_tree().get_first_node_in_group("efectos")
		if fx:
			fx.salpicar(Vector2(sig.x, agua.superficie), "chica", 0.8)
		vel = Vector2.ZERO
		return Paso.AGUA
	var y := esc.terreno.altura_en(sig.x, sig.y - 40.0)
	if not is_nan(y) and vel.y > 0.0 and sig.y >= y - 3.0:
		return _posarse(Vector2(sig.x, y - 3.0))
	return Paso.POZO if sig.y > nino.limite_caida else Paso.VUELA


## Toca el suelo: se termina de acostar por el camino más corto, de un golpecito.
func _posarse(donde: Vector2) -> Paso:
	vel = Vector2.ZERO
	global_position = donde
	var falta := angle_difference(rotation, _tumbada())
	create_tween().tween_property(self, "rotation", rotation + falta, 0.05 + 0.08 * absf(falta)).set_ease(Tween.EASE_IN)
	return Paso.QUIETA
