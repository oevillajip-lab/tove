class_name RamaPartida
extends Node2D
## La rama partida (Mundo 3, tramo 11): una rama larga sale del árbol hacia una roca sin
## salida. Se pisa como cualquier rama. Al llegar a la roca cruje y baja la punta (se ve
## que está floja). Al volver, cuando el niño pisa la horqueta firme, se desprende y cae
## de puente sobre los dos apoyos de abajo, y ahí queda para siempre (aunque muera).
## Si vuelve antes de llegar a la roca, no pasa nada: puede volver a probar.
## cfg: {tipo: "rama_partida", x, y (base de la rama, arriba), largo,
##       roca: [dx0, dx1] (dónde cruje), horqueta: [dx0, dx1, y0, y1] (dónde se suelta),
##       puente: [dx, y] (punta izquierda y altura de arriba del puente)}

enum Estado { SANA, CRUJIO, CAYENDO, PUENTE }

const DIBUJO := "res://objetos/rama/entera.png"
const ARRIBA := 0.2              # del alto del dibujo: dónde empieza el lomo de la rama
const CEDE := 0.07               # cuánto baja la punta al crujir (rad)

var nino: Nino
var estado := Estado.SANA
var _largo := 480.0
var _roca := Vector2.ZERO
var _horqueta := Rect2()
var _puente := Vector2.ZERO
var _rama: StaticBody2D
var _forma: CollisionShape2D


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 3
	var x0 := float(cfg["x"])
	position = Vector2(x0, float(cfg["y"]))
	_largo = float(cfg.get("largo", 480))
	var r: Array = cfg.get("roca", [_largo, _largo + 200])
	_roca = Vector2(x0 + float(r[0]), x0 + float(r[1]))
	var h: Array = cfg.get("horqueta", [-220, 0, position.y + 100, position.y + 160])
	_horqueta = Rect2(x0 + float(h[0]), float(h[2]), float(h[1]) - float(h[0]), float(h[3]) - float(h[2]))
	var p: Array = cfg.get("puente", [0, position.y + 300])
	_puente = Vector2(x0 + float(p[0]), float(p[1]))
	var s := Silueta.crear(DIBUJO, 10.0)
	var k := _largo / s.texture.get_width()
	s.scale = Vector2(k, k)
	s.position = Vector2(0, -s.texture.get_height() * k * ARRIBA)
	add_child(s)
	_rama = _cuerpo(Nino.CAPA_RAMAS)
	_rama.add_to_group("ramas")


## La forma que se pisa: el lomo de la rama, de la base a la punta.
func _cuerpo(capa: int) -> StaticBody2D:
	var c := StaticBody2D.new()
	c.collision_layer = capa
	c.collision_mask = 0
	var seg := SegmentShape2D.new()
	seg.a = Vector2(0, -2)
	seg.b = Vector2(_largo, -2)
	_forma = CollisionShape2D.new()
	_forma.shape = seg
	_forma.one_way_collision = true
	c.add_child(_forma)
	add_child(c)
	return c


func _physics_process(_delta: float) -> void:
	if not nino.activo:
		return
	var p := nino.global_position
	match estado:
		Estado.SANA:
			if nino.is_on_floor() and p.x > _roca.x and p.x < _roca.y and absf(p.y - position.y) < 40.0:
				_crujir()
		Estado.CRUJIO:
			if (nino.is_on_floor() or nino.en_rama) and _horqueta.has_point(p):
				_caer()


func _crujir() -> void:
	estado = Estado.CRUJIO
	Ambiente.tocar(self, "rama_cruje", -2.0, 0.8)
	PiedrasQueCaen.polvo(self, position + Vector2(20, 0), 40.0, 10, true)
	var tw := create_tween()
	tw.tween_property(self, "rotation", CEDE * 1.6, 0.25)
	tw.tween_property(self, "rotation", CEDE, 0.5).set_trans(Tween.TRANS_ELASTIC)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(3.0, 0.3)


func _caer() -> void:
	estado = Estado.CAYENDO
	_forma.set_deferred("disabled", true)
	Ambiente.tocar(self, "rama_cruje", 0.0, 0.6)
	var tw := create_tween()
	tw.tween_property(self, "rotation", 0.45, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", _puente, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "rotation", 0.0, 0.55)
	tw.tween_callback(_asentar)


## Queda de puente: ahora es suelo firme (se camina erguido, no agachado como en una rama).
func _asentar() -> void:
	estado = Estado.PUENTE
	_rama.queue_free()
	_cuerpo(Nino.CAPA_SUELO)
	Ambiente.tocar(self, "arbol_cae", -6.0, 1.3)
	PiedrasQueCaen.polvo(self, position + Vector2(0, 0), 60.0, 14)
	PiedrasQueCaen.polvo(self, position + Vector2(_largo, 0), 60.0, 14)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(8.0, 0.4)
