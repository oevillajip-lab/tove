class_name RocaTeju
extends Node2D
## Lámina 7 del Mundo 3: arriba, en el campo abierto, se ve un lomo que respira: el Teju Jagua. Se levanta,
## se acerca pesado al borde y empuja una roca gigante. Queda trancada entre el árbol y la pared, vibrando y soltando
## piedritas. El niño ESTIRA la liana que cuelga (agarrarla o tirar hacia atrás) hasta aflojarla;
## la roca avisa y cae al pie del árbol: apartarse. Subido a ella alcanza las ramas altas y la cima.
## Sin la roca, ni las ramas ni el borde quedan a su alcance.
## cfg: {tipo: "roca_teju", x (el borde de la cima), cima_y, suelo_y, arbol_x, disparo_x}

const PASOS := 2                 # pasos completos (cuatro patas) desde donde duerme hasta la roca
const SE_ECHA := 2700.0          # si el niño lo sigue por el campo, acá se echa otra vez a dormir

const ROCA := "res://objetos/roca_teju.png"
const ALTO := 228.0
const ANCHO := 296.0
const HUNDE := 34.0              # lo que se entierra al caer: queda a 194 px, subible de un salto
const DEL_ARBOL := 165.0         # del tronco al centro de la roca (bajo la rama de la derecha)
const TRANCADA := 292.0          # alto sobre el suelo donde se tranca (su centro): se pasa por debajo
const G := 1500.0
const LIANA := "res://vegetacion/lianas/pared_liana_e_390.png"
const LARGO_LIANA := 200.0
const DE_LIANA := Vector2(-165.0, -262.0)   # de dónde cuelga: la rama baja, respecto del pie del árbol

enum Estado { ESPERA, TEJU, VUELA, TRANCADA, AVISO, CAE, ASENTADA }

var nino: Nino
var _estado := Estado.ESPERA
var _roca: Node2D
var _teju: TejuJagua
var _liana: Sprite2D
var _polvo: CPUParticles2D
var _terreno: Terreno
var _cam: Camara
var _borde := 0.0
var _cima_y := 0.0
var _suelo_y := 0.0
var _arbol_x := 0.0
var _disparo_x := 0.0
var _lugar := Vector2.ZERO       # el centro de la roca trancada
var _vel := Vector2.ZERO
var _t := 0.0
var _estiro := 0.0


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno = null) -> void:
	nino = n
	_terreno = terreno
	_borde = float(cfg["x"])
	_cima_y = float(cfg["cima_y"])
	_suelo_y = float(cfg["suelo_y"])
	_arbol_x = float(cfg["arbol_x"])
	_disparo_x = float(cfg.get("disparo_x", _arbol_x - 480.0))
	_lugar = Vector2(_arbol_x + DEL_ARBOL, _suelo_y - TRANCADA)
	z_index = 6
	_roca = Node2D.new()
	_roca.position = Vector2(_borde + 190.0, _cima_y - ALTO * 0.5 + 12.0)
	var sp := Silueta.crear(ROCA, ALTO)
	sp.scale.x = ANCHO / sp.texture.get_width()
	sp.offset = -sp.texture.get_size() * 0.5
	_roca.add_child(sp)
	add_child(_roca)
	# Echado en el pasto, detrás de la roca (el arte ya mira hacia la izquierda)
	_teju = TejuJagua.new()
	_teju.preparar(terreno, n)
	_teju.position = Vector2(_roca.position.x + ANCHO * 0.5 + _teju.frente("empujar") + PASOS * _teju.largo("caminar"), _cima_y + TejuJagua.HUNDE + TejuJagua.ECHADO)
	_teju.z_index = -3               # detrás de la tierra: el borde y el pasto le tapan las patas
	add_child(_teju)
	# La liana que quedó colgando de la rama baja: tirando de ella se afloja el árbol y suelta la roca
	_liana = Silueta.crear(LIANA, LARGO_LIANA)
	_liana.offset.x = -_liana.texture.get_width() * 0.5
	_liana.position = Vector2(_arbol_x, _suelo_y) + DE_LIANA
	_liana.visible = false
	_liana.z_index = -3
	add_child(_liana)
	_polvo = _piedritas()
	add_child(_polvo)


