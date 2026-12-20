class_name PiezaQueCae
extends Node2D
## Una pieza del terreno que se suelta, cae y queda (un bloque sostenido por una cuña, una
## rama, rocas de un derrumbe). Siempre se pisa: sostenida y caída. Avisa antes de caer
## (tiembla, polvo y piedritas) para que se vea la causa. Lo que cae queda caído aunque el
## niño muera: el mundo cambió. Si el niño está debajo cuando cae, lo aplasta.
## cfg: {tipo: "cae", pieza, alto, x, y (base, sostenida), giro (grados),
##       destino_x, destino_y, destino_giro, disparo: "golpe" | "pisar", cuna: [dx, dy] (golpe),
##       pieza_final (opcional: cómo queda al asentarse, p. ej. el bloque asentado),
##       sin_cuna (la piedra tiene que pegarle a la pieza misma), golpes (cuántos hasta soltarse),
##       grupo (para que un evento la encuentre), oculta (no está hasta que un evento la trae: traer())}
## La cuña es un blanco (grupo "blancos"): una piedra tirada que la toca la suelta.

const AVISO := 0.8                 # s temblando antes de caer
const GRAVEDAD := 1600.0

var cayo := false
var _sprite: Sprite2D
var _cuerpo: StaticBody2D
var _cuna: Sprite2D
var _desde := Transform2D.IDENTITY
var _hasta := Transform2D.IDENTITY
var _t := -1.0                     # -1 quieta; 0.. temblando y cayendo
var _dur := 1.0
var _disparo := "golpe"
var _pisado := false
var _final := ""
var _alto := 140.0
var _aviso := 0.5                  # s hasta las próximas piedritas de aviso
var _sin_cuna := false
var _golpes := 1
const CERCA := 420.0               # desde acá el niño ve que la cuña está floja


func armar(cfg: Dictionary) -> void:
	z_index = 5
	_disparo = String(cfg.get("disparo", "golpe"))
	var giro := deg_to_rad(float(cfg.get("giro", 0.0)))
	_desde = Transform2D(giro, Vector2(float(cfg["x"]), float(cfg["y"])))
	_hasta = Transform2D(deg_to_rad(float(cfg.get("destino_giro", 0.0))),
		Vector2(float(cfg.get("destino_x", cfg["x"])), float(cfg.get("destino_y", cfg["y"]))))
	transform = _desde
	_final = String(cfg.get("pieza_final", ""))
	_alto = float(cfg.get("alto", 140))
	_cuerpo = StaticBody2D.new()           # se pisa: se mueve con la pieza
	add_child(_cuerpo)
	if _disparo == "golpe":                # trabada arriba no se trepa: hay que tirarla (si no, se saltea el puzle)
		_cuerpo.collision_layer = 0
	_dibujo(String(cfg["pieza"]))
	var caida := _hasta.origin.distance_to(_desde.origin)
	_dur = maxf(0.35, sqrt(2.0 * maxf(caida, 1.0) / GRAVEDAD))
	_sin_cuna = bool(cfg.get("sin_cuna", false))
	_golpes = int(cfg.get("golpes", 1))
	if cfg.has("grupo"):
		add_to_group(String(cfg["grupo"]))
	if bool(cfg.get("oculta", false)):
		visible = false
		set_physics_process(false)
	elif _disparo == "golpe":
		add_to_group("blancos")
	if _disparo == "golpe" and not _sin_cuna:
		_cuna = Silueta.crear("res://objetos/bloque/cuna.png", 24.0)
		_cuna.offset = Vector2(-_cuna.texture.get_width() / 2.0, -_cuna.texture.get_height() / 2.0)
		var c: Array = cfg.get("cuna", [-60, 0])
		_cuna.position = Vector2(float(c[0]), float(c[1]))
		add_child(_cuna)


## El dibujo y la forma que se pisa (se rehacen si al asentarse cambia de dibujo).
func _dibujo(ruta: String) -> void:
	if _sprite:
		_sprite.queue_free()
	for c in _cuerpo.get_children():
		c.queue_free()
	_sprite = Silueta.crear(ruta, _alto)
	_sprite.offset = Vector2(-_sprite.texture.get_width() / 2.0, -_sprite.texture.get_height())
	add_child(_sprite)
	for pts in Silueta.formas(_sprite):
		var c := CollisionPolygon2D.new()
		c.polygon = pts
		_cuerpo.add_child(c)


