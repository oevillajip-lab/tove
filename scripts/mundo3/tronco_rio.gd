class_name TroncoRio
extends Node2D
## Lámina 6 del Mundo 3: un tronco grande acostado en la orilla. El niño lo empuja (NinoEmpujar),
## cae al río y la corriente se lo lleva: hay que correr y saltarle encima. Con el niño arriba
## cruza flotando "duracion" segundos hasta la otra orilla. Si lo dejó ir, el remanso lo arrima
## de nuevo a la orilla cada tanto: nunca queda trabado. Si se ahoga, lo encuentra ahí mismo.
## cfg: {tipo: "tronco_rio", x (el borde de la orilla), inicio_x (dónde está acostado),
##       destino_x (la otra orilla), agua_y, duracion}

enum Estado { ORILLA, CAE, FLOTA }

const LARGO := 430.0
const ALTO := 130.0
const DERECHO := 0.065           # el dibujo viene inclinado: así el lomo queda parejo
const LOMO := 24.0               # del eje del tronco a donde se pisa
const PANZA := 40.0              # del eje a donde apoya en la tierra
const EMPUJE := 92.0             # px/s empujándolo por la tierra
const REMANSO := 400.0           # hasta dónde se lo lleva la corriente si nadie subió
const VUELTA := 9.0              # s que tarda en irse y volver a arrimarse

var nino: Nino
var estado := Estado.ORILLA
var _borde := 0.0
var _x0 := 0.0                   # el tronco arrimado a esta orilla
var _x1 := 0.0                   # arrimado a la otra
var _agua_y := 0.0
var _crucero := 130.0
var _tronco: Node2D
var _acostado: StaticBody2D
var _agua: Agua
var _fx: Efectos
var _terreno: Terreno
var _t := 0.0
var _ida := 0.0                  # por dónde va del remanso
var _vel := 0.0
var _rumbo := 1.0                # hacia qué orilla cruza
var _encima := false
var _solo_t := 0.0               # hace cuánto que nadie lo pisa
var _ola := 0.0
var _arrastra := 0.0
var _murio := false


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno = null) -> void:
	nino = n
	_terreno = terreno
	_borde = float(cfg["x"])
	_x0 = _borde + 20.0 + LARGO * 0.5 + 12.0
	_x1 = float(cfg["destino_x"]) - LARGO * 0.5 + 6.0
	_agua_y = float(cfg["agua_y"])
	_crucero = (_x1 - _x0) / maxf(float(cfg.get("duracion", 12.0)), 4.0)
	add_to_group("empujables")
	_tronco = Node2D.new()
	_tronco.z_index = 5
	add_child(_tronco)
	var sp := Silueta.crear("res://objetos/tronco_chico.png", ALTO)
	sp.scale.x = LARGO / sp.texture.get_width()
	sp.offset = -sp.texture.get_size() * 0.5
	sp.rotation = DERECHO
	_tronco.add_child(sp)
	var x := float(cfg["inicio_x"])
	_tronco.position = Vector2(x, _suelo(x) - PANZA)
	_acostado = _cuerpo(false)       # en la orilla tapa el paso; en el agua solo se pisa


func _cuerpo(solo_arriba: bool) -> StaticBody2D:
	var c := StaticBody2D.new()
	c.collision_layer = Nino.CAPA_SUELO
	var forma := RectangleShape2D.new()
	forma.size = Vector2(LARGO - 24.0, 14.0 if solo_arriba else LOMO + PANZA)
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position.y = -LOMO + forma.size.y * 0.5
	col.one_way_collision = solo_arriba
	c.add_child(col)
	_tronco.add_child(c)
	return c


func _ready() -> void:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	_agua = esc.agua_en((_x0 + _x1) * 0.5) if esc else null
	_fx = get_tree().get_first_node_in_group("efectos") as Efectos


func _suelo(x: float) -> float:
	var y := _terreno.altura_en(minf(x, _borde - 8.0), _agua_y - 260.0)
	return _agua_y - 16.0 if is_nan(y) else y + 6.0


func se_empuja() -> bool:
	return estado == Estado.ORILLA


func cara_empuje() -> Vector2:
	var x := _tronco.global_position.x - LARGO * 0.5 + 8.0
	return Vector2(x, _suelo(x))


func empujar(delta: float) -> void:
	var p := _tronco.position
	p.x += EMPUJE * delta * (0.75 + 0.25 * sin(_t * 7.0))     # a los empujones, no parejo
	p.y = _suelo(p.x) - PANZA
	_tronco.position = p
	_tronco.rotation = sin(p.x * 0.05) * 0.012
	_arrastra -= delta
	if _arrastra <= 0.0:
		_arrastra = 0.45
		Ambiente.tocar(self, "paso_tierra", -10.0, 0.6)
		PiedrasQueCaen.polvo(self, p + Vector2(LARGO * 0.45, PANZA), 50.0, 5)
	if p.x > _borde + 14.0:            # más de la mitad en el aire: se va solo
		_caer_al_agua()


