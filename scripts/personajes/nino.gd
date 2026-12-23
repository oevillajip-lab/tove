class_name Nino
extends CharacterBody2D
## El niño: movimiento, salto corto y caídas. Las animaciones las elige NinoAnim;
## trepar bordes, NinoTrepar; colgarse de ramas, NinoRamas.
## Acciones: izquierda/derecha (correr), sigilo, saltar, bajar, tocar, apuntar.

signal murio
signal arranco(pos: Vector2)                    # empezó a correr: levanta hojitas
signal aterrizo(pos: Vector2, fuerza: float)    # tocó el suelo: 0 suave, 1 medio
signal piso_agua(pos: Vector2, fuerte: bool)    # cada paso dentro del agua

const CORRER := 330.0
const SIGILO := 110.0
const FUEGO := Color(1.0, 0.93, 0.75)
const LUNA := Color(0.95, 0.97, 1.0)
const EN_AGUA := 0.6             # el agua frena
const ACELERACION := 1100.0      # suave, sin arranques bruscos
const FRENADO := 1400.0
const CONTROL_AIRE := 700.0
const FLOTE := 0.55              # arriba del salto la gravedad afloja: un instante suspendido
const GRAVEDAD := 2160.0         # 20 % menos que la real: todo más liviano
const SALTO := -465.0            # siempre el mismo: un tercio de su altura (~50 px)
const MANOS := 150.0             # de los pies a las manos estiradas: lo que alcanza a agarrar
const CAIDA_MAX := 1400.0
const CAIDA_MEDIA := 180.0       # desde acá aterriza fuerte y trastabilla
const CAIDA_ALTA := 420.0        # desde acá el monte lo devuelve
const TRASTABILLA := 1.3         # s con el arranque lento después de caer fuerte
var limite_caida := INF       # más abajo, se perdió en el pozo (lo pone Juego según el mundo)
const COYOTE := 0.12             # todavía puede saltar un instante después de dejar el borde
const BUFFER := 0.15             # un salto pedido justo antes de tocar el suelo igual sale
const HUNDIR := 12.0             # los pies quedan dentro del pasto
const CAPA_SUELO := 1
const CAPA_RAMAS := 2
const CAPA_ESCALAR := 4          # lianas sobre la pared: se escalan, no se pisan

var mirando := 1.0
var activo := true
var guion := 0.0                 # dirección forzada (escenas sin control, como la entrada)
var congelado := false           # se queda quieto mirando (el Jasy Jateré): no responde al control
var trepando := false            # NinoTrepar o NinoRamas tienen el control
var en_agua := false
var _rama_pisada: Node = null
var en_rama := false             # parado sobre una rama (se mueve agachado)
var objeto_en_mano: Node2D = null
var animado: Animado
var golpe := 0.0                 # > 0: aterrizó fuerte (NinoAnim lo muestra)
var lento := 0.0                 # > 0: trastabilla, arranca despacio
var ruido_extra := 0.0           # un chapuzón se oye de lejos
var luz := 0.0                   # una linterna lo alumbra (lo pone Persona cada cuadro)
var luz_desde := Vector2.ZERO    # de dónde viene esa luz
var luz_color := FUEGO           # la del fuego y las linternas, cálida; la de la luna, blanca
var brillo := 0.0                # el polvo del Jasy: brilla todo su borde, blanco
var apuro := 1.0                 # ... y corre más rápido

var _coyote := 0.0
var _buffer := 0.0
var _saltando := false
var _patina := 0.0
var _paso_t := 0.0             # corriendo sobre un tronco liso          # saltó él: si las manos llegan a un borde o rama, se agarra
var _anim: NinoAnim
var _suelo: NinoSuelo
var _trepar: NinoTrepar
var _ramas: NinoRamas
var _bordes: NinoBordes
var _liso_antes := false          # pisaba algo liso el cuadro anterior
var _empinado: NinoEmpinado       # cuestas: en sigilo se sube, corriendo resbala
var manos: NinoManos
var _liana: NinoLiana
var _escalar: NinoEscalar         # lianas de ladera
var _tronco: NinoTronco           # palmeras: se trepa abrazado al tronco
var _empujar: NinoEmpujar         # empujar troncos y árboles a medio caer
var derribo: NinoDerribo          # un animal lo atropella: cae y se levanta
var nado: NinoNadar               # agua honda donde se nada
var lena: NinoLena                # la leña encendida (Mundo 2)


