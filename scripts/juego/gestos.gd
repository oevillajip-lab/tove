class_name Gestos
extends Control
## Controles sin botones, como en Limbo. Traduce los dedos a acciones del juego
## (las mismas que usa el teclado), así el niño no sabe si lo manejan con gestos o teclas.
##   deslizar a un lado y mantener ......... correr hacia ese lado
##   otro dedo apoyado mientras corrés ..... sigilo (igual con o sin objeto en la mano)
##   un dedo quieto apoyado ................ agacharse (sin objeto) / apuntar (con objeto, al soltar lanza;
##                                           si desliza mientras apunta, la piedra va adonde lo suelta)
##   deslizar arriba ....................... saltar, trepar o agarrarse de una rama
##                                           (en una liana trepable: mantener = subir; soltar rápido = saltar)
##   deslizar abajo y mantener ............. bajar
##   tocar ................................. agarrar o soltar
## Sin pistas en pantalla: cómo se juega se descubre jugando.

const UMBRAL := 40.0          # px para que cuente como deslizar
const QUIETO := 0.22          # s apoyado sin mover para que cuente como "mantener"

var con_objeto := false
var en_liana := false         # en una liana trepable o una pared escalable: deslizar arriba se mantiene
static var mira := Vector2.ZERO       # dónde soltó el dedo que apuntaba (pantalla)
static var mira_valida := false       # deslizó mientras apuntaba: tirar hacia "mira"
var _dedos := {}              # índice -> {ini, pos, t, rol, dir}
var _pulsos := {}              # acción -> segundos que le quedan apretada (saltar, tocar)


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
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		var d: Dictionary = _dedos[e.index]
		d.pos = e.position
		_deslizar(e.index, d)


func _deslizar(i: int, d: Dictionary) -> void:
	var v: Vector2 = d.pos - d.ini
	if d.rol == "apuntar":            # apuntando: el dedo va hacia el blanco
		mira = d.pos
		mira_valida = v.length() > UMBRAL
		return
	if d.rol == "mover":   # el mismo dedo que corre puede saltar con un tirón hacia arriba
		d.y_ref = maxf(d.y_ref, d.pos.y)
		if d.y_ref - d.pos.y > UMBRAL * 1.3:
			_pulsar("saltar")
			d.y_ref = d.pos.y
	if d.rol == "sigilo" and absf(v.x) > UMBRAL * 1.5 and absf(v.x) > absf(v.y):
		Input.action_release("sigilo")   # el dedo que se había quedado quieto ahora desliza: corre
		d.rol = ""
	if d.rol in ["", "mover"] and absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		var dir := int(signf(v.x))
		if d.dir != dir:
			_soltar_eje(d.dir)
			Input.action_press("derecha" if dir > 0 else "izquierda")
			d.dir = dir
		d.rol = "mover"
		d.ini = d.pos - Vector2(dir * UMBRAL, 0)   # para poder darse vuelta sin levantar el dedo
		d.y_ref = d.pos.y
	elif d.rol == "" and v.y < -UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		if en_liana:
			_poner(i, "saltar")   # mantener sube; soltar enseguida es saltar (NinoLiana)
			return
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
		"sigilo", "bajar", "apuntar", "saltar":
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

