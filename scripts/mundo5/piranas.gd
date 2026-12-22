class_name CharcoPiranas
extends Node2D
## Tramo 5 del Mundo 5: charco profundo con pirañas.
## Al acercarte cae un fruto y el agua hierve (aviso sin texto).
## Hay un tronco liviano en la orilla izquierda que el niño empuja al agua con doble toque y avanzando;
## el tronco flota y se traba como puente (se hunde despacio si te quedás parado encima).
## Tirando una piedra hacia la otra punta del charco, las pirañas se amontonan allá unos segundos
## para dejarte cruzar sin peligro.
## cfg: {tipo: "piranas", x, ancho, agua_y}

var nino: Nino
var _x0 := 0.0
var _x1 := 0.0
var _agua_y := 0.0
var _agua: Agua
var _fx: Efectos
var _tronco: Node2D
var _tronco_col: StaticBody2D
var _en_agua := false
var _distraidas := 0.0
var _foco_x := 0.0
var _aviso_hecho := false
var _hervor_t := 0.0
var _hundir := 0.0


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	_x0 = float(cfg.get("x", cfg.get("x0", 0.0)))
	_x1 = _x0 + float(cfg.get("ancho", 900.0)) if cfg.has("ancho") else float(cfg.get("x1", _x0 + 900.0))
	_agua_y = float(cfg["agua_y"])
	_foco_x = (_x0 + _x1) * 0.5
	z_index = 6
	add_to_group("oyentes")
	add_to_group("blancos")

	# Tronco liviano en la orilla izquierda: el niño lo empuja al agua avanzando contra él
	_tronco = Node2D.new()
	_tronco.position = Vector2(_x0 - 110.0, _agua_y - 16.0)
	add_child(_tronco)
	var sp := Silueta.crear("res://objetos/tronco_chico.png", 44.0)
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.55)
	_tronco.add_child(sp)
	_tronco_col = StaticBody2D.new()
	_tronco_col.collision_layer = Nino.CAPA_SUELO
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(260.0, 26.0)
	col.shape = forma
	_tronco_col.add_child(col)
	_tronco.add_child(_tronco_col)


func _ready() -> void:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	if esc:
		_agua = esc.agua_en((_x0 + _x1) * 0.5)
	_fx = get_tree().get_first_node_in_group("efectos") as Efectos


## Una piedra tirada al agua atrae a las pirañas hacia donde cayó durante 5 segundos.
func oir(pos: Vector2, _fuerza: float) -> void:
	if pos.x >= _x0 - 80.0 and pos.x <= _x1 + 80.0 and absf(pos.y - _agua_y) < 350.0:
		_distraidas = 5.5
		_foco_x = clampf(pos.x, _x0 + 60.0, _x1 - 60.0)
		_hervir(_foco_x, 1.3)


func golpeado(pos: Vector2) -> bool:
	if pos.x >= _x0 - 40.0 and pos.x <= _x1 + 40.0 and absf(pos.y - _agua_y) < 160.0:
		oir(pos, 1.0)
		return true
	return false


func _physics_process(delta: float) -> void:
	if nino == null:
		return
	# Aviso natural al acercarse: cae un fruto y el agua hierve
	if not _aviso_hecho and absf(nino.global_position.x - _x0) < 420.0:
		_aviso_hecho = true
		_hervir((_x0 + _x1) * 0.5, 1.4)
		Ambiente.tocar(self, "chapuzon", -8.0, 1.4)

	# Empujar el tronco chico al agua (avanzando contra él sin saltar)
	if not _en_agua and nino.activo and nino.is_on_floor():
		var dx := _tronco.position.x - nino.global_position.x
		if dx > 20.0 and dx < 160.0 and Input.is_action_pressed("derecha"):
			_tronco.position.x += 125.0 * delta
			if _tronco.position.x >= _x0 + 180.0:
				_en_agua = true
				_hervir(_tronco.position.x, 1.0)
				var tw := _tronco.create_tween()
				tw.tween_property(_tronco, "position:x", (_x0 + _x1) * 0.5, 1.1).set_ease(Tween.EASE_OUT)

	# Si el niño pisa el tronco en el agua, se hunde despacio bajo su peso
	if _en_agua:
		var encima := nino.is_on_floor() and absf(nino.global_position.x - _tronco.position.x) < 140.0 and absf(nino.global_position.y - _tronco.position.y) < 45.0
		_hundir = move_toward(_hundir, 22.0 if encima else 0.0, delta * (9.0 if encima else 14.0))
		_tronco.position.y = _agua_y - 6.0 + _hundir + sin(Time.get_ticks_msec() * 0.004) * 2.5

	# Hervor de pirañas
	_distraidas = maxf(0.0, _distraidas - delta)
	_hervor_t -= delta
	if _hervor_t <= 0.0 and absf(nino.global_position.x - (_x0 + _x1) * 0.5) < 950.0:
		_hervor_t = 0.55 if _distraidas > 0.0 else 1.4
		var hx := _foco_x + randf_range(-50.0, 50.0) if _distraidas > 0.0 else randf_range(_x0 + 80.0, _x1 - 80.0)
		_hervir(hx, 0.9 if _distraidas > 0.0 else 0.65)

	# Si el niño entra al agua con pirañas activas cerca, lo atacan (muere y reaparece)
	if nino.activo and nino.en_agua and nino.global_position.x > _x0 + 20.0 and nino.global_position.x < _x1 - 20.0:
		if _distraidas <= 0.0 or absf(nino.global_position.x - _foco_x) < 140.0:
			_hervir(nino.global_position.x, 1.6)
			nino.morir()


func _hervir(x: float, fuerza: float) -> void:
	if _agua:
		_agua.onda(x, fuerza)
	if _fx:
		_fx.salpicar(Vector2(x, _agua_y), "grande" if fuerza > 1.1 else "chica", fuerza)