func _ready() -> void:
	var forma := CapsuleShape2D.new()
	forma.radius = 13              # angosto: el cuerpo toca paredes y troncos
	forma.height = 128
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = Vector2(0, -64)
	add_child(col)
	collision_mask = CAPA_SUELO | CAPA_RAMAS

	floor_snap_length = 22.0
	floor_max_angle = deg_to_rad(50)
	animado = Animado.new()
	animado.cargar("res://personajes/nino/animaciones")
	animado.position.y = HUNDIR
	add_child(animado)
	_anim = NinoAnim.new(self)
	_suelo = NinoSuelo.new(self)
	_bordes = NinoBordes.new(self)
	_empinado = NinoEmpinado.new(self)
	_trepar = NinoTrepar.new()
	_ramas = NinoRamas.new()
	manos = NinoManos.new()
	_liana = NinoLiana.new()
	_escalar = NinoEscalar.new()
	_escalar.trepar = _trepar
	lena = NinoLena.new()
	_empujar = NinoEmpujar.new()
	nado = NinoNadar.new()
	derribo = NinoDerribo.new()
	_tronco = NinoTronco.new()
	for m in [_trepar, _ramas, manos, _liana, _escalar, _tronco, lena, _empujar, nado, derribo]:
		add_child(m)
		m.iniciar(self)


func eje() -> float:
	if guion != 0.0:
		return guion
	if congelado:
		return 0.0
	return Input.get_axis("izquierda", "derecha") if activo else 0.0


## ¿Chocó de costado contra la punta de una rama (no la pisa desde arriba)? Las uniones de la que pisa no cuentan.
func _rama_de_costado() -> bool:
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		var c := k.get_collider()
		if c is Node and c.is_in_group("ramas") and c != _rama_pisada and k.get_normal().y > -0.6:
			return true
	return false


func sigilo() -> bool:
	return activo and not congelado and Input.is_action_pressed("sigilo")


## Recién pidió saltar (vale unos cuadros).
func quiere_saltar() -> bool:
	return _buffer > 0.0


## Pisa el suelo o lo acaba de dejar.
func puede_saltar() -> bool:
	return _coyote > 0.0


func saltar() -> void:
	velocity.y = SALTO
	_buffer = 0.0
	_coyote = 0.0
	_saltando = true