func _caer_al_agua() -> void:
	estado = Estado.CAE
	_acostado.queue_free()
	Ambiente.tocar(self, "rama_cruje", -8.0, 0.7)
	var tw := create_tween()
	tw.tween_property(_tronco, "rotation", 0.2, 0.32).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_tronco, "position", Vector2(_borde + 120.0, _agua_y - 4.0), 0.42).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_tronco.z_index = 2            # detrás del agua: la mitad de abajo queda sumergida
		Ambiente.tocar(self, "chapuzon", -4.0, 0.8)
		_mojar(_tronco.position.x + LARGO * 0.4, "grande", 1.5))
	tw.tween_property(_tronco, "rotation", -0.05, 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_tronco, "position", Vector2(_x0, _agua_y + 14.0), 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_ida = 0.0
		_cuerpo(true)
		estado = Estado.FLOTA)


func _physics_process(delta: float) -> void:
	_t += delta
	if estado != Estado.FLOTA:
		return
	_volver_si_murio()
	var antes := _tronco.position
	var d := nino.global_position - antes
	var pisa := nino.activo and nino.is_on_floor() and absf(d.x) < LARGO * 0.5 + 10.0 and absf(d.y + LOMO) < 26.0
	var saltando := _encima and nino.activo and not nino.is_on_floor() and absf(d.x) < LARGO * 0.5 and d.y < 0.0 and d.y > -260.0
	if pisa and not _encima:
		_subio()
	_encima = pisa or saltando
	_solo_t = 0.0 if _encima else _solo_t + delta
	if _encima:
		_cruzar(delta)
	else:
		_vel = move_toward(_vel, 0.0, delta * 60.0)
		if _tronco.position.x < _x0 + REMANSO + 60.0:
			_remanso(delta)
	var hunde := 6.0 if pisa else 0.0
	var y := _agua_y - 8.0 + hunde + sin(_t * 1.9) * 3.0
	_tronco.position.y = lerpf(_tronco.position.y, y, delta * 5.0)
	var inclina := clampf(d.x / LARGO, -0.5, 0.5) * 0.05 if pisa else 0.0
	_tronco.rotation = lerp_angle(_tronco.rotation, inclina + sin(_t * 1.4) * 0.012, delta * 4.0)
	if _encima:                        # lo lleva: el niño viaja con el tronco
		nino.global_position += Vector2(_tronco.position.x - antes.x, 0.0)
	_estela(delta, absf(_tronco.position.x - antes.x) / delta)


func _subio() -> void:
	_mojar(_tronco.position.x, "chica", 0.8)
	Ambiente.tocar(self, "paso_agua", -10.0, 0.7)
	if _solo_t > 0.8:                  # recién sube: cruza hacia la orilla de enfrente
		_rumbo = 1.0 if _tronco.position.x < (_x0 + _x1) * 0.5 else -1.0


func _cruzar(delta: float) -> void:
	var meta := _x1 if _rumbo > 0.0 else _x0
	var falta := absf(meta - _tronco.position.x)
	var tope := _crucero * 1.08 * clampf(falta / 120.0, 0.12, 1.0)     # llega despacito
	_vel = move_toward(_vel, tope, delta * 70.0)
	_tronco.position.x = move_toward(_tronco.position.x, meta, _vel * delta)
	_ida = -1.0


## Sin nadie encima, cerca de esta orilla: la corriente se lo lleva y el remanso lo trae.
func _remanso(delta: float) -> void:
	if _ida < 0.0:                     # lo dejaron en otro lado: sigue desde donde está
		_ida = acos(clampf(1.0 - 2.0 * (_tronco.position.x - _x0) / REMANSO, -1.0, 1.0)) / TAU * VUELTA
	_ida += delta
	_tronco.position.x = move_toward(_tronco.position.x, _x0 + REMANSO * (0.5 - 0.5 * cos(_ida * TAU / VUELTA)), 260.0 * delta)


## Se ahogó: al volver al punto de control, el tronco está arrimado a esa orilla.
func _volver_si_murio() -> void:
	if not nino.activo:
		_murio = true
	elif _murio:
		_murio = false
		var cerca := absf(nino.global_position.x - _x0) < absf(nino.global_position.x - _x1)
		_tronco.position.x = _x0 if cerca else _x1
		_vel = 0.0
		_ida = 0.0 if cerca else -1.0
		_encima = false
		_solo_t = 9.0


func _estela(delta: float, rapidez: float) -> void:
	_ola -= delta * clampf(rapidez / 90.0, 0.15, 1.6)
	if _ola > 0.0:
		return
	_ola = 0.6
	if _agua:
		_agua.onda(_tronco.position.x + LARGO * 0.5 * signf(_rumbo), 0.6)
		_agua.onda(_tronco.position.x - LARGO * 0.5 * signf(_rumbo), 0.45)


func _mojar(x: float, tipo: String, fuerza: float) -> void:
	if _agua:
		_agua.onda(x, fuerza)
	if _fx:
		_fx.salpicar(Vector2(x, _agua_y), tipo, fuerza)
