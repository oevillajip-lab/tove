class_name TramoLianas
extends Node2D
## Los árboles enormes: del techo que forman cuelgan muchas lianas gruesas que casi no se balancean. Hay que subir todo lo que se
## pueda y saltar a la siguiente. Algunas aguantan y otras se sueltan enseguida (LianaFragil). Los murciélagos se tiran
## para echarlo; en el árbol del medio se descansa. Al reaparecer, las que cayeron vuelven a estar.
## Los lugares están en montana.json. cfg: {disparo_x, x, y (0: el lugar del mundo)}

const DATOS := "res://escenas/mundo_05/montana.json"

var nino: Nino
var atacan: MurcielagosAtacan
var lianas: Array[Liana] = []
var _d := {}
var _o := Vector2.ZERO
var _muerto := false
var _rompio := false


func iniciar(cfg: Dictionary, n: Nino, _esc: Escena) -> void:
	nino = n
	_o = Vector2(float(cfg["x"]), float(cfg["y"]))
	_d = JSON.parse_string(FileAccess.get_file_as_string(DATOS))
	_horqueta(_d["horqueta"])
	_colgar()


## Donde se juntan las ramas del árbol de descanso también se puede parar.
func _horqueta(h: Array) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = Nino.CAPA_RAMAS
	b.collision_mask = 0
	b.add_to_group("ramas")
	var seg := SegmentShape2D.new()
	seg.a = _o + Vector2(h[0], h[2])
	seg.b = _o + Vector2(h[1], h[2] + 12.0)
	var c := CollisionShape2D.new()
	c.shape = seg
	c.one_way_collision = true
	c.one_way_collision_margin = 8.0
	b.add_child(c)
	add_child(b)


func _colgar() -> void:
	for l in lianas:
		if is_instance_valid(l):
			l.queue_free()
	lianas.clear()
	_rompio = false
	for i in _d["lianas"].size():
		var c: Array = _d["lianas"][i]
		var l: Liana = LianaFragil.new() if c[1] else Liana.new()
		var largo: float = _d["largo"] + 46.0 * sin(i * 2.4)       # ninguna termina a la misma altura
		l.armar({"x": _o.x + c[0], "y": _o.y + _d["raiz_y"], "largo": largo, "grosor": 1.35 + 0.2 * sin(i * 1.7), "trepable": true, "dura": true,
			"suelo": [0, _o.y + _d["suelo_y"] + 1010.0]})
		add_child(l)
		lianas.append(l)


func _physics_process(_delta: float) -> void:
	if not nino.activo:
		_muerto = true
		return
	if _muerto:
		_muerto = false
		if nino.global_position.x < _o.x + _d["hasta_x"]:
			_colgar()
		if atacan:
			atacan.queue_free()
			atacan = null
	var x := nino.global_position.x - _o.x
	var aca: bool = nino.global_position.y > _o.y + _d["suelo_y"] - 1300.0 and x > _d["desde_x"] - 60.0 and x < _d["hasta_x"]
	if atacan == null and aca and nino.en_liana():
		atacan = MurcielagosAtacan.new()
		get_parent().add_child(atacan)
		atacan.iniciar(nino)
	if atacan:
		atacan.tregua = x > _d["descanso_x"][0] - 20.0 and x < _d["descanso_x"][1] + 20.0     # en el árbol lo dejan en paz
		if x > _d["hasta_x"] and nino.is_on_floor():
			atacan.irse()
			atacan = null
	# del árbol a la siguiente: la primera que agarra se queda sola, la de atrás se corta
	var mitad: int = _d["lianas"].size() / 2
	if not _rompio and nino.en_liana() and nino._liana.liana == lianas[mitad]:
		_rompio = true
		_cortar(lianas[mitad - 1])


func _cortar(l: Liana) -> void:
	if not is_instance_valid(l):
		return
	l.remove_from_group("lianas")
	Ambiente.tocar(self, "rama_cruje", -4.0, 0.7)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1700.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(l.queue_free)