func _physics_process(delta: float) -> void:
	golpe = maxf(0.0, golpe - delta)
	lento = maxf(0.0, lento - delta)
	ruido_extra = maxf(0.0, ruido_extra - delta * 2.0)
	if trepando:                     # agarrado de algo: la caída se mide de nuevo desde donde se suelte
		_suelo.en_aire = false
	if trepando or _empujar.paso(delta):
		return
	var e := eje() if golpe <= 0.0 else 0.0
	if absf(e) > 0.1:
		mirando = signf(e)
	if not is_on_floor():
		var g := GRAVEDAD * (FLOTE if absf(velocity.y) < 110.0 else 1.0)
		velocity.y = minf(velocity.y + g * delta, CAIDA_MAX)
	_coyote = COYOTE if is_on_floor() else _coyote - delta
	_buffer = BUFFER if activo and not congelado and Input.is_action_just_pressed("saltar") else _buffer - delta
	if quiere_saltar() and golpe <= 0.0 and puede_saltar():
		saltar()
	elif is_on_floor() and velocity.y >= 0.0:
		_saltando = false
	if not is_on_floor() and not lena.tiene:
		if agarrando() and (_ramas.agarrar() or _trepar.agarrar(mirando) or _escalar.agarrar() or _escalar.agarrar(46.0, -mirando) or _tronco.agarrar()):
			_saltando = false
			return
		if _liana.agarrar(agarrando()):
			_saltando = false
			return
	if activo and not congelado and Input.is_action_pressed("bajar") and not _trepar.bajar(mirando):
		_ramas.soltarse()
	var tope := SIGILO if sigilo() or en_rama else CORRER * apuro
	if en_agua:
		tope *= EN_AGUA
	if lento > 0.0:
		tope *= lerpf(1.0, 0.45, lento / TRASTABILLA)
	tope = maxf(tope, _empinado.envion)
	var acel := ACELERACION if is_on_floor() else (CONTROL_AIRE if absf(e) >= 0.1 else 45.0)
	if absf(e) < 0.1 and is_on_floor():
		acel = FRENADO
	var antes := absf(velocity.x)
	velocity.x = move_toward(velocity.x, e * tope if (is_on_floor() or absf(e) >= 0.1) else 0.0, acel * delta)
	if antes < 40.0 and absf(velocity.x) >= 40.0 and is_on_floor() and not sigilo():
		arranco.emit(global_position)
	_empinado.ajustar(delta)
	var rapido := absf(velocity.x) > CORRER * 0.75
	var vx := velocity.x
	move_and_slide()
	if _rama_de_costado():
		_ramas.atravesar(0.3)
		velocity.x = vx
	_bordes.revisar(e, rapido, delta)
	var estaba := en_rama
	en_rama = false
	var en_tierra := false
	var liso: Node = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is Node and c.is_in_group("ramas"):
			if get_slide_collision(i).get_normal().y <= -0.6:   # rozarla de costado no es estar parado en ella
				en_rama = true
				_rama_pisada = c
		elif c is Node:
			en_tierra = true
		if c is Node and c.is_in_group("resbaloso"):
			liso = c
	_empinado.revisar(delta)
	# en una rama inclinada hay cuadros sin choque (pero sigue parado): no deja de estar en la rama
	# por eso, así no salta de agachado a parado ni cambia lo que se hunden los pies (el temblor)
	if estaba and not en_rama and not en_tierra and is_on_floor():
		en_rama = true
	if not en_rama:
		_rama_pisada = null
	_resbalar(liso, delta)
	_pasos(delta)
	_suelo.caidas()
	_suelo.pasos_en_agua(delta)
	if global_position.y > limite_caida and (activo or guion != 0.0):
		morir()


## Sobre un tronco liso: corriendo resbala y cae; en sigilo se cruza bien. Las puntas
## (PUNTA_FIRME px de cada lado) no resbalan: ahí se trepa y se pone en sigilo para cruzar.
const PUNTA_FIRME := 200.0
func _resbalar(liso: Node, delta: float) -> void:
	if liso and liso.has_meta("x0") and (global_position.x < float(liso.get_meta("x0")) + PUNTA_FIRME
			or global_position.x > float(liso.get_meta("x1")) - PUNTA_FIRME):
		liso = null
	var cayo := liso != null and not _liso_antes and not sigilo() and absf(velocity.x) > SIGILO * 1.6   # caer de un salto con envión sobre lo liso: se le van los pies
	_liso_antes = liso != null
	if not cayo and (liso == null or absf(velocity.x) < SIGILO * 1.6):
		_patina = maxf(0.0, _patina - delta)
		return
	_patina += delta
	if cayo or _patina > 0.3:
		_patina = 0.0
		add_collision_exception_with(liso)   # se le van los pies: cae al abismo
		lento = TRASTABILLA
		velocity.y = -120.0


## Pasos descalzos en la tierra (en el agua los pone NinoSuelo; en las ramas no suenan).
func _pasos(delta: float) -> void:
	if not is_on_floor() or en_agua or en_rama or absf(velocity.x) < 40.0:
		_paso_t = 0.0
		return
	_paso_t += delta
	var cada := 0.44 if sigilo() else 0.27
	if _paso_t > cada:
		_paso_t = 0.0
		Ambiente.tocar(self, "paso_tierra", -26.0 if sigilo() else -15.0)


## Cuánto ruido hace: los animales lo oyen desde más lejos cuanto más ruido.
func ruido() -> float:
	var r := 0.0
	if absf(velocity.x) > 30.0:
		r = 0.35 if sigilo() else 1.0
		if en_agua and not sigilo():
			r = 1.4
	return maxf(r, ruido_extra)


