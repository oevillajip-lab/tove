class_name TroncoAtado
extends RamaPartida
## Un árbol seco a medio caer al borde del barranco (Mundo 3, C11): ya no lo sostienen sus raíces,
## lo aguantan unas lianas que cuelgan del árbol vivo de al lado. Tapa el paso. Empujándolo
## (NinoEmpujar) se inclina y las lianas se tensan. Es pesado para un niño: con cada esfuerzo sostenido
## se corta una sola liana, el árbol rebota y lo echa atrás; hay que soltar y volver a empujar. Con la
## última cae y queda de puente. Si afloja antes de que se corte, el árbol vuelve a donde estaba.
## Mientras cae el niño se queda mirando: nunca corre al vacío antes de que haya puente.
## cfg: {tipo: "tronco_atado", x, y (el pie), largo, recostado (grados, -90 = derecho),
##       arbol_x (de dónde cuelgan las lianas), amarres_y: [alturas en ese árbol]}

const ARBOL := "res://vegetacion/frente/arbol_seco.png"
const TRONCO := Rect2(125.0, 112.0, 310.0, 1028.0)   # el árbol dentro de la imagen
const EJE := 276.0               # x del medio del tronco en la imagen
const MADERA := 21.0             # medio grosor del tronco ya en el juego
const CEDE := 15.0               # grados que se inclina antes de soltarse
const ESFUERZO := [1.7, 2.2, 2.7]   # s seguidos empujando para cortar cada liana: cada vez cuesta más
const DESCANSO := 1.0            # s sin poder empujar después del rebote
const LIANAS := ["res://vegetacion/lianas/tramo_0_00.png", "res://vegetacion/lianas/tramo_6_00.png", "res://vegetacion/lianas/tramo_3_00.png"]

var _lianas: Array[Dictionary] = []    # {linea, ancla, dist, rota}
var _cuerpo: StaticBody2D
var _reloj := 0.0
var _fuerza := 0.0                     # el esfuerzo de ahora (0..1): al llegar a 1 se corta una liana
var _inclina := 0.0                    # cuánto está inclinado (0..1), con su rebote
var _vaiven := 0.0
var _descansa := 0.0
var _soltar := false                   # tiene que dejar de empujar antes de otro intento
var _empujado := false


func iniciar(cfg: Dictionary, n: Nino) -> void:
	super(cfg, n)
	add_to_group("empujables")
	var alturas: Array = cfg.get("amarres_y", [-80.0, 0.0, 60.0])
	for i in alturas.size():
		var y := float(alturas[i])
		var l := Line2D.new()
		l.texture = load(LIANAS[i % LIANAS.size()])
		l.texture_mode = Line2D.LINE_TEXTURE_TILE
		l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		l.default_color = Color.BLACK
		l.width = [92.0, 78.0, 70.0][i % 3]
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.top_level = true
		l.z_index = 2
		add_child(l)
		_lianas.append({"linea": l, "ancla": Vector2(float(cfg["arbol_x"]), y), "dist": position.y - y + 24.0 + i * 8.0, "rota": -1.0})
	_cuerpo = StaticBody2D.new()       # parado tapa el paso; recién caído se pisa (RamaPartida._asentar)
	_cuerpo.collision_layer = Nino.CAPA_SUELO
	_cuerpo.collision_mask = 0
	var forma := RectangleShape2D.new()
	forma.size = Vector2(_largo, MADERA * 2.0)
	var c := CollisionShape2D.new()
	c.shape = forma
	c.position = Vector2(_largo * 0.5, MADERA)
	_cuerpo.add_child(c)
	add_child(_cuerpo)


## El árbol seco acostado hacia +x: el lomo a ras de y = 0, el pie un poco metido en la tierra.
func _vestir() -> void:
	var k := (_largo + 40.0) / TRONCO.size.y
	var s := Silueta.crear(ARBOL, 10.0)
	s.region_enabled = true
	s.region_rect = TRONCO
	s.scale = Vector2.ONE * k
	s.rotation = PI / 2.0
	s.offset = Vector2(-(EJE - TRONCO.position.x), -TRONCO.size.y)
	s.position = Vector2(-40.0, MADERA)
	add_child(s)
	for r in [[-34.0, 0.16, 2.0], [30.0, 0.13, -2.6]]:   # raíces arrancadas en el pie
		var raiz := Silueta.crear("res://vegetacion/colgantes/raices_3.png", 1.0)
		raiz.scale = Vector2.ONE * float(r[1])
		raiz.offset = Vector2(-raiz.texture.get_width() * 0.5, 0.0)
		raiz.position = Vector2(4.0, MADERA)
		raiz.rotation = PI / 2.0 + deg_to_rad(float(r[0]))
		add_child(raiz)


