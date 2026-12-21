class_name RamaPartida
extends Node2D
## El tronco recostado (Mundo 3, tramo 9): un tronco seco caído está apoyado contra el árbol,
## con el pie en el suelo al borde del pozo. Cuando el niño trepa a ese árbol, el árbol se
## mueve, el tronco cruje, se despega del tronco del árbol y cae hacia adelante girando sobre
## su pie: queda acostado de puente sobre el pozo, y ahí queda para siempre (aunque muera).
## Nunca está en el aire: siempre apoyado en el suelo y en el árbol, o acostado de borde a borde.
## cfg: {tipo: "rama_partida", x, y (el pie del tronco, en el suelo al borde del pozo), largo,
##       recostado: grados (hacia dónde apunta la punta apoyada en el árbol; -90 = derecho arriba),
##       trepar: [dx0, dx1] (el árbol, relativo a x: trepando ahí, el tronco se suelta)}

enum Estado { RECOSTADO, CAYENDO, PUENTE }

const DIBUJO := "res://objetos/rama/entera.png"
const GRUESO := 0.11             # alto del dibujo respecto del largo (un tronco seco, no una viga)

var nino: Nino
var estado := Estado.RECOSTADO
var _largo := 480.0
var _trepar := Vector2.ZERO
var _recostado := -110.0
var _t := 0.0
var _reloj := 0.0
var _golpes := 0
var _empujar := false
var _ataduras: Array[Line2D] = []


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 1                          # detrás del árbol: se apoya contra su tronco
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	_largo = float(cfg.get("largo", 480))
	_golpes = int(cfg.get("golpes", 0))
	_empujar = bool(cfg.get("empujar", false))
	if _golpes > 0:
		add_to_group("blancos")
	_recostado = float(cfg.get("recostado", -66.0 if _empujar else -110.0))
	var t: Array = cfg.get("trepar", [-250.0, 0.0])
	_trepar = Vector2(position.x + float(t[0]), position.x + float(t[1]))
	rotation_degrees = _recostado
	var s := Silueta.crear(DIBUJO, 10.0)
	var k := _largo / s.texture.get_width()
	s.scale = Vector2(k, _largo * GRUESO / s.texture.get_height())
	s.position = Vector2(-12.0, -s.texture.get_height() * s.scale.y * 0.12)   # el lomo, a ras del suelo
	add_child(s)
	if _empujar:
		# Lianas flojas sosteniendo el tronco a medio caer contra el árbol de la izquierda
		for j in 2:
			var l := Line2D.new()
			l.default_color = Color.BLACK
			l.width = 5.0
			l.z_index = 2
			add_child(l)
			_ataduras.append(l)


func _physics_process(delta: float) -> void:
	if estado != Estado.RECOSTADO or not nino.activo or _golpes > 0:
		return
	_reloj += delta
	if _empujar:
		# Se balancea apenas dando la sensación de estar flojo y a punto de ceder
		rotation_degrees = _recostado + sin(_reloj * 2.5) * 1.9
		for j in _ataduras.size():
			var d := _largo * (0.48 + j * 0.24)
			var ancla_local := to_local(Vector2(_trepar.x + 120.0, position.y - d * 0.85))
			_ataduras[j].points = PackedVector2Array([ancla_local, Vector2(d, 0.0)])
		var dx := position.x - nino.global_position.x
		var empujando := absf(dx) < 95.0 and absf(nino.global_position.y - position.y) < 110.0 and Input.is_action_pressed("derecha")
		_t = _t + delta if empujando else 0.0
		if _t > 0.32:
			for l in _ataduras:
				l.queue_free()
			_ataduras.clear()
			_caer()
		return
	var p := nino.global_position
	var en_arbol := (nino.trepando or nino.en_rama) and p.x > _trepar.x and p.x < _trepar.y
	_t = _t + delta if en_arbol else 0.0
	if _t > 0.25:
		_caer()


## El primer impacto afloja el tronco. El siguiente lo derriba sobre el pozo.
func golpeado(pos: Vector2) -> bool:
	if _golpes <= 0 or estado != Estado.RECOSTADO:
		return false
	var p := to_local(pos)
	if p.x < 12 or p.x > _largo or absf(p.y) > 48:
		return false
	_golpes -= 1
	if _golpes == 0:
		remove_from_group("blancos")
		_caer()
	else:
		Ambiente.tocar(self, "rama_cruje", -2)
		PiedrasQueCaen.polvo(self, pos, 35, 8, true)
		_recostado += 7
		create_tween().tween_property(self, "rotation_degrees", _recostado, 0.24)
	return true


## Cruje, se despega del árbol y cae hacia adelante sobre su pie hasta quedar de puente.
func _caer() -> void:
	estado = Estado.CAYENDO
	var arbol := _arbol()
	if arbol:
		arbol.sacudir(nino.global_position, 1.4)
	Ambiente.tocar(self, "rama_cruje", 0.0, 0.7)
	PiedrasQueCaen.polvo(self, global_position + Vector2.from_angle(rotation) * _largo, 50.0, 10, true)
	var tw := create_tween()
	tw.tween_property(self, "rotation_degrees", _recostado - 4.0, 0.3)          # se despega del árbol
	tw.tween_property(self, "rotation_degrees", _recostado + 6.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "rotation_degrees", 0.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "rotation_degrees", -2.5, 0.12)                      # rebota al pegar
	tw.tween_property(self, "rotation_degrees", 0.0, 0.18)
	tw.tween_callback(_asentar)


func _arbol() -> Arbol:
	for a in get_tree().get_nodes_in_group("arboles"):
		if a is Arbol and a.global_position.x > _trepar.x - 50.0 and a.global_position.x < _trepar.y + 50.0:
			return a
	return null


## Queda de puente: suelo firme (se camina erguido, no agachado como en una rama).
func _asentar() -> void:
	estado = Estado.PUENTE
	var c := StaticBody2D.new()
	c.collision_layer = Nino.CAPA_SUELO
	c.collision_mask = 0
	var seg := SegmentShape2D.new()
	seg.a = Vector2(-30.0, -2.0)                     # a ras del suelo: se entra caminando
	seg.b = Vector2(_largo, -2.0)
	var f := CollisionShape2D.new()
	f.shape = seg
	f.one_way_collision = true
	c.add_child(f)
	add_child(c)
	Ambiente.tocar(self, "arbol_cae", -6.0, 1.3)
	PiedrasQueCaen.polvo(self, position + Vector2(_largo, 0), 60.0, 14)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(8.0, 0.4)