## Un evento la trae con esfuerzo: primero rueda 2-3 veces en el borde, luego cae con ruido,
## rebota entre las ramas y queda trabada a punto de caer tirando partículas.
func traer(desde: Vector2, dura: float) -> void:
	visible = true
	var hasta := _desde.origin
	var borde := desde + Vector2(-95.0, 12.0)
	var rebote := desde.lerp(hasta, 0.62) + Vector2(26.0, -35.0)
	var tw := create_tween()
	# 1) Esfuerzo en el borde: se mueve un poco, gira 2-3 veces y recién cae
	tw.tween_callback(func() -> void:
		Ambiente.tocar(self, "rama_cruje", -6.0, 0.55)
		_polvo(desde, 0.9))
	tw.tween_method(func(f: float) -> void:
		var t := f * f
		position = desde.lerp(borde, t) + Vector2(randf_range(-2.0, 2.0), 0.0)
		rotation = _desde.get_rotation() - t * TAU * 1.4, 0.0, 1.0, dura * 0.55)
	# 2) Cae con mucho ruido y rebota entre los árboles
	tw.tween_callback(func() -> void:
		Ambiente.tocar(self, "arbol_cae", -3.0, 0.65)
		var cam := get_viewport().get_camera_2d()
		if cam and cam.has_method("temblar"):
			cam.temblar(7.0, 0.45))
	tw.tween_method(func(f: float) -> void:
		position = borde.lerp(rebote, f) + Vector2(0, -60.0 * sin(PI * f))
		rotation = _desde.get_rotation() - TAU * (1.4 + f * 1.1), 0.0, 1.0, dura * 0.25)
	tw.tween_callback(func() -> void:
		Ambiente.tocar(self, "rama_cruje", -2.0, 0.7)
		_polvo(rebote, 1.3))
	# 3) Rebote final y queda atrapada entre las ramas, a punto de caer
	tw.tween_method(func(f: float) -> void:
		position = rebote.lerp(hasta, f) + Vector2(0, -75.0 * sin(PI * f))
		rotation = _desde.get_rotation() - TAU * (2.5 + f * 0.5), 0.0, 1.0, dura * 0.25)
	tw.tween_callback(func() -> void:
		transform = _desde
		Ambiente.tocar(self, "arbol_cae", -5.0, 0.95)
		_polvo(_sprite.global_position, 1.4)
		var cam := get_viewport().get_camera_2d()
		if cam and cam.has_method("temblar"):
			cam.temblar(6.0, 0.35)
		add_to_group("blancos")
		set_physics_process(true))


## Una piedra tirada pasa por pos: si toca la cuña (o la pieza, sin cuña), se suelta todo.
func golpeado(pos: Vector2) -> bool:
	if cayo or _t >= 0.0 or not visible:
		return false
	if _cuna and _cuna.global_position.distance_to(pos) > 34.0:
		return false
	if _cuna == null and (not _sin_cuna or not _sprite.get_rect().grow(12).has_point(_sprite.to_local(pos))):
		return false
	_golpes -= 1
	if _golpes > 0:                          # se movió: un golpe más y se suelta
		Ambiente.tocar(self, "rama_cruje", -8.0, 1.1)
		_desde = _desde.rotated_local(deg_to_rad(-4.0))
		transform = _desde
		_polvo(_sprite.global_position, 0.4)
		return true
	soltar()
	return true


func soltar() -> void:
	if _t >= 0.0 or cayo:
		return
	_t = 0.0
	Ambiente.tocar(self, "rama_cruje", -6.0, 0.6)
	_polvo(_sprite.global_position, 0.6)


func _physics_process(delta: float) -> void:
	if cayo:
		return
	if _t < 0.0:
		if _disparo == "pisar":
			_mirar_pisada()
		elif _cuna or _sin_cuna:
			_avisar(delta)
		return
	_t += delta
	if _cuna:                                # la cuña sale volando primero
		_cuna.position += Vector2(-140.0, 260.0 + _t * 900.0) * delta
		_cuna.rotation += delta * 8.0
	if _t < AVISO:                           # tiembla: se ve la causa antes del efecto
		transform = _desde.translated(Vector2(randf_range(-2, 2), randf_range(-1, 1)) * (_t / AVISO))
		return
	var f := minf(1.0, (_t - AVISO) / _dur)
	transform = _desde.interpolate_with(_hasta, f * f)   # cada vez más rápido
	_aplastar()
	if f >= 1.0:
		_asentar()


## Con el niño cerca, cada tanto se le desprenden a la cuña unas piedritas: está floja.
func _avisar(delta: float) -> void:
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	var donde: Vector2 = _cuna.position if _cuna else _sprite.position + Vector2(0, -_alto * 0.2)
	if nino == null or nino.global_position.distance_to(to_global(donde)) > CERCA:
		return
	_aviso -= delta
	if _aviso > 0.0:
		return
	_aviso = randf_range(1.6, 3.2)
	var tw := create_tween()                  # un temblorcito: se movió apenas
	for k in 4:
		tw.tween_property(self, "position", _desde.origin + Vector2(randf_range(-1.5, 1.5), randf_range(-0.8, 0.8)), 0.05)
	tw.tween_property(self, "position", _desde.origin, 0.05)
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = randi_range(3, 6)
	p.lifetime = 1.1
	p.explosiveness = 0.7
	p.direction = Vector2(0.2, 1.0)
	p.spread = 25.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 6.5
	p.color = Color.BLACK
	p.position = donde + Vector2(0, 6)
	p.emitting = true
	add_child(p)
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _mirar_pisada() -> void:
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino == null:
		return
	var encima := nino.is_on_floor() and _sprite.get_rect().has_point(_sprite.to_local(nino.global_position + Vector2(0, 6)))
	if encima and not _pisado:
		_pisado = true
		soltar()


func _aplastar() -> void:
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino and nino.activo and _sprite.get_rect().has_point(_sprite.to_local(nino.global_position + Vector2(0, -60))):
		nino.morir()


func _asentar() -> void:
	cayo = true
	transform = _hasta
	_cuerpo.collision_layer = Nino.CAPA_SUELO
	if _final != "":
		_dibujo(_final)
	if _cuna:
		_cuna.queue_free()
		_cuna = null
	Ambiente.tocar(self, "arbol_cae", -10.0, 1.4)
	_polvo(global_position, 1.2)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(8.0, 0.4)


func _polvo(donde: Vector2, fuerza: float) -> void:
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef and ef.has_method("hojitas"):
		ef.hojitas(donde, int(6 * fuerza), 0.5 + fuerza * 0.4)
