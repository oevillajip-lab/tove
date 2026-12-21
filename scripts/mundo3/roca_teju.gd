class_name RocaTeju
extends Node2D
## Lámina 7 del Mundo 3: Teju Jagua empuja una roca grande con física real (RigidBody2D).
## La roca rueda, cae rebotando y queda trancada entre las lianas del árbol, vibrando y soltando
## partículas. El niño agarra la liana colgante suelta y ESTIRA (deslizar hacia atrás / mantener)
## hasta aflojarla; la roca avisa con crujido (hay que apartarse para que no aplaste), cae con
## gravedad real al pie del árbol y sirve de escalón sólido para trepar hasta arriba donde está Teju Jagua.
## cfg: {tipo: "roca_teju", x, cima_y, suelo_y, arbol_x, disparo_x}

enum Estado { ESPERA, TEJU_EMPUJA, TRANCADA, AVISO_CAIDA, CAYENDO_FINAL, ASENTADA }

var nino: Nino
var _estado := Estado.ESPERA
var _roca: RigidBody2D
var _teju: Animado
var _liana_suelta: Line2D
var _polvo: CPUParticles2D
var _x_cima := 0.0
var _cima_y := 0.0
var _suelo_y := 0.0
var _arbol_x := 0.0
var _disparo_x := 0.0
var _cam: Camara
var _trancada_pos := Vector2.ZERO
var _t := 0.0
var _estiro := 0.0
var _vibra_t := 0.0


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	_x_cima = float(cfg["x"])
	_cima_y = float(cfg["cima_y"])
	_suelo_y = float(cfg["suelo_y"])
	_arbol_x = float(cfg.get("arbol_x", _x_cima - 135.0))
	_disparo_x = float(cfg.get("disparo_x", _arbol_x - 380.0))
	_trancada_pos = Vector2(_arbol_x + 12.0, _suelo_y - 210.0)
	z_index = 6

	# Teju Jagua imponente en la cima: mirando = 1.0 porque el arte ya mira hacia la izquierda (de frente al niño)
	_teju = Animado.new()
	_teju.cargar("res://mitos/teju_jagua")
	_teju.tam = 1.15
	_teju.mirando = 1.0
	_teju.giro_suave = 0.65
	_teju.position = Vector2(_x_cima + 145.0, _cima_y + 210.0)   # asoma desde detrás del borde
	_teju.z_index = -3                                           # detrás de la tierra al asomar
	_teju.poner("asomar" if _teju.datos.has("asomar") else "quieto", 0)
	add_child(_teju)

	# Roca grande con física real RigidBody2D + rebote y fricción
	_roca = RigidBody2D.new()
	_roca.position = Vector2(_x_cima - 25.0, _cima_y - 52.0)
	_roca.mass = 8.0
	_roca.gravity_scale = 1.35
	_roca.collision_layer = Nino.CAPA_SUELO
	_roca.collision_mask = Nino.CAPA_SUELO
	_roca.freeze = true
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.28
	mat.friction = 0.65
	_roca.physics_material_override = mat
	var sp := Silueta.crear("res://objetos/piedras/piedra_5.png", 125.0)
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.5)
	_roca.add_child(sp)
	var col := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 54.0
	col.shape = forma
	_roca.add_child(col)
	add_child(_roca)

	# Liana colgante suelta debajo de la roca trancada (se estira para soltarla)
	_liana_suelta = Line2D.new()
	_liana_suelta.default_color = Color.BLACK
	_liana_suelta.width = 7.0
	_liana_suelta.visible = false
	add_child(_liana_suelta)

	# Partículas de polvo/piedritas cayendo de arriba mientras está floja
	_polvo = CPUParticles2D.new()
	_polvo.amount = 14
	_polvo.lifetime = 0.9
	_polvo.gravity = Vector2(0, 620.0)
	_polvo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_polvo.emission_rect_extents = Vector2(36.0, 6.0)
	_polvo.scale_amount_min = 2.5
	_polvo.scale_amount_max = 5.5
	_polvo.color = Color.BLACK
	_polvo.emitting = false
	add_child(_polvo)


