class_name EventoKurupi
extends Node2D
## D48. Dos golpes en el amarre. Kurupi muestra el primero y el niño resuelve el segundo.
## El atlas se hornea desde el modelo 3D con las animaciones de Mixamo del proyecto.
var _n: Nino
var _cam: Camara
var _gato := Animado.new()
var _guardian := Sprite2D.new()
var _luz := Sprite2D.new()
var _piedra := Sprite2D.new()
var _soga: Liana
var _reloj := 0.0
var _paso := 0
var _destino: Vector2
var _origen := Vector2(63, -278)

func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	_n = n
	_cam = get_viewport().get_camera_2d() as Camara
	global_position = Vector2(cfg.x, cfg.y)
	z_index = 4
	for l in esc.get_tree().get_nodes_in_group("lianas"):
		if absf(l.global_position.x - cfg.liana_x) < 90:
			_soga = l
			break
	if not _soga:
		push_error("Falta la liana de Kurupi en ", cfg.liana_x)
		for pieza in [_gato, _luz, _guardian, _piedra]:
			pieza.free()
		queue_free()
		return
	if _soga.is_in_group("lianas"):
		_soga.remove_from_group("lianas")
	_soga.scale.y = 0.13
	_destino = to_local(_soga.global_position) + Vector2(0, 34)
	n.congelado = true
	n.mirando = 1
	if _cam:
		_cam.encuadrar(self, 485, 0.85, 65)
	var halo := GradientTexture2D.new()
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1, 0.5)
	halo.gradient = Gradient.new()
	halo.gradient.colors = PackedColorArray([Color(0.69, 0.81, 1, 0.55), Color(0.49, 0.68, 0.9, 0)])
	_luz.texture = halo
	Tramado.poner(_luz, halo)
	_luz.scale = Vector2(18, 13)
	_luz.position = Vector2(-55, -165)
	_luz.z_index = -5
	add_child(_luz)
	_guardian.texture = preload("res://mitos/kurupi/kurupi.png")
	_guardian.hframes = 8
	_guardian.vframes = 10
	_guardian.offset.y = -134
	_guardian.scale = Vector2.ONE * 1.3
	add_child(_guardian)
	add_child(_gato)
	_gato.cargar("res://animales/jaguar")
	_gato.mirando = -1
	_gato.giro_suave = 0.45
	_gato.poner("correr")
	_piedra.texture = preload("res://objetos/piedras/piedra_1.png")
	_piedra.modulate = Color.BLACK
	_piedra.scale = Vector2.ONE * 31 / _piedra.texture.get_width()
	_piedra.hide()
	add_child(_piedra)
	Ambiente.tocar(self, "jaguar_rugido", -4)
	_animar(0.0)

func _animar(t: float) -> void:
	var entrada := smoothstep(0.0, 1.0, maxf(0.0, 1.0 - t / 2.8))
	var salida := smoothstep(0.0, 1.0, clampf((t - 7.6) / 2.4, 0.0, 1.0))
	var marcha := maxf(entrada, salida)
	_luz.modulate.a = smoothstep(0.0, 2.2, t) * (1 - smoothstep(7.4, 10, t))
	_guardian.position.x = 584 * marcha
	# giro suave de Kurupí en lugar de flip brusco en un solo cuadro
	var giro := lerpf(-1.0, 1.0, smoothstep(3.05, 3.65, t))
	_guardian.flip_h = false
	_guardian.scale.x = 1.3 * ((0.06 if giro >= 0.0 else -0.06) if absf(giro) < 0.06 else giro)
	_guardian.frame = int(t * 20 / 1.4) % 20 if marcha > 0 else 20 + clampi(int((t-3.35)*13),0,59)
	_guardian.modulate.a = 1 - smoothstep(0.72, 1, marcha)
	var gato_ent := smoothstep(0.0, 1.0, maxf(0.0, 1.0 - t / 2.35))
	_gato.position.x = -174 + 747 * maxf(gato_ent, salida)
	_gato.position.y = 11 - _gato.pies_en(_gato.animation, _gato.frame)
	_gato.modulate.a = smoothstep(0, 0.34, t) * (1 - smoothstep(9.25, 10, t))
	if t >= 5.65 and t < 6.4:
		var f := (t - 5.65) / 0.75
		_piedra.show()
		_piedra.position = _origen.lerp(_destino, f) - Vector2(0, 126 * 4 * f * (1-f))

func _physics_process(delta: float) -> void:
	_reloj += delta
	_animar(_reloj)
	if _paso == 0 and _reloj >= 2.35:
		_paso = 1
		_gato.poner("mirar_abajo", 0)
		Ambiente.tocar(self, "hojas", -3, 0.7)
	elif _paso == 1 and _reloj >= 6.4:
		_paso = 2
		_piedra.hide()
		_aflojar(0.49)
	elif _paso == 2 and _reloj >= 7.6:
		_paso = 3
		_gato.mirando = 1
		_gato.poner("correr")
	if _reloj >= 10 or not _n.activo:
		_n.congelado = false
		if _cam:
			_cam.soltar(self)
		set_physics_process(false)
		hide()
		add_to_group("blancos")

func _aflojar(fraccion: float) -> void:
	Ambiente.tocar(_soga, "liana", -1)
	PiedrasQueCaen.polvo(_soga, _soga.global_position, 42, 8, true)
	if _cam:
		_cam.temblar(4, 0.25)
	var tw := _soga.create_tween()
	tw.tween_property(_soga, "scale:y", fraccion, 0.64).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if fraccion == 1:
		tw.tween_callback(_soga.add_to_group.bind("lianas"))

func golpeado(pos: Vector2) -> bool:
	var local := pos - _soga.global_position
	if absf(local.x) > 80 or local.y < -48 or local.y > 50 + _soga.largo * _soga.scale.y:
		return false
	remove_from_group("blancos")
	_aflojar(1)
	queue_free()
	return true