func _process(delta: float) -> void:
	if _empujar.activo:
		_empujar.mostrar()
	elif not trepando and (activo or guion != 0.0):
		_anim.elegir(delta)
	_anim.estela()
	_alumbrado()
	if objeto_en_mano:
		objeto_en_mano.global_position = global_position + animado.mano()   # va en la mano, cuadro a cuadro


func morir() -> void:
	if not activo and guion == 0.0:
		return
	activo = false
	guion = 0.0
	murio.emit()


## Lo alcanzaron: cae al suelo (si corría) o se queda parado; los captores hacen el resto.
## La altura de los pies (colgado de una rama, cuelgan abajo de las manos).
func pies_y() -> float:
	return _ramas.pies_y()


func atrapado(cae: bool) -> void:
	soltar_todo()
	activo = false
	velocity = Vector2.ZERO
	animado.poner("caer" if cae else "quieto", -1 if cae else 0)


func soltar_todo() -> void:
	for m in [_trepar, _ramas, _liana, _escalar, _tronco, _empujar, nado, derribo, manos]:
		m.abortar()


func reaparecer(pos: Vector2) -> void:
	animado.visible = true
	animado.speed_scale = 1.0
	soltar_todo()
	for c in get_collision_exceptions():
		remove_collision_exception_with(c)
	animado.rotation = 0.0
	global_position = pos
	velocity = Vector2.ZERO
	trepando = false
	congelado = false
	brillo = 0.0
	apuro = 1.0
	golpe = 0.0
	lento = 0.0
	_empinado.reiniciar()
	_suelo.en_aire = false
	_saltando = false
	activo = true


## El borde del lado de la linterna se ilumina un poco (la luz lo toca, no lo atraviesa).
func _alumbrado() -> void:
	var m := animado.material as ShaderMaterial
	if brillo > luz:
		luz = brillo
		luz_desde = global_position + Vector2(0, -400)
		luz_color = LUNA
	m.set_shader_parameter("luz_color", luz_color)
	luz_color = FUEGO
	m.set_shader_parameter("luz", luz)
	if luz > 0.0:
		var d := (luz_desde - (global_position + Vector2(0, -70))).normalized()
		m.set_shader_parameter("luz_dir", Vector2(d.x * signf(animado.scale.x), d.y))
	luz = 0.0


## El dedo apoyado (en táctil) o tecla agarrar/saltar (en teclado): es la mano del niño.
func agarrando() -> bool:
	if not activo or congelado:
		return false
	if Gestos.tactil:
		return Gestos.agarrando
	return Input.is_action_pressed("agarrar") or Input.is_action_pressed("saltar")


## Va resbalando por una cuesta empinada: lo dibuja NinoEmpinado.
func resbala(delta: float) -> bool:
	return _empinado.animar(delta)


func resbalando() -> bool:
	return _empinado.resbalando


func en_liana() -> bool:
	return _liana.colgado()


func esta_colgado() -> bool:
	return _ramas.colgado() or _trepar.colgado()


func colgado_de_borde() -> bool:
	return _trepar.en_el_borde()


## Abrazado a una palmera: lo único que el Ao Ao no toca.
func en_palmera() -> bool:
	return _tronco.activo


func escalando() -> bool:
	return _escalar.activo or _tronco.activo


## Va a agarrar una liana: estira los brazos hacia ella (NinoAnim).
func estira_a_liana() -> bool:
	return _liana.estirando and not is_on_floor()


func agarrar_entorno() -> bool:
	if congelado or objeto_en_mano or lena.tiene or guion != 0.0:
		return false
	return not trepando and is_on_floor() and (_escalar.desde_el_pie() or _tronco.agarrar(70.0) or _empujar.tomar())


## Bajando por un borde: si ahí cuelga una liana de la pared, queda agarrado a ella.
func seguir_por_liana(esquina: Vector2, dir_pared: float) -> bool:
	return _escalar.desde_arriba(esquina, dir_pared)