func _physics_process(delta: float) -> void:
	if nino == null:
		return
	_t += delta

	match _estado:
		Estado.ESPERA:
			if nino.global_position.x >= _disparo_x and absf(nino.global_position.y - _suelo_y) < 350.0:
				_estado = Estado.TEJU_EMPUJA
				_t = 0.0
				_secuencia_teju()

		Estado.TEJU_EMPUJA:
			# Cuando la roca rodando/cayendo con RigidBody2D pasa por las lianas del árbol, se tranca ahí
			if not _roca.freeze and _roca.position.y >= _trancada_pos.y - 12.0:
				_roca.freeze = true
				_roca.linear_velocity = Vector2.ZERO
				_roca.angular_velocity = 0.0
				_roca.position = _trancada_pos
				_estado = Estado.TRANCADA
				_t = 0.0
				_liana_suelta.visible = true
				_polvo.position = _trancada_pos + Vector2(0, 42.0)
				_polvo.emitting = true
				Ambiente.tocar(self, "rama_cruje", -2.0, 0.75)
				PiedrasQueCaen.polvo(self, _trancada_pos, 75.0, 14)
				# Al caer y trancarse la roca, devuelve control y la cámara vuelve suave al niño
				nino.congelado = false
				if _cam:
					_cam.soltar(self)
				# Teju Jagua mira un instante más, gira suave y se retira caminando
				var tw_fin := create_tween()
				tw_fin.tween_interval(1.1)
				tw_fin.tween_callback(func():
					_teju.mirando = -1.0
					_teju.poner("caminar", -1, 0.75))
				tw_fin.tween_property(_teju, "position:x", _x_cima + 950.0, 7.5)
				tw_fin.tween_callback(_teju.queue_free)

		Estado.TRANCADA:
			# Vibra de a ratos indicando que está a punto de caer
			_vibra_t += delta
			var sacude := sin(_t * 26.0) * 2.5 if fmod(_vibra_t, 2.2) < 0.45 else 0.0
			_roca.position = _trancada_pos + Vector2(sacude, 0.0)
			# Dibujar la liana colgante moviéndose suave
			var punta := _trancada_pos + Vector2(-45.0 - _estiro * 28.0 + sin(_t * 3.1) * 8.0, 155.0)
			var medio := (_trancada_pos + punta) * 0.5 + Vector2(sin(_t * 3.1) * 5.0, 10.0)
			_liana_suelta.points = PackedVector2Array([_trancada_pos + Vector2(-18.0, 15.0), medio, punta])

			# El niño agarra la liana y ESTIRA (deslizando hacia atrás / izquierda junto a ella)
			var cerca := nino.activo and nino.is_on_floor() and absf(nino.global_position.x - punta.x) < 110.0 and absf(nino.global_position.y - _suelo_y) < 100.0
			if cerca and (Input.is_action_pressed("izquierda") or Input.is_action_pressed("bajar") or Gestos.agarrando):
				_estiro = minf(1.0, _estiro + delta * 0.9)
				_roca.position = _trancada_pos + Vector2(sin(_t * 38.0) * 6.0, 0.0)
				if fmod(_t, 0.35) < delta:
					Ambiente.tocar(self, "rama_cruje", -4.0, 0.8 + _estiro * 0.3)
					PiedrasQueCaen.polvo(self, _trancada_pos, 50.0, 6)
				if _estiro >= 1.0:
					_estado = Estado.AVISO_CAIDA
					_t = 0.0
					Ambiente.tocar(self, "arbol_cae", -3.0, 1.3)
					PiedrasQueCaen.polvo(self, _trancada_pos, 90.0, 16)
			else:
				_estiro = maxf(0.0, _estiro - delta * 0.4)

		Estado.AVISO_CAIDA:
			# 1.1 s de aviso (crujido + vibración fuerte) para que el niño se aparte y no lo aplaste
			_roca.position = _trancada_pos + Vector2(sin(_t * 48.0) * 8.0, _t * 14.0)
			if _t >= 1.1:
				_estado = Estado.CAYENDO_FINAL
				_t = 0.0
				_liana_suelta.visible = false
				_polvo.emitting = false
				_roca.freeze = false
				_roca.linear_velocity = Vector2(-28.0, 120.0)
				_roca.angular_velocity = -2.2

		Estado.CAYENDO_FINAL:
			# Si cae encima del niño, lo aplasta (muere y reaparece en el punto de control)
			if nino.activo and _roca.linear_velocity.y > 140.0 and _roca.position.distance_to(nino.global_position + Vector2(0, -60.0)) < 75.0:
				nino.morir()
			if _t > 0.35 and _roca.linear_velocity.length() < 28.0:
				_estado = Estado.ASENTADA
				_roca.freeze = true   # queda firme al pie del árbol para subirse y alcanzar la rama!
				Ambiente.tocar(self, "aterrizar", -2.0, 0.55)
				PiedrasQueCaen.polvo(self, _roca.position + Vector2(0, 48.0), 110.0, 18)
				var cam := get_viewport().get_camera_2d()
				if cam and cam.has_method("temblar"):
					cam.temblar(7.0, 0.4)


func _secuencia_teju() -> void:
	# Se abre y sube la cámara para mostrar a Teju Jagua imponente de frente arriba
	nino.congelado = true
	nino.velocity.x = 0.0
	nino.mirando = 1.0
	_cam = get_viewport().get_camera_2d() as Camara
	if _cam:
		_cam.encuadrar(self, 310.0, 0.72, 300.0)
	Ambiente.tocar(self, "arbol_cae", -12.0, 0.45)

	var tw := create_tween()
	# 1) Asoma imponente desde el borde mirando de frente al niño
	tw.tween_property(_teju, "position:y", _cima_y + 8.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_teju.z_index = 0
		_teju.poner("mirar" if _teju.datos.has("mirar") else "quieto"))
	tw.tween_interval(1.4)
	# 2) Se acerca despacio a la roca y empuja con la cabeza
	tw.tween_callback(func(): _teju.poner("caminar", -1, 0.85))
	tw.tween_property(_teju, "position:x", _x_cima + 48.0, 1.05)
	tw.tween_callback(func():
		_teju.poner("empujar" if _teju.datos.has("empujar") else "mirar")
		Ambiente.tocar(self, "aterrizar", -6.0, 0.55))
	# Primer empujón con la cabeza
	tw.tween_property(_roca, "position:x", _x_cima - 48.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_roca, "rotation", -0.35, 0.45)
	tw.tween_interval(0.35)
	# Segundo empujón: la roca se libera con física real RigidBody2D y rueda cayendo por el borde!
	tw.tween_callback(func():
		_roca.freeze = false
		_roca.linear_velocity = Vector2(-195.0, -40.0)
		_roca.angular_velocity = -4.2
		Ambiente.tocar(self, "arbol_cae", -4.0, 0.75)
		PiedrasQueCaen.polvo(self, _roca.position, 80.0, 12))
