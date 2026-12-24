class_name Linterna
extends Node2D
## El haz de una linterna que se detiene donde toca algo: se lanzan rayos en abanico
## desde la punta y cada uno corta en el suelo, una roca o el niño. Así la luz no
## atraviesa la tierra y el niño deja su sombra detrás (donde el haz no sigue).
## Si el haz lo alcanza sin nada en el medio, se le ilumina el borde del lado de la luz.

const LARGO := 520.0
const ABERTURA := 0.34               # medio ángulo del cono (radianes)
const CLARA := Color(1.0, 0.95, 0.82)      # el borde del niño que toca: más blanca que el fuego
const RAYOS := 28
const COLOR := Color(1.0, 0.95, 0.82)

var _haz: Polygon2D
var _t := 0.0


func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_haz = Polygon2D.new()
	_haz.material = m
	_haz.top_level = true                # coordenadas del mundo
	_haz.z_index = 5                     # detrás del niño, las plantas y el pasto
	_haz.z_as_relative = false
	_haz.visible = false
	add_child(_haz)


## desde: la punta de la linterna (global); eje: hacia dónde apunta.
func encender(desde: Vector2, eje: Vector2, delta: float) -> void:
	_t += delta
	var tiembla := 0.93 + 0.07 * sin(_t * 23.0) * sin(_t * 7.0)
	var puntos := PackedVector2Array([desde])
	var colores := PackedColorArray([Color(COLOR, 0.42 * tiembla)])
	var espacio := get_world_2d().direct_space_state
	var nino: Node2D = get_tree().get_first_node_in_group("nino")
	for i in RAYOS + 1:
		var ang := lerpf(-ABERTURA, ABERTURA, float(i) / RAYOS)
		var dir := eje.rotated(ang)
		var q := PhysicsRayQueryParameters2D.create(desde, desde + dir * LARGO)
		q.collision_mask = Nino.CAPA_SUELO        # suelo, rocas y el cuerpo del niño
		q.exclude = [get_parent().get_rid()] if get_parent() is CollisionObject2D else []
		var hit := espacio.intersect_ray(q)
		var largo := desde.distance_to(hit.position) if not hit.is_empty() else LARGO
		puntos.append(desde + dir * largo)
		var borde := 1.0 - absf(ang) / ABERTURA    # más suave en los costados
		colores.append(Color(COLOR, 0.42 * tiembla * (1.0 - largo / LARGO) * smoothstep(0.0, 0.35, borde)))
	_haz.polygon = puntos
	_haz.vertex_colors = colores
	_haz.visible = true
	if nino:
		_tocar_nino(nino, desde, eje)


func apagar() -> void:
	_haz.visible = false


func _tocar_nino(nino: Node2D, desde: Vector2, eje: Vector2) -> void:
	var centro: Vector2 = nino.global_position + Vector2(0, -60)
	var v := centro - desde
	var dist := v.length()
	if dist > LARGO or dist < 1.0:
		return
	var cono := absf(eje.angle_to(v / dist))
	if cono > ABERTURA:
		return
	var q := PhysicsRayQueryParameters2D.create(desde, centro)
	q.collision_mask = Nino.CAPA_SUELO
	q.exclude = [nino.get_rid()]
	if not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		return   # la tierra o una roca en el medio: no le llega
	var f := (1.0 - dist / LARGO) * (1.0 - cono / ABERTURA)
	if f > float(nino.get("luz")):
		nino.set("luz", clampf(f * 1.6, 0.0, 1.0))
		nino.set("luz_desde", desde)
		nino.set("luz_color", CLARA)