func _piedritas() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 14
	p.lifetime = 0.9
	p.gravity = Vector2(0, 620.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(110.0, 6.0)
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.5
	p.color = Color.BLACK
	p.emitting = false
	return p


func _physics_process(delta: float) -> void:
	if nino == null:
		return
	_t += delta
	match _estado:
		Estado.ESPERA:
			if absf(nino.global_position.x - _arbol_x) <= _arbol_x - _disparo_x and absf(nino.global_position.y - _suelo_y) < 350.0 and nino.is_on_floor():
				_pasar(Estado.TEJU)
				_secuencia_teju()
		Estado.VUELA:
			_volar(delta)
			if _roca.position.y >= _lugar.y:
				_trancar()
		Estado.TRANCADA:
			_trancada(delta)
		Estado.AVISO:   # 1,2 s de crujidos para que el niño se aparte
			_roca.position = _lugar + Vector2(sin(_t * 48.0) * 7.0, _t * 12.0)
			if _t >= 1.2:
				_vel = Vector2.ZERO
				_polvo.emitting = false
				_pasar(Estado.CAE)
		Estado.CAE:
			_volar(delta)
			_roca.rotation = move_toward(_roca.rotation, 0.0, delta * 1.6)
			_aplastar()
			if _roca.position.y >= _abajo():
				_asentar()


func _pasar(e: Estado) -> void:
	_estado = e
	_t = 0.0


func _volar(delta: float) -> void:
	_vel.y += G * delta
	_roca.position += _vel * delta


func _abajo() -> float:
	return _suelo_y + HUNDE - ALTO * 0.5


func _trancar() -> void:
	_pasar(Estado.TRANCADA)
	_roca.position = _lugar
	_liana.visible = true
	_polvo.position = _lugar + Vector2(0, ALTO * 0.45)
	_polvo.emitting = true
	Ambiente.tocar(self, "rama_cruje", -2.0, 0.75)
	Ambiente.tocar(self, "aterrizar", -4.0, 0.5)
	PiedrasQueCaen.polvo(self, _lugar, 150.0, 18)
	_sacudir_arbol(1.0)
	_temblar(10.0, 0.5)


## Vibra de a ratos. El niño junto a la liana la agarra (o tira hacia atrás) y se afloja.
func _trancada(delta: float) -> void:
	var punta := _liana.position.x
	var p := nino.global_position
	var cerca := nino.activo and not nino.congelado and nino.is_on_floor() and absf(p.x - punta) < 100.0 and absf(p.y - _suelo_y) < 100.0
	var tira := cerca and (Input.is_action_pressed("izquierda") or Input.is_action_pressed("bajar") or nino.agarrando())
	var sacude := sin(_t * 26.0) * 2.5 if fmod(_t, 2.2) < 0.45 else 0.0
	if tira:
		sacude = sin(_t * 38.0) * 5.0
		_estiro += delta * 0.9
		nino.global_position.x = maxf(p.x, punta - 70.0)   # no suelta la liana: tira de ella
		if fmod(_t, 0.35) < delta:
			Ambiente.tocar(self, "rama_cruje", -4.0, 0.8 + _estiro * 0.3)
			PiedrasQueCaen.polvo(self, _lugar + Vector2(0, ALTO * 0.4), 120.0, 6)
	else:
		_estiro = maxf(0.0, _estiro - delta * 0.4)
	_roca.position = _lugar + Vector2(sacude, 0.0)
	(_liana.material as ShaderMaterial).set_shader_parameter("mece", (sin(_t * 1.7) * 9.0 - _estiro * 60.0) / _liana.scale.x)
	if _estiro >= 1.0:
		_pasar(Estado.AVISO)
		_sacudir_arbol(1.0)
		Ambiente.tocar(self, "arbol_cae", -3.0, 1.3)
		PiedrasQueCaen.polvo(self, _lugar, 150.0, 16)


func _aplastar() -> void:
	var d := nino.global_position - _roca.position
	if nino.activo and absf(d.x) < ANCHO * 0.5 + 8.0 and d.y > 0.0 and d.y - 130.0 < ALTO * 0.5:
		nino.morir()


## Queda firme al pie del árbol: desde ahora se pisa.
func _asentar() -> void:
	_pasar(Estado.ASENTADA)
	_roca.position.y = _abajo()
	_roca.rotation = 0.0
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_SUELO
	var col := CollisionPolygon2D.new()
	var a := ANCHO * 0.5
	var h := ALTO * 0.5
	col.polygon = PackedVector2Array([Vector2(-a + 2, -h + 42), Vector2(-a + 16, -h + 26), Vector2(-a * 0.45, -h + 5),
		Vector2(a * 0.45, -h + 11), Vector2(a - 14, -h + 34), Vector2(a - 2, -h + 52), Vector2(a - 2, h), Vector2(-a + 2, h)])
	cuerpo.add_child(col)
	_roca.add_child(cuerpo)
	Ambiente.tocar(self, "aterrizar", 0.0, 0.45)
	Ambiente.tocar(self, "arbol_cae", -8.0, 0.7)
	PiedrasQueCaen.polvo(self, Vector2(_roca.position.x, _suelo_y), 190.0, 30)
	_sacudir_arbol(0.8)
	_temblar(14.0, 0.6)


func _sacudir_arbol(fuerza: float) -> void:
	var esc := get_tree().get_first_node_in_group("escena")
	for c in esc.get_children() if esc else []:
		if c is Arbol and absf(c.global_position.x - _arbol_x) < 60.0:
			c.sacudir(_lugar + Vector2(0, -120.0), fuerza)


func _temblar(fuerza: float, segundos: float) -> void:
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.temblar(fuerza, segundos)


## Se corta el control y la vista se abre: arriba solo hay un lomo que respira entre el pasto. Despierta de a una
## las cabezas, se levanta, lo mira, camina hasta la roca y la empuja a tirones. Después se queda mirando, da la
## vuelta a pasos y se va por el campo.
func _secuencia_teju() -> void:
	nino.congelado = true
	nino.velocity.x = 0.0
	nino.mirando = 1.0
	_cam = get_viewport().get_camera_2d() as Camara
	if _cam:
		_cam.encuadrar(self, 800.0, 0.55, 270.0)
	Ambiente.tocar(self, "arbol_cae", -14.0, 0.4)
	await get_tree().create_timer(2.8, false, true).timeout
	Ambiente.tocar(self, "arbol_cae", -9.0, 0.36)
	await _teju.hacer("levantarse")
	await _teju.hacer("mirar", 1, 1.5)
	await _teju.hacer("caminar", PASOS)
	await _teju.hacer("afirmarse")
	_empujar_roca()
	await _teju.hacer("empujar", 2)
	await _teju.hacer("soltar")
	await _teju.hacer("mirar")
	nino.congelado = false           # ya hizo lo suyo: vuelve el control mientras se va
	await _teju.hacer("girar")
	_teju.mirando = -1.0
	await _teju.hacer("caminar", 1)
	if _cam:
		_cam.soltar(self)
	while _teju.position.x < _borde + SE_ECHA:
		await _teju.hacer("caminar", 1, 1.2)
		if _teju_lejos():
			_teju.queue_free()
			return
	await _teju.hacer("levantarse", 1, -1.0)
	_teju.hacer("dormir", 0)


func _teju_lejos() -> bool:
	var medio := get_viewport_rect().size.x / _cam.zoom.x * 0.5 if _cam else 1000.0
	var centro := _cam.get_screen_center_position().x if _cam else nino.global_position.x
	return _teju.position.x - 700.0 > centro + medio


## La roca va pegada a las cabezas que empujan: se arrastra a tirones hasta que pierde apoyo en el borde.
func _empujar_roca() -> void:
	var desde := _roca.position.x
	var crujido := 0.0
	while _roca.position.x > _borde - 60.0:
		await get_tree().physics_frame
		var x := minf(_roca.position.x, _teju.position.x - _teju.frente() - ANCHO * 0.5)
		crujido += _roca.position.x - x
		_roca.position.x = x
		_roca.rotation = -0.05 * clampf((desde - x) / 265.0, 0.0, 1.0)
		if crujido > 60.0:
			crujido = 0.0
			Ambiente.tocar(self, "aterrizar", -7.0, 0.5)
			PiedrasQueCaen.polvo(self, _roca.position + Vector2(-60.0, ALTO * 0.45), 160.0, 8)
	var tw := create_tween()
	tw.tween_property(_roca, "rotation", -0.3, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	var caida := _lugar.y - _roca.position.y
	_vel = Vector2((_lugar.x - _roca.position.x) / sqrt(2.0 * caida / G), 0.0)
	Ambiente.tocar(self, "arbol_cae", -4.0, 0.75)
	_pasar(Estado.VUELA)
