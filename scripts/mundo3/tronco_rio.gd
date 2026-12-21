class_name TroncoRio
extends Node2D
## Lámina 6 del Mundo 3: tronco en la orilla que el niño empuja al agua y se sube encima
## para cruzar flotando durante ~10 segundos hasta la otra orilla del río.
## cfg: {tipo: "tronco_rio", x, destino_x, agua_y, duracion}

var nino: Nino
var _x0 := 0.0
var _x1 := 0.0
var _agua_y := 0.0
var _vel_rio := 240.0
var _tronco: Node2D
var _agua: Agua
var _fx: Efectos
var _en_agua := false
var _llego := false
var _ola_t := 0.0
var _t := 0.0


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	_x0 = float(cfg["x"])
	_x1 = float(cfg.get("destino_x", _x0 + 2400.0))
	_agua_y = float(cfg["agua_y"])
	var dur := float(cfg.get("duracion", 10.0))
	_vel_rio = maxf(120.0, (_x1 - _x0) / maxf(dur, 2.0))
	z_index = 6

	_tronco = Node2D.new()
	_tronco.position = Vector2(_x0 - 85.0, _agua_y - 16.0)
	add_child(_tronco)
	var sp := Silueta.crear("res://objetos/tronco_chico.png", 52.0)
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.55)
	_tronco.add_child(sp)

	var col_body := StaticBody2D.new()
	col_body.collision_layer = Nino.CAPA_SUELO
	var col := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(270.0, 26.0)
	col.shape = forma
	col_body.add_child(col)
	_tronco.add_child(col_body)


func _ready() -> void:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	if esc:
		_agua = esc.agua_en((_x0 + _x1) * 0.5)
	_fx = get_tree().get_first_node_in_group("efectos") as Efectos


func _physics_process(delta: float) -> void:
	if nino == null:
		return
	_t += delta
	# 1) Empujar el tronco desde la orilla al agua avanzando contra él
	if not _en_agua and nino.activo and nino.is_on_floor():
		var dx := _tronco.position.x - nino.global_position.x
		if dx > 10.0 and dx < 165.0 and Input.is_action_pressed("derecha"):
			_tronco.position.x += 130.0 * delta
			if _tronco.position.x >= _x0 + 95.0:
				_en_agua = true
				Ambiente.tocar(self, "chapuzon", -6.0, 0.9)
				if _agua:
					_agua.onda(_tronco.position.x, 1.4)
				if _fx:
					_fx.salpicar(Vector2(_tronco.position.x, _agua_y), "grande", 1.1)

	# 2) En el agua: cuando el niño se sube encima, avanza suavemente por el río ~10 s hasta la otra orilla
	if _en_agua:
		var encima := nino.is_on_floor() and absf(nino.global_position.x - _tronco.position.x) < 145.0 and absf(nino.global_position.y - _tronco.position.y) < 55.0
		var y_meta := _agua_y - 6.0 + (8.0 if encima else 0.0) + sin(_t * 3.4) * 3.0
		_tronco.position.y = lerpf(_tronco.position.y, y_meta, delta * 8.0)
		_tronco.rotation = sin(_t * 2.2) * 0.025
		if not _llego and encima:
			var paso := _vel_rio * delta
			_tronco.position.x = minf(_tronco.position.x + paso, _x1 - 120.0)
			nino.global_position.x += paso
			_ola_t -= delta
			if _ola_t <= 0.0:
				_ola_t = 0.55
				if _agua:
					_agua.onda(_tronco.position.x + 90.0, 0.55)
				if _fx:
					_fx.salpicar(Vector2(_tronco.position.x - 95.0, _agua_y), "chica", 0.55)
			if _tronco.position.x >= _x1 - 125.0:
				_llego = true
				Ambiente.tocar(self, "aterrizar", -10.0, 0.9)