func se_empuja() -> bool:
	return estado == Estado.RECOSTADO and _descansa <= 0.0 and not _soltar


func cara_empuje() -> Vector2:
	var a := deg_to_rad(rotation_degrees)     # el lomo mira al niño: ahí apoya las manos, a 70 px del suelo
	return Vector2(global_position.x + 70.0 * cos(a) / maxf(0.2, -sin(a)), global_position.y - 6.0)


func empujar(delta: float) -> void:
	_empujado = true
	_fuerza += delta / float(ESFUERZO[mini(_rotas(), ESFUERZO.size() - 1)])


func _physics_process(delta: float) -> void:
	_colgar(delta)
	if estado != Estado.RECOSTADO:
		return
	_reloj += delta
	_descansa = maxf(0.0, _descansa - delta)
	if _descansa <= 0.0 and not Input.is_action_pressed("derecha"):
		_soltar = false
	if not _empujado:                          # aflojó: el árbol lo vence y vuelve
		_fuerza = maxf(0.0, _fuerza - delta * 0.7)
	var tiembla := sin(_reloj * 31.0) * (0.2 + 0.5 * _fuerza) if _empujado else 0.0
	_empujado = false
	var rotas := _rotas()
	_vaiven += ((rotas * 0.24 + _fuerza * 0.32 - _inclina) * 90.0 - _vaiven * 5.0) * delta
	_inclina += _vaiven * delta
	rotation_degrees = _recostado + CEDE * _inclina + sin(_reloj * 1.7) * 0.5 + tiembla
	if _fuerza < 1.0:
		return
	_cortar(_lianas[rotas])
	if rotas + 1 < _lianas.size():
		_rebotar()
		return
	_recostado = rotation_degrees
	_cuerpo.queue_free()
	nino.congelado = true
	_caer()


func _rotas() -> int:
	return _lianas.filter(func(l): return l["rota"] >= 0.0).size()


## Se cortó una liana pero las otras aguantan: el árbol rebota y el niño retrocede, sin aire.
func _rebotar() -> void:
	_fuerza = 0.0
	_vaiven = -1.6
	_descansa = DESCANSO
	_soltar = true
	nino.velocity.x = -190.0
	nino.golpe = 0.7


func _cortar(l: Dictionary) -> void:
	l["rota"] = 0.0
	Ambiente.tocar(self, "rama_cruje", -3.0, 1.25)
	Ambiente.tocar(self, "liana", -4.0, 0.8)
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if fx:
		fx.hojitas(l["ancla"] + Vector2(70.0, 20.0), 7, 0.8)


func _asentar() -> void:
	super()
	nino.congelado = false


## Las lianas del árbol vivo al seco: flojas hacen panza; al empujar se tensan; cortadas,
## la mitad queda colgando del árbol y se mece.
func _colgar(delta: float) -> void:
	for l in _lianas:
		var a: Vector2 = l["ancla"]
		var pts := PackedVector2Array()
		if l["rota"] < 0.0:
			var b := to_global(Vector2(float(l["dist"]), MADERA))
			var panza := lerpf(46.0, 4.0, clampf(_inclina * 2.0, 0.0, 1.0)) + sin(_reloj * 1.3 + a.y) * 3.0
			for i in 15:
				var f := i / 14.0
				pts.append(a.lerp(b, f) + Vector2(0.0, sin(f * PI) * panza))
		else:
			l["rota"] += delta
			var t: float = l["rota"]
			var ang := 1.15 * exp(-t * 0.9) * cos(t * 3.4) + sin(t * 0.9) * 0.03
			var largo := 118.0
			for i in 9:
				var f := i / 8.0
				pts.append(a + Vector2(sin(ang * (0.6 + f * 0.4)), cos(ang * (0.6 + f * 0.4))) * largo * f)
		(l["linea"] as Line2D).points = pts
