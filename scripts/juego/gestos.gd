class_name Gestos
extends Control
## Controles sin botones, como en Limbo. Traduce los dedos a acciones del juego
## (las mismas que usa el teclado), así el niño no sabe si lo manejan con gestos o teclas.
##   deslizar a un lado y mantener ......... correr hacia ese lado
##   otro dedo apoyado mientras corrés ..... sigilo
##   un dedo quieto apoyado ................ agacharse (sin objeto) / apuntar (con objeto, al soltar lanza)
##   con objeto: deslizar dos veces ........ sigilo
##   deslizar arriba ....................... saltar, trepar o agarrarse de una rama
##   deslizar abajo y mantener ............. bajar
##   tocar ................................. agarrar o soltar
## Si al empezar no se toca nada por un rato, aparece una vez el trazo tenue de un dedo.

const UMBRAL := 40.0          # px para que cuente como deslizar
const QUIETO := 0.22          # s apoyado sin mover para que cuente como "mantener"
const DOBLE := 0.45           # s entre dos deslizadas para el sigilo con objeto
const PISTA_TRAS := 8.0

var con_objeto := false
var _dedos := {}              # índice -> {ini, pos, t, rol, dir}
var _pulsos := {}              # acción -> segundos que le quedan apretada (saltar, tocar)
var _ultimo_desliz := {"t": -9.0, "dir": 0}
var _quieto_t := 0.0
var _pista := -1.0            # tiempo de la pista (-1 = no mostrada, -2 = ya mostrada)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			# cada dedo decide por lo que hace: desliza arriba = salta, se queda apoyado = sigilo
			_dedos[e.index] = {"ini": e.position, "pos": e.position, "t": 0.0, "rol": "", "dir": 0, "y_ref": e.position.y}
		elif _dedos.has(e.index):
			_soltar(e.index)
		_quieto_t = 0.0
		_pista = -2.0 if _pista >= 0.0 else _pista
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		var d: Dictionary = _dedos[e.index]
		d.pos = e.position
		_deslizar(e.index, d)


func _deslizar(i: int, d: Dictionary) -> void:
	var v: Vector2 = d.pos - d.ini
	if d.rol == "mover":   # el mismo dedo que corre puede saltar con un tirón hacia arriba
		d.y_ref = maxf(d.y_ref, d.pos.y)
		if d.y_ref - d.pos.y > UMBRAL * 1.3:
			_pulsar("saltar")
			d.y_ref = d.pos.y
	if d.rol in ["", "mover"] and absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		var dir := int(signf(v.x))
		if d.rol == "" and con_objeto and _ultimo_desliz.dir == dir \
				and Time.get_ticks_msec() / 1000.0 - _ultimo_desliz.t < DOBLE:
			Input.action_press("sigilo")   # dos deslizadas con objeto en la mano
			d.sigilo = true
		if d.dir != dir:
			_soltar_eje(d.dir)
			Input.action_press("derecha" if dir > 0 else "izquierda")
			d.dir = dir
		d.rol = "mover"
		d.ini = d.pos - Vector2(dir * UMBRAL, 0)   # para poder darse vuelta sin levantar el dedo
		d.y_ref = d.pos.y
	elif d.rol == "" and v.y < -UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		_pulsar("saltar")
		d.rol = "usado"
	elif d.rol == "" and v.y > UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		_poner(i, "bajar")


func _poner(i: int, accion: String) -> void:
	_dedos[i].rol = accion
	Input.action_press(accion)


func _soltar(i: int) -> void:
	var d: Dictionary = _dedos[i]
	_dedos.erase(i)
	match d.rol:
		"mover":
			_soltar_eje(d.dir)
			_ultimo_desliz = {"t": Time.get_ticks_msec() / 1000.0, "dir": d.dir}
			if d.get("sigilo", false):
				Input.action_release("sigilo")
		"sigilo", "bajar", "apuntar":
			Input.action_release(d.rol)   # soltar "apuntar" es lanzar
		"":
			if d.t < QUIETO and d.pos.distance_to(d.ini) < 20.0:
				_pulsar("tocar")


func _soltar_eje(dir: int) -> void:
	if dir != 0:
		Input.action_release("derecha" if dir > 0 else "izquierda")


func _alguno(rol: String) -> bool:
	for d in _dedos.values():
		if d.rol == rol:
			return true
	return false


## Un gesto corto aprieta la acción un instante (lo justo para que la física lo vea).
func _pulsar(accion: String) -> void:
	Input.action_press(accion)
	_pulsos[accion] = 0.08


func _process(delta: float) -> void:
	for a in _pulsos.keys():
		_pulsos[a] -= delta
		if _pulsos[a] <= 0.0:
			Input.action_release(a)
			_pulsos.erase(a)
	for i in _dedos:
		var d: Dictionary = _dedos[i]
		d.t += delta
		if d.rol == "" and d.t > QUIETO and d.pos.distance_to(d.ini) < 20.0:
			# apoyado sin moverse: sigilo (o agacharse); con objeto y sin correr, apuntar
			_poner(i, "apuntar" if con_objeto and not _alguno("mover") else "sigilo")
	_pista_paso(delta)


## Pista: si no se toca nada al empezar, un trazo tenue de un dedo deslizando (una sola vez).
func _pista_paso(delta: float) -> void:
	if _pista == -2.0:
		return
	_quieto_t += delta
	if _pista < 0.0 and _quieto_t > PISTA_TRAS:
		_pista = 0.0
	if _pista >= 0.0:
		_pista += delta
		if _pista > 2.4:
			_pista = -2.0
		queue_redraw()


func _draw() -> void:
	if _pista < 0.0:
		return
	var t := clampf(_pista / 1.6, 0.0, 1.0)
	var a := sin(clampf(_pista / 2.4, 0.0, 1.0) * PI) * 0.22
	var y := size.y * 0.72
	var x0 := size.x * 0.32
	var x1 := x0 + size.x * 0.22 * t
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(1, 1, 1, a * 0.6), 10.0, true)
	draw_circle(Vector2(x1, y), 26.0, Color(1, 1, 1, a))
